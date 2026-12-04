import asyncio
import os
import shutil
import subprocess
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict, Optional, Set
from fastapi import HTTPException, status
from sqlalchemy.orm import Session

from app.config import settings
from app.database import SessionLocal
from app.models.build_history import BuildHistory, BuildLog
from app.models.client import Client
from app.schemas.build import BuildStartRequest
from app.services.repository_service import _find_flutter_executable, validate_repository

_active_processes: Dict[int, asyncio.subprocess.Process] = {}
_active_repo_locks: Set[str] = set()
_cancelled_builds: Set[int] = set()


def _append_log(db: Session, build_id: int, log_type: str, message: str) -> None:
    entry = BuildLog(build_id=build_id, log_type=log_type, log_message=message)
    db.add(entry)
    db.commit()


def _update_stage(db: Session, build: BuildHistory, stage: str) -> None:
    build.current_stage = stage
    db.commit()


def _safe_filename(name: str) -> str:
    return "".join(c if c.isalnum() or c in ("-", "_") else "_" for c in name).strip("_") or "client"


def _locate_apk(repo_path: Path, mode: str, flavour: Optional[str]) -> Optional[Path]:
    apk_dir = repo_path / "build" / "app" / "outputs" / "flutter-apk"
    if not apk_dir.is_dir():
        return None
    candidates = sorted(apk_dir.glob("*.apk"), key=lambda p: p.stat().st_mtime, reverse=True)
    for apk in candidates:
        name = apk.name.lower()
        if mode in name and (not flavour or flavour.lower() in name):
            return apk
    return candidates[0] if candidates else None


async def _run_command(
    db: Session,
    build_id: int,
    cmd: list[str],
    cwd: Path,
    timeout_seconds: int = 1800,
) -> int:
    proc = await asyncio.create_subprocess_exec(
        *cmd,
        cwd=str(cwd),
        stdin=asyncio.subprocess.DEVNULL,
        stdout=asyncio.subprocess.PIPE,
        stderr=asyncio.subprocess.STDOUT,
    )
    _active_processes[build_id] = proc
    assert proc.stdout is not None
    loop = asyncio.get_running_loop()
    deadline = loop.time() + timeout_seconds
    while True:
        remaining = deadline - loop.time()
        if remaining <= 0:
            _terminate_process(proc)
            raise RuntimeError(f"Command timed out after {timeout_seconds}s: {' '.join(cmd)}")
        try:
            line = await asyncio.wait_for(proc.stdout.readline(), timeout=remaining)
        except asyncio.TimeoutError:
            _terminate_process(proc)
            raise RuntimeError(f"Command timed out after {timeout_seconds}s: {' '.join(cmd)}")
        if not line:
            break
        decoded = line.decode("utf-8", errors="replace").rstrip()
        if decoded:
            _append_log(db, build_id, "stdout", decoded)
    return await proc.wait()


