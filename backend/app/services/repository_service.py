import shutil
from pathlib import Path
from typing import Optional, Tuple
import yaml

from app.schemas.client import RepositoryValidationResponse


def _find_flutter_executable() -> Optional[str]:
    flutter_path = shutil.which("flutter")
    if flutter_path:
        return flutter_path
    common_paths = [
        Path.home() / "development" / "flutter" / "bin" / "flutter",
        Path("/opt/homebrew/bin/flutter"),
        Path("/usr/local/bin/flutter"),
    ]
    for candidate in common_paths:
        if candidate.exists() and candidate.is_file():
            return str(candidate)
    return None


def _parse_pubspec(pubspec_path: Path) -> Tuple[Optional[str], Optional[str]]:
    try:
        with pubspec_path.open("r", encoding="utf-8") as f:
            data = yaml.safe_load(f) or {}
        name = data.get("name")
        version = data.get("version")
        return (str(name) if name else None, str(version) if version else None)
    except Exception:
        return (None, None)


def validate_repository(raw_path: str) -> RepositoryValidationResponse:
    resolved = Path(raw_path).expanduser().resolve()
    resolved_str = str(resolved)
    flutter_found = _find_flutter_executable() is not None

    if not resolved.exists() or not resolved.is_dir():
        return RepositoryValidationResponse(
            is_valid=False,
            status="Invalid Repository",
            message="The selected folder does not exist.",
            resolved_path=resolved_str,
            flutter_sdk_found=flutter_found,
        )

    pubspec_path = resolved / "pubspec.yaml"
    if not pubspec_path.is_file():
        return RepositoryValidationResponse(
            is_valid=False,
            status="Invalid Repository",
            message="pubspec.yaml not found in the selected folder.",
            resolved_path=resolved_str,
            flutter_sdk_found=flutter_found,
        )

    project_name, version = _parse_pubspec(pubspec_path)
    if not project_name:
        return RepositoryValidationResponse(
            is_valid=False,
            status="Invalid Repository",
            message="pubspec.yaml is invalid or missing a project name.",
            resolved_path=resolved_str,
            flutter_sdk_found=flutter_found,
        )

    android_dir = resolved / "android"
    if not android_dir.is_dir():
        return RepositoryValidationResponse(
            is_valid=False,
            status="Android Configuration Missing",
            message="The android directory was not found in this Flutter project.",
            resolved_path=resolved_str,
            project_name=project_name,
            version=version,
            flutter_sdk_found=flutter_found,
            android_config_found=False,
        )

    gradle_candidates = [
        android_dir / "app" / "build.gradle",
        android_dir / "app" / "build.gradle.kts",
        android_dir / "build.gradle",
        android_dir / "build.gradle.kts",
    ]
    android_config_found = any(p.is_file() for p in gradle_candidates)
    if not android_config_found:
        return RepositoryValidationResponse(
            is_valid=False,
            status="Android Configuration Missing",
            message="Android Gradle build configuration is missing.",
            resolved_path=resolved_str,
            project_name=project_name,
            version=version,
            flutter_sdk_found=flutter_found,
            android_config_found=False,
        )

    if not flutter_found:
        return RepositoryValidationResponse(
            is_valid=False,
            status="Flutter SDK Not Found",
            message="Flutter SDK executable was not found in PATH.",
            resolved_path=resolved_str,
            project_name=project_name,
            version=version,
            flutter_sdk_found=False,
            android_config_found=True,
        )

    return RepositoryValidationResponse(
        is_valid=True,
        status="Valid Flutter Repository",
        message="Repository and Flutter/Android configuration are valid.",
        resolved_path=resolved_str,
        project_name=project_name,
        version=version,
        flutter_sdk_found=True,
        android_config_found=True,
    )
