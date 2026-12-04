from datetime import datetime, timezone
from sqlalchemy import Column, DateTime, Integer, String

from app.database import Base


class ApplicationSetting(Base):
    __tablename__ = "application_settings"

    id = Column(Integer, primary_key=True, index=True)
    setting_key = Column(String(128), unique=True, nullable=False, index=True)
    setting_value = Column(String(1024), nullable=False)
    updated_at = Column(
        DateTime,
        default=lambda: datetime.now(timezone.utc),
        onupdate=lambda: datetime.now(timezone.utc),
        nullable=False,
    )