async def _execute_build_task(build_id: int, client_name: str, repo_path_str: str, payload: BuildStartRequest) -> None:
    db = SessionLocal()
    repo_path = Path(repo_path_str)
    start_time = datetime.now(timezone.utc)
    try:
        build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
        if not build:
            return

        flutter_bin = _find_flutter_executable()
        if not flutter_bin:
            raise RuntimeError("Flutter SDK executable not found.")

        if payload.git_branch and payload.git_branch.strip():
            branch = payload.git_branch.strip()
            _update_stage(db, build, f"Switching to branch {branch}")
            _append_log(db, build_id, "info", f"Running: git checkout {branch}")
            rc = await _run_command(db, build_id, ["git", "checkout", branch], repo_path)
            if rc != 0:
                raise RuntimeError(f"git checkout {branch} failed with exit code {rc}.")

        if payload.git_pull:
            _update_stage(db, build, "Pulling Latest Changes")
            _append_log(db, build_id, "info", "Running: git pull")
            rc = await _run_command(db, build_id, ["git", "pull"], repo_path)
            if rc != 0:
                raise RuntimeError(f"git pull failed with exit code {rc}.")

        _update_stage(db, build, "Resolving Dependencies")
        _append_log(db, build_id, "info", f"Running: {flutter_bin} pub get")
        rc = await _run_command(db, build_id, [flutter_bin, "pub", "get"], repo_path)
        if build_id in _cancelled_builds:
            raise InterruptedError("Build cancelled by user.")
        if rc != 0:
            raise RuntimeError(f"flutter pub get failed with exit code {rc}.")

        _update_stage(db, build, "Running Gradle Build")
        effective_build_number = payload.build_number.strip() if payload.build_number else None
        if payload.auto_increment_build_number and not effective_build_number:
            pubspec = repo_path / "pubspec.yaml"
            current_num = 0
            if pubspec.is_file():
                for line in pubspec.read_text(encoding="utf-8", errors="replace").splitlines():
                    stripped = line.strip()
                    if stripped.startswith("version:") and "+" in stripped:
                        part = stripped.split("+", 1)[1].strip()
                        if part.isdigit():
                            current_num = int(part)
                        break
            effective_build_number = str(current_num + 1)
            build.build_number = effective_build_number
            db.commit()
            _append_log(db, build_id, "info", f"Auto-incremented build number to {effective_build_number}")

        cmd = [flutter_bin, "build", "apk", f"--{payload.build_mode}"]
        if payload.entry_point:
            cmd.extend(["-t", payload.entry_point.strip()])
        if effective_build_number:
            cmd.extend(["--build-number", effective_build_number])
        if payload.build_name:
            cmd.extend(["--build-name", payload.build_name.strip()])
        if payload.split_per_abi:
            cmd.append("--split-per-abi")

        _append_log(db, build_id, "info", f"Running: {' '.join(cmd)}")
        rc = await _run_command(db, build_id, cmd, repo_path)
        if build_id in _cancelled_builds:
            raise InterruptedError("Build cancelled by user.")
        if rc != 0:
            raise RuntimeError(f"flutter build apk failed with exit code {rc}.")

        _update_stage(db, build, "Locating Generated APK")
        apk_source = _locate_apk(repo_path, payload.build_mode, payload.build_flavour)
        if not apk_source or not apk_source.is_file() or apk_source.stat().st_size == 0:
            raise RuntimeError("Generated APK file could not be located or is empty.")

        _update_stage(db, build, "Copying APK to Output Folder")
        now = datetime.now(timezone.utc)
        safe_client = _safe_filename(client_name)
        out_dir = settings.apk_output_dir / safe_client / now.strftime("%Y") / now.strftime("%m")
        out_dir.mkdir(parents=True, exist_ok=True)

        version_part = payload.build_name or build.build_version or "1.0.0"
        num_part = payload.build_number or build.build_number or "1"
        base_name = f"{safe_client}_{payload.build_mode.capitalize()}_{version_part}_{num_part}"
        dest_path = out_dir / f"{base_name}.apk"
        counter = 1
        while dest_path.exists():
            dest_path = out_dir / f"{base_name}_{counter}.apk"
            counter += 1

        shutil.copy2(apk_source, dest_path)

        end_time = datetime.now(timezone.utc)
        build.build_status = "success"
        build.current_stage = "Completed"
        build.apk_file_name = dest_path.name
        build.apk_file_path = str(dest_path)
        build.apk_file_size = dest_path.stat().st_size
        build.build_end_time = end_time
        build.build_duration = (end_time - start_time).total_seconds()
        db.commit()
        _append_log(db, build_id, "info", f"APK generated successfully: {dest_path}")

    except InterruptedError as exc:
        end_time = datetime.now(timezone.utc)
        build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
        if build:
            build.build_status = "cancelled"
            build.current_stage = "Cancelled"
            build.error_message = str(exc)
            build.build_end_time = end_time
            build.build_duration = (end_time - start_time).total_seconds()
            db.commit()
        _append_log(db, build_id, "error", str(exc))
    except Exception as exc:
        end_time = datetime.now(timezone.utc)
        build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
        if build:
            build.build_status = "failed"
            build.current_stage = "Failed"
            build.error_message = str(exc)
            build.build_end_time = end_time
            build.build_duration = (end_time - start_time).total_seconds()
            db.commit()
        _append_log(db, build_id, "error", str(exc))
    finally:
        _active_processes.pop(build_id, None)
        _active_repo_locks.discard(repo_path_str)
        _cancelled_builds.discard(build_id)
        db.close()


async def start_build(db: Session, payload: BuildStartRequest) -> BuildHistory:
    client = db.query(Client).filter(Client.id == payload.client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")

    if client.home_repository_path in _active_repo_locks:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A build is already running for this repository.",
        )

    validation = validate_repository(client.home_repository_path)
    if not validation.is_valid:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Pre-build validation failed: {validation.status} - {validation.message}",
        )

    entry_file = Path(client.home_repository_path) / payload.entry_point
    if not entry_file.is_file():
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Entry point not found: {payload.entry_point}",
        )

    build = BuildHistory(
        client_id=client.id,
        build_version=payload.build_name or validation.version,
        build_number=payload.build_number,
        build_mode=payload.build_mode,
        build_flavour=payload.build_flavour,
        entry_point=payload.entry_point,
        build_status="running",
        current_stage="Validating Repository",
        build_start_time=datetime.now(timezone.utc),
    )
    db.add(build)
    db.commit()
    db.refresh(build)

    _active_repo_locks.add(client.home_repository_path)
    _append_log(db, build.id, "info", f"Build #{build.id} started for {client.client_name}")
    asyncio.create_task(
        _execute_build_task(build.id, client.client_name, client.home_repository_path, payload)
    )
    return build


def _terminate_process(proc: asyncio.subprocess.Process) -> None:
    if proc.returncode is not None:
        return
    if os.name == "nt":
        subprocess.run(
            ["taskkill", "/F", "/T", "/PID", str(proc.pid)],
            stdout=subprocess.DEVNULL,
            stderr=subprocess.DEVNULL,
        )
    else:
        proc.terminate()


def cleanup_active_builds() -> None:
    for proc in list(_active_processes.values()):
        _terminate_process(proc)


def cancel_build(db: Session, build_id: int) -> BuildHistory:
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Build not found.")
    if build.build_status != "running":
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Cannot cancel build in '{build.build_status}' state.",
        )
    _cancelled_builds.add(build_id)
    proc = _active_processes.get(build_id)
    if proc:
        _terminate_process(proc)
    return build
