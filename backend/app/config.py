from pathlib import Path
from pydantic_settings import BaseSettings, SettingsConfigDict


BASE_DIR = Path(__file__).resolve().parent.parent


class Settings(BaseSettings):
    app_name: str = "Local APK Generator"
    host: str = "127.0.0.1"
    port: int = 8000
    database_url: str = f"sqlite:///{BASE_DIR / 'storage' / 'local_apk_generator.db'}"
    apk_output_dir: Path = BASE_DIR / "storage" / "apk"
    log_dir: Path = BASE_DIR / "storage" / "logs"

    model_config = SettingsConfigDict(
        env_file=str(BASE_DIR / ".env"),
        env_file_encoding="utf-8",
        extra="ignore",
    )


settings = Settings()
settings.apk_output_dir.mkdir(parents=True, exist_ok=True)
settings.log_dir.mkdir(parents=True, exist_ok=True)
