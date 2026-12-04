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


@router.get("/export-config")
def export_team_config(db: Session = Depends(get_db)):
    from app.models.build_preset import BuildPreset
    from app.models.client import Client

    clients_data = []
    for c in db.query(Client).order_by(Client.id.asc()).all():
        presets = db.query(BuildPreset).filter(BuildPreset.client_id == c.id).all()
        clients_data.append(
            {
                "client_name": c.client_name,
                "home_repository_path": c.home_repository_path,
                "is_active": c.is_active,
                "presets": [
                    {
                        "name": p.name,
                        "build_mode": p.build_mode,
                        "build_flavour": p.build_flavour,
                        "entry_point": p.entry_point,
                        "build_name": p.build_name,
                        "build_number": p.build_number,
                        "split_per_abi": p.split_per_abi,
                    }
                    for p in presets
                ],
            }
        )
    return {"version": 1, "clients": clients_data}


@router.post("/import-config")
def import_team_config(payload: dict, db: Session = Depends(get_db)):
    from app.models.build_preset import BuildPreset
    from app.models.client import Client

    imported_clients = 0
    imported_presets = 0
    for item in payload.get("clients", []):
        name = (item.get("client_name") or "").strip()
        repo_path = (item.get("home_repository_path") or "").strip()
        if not name or not repo_path:
            continue
        existing = db.query(Client).filter(Client.client_name == name).first()
        if existing:
            client_obj = existing
        else:
            client_obj = Client(
                client_name=name,
                home_repository_path=repo_path,
                is_active=bool(item.get("is_active", True)),
            )
            db.add(client_obj)
            db.commit()
            db.refresh(client_obj)
            imported_clients += 1

        for p in item.get("presets", []):
            p_name = (p.get("name") or "").strip()
            if not p_name:
                continue
            preset = BuildPreset(
                client_id=client_obj.id,
                name=p_name,
                build_mode=p.get("build_mode", "release"),
                build_flavour=p.get("build_flavour"),
                entry_point=p.get("entry_point"),
                build_name=p.get("build_name"),
                build_number=p.get("build_number"),
                split_per_abi=bool(p.get("split_per_abi", False)),
            )
            db.add(preset)
            imported_presets += 1
        db.commit()

    return {"imported_clients": imported_clients, "imported_presets": imported_presets}


@router.post("/clear-storage")
def clear_storage_and_history(db: Session = Depends(get_db)):
    from app.config import settings as app_settings
    from app.models.build_history import BuildHistory, BuildLog

    deleted_apks = 0
    freed_bytes = 0
    apk_root = app_settings.apk_output_dir
    if apk_root.exists():
        for apk_file in apk_root.rglob("*.apk"):
            if apk_file.is_file():
                freed_bytes += apk_file.stat().st_size
                apk_file.unlink()
                deleted_apks += 1
        # Clean up empty subdirectories
        for sub in sorted(apk_root.rglob("*"), key=lambda p: len(p.parts), reverse=True):
            if sub.is_dir() and not any(sub.iterdir()):
                sub.rmdir()

    db.query(BuildLog).delete()
    cleared_history = db.query(BuildHistory).delete()
    db.commit()
    return {
        "deleted_apks": deleted_apks,
        "freed_bytes": freed_bytes,
        "cleared_history": cleared_history,
    }
