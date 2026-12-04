from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field


class BuildPresetCreate(BaseModel):
    client_id: int
    name: str = Field(..., min_length=1, max_length=120)
    build_mode: str = Field(default="release", pattern="^(release|debug|profile)$")
    build_flavour: Optional[str] = None
    entry_point: Optional[str] = None
    build_name: Optional[str] = None
    build_number: Optional[str] = None
    split_per_abi: bool = False


class BuildPresetResponse(BaseModel):
    id: int
    client_id: int
    name: str
    build_mode: str
    build_flavour: Optional[str] = None
    entry_point: Optional[str] = None
    build_name: Optional[str] = None
    build_number: Optional[str] = None
    split_per_abi: bool
    created_at: datetime

    class Config:
        from_attributes = True
