import os
import socket
import subprocess
from pathlib import Path
from fastapi import APIRouter, Depends, HTTPException, Request, status
from fastapi.responses import FileResponse
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.config import settings
from app.database import get_db
from app.models.build_history import BuildHistory

router = APIRouter(prefix="/api/files", tags=["files"])


class FilePathRequest(BaseModel):
    path: str


def _ensure_within_apk_output(raw_path: str) -> Path:
    target = Path(raw_path).expanduser().resolve()
    allowed_root = settings.apk_output_dir.resolve()
    try:
        target.relative_to(allowed_root)
    except ValueError:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail="Operation is restricted to the configured APK output directory.",
        )
    return target


@router.post("/open-folder")
def open_folder(payload: FilePathRequest):
    target = Path(payload.path).expanduser().resolve()
    if not target.is_dir():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Folder not found.")
    if os.name == "nt":
        subprocess.run(["explorer", str(target)], check=False)
    else:
        subprocess.run(["open", str(target)], check=False)
    return {"status": "opened", "path": str(target)}


@router.post("/reveal-apk")
def reveal_apk(payload: FilePathRequest):
    target = _ensure_within_apk_output(payload.path)
    if not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK file not found.")
    if os.name == "nt":
        subprocess.run(["explorer", f"/select,{target}"], check=False)
    else:
        subprocess.run(["open", "-R", str(target)], check=False)
    return {"status": "revealed", "path": str(target)}


@router.post("/delete-apk")
def delete_apk(payload: FilePathRequest):
    target = _ensure_within_apk_output(payload.path)
    if not target.is_file() or target.suffix.lower() != ".apk":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK file not found.")
    target.unlink()
    return {"status": "deleted", "path": str(target)}


def _get_lan_ip() -> str:
    try:
        with socket.socket(socket.AF_INET, socket.SOCK_DGRAM) as s:
            s.connect(("8.8.8.8", 80))
            return s.getsockname()[0]
    except OSError:
        return "127.0.0.1"


def _resolve_build_apk(db: Session, build_id: int) -> tuple[BuildHistory, Path]:
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build or not build.apk_file_path:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK not found for this build.")
    target = _ensure_within_apk_output(build.apk_file_path)
    if not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK file missing on disk.")
    return build, target


@router.get("/apk/{build_id}/share-info")
def get_apk_share_info(build_id: int, request: Request, db: Session = Depends(get_db)):
    build, target = _resolve_build_apk(db, build_id)
    port = request.url.port or 8000
    lan_ip = _get_lan_ip()
    download_url = f"http://{lan_ip}:{port}/api/files/apk/{build_id}/download"
    return {
        "build_id": build_id,
        "file_name": build.apk_file_name or target.name,
        "file_size": target.stat().st_size,
        "download_url": download_url,
    }


@router.get("/apk/{build_id}/download")
def download_apk(build_id: int, db: Session = Depends(get_db)):
    build, target = _resolve_build_apk(db, build_id)
    return FileResponse(
        path=str(target),
        filename=build.apk_file_name or target.name,
        media_type="application/vnd.android.package-archive",
    )
