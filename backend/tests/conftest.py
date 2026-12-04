import tempfile
from pathlib import Path
from sqlalchemy import create_engine
from sqlalchemy.orm import sessionmaker

from app import database
from app.config import settings

_test_dir = Path(tempfile.mkdtemp(prefix="local_apk_test_"))
_test_db_path = _test_dir / "test.db"
_test_apk_dir = _test_dir / "apk"
_test_apk_dir.mkdir(parents=True, exist_ok=True)

_test_engine = create_engine(
    f"sqlite:///{_test_db_path}",
    connect_args={"check_same_thread": False},
)
_TestSessionLocal = sessionmaker(autocommit=False, autoflush=False, bind=_test_engine)

database.engine = _test_engine
database.SessionLocal = _TestSessionLocal
settings.apk_output_dir = _test_apk_dir
