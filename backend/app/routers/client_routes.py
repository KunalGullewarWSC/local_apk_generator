import subprocess
from pathlib import Path
from typing import List, Optional
from fastapi import APIRouter, Depends, HTTPException, Query, status
from sqlalchemy.orm import Session

from app.database import get_db
from app.models.client import Client
from app.schemas.client import (
    ClientCreate,
    ClientResponse,
    ClientUpdate,
    RepositoryCloneRequest,
    RepositoryValidationRequest,
    RepositoryValidationResponse,
)
from app.services.repository_service import validate_repository

router = APIRouter(prefix="/api/clients", tags=["clients"])


@router.post("/validate-repository", response_model=RepositoryValidationResponse)
def validate_client_repository(payload: RepositoryValidationRequest):
    return validate_repository(payload.path)


@router.post("/clone-repository", response_model=RepositoryValidationResponse)
def clone_client_repository(payload: RepositoryCloneRequest):
    git_url = payload.git_url.strip()
    target = Path(payload.target_path).expanduser().resolve()

    if target.exists() and any(target.iterdir()):
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail="Target folder already exists and is not empty.",
        )

    target.parent.mkdir(parents=True, exist_ok=True)
    proc = subprocess.run(
        ["git", "clone", git_url, str(target)],
        capture_output=True,
        text=True,
        timeout=180,
        check=False,
    )
    if proc.returncode != 0:
        err = (proc.stderr or proc.stdout or "git clone failed").strip()
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"Git clone failed: {err}",
        )

    return validate_repository(str(target))


@router.get("", response_model=List[ClientResponse])
def list_clients(
    search: Optional[str] = Query(None),
    db: Session = Depends(get_db),
):
    query = db.query(Client)
    if search:
        pattern = f"%{search.strip()}%"
        query = query.filter(
            (Client.client_name.ilike(pattern)) | (Client.home_repository_path.ilike(pattern))
        )
    return query.order_by(Client.updated_at.desc()).all()


@router.post("", response_model=ClientResponse, status_code=status.HTTP_201_CREATED)
def create_client(payload: ClientCreate, db: Session = Depends(get_db)):
    name = payload.client_name.strip()
    resolved_path = str(Path(payload.home_repository_path).expanduser().resolve())

    existing_name = db.query(Client).filter(Client.client_name == name).first()
    if existing_name:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail=f"Client '{name}' already exists.",
        )

    existing_path = db.query(Client).filter(Client.home_repository_path == resolved_path).first()
    if existing_path:
        raise HTTPException(
            status_code=status.HTTP_409_CONFLICT,
            detail="A client with this repository path already exists.",
        )

    validation = validate_repository(resolved_path)
    if not validation.is_valid and not payload.allow_unverified:
        raise HTTPException(
            status_code=status.HTTP_400_BAD_REQUEST,
            detail=f"{validation.status}: {validation.message}",
        )

    client = Client(
        client_name=name,
        home_repository_path=resolved_path,
        is_verified=validation.is_valid,
    )
    db.add(client)
    db.commit()
    db.refresh(client)
    return client


@router.get("/{client_id}", response_model=ClientResponse)
def get_client(client_id: int, db: Session = Depends(get_db)):
    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")
    return client


@router.put("/{client_id}", response_model=ClientResponse)
def update_client(client_id: int, payload: ClientUpdate, db: Session = Depends(get_db)):
    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")

    if payload.client_name is not None:
        new_name = payload.client_name.strip()
        dup = db.query(Client).filter(Client.client_name == new_name, Client.id != client_id).first()
        if dup:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail=f"Client '{new_name}' already exists.",
            )
        client.client_name = new_name

    if payload.home_repository_path is not None:
        resolved_path = str(Path(payload.home_repository_path).expanduser().resolve())
        dup_path = (
            db.query(Client)
            .filter(Client.home_repository_path == resolved_path, Client.id != client_id)
            .first()
        )
        if dup_path:
            raise HTTPException(
                status_code=status.HTTP_409_CONFLICT,
                detail="Another client already uses this repository path.",
            )
        validation = validate_repository(resolved_path)
        if not validation.is_valid and not payload.allow_unverified:
            raise HTTPException(
                status_code=status.HTTP_400_BAD_REQUEST,
                detail=f"{validation.status}: {validation.message}",
            )
        client.home_repository_path = resolved_path
        client.is_verified = validation.is_valid

    if payload.is_active is not None:
        client.is_active = payload.is_active

    db.commit()
    db.refresh(client)
    return client


@router.delete("/{client_id}", status_code=status.HTTP_204_NO_CONTENT)
def delete_client(client_id: int, db: Session = Depends(get_db)):
    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")
    db.delete(client)
    db.commit()


@router.get("/{client_id}/git-branches")
def get_git_branches(client_id: int, db: Session = Depends(get_db)):
    import subprocess
    from pathlib import Path

    client = db.query(Client).filter(Client.id == client_id).first()
    if not client:
        raise HTTPException(status_code=status.HTTP_404_NOT_FOUND, detail="Client not found.")
    repo_path = Path(client.home_repository_path)
    if not repo_path.is_dir():
        raise HTTPException(status_code=status.HTTP_400_BAD_REQUEST, detail="Repository path not found.")

    cur = subprocess.run(
        ["git", "rev-parse", "--abbrev-ref", "HEAD"],
        cwd=str(repo_path),
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
    )
    current_branch = cur.stdout.strip() if cur.returncode == 0 else None

    res = subprocess.run(
        ["git", "branch", "--format=%(refname:short)"],
        cwd=str(repo_path),
        stdin=subprocess.DEVNULL,
        capture_output=True,
        text=True,
    )
    branches = [b.strip() for b in res.stdout.splitlines() if b.strip()] if res.returncode == 0 else []
    return {"current_branch": current_branch, "branches": branches}
