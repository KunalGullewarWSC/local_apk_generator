from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.build_preset import BuildPreset
from app.models.client import Client
from app.schemas.build_preset import BuildPresetCreate, BuildPresetResponse

router = APIRouter(prefix="/api/presets", tags=["presets"])


@router.get("", response_model=List[BuildPresetResponse])
def list_presets(
    client_id: Optional[int] = Query(default=None),
    db: Session = Depends(get_db),
):
    query = db.query(BuildPreset)
    if client_id is not None:
        query = query.filter(BuildPreset.client_id == client_id)
    return query.order_by(BuildPreset.created_at.desc()).all()


@router.post("", response_model=BuildPresetResponse, status_code=status.HTTP_201_CREATED)
def create_preset(payload: BuildPresetCreate, db: Session = Depends(get_db)):
    client = db.query(Client).filter(Client.id == payload.client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")
    preset = BuildPreset(
        client_id=payload.client_id,
        name=payload.name.strip(),
        build_mode=payload.build_mode,
        build_flavour=payload.build_flavour.strip() if payload.build_flavour else None,
        entry_point=payload.entry_point.strip() if payload.entry_point else None,
        build_name=payload.build_name.strip() if payload.build_name else None,
        build_number=payload.build_number.strip() if payload.build_number else None,
        split_per_abi=payload.split_per_abi,
    )
    db.add(preset)
    db.commit()
    db.refresh(preset)
    return preset


@router.delete("/{preset_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_preset(preset_id: int, db: Session = Depends(get_db)):
    preset = db.query(BuildPreset).filter(BuildPreset.id == preset_id).first()
    if not preset:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Preset not found.")
    db.delete(preset)
    db.commit()
    return None
