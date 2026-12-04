from datetime import datetime, timezone
from sqlalchemy import Boolean, Column, DateTime, ForeignKey, Integer, String
from app.database import Base


class BuildPreset(Base):
    __tablename__ = "build_presets"

    id = Column(Integer, primary_key=True, index=True)
    client_id = Column(Integer, ForeignKey("clients.id", ondelete="CASCADE"), nullable=False, index=True)
    name = Column(String(120), nullable=False)
    build_mode = Column(String(32), nullable=False, default="release")
    build_flavour = Column(String(120), nullable=True)
    entry_point = Column(String(255), nullable=True)
    build_name = Column(String(64), nullable=True)
    build_number = Column(String(64), nullable=True)
    split_per_abi = Column(Boolean, nullable=False, default=False)
    created_at = Column(DateTime, default=lambda: datetime.now(timezone.utc), nullable=False)
