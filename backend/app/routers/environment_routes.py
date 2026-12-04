from fastapi import APIRouter

from app.services.environment_service import (
    detect_android_sdk,
    detect_flutter_sdk,
    get_environment_status,
)

router = APIRouter(prefix="/api/environment", tags=["environment"])


@router.get("/status")
def environment_status():
    return get_environment_status()


@router.post("/validate")
def validate_environment():
    return get_environment_status()


@router.get("/flutter-version")
def flutter_version():
    return detect_flutter_sdk()


@router.get("/android-sdk")
def android_sdk():
    return detect_android_sdk()
