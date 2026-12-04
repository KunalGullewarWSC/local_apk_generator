import shutil
from datetime import datetime, timezone
from pathlib import Path
from typing import Dict
from fastapi import APIRouter, Depends
from pydantic import BaseModel
from sqlalchemy.orm import Session

from app.config import BASE_DIR, settings
from app.database import get_db
from app.models.settings import ApplicationSetting

router = APIRouter(prefix="/api/settings", tags=["settings"])

DEFAULT_SETTINGS: Dict[str, str] = {
    "apk_output_dir": str(settings.apk_output_dir),
    "default_build_mode": "release",
    "auto_increment_build_number": "false",
    "preserve_build_logs": "true",
    "max_history_retention": "100",
}


class SettingsUpdateRequest(BaseModel):
    settings: Dict[str, str]


@router.get("")
def get_settings(db: Session = Depends(get_db)):
    rows = db.query(ApplicationSetting).all()
    result = dict(DEFAULT_SETTINGS)
    for row in rows:
        result[row.setting_key] = row.setting_value
    return result


@router.put("")
def update_settings(payload: SettingsUpdateRequest, db: Session = Depends(get_db)):
    for key, value in payload.settings.items():
        if key not in DEFAULT_SETTINGS:
            continue
        existing = db.query(ApplicationSetting).filter(ApplicationSetting.setting_key == key).first()
        if existing:
            existing.setting_value = str(value)
        else:
            db.add(ApplicationSetting(setting_key=key, setting_value=str(value)))
    db.commit()
    return get_settings(db)


@router.post("/restore-defaults")
def restore_defaults(db: Session = Depends(get_db)):
    db.query(ApplicationSetting).delete()
    db.commit()
    return dict(DEFAULT_SETTINGS)


@router.post("/backup-db")
def backup_database():
    db_path = BASE_DIR / "storage" / "local_apk_generator.db"
    if not db_path.exists():
        return {"status": "skipped", "message": "Database file not found."}
    backup_dir = BASE_DIR / "storage" / "backups"
    backup_dir.mkdir(parents=True, exist_ok=True)
    ts = datetime.now(timezone.utc).strftime("%Y%m%d_%H%M%S")
    dest = backup_dir / f"local_apk_generator_{ts}.db"
    shutil.copy2(db_path, dest)
    return {"status": "ok", "backup_path": str(dest)}
