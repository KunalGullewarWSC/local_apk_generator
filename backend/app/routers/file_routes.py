import subprocess
from pathlib import Path
from fastapi import APIRouter, HTTPException, status
from pydantic import BaseModel

from app.config import settings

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
    subprocess.run(["open", str(target)], check=False)
    return {"status": "opened", "path": str(target)}


@router.post("/reveal-apk")
def reveal_apk(payload: FilePathRequest):
    target = _ensure_within_apk_output(payload.path)
    if not target.is_file():
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK file not found.")
    subprocess.run(["open", "-R", str(target)], check=False)
    return {"status": "revealed", "path": str(target)}


@router.post("/delete-apk")
def delete_apk(payload: FilePathRequest):
    target = _ensure_within_apk_output(payload.path)
    if not target.is_file() or target.suffix.lower() != ".apk":
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="APK file not found.")
    target.unlink()
    return {"status": "deleted", "path": str(target)}
