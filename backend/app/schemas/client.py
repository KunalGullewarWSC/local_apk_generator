from datetime import datetime
from typing import Optional
from pydantic import BaseModel, Field


class RepositoryValidationRequest(BaseModel):
    path: str = Field(..., min_length=1)


class RepositoryCloneRequest(BaseModel):
    git_url: str = Field(..., min_length=1)
    target_path: str = Field(..., min_length=1)


class RepositoryValidationResponse(BaseModel):
    is_valid: bool
    status: str
    message: str
    resolved_path: str
    project_name: Optional[str] = None
    version: Optional[str] = None
    flutter_sdk_found: bool = False
    android_config_found: bool = False


class ClientCreate(BaseModel):
    client_name: str = Field(..., min_length=1, max_length=255)
    home_repository_path: str = Field(..., min_length=1, max_length=1024)
    allow_unverified: bool = False


class ClientUpdate(BaseModel):
    client_name: Optional[str] = Field(None, min_length=1, max_length=255)
    home_repository_path: Optional[str] = Field(None, min_length=1, max_length=1024)
    is_active: Optional[bool] = None
    allow_unverified: bool = False


class ClientResponse(BaseModel):
    id: int
    client_name: str
    home_repository_path: str
    is_verified: bool
    is_active: bool
    created_at: datetime
    updated_at: datetime
    last_build_version: Optional[str] = None
    last_build_status: Optional[str] = None
    last_build_date: Optional[datetime] = None

    model_config = {"from_attributes": True}
