from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, Float, ForeignKey, Integer, String, Text
from sqlalchemy.orm import relationship

from app.database import Base


class BuildHistory(Base):
    __tablename__ = "build_history"

    id = Column(Integer, primary_key=True, index=True)
    client_id = Column(Integer, ForeignKey("clients.id", ondelete="CASCADE"), nullable=False, index=True)
    build_version = Column(String(64), nullable=True)
    build_number = Column(String(64), nullable=True)
    build_mode = Column(String(32), nullable=False, default="release")
    build_flavour = Column(String(128), nullable=True)
    entry_point = Column(String(255), nullable=False, default="lib/main.dart")
    build_status = Column(String(32), nullable=False, default="pending", index=True)
    current_stage = Column(String(128), nullable=False, default="Validating Repository")
    apk_file_name = Column(String(255), nullable=True)
    apk_file_path = Column(String(1024), nullable=True)
    apk_file_size = Column(Integer, nullable=True)
    build_start_time = Column(DateTime, nullable=True)
    build_end_time = Column(DateTime, nullable=True)
    build_duration = Column(Float, nullable=True)
    error_message = Column(Text, nullable=True)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)

    logs = relationship("BuildLog", back_populates="build", cascade="all, delete-orphan")


class BuildLog(Base):
    __tablename__ = "build_logs"

    id = Column(Integer, primary_key=True, index=True)
    build_id = Column(Integer, ForeignKey("build_history.id", ondelete="CASCADE"), nullable=False, index=True)
    log_type = Column(String(32), nullable=False, default="info")
    log_message = Column(Text, nullable=False)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)

    build = relationship("BuildHistory", back_populates="logs")
