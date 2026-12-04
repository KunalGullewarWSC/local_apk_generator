from fastapi import Depends, FastAPI
from fastapi.middleware.cors import CORSMiddleware
from sqlalchemy import text
from sqlalchemy.orm import Session

from app.config import settings
from app.database import Base, engine, get_db
from app.models import build_history as _build_history_model  # noqa: F401
from app.models import build_preset as _build_preset_model  # noqa: F401
from app.models import client as _client_model  # noqa: F401
from app.models import settings as _settings_model  # noqa: F401
from app.routers.build_routes import router as build_router
from app.routers.client_routes import router as client_router
from app.routers.environment_routes import router as environment_router
from app.routers.file_routes import router as file_router
from app.routers.preset_routes import router as preset_router
from app.routers.settings_routes import router as settings_router

Base.metadata.create_all(bind=engine)

app = FastAPI(
    title=settings.app_name,
    version="0.1.0",
    description="Offline-first local backend for managing Flutter clients and generating Android APKs.",
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)

app.include_router(client_router)
app.include_router(environment_router)
app.include_router(build_router)
app.include_router(preset_router)
app.include_router(file_router)
app.include_router(settings_router)


@app.get("/api/health")
def health_check(db: Session = Depends(get_db)):
    db.execute(text("SELECT 1"))
    return {
        "status": "ok",
        "app": settings.app_name,
        "database": "connected",
    }


@app.on_event("shutdown")
def on_shutdown():
    from app.services.build_service import cleanup_active_builds

    cleanup_active_builds()
