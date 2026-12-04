from datetime import datetime
from typing import List, Literal, Optional
from pydantic import BaseModel, Field


class BuildStartRequest(BaseModel):
    client_id: int
    build_mode: Literal["release", "debug", "profile"] = "release"
    build_flavour: Optional[str] = Field(None, max_length=128)
    entry_point: str = Field("lib/main.dart", min_length=1, max_length=255)
    build_number: Optional[str] = Field(None, max_length=32)
    build_name: Optional[str] = Field(None, max_length=64)
    split_per_abi: bool = False
    git_branch: Optional[str] = Field(None, max_length=128)
    git_pull: bool = False
    auto_increment_build_number: bool = False


class BuildHistoryResponse(BaseModel):
    id: int
    client_id: int
    build_version: Optional[str] = None
    build_number: Optional[str] = None
    build_mode: str
    build_flavour: Optional[str] = None
    entry_point: str
    build_status: str
    current_stage: str
    apk_file_name: Optional[str] = None
    apk_file_path: Optional[str] = None
    apk_file_size: Optional[int] = None
    build_start_time: Optional[datetime] = None
    build_end_time: Optional[datetime] = None
    build_duration: Optional[float] = None
    error_message: Optional[str] = None
    created_at: datetime

    model_config = {"from_attributes": True}


class BuildLogResponse(BaseModel):
    id: int
    build_id: int
    log_type: str
    log_message: str
    created_at: datetime

    model_config = {"from_attributes": True}


class BuildStatusResponse(BaseModel):
    build: BuildHistoryResponse
    logs: List[BuildLogResponse] = []
