from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.build_history import BuildHistory, BuildLog
from app.schemas.build import (
    BuildHistoryResponse,
    BuildLogResponse,
    BuildStartRequest,
    BuildStatusResponse,
)
from app.services.build_service import cancel_build, start_build

router = APIRouter(prefix="/api/builds", tags=["builds"])


@router.post("/start", response_model=BuildHistoryResponse, status_code=status.HTTP_202_ACCEPTED)
async def start_apk_build(payload: BuildStartRequest, db: Session = Depends(get_db)):
    return await start_build(db, payload)


@router.get("", response_model=List[BuildHistoryResponse])
def list_builds(
    client_id: Optional[int] = Query(None),
    build_status: Optional[str] = Query(None),
    build_mode: Optional[str] = Query(None),
    db: Session = Depends(get_db),
):
    query = db.query(BuildHistory)
    if client_id is not None:
        query = query.filter(BuildHistory.client_id == client_id)
    if build_status:
        query = query.filter(BuildHistory.build_status == build_status)
    if build_mode:
        query = query.filter(BuildHistory.build_mode == build_mode)
    return query.order_by(BuildHistory.created_at.desc()).all()


@router.get("/{build_id}", response_model=BuildHistoryResponse)
def get_build(build_id: int, db: Session = Depends(get_db)):
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Build not found.")
    return build


@router.get("/{build_id}/status", response_model=BuildStatusResponse)
def get_build_status(build_id: int, db: Session = Depends(get_db)):
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Build not found.")
    logs = (
        db.query(BuildLog)
        .filter(BuildLog.build_id == build_id)
        .order_by(BuildLog.id.asc())
        .all()
    )
    return BuildStatusResponse(build=build, logs=logs)


@router.get("/{build_id}/logs", response_model=List[BuildLogResponse])
def get_build_logs(build_id: int, db: Session = Depends(get_db)):
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Build not found.")
    return (
        db.query(BuildLog)
        .filter(BuildLog.build_id == build_id)
        .order_by(BuildLog.id.asc())
        .all()
    )


@router.post("/{build_id}/cancel", response_model=BuildHistoryResponse)
def cancel_apk_build(build_id: int, db: Session = Depends(get_db)):
    return cancel_build(db, build_id)


@router.delete("/{build_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_build_record(build_id: int, db: Session = Depends(get_db)):
    build = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
    if not build:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Build not found.")
    db.delete(build)
    db.commit()
