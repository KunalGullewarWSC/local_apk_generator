import tempfile
from pathlib import Path
from fastapi.testclient import TestClient

from app.database import Base, engine
from app.main import app

client = TestClient(app)


def _create_mock_flutter_repo(base_dir: Path) -> Path:
    repo = base_dir / "sample_flutter_app"
    (repo / "android" / "app").mkdir(parents=True)
    (repo / "pubspec.yaml").write_text("name: sample_flutter_app\nversion: 1.0.0+1\n", encoding="utf-8")
    (repo / "android" / "app" / "build.gradle").write_text("// mock gradle", encoding="utf-8")
    return repo


def test_validate_and_crud_client():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    with tempfile.TemporaryDirectory() as tmp:
        tmp_path = Path(tmp)
        valid_repo = _create_mock_flutter_repo(tmp_path)

        # Validate valid repo
        res = client.post("/api/clients/validate-repository", json={"path": str(valid_repo)})
        assert res.status_code == 200
        data = res.json()
        assert data["project_name"] == "sample_flutter_app"
        assert data["android_config_found"] is True

        # Validate missing repo
        res_missing = client.post("/api/clients/validate-repository", json={"path": str(tmp_path / "nope")})
        assert res_missing.status_code == 200
        assert res_missing.json()["is_valid"] is False
        assert res_missing.json()["status"] == "Invalid Repository"

        # Create client (allow_unverified=True in case CI/sandbox doesn't have flutter in PATH)
        create_res = client.post(
            "/api/clients",
            json={
                "client_name": "Acme Corp",
                "home_repository_path": str(valid_repo),
                "allow_unverified": True,
            },
        )
        assert create_res.status_code == 201
        created = create_res.json()
        assert created["client_name"] == "Acme Corp"
        client_id = created["id"]

        # Duplicate name prevented
        dup_res = client.post(
            "/api/clients",
            json={
                "client_name": "Acme Corp",
                "home_repository_path": str(tmp_path / "other"),
                "allow_unverified": True,
            },
        )
        assert dup_res.status_code == 409

        # List & search
        list_res = client.get("/api/clients", params={"search": "Acme"})
        assert list_res.status_code == 200
        assert len(list_res.json()) == 1

        # Update
        upd_res = client.put(f"/api/clients/{client_id}", json={"client_name": "Acme Updated"})
        assert upd_res.status_code == 200
        assert upd_res.json()["client_name"] == "Acme Updated"

        # Delete (does not delete repo)
        del_res = client.delete(f"/api/clients/{client_id}")
        assert del_res.status_code == 204
        assert valid_repo.exists()
