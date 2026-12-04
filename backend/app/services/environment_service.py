import os
import shutil
import subprocess
from pathlib import Path
from typing import Dict, Optional


def _run_version_cmd(cmd: list[str]) -> Optional[str]:
    try:
        proc = subprocess.run(
            cmd,
            capture_output=True,
            text=True,
            timeout=10,
            check=False,
        )
        output = (proc.stdout or proc.stderr or "").strip()
        return output.splitlines()[0] if output else None
    except Exception:
        return None


def detect_flutter_sdk() -> Dict[str, Optional[str]]:
    flutter_bin = shutil.which("flutter")
    if not flutter_bin:
        for candidate in [
            Path.home() / "development" / "flutter" / "bin" / "flutter",
            Path("/opt/homebrew/bin/flutter"),
            Path("/usr/local/bin/flutter"),
        ]:
            if candidate.exists() and candidate.is_file():
                flutter_bin = str(candidate)
                break

    version = _run_version_cmd([flutter_bin, "--version"]) if flutter_bin else None
    dart_bin = shutil.which("dart")
    if not dart_bin and flutter_bin:
        candidate_dart = Path(flutter_bin).parent / "dart"
        if candidate_dart.exists():
            dart_bin = str(candidate_dart)
    dart_version = _run_version_cmd([dart_bin, "--version"]) if dart_bin else None

    return {
        "flutter_path": flutter_bin,
        "flutter_version": version,
        "dart_path": dart_bin,
        "dart_version": dart_version,
    }


def detect_android_sdk() -> Dict[str, Optional[str]]:
    env_sdk = os.environ.get("ANDROID_HOME") or os.environ.get("ANDROID_SDK_ROOT")
    sdk_path: Optional[str] = None
    if env_sdk and Path(env_sdk).is_dir():
        sdk_path = env_sdk
    else:
        mac_default = Path.home() / "Library" / "Android" / "sdk"
        if mac_default.is_dir():
            sdk_path = str(mac_default)

    adb_exists = bool(sdk_path and (Path(sdk_path) / "platform-tools" / "adb").exists())
    return {
        "android_sdk_path": sdk_path,
        "platform_tools_available": "true" if adb_exists else "false",
    }


def detect_java_jdk() -> Dict[str, Optional[str]]:
    java_bin = shutil.which("java")
    java_home = os.environ.get("JAVA_HOME")
    version = _run_version_cmd([java_bin, "-version"]) if java_bin else None
    return {
        "java_home": java_home,
        "java_path": java_bin,
        "java_version": version,
    }


def get_environment_status() -> Dict[str, object]:
    flutter = detect_flutter_sdk()
    android = detect_android_sdk()
    java = detect_java_jdk()

    is_valid = bool(
        flutter["flutter_path"]
        and android["android_sdk_path"]
        and java["java_path"]
    )
    issues = []
    if not flutter["flutter_path"]:
        issues.append("Flutter SDK not found.")
    if not android["android_sdk_path"]:
        issues.append("Android SDK not found.")
    if not java["java_path"]:
        issues.append("Java/JDK not found.")

    return {
        "is_valid": is_valid,
        "issues": issues,
        "flutter": flutter,
        "android": android,
        "java": java,
    }
