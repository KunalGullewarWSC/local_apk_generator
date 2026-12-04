from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_settings_crud_and_restore():
    res = client.get("/api/settings")
    assert res.status_code == 200
    assert res.json()["default_build_mode"] == "release"

    upd = client.put("/api/settings", json={"settings": {"default_build_mode": "debug"}})
    assert upd.status_code == 200
    assert upd.json()["default_build_mode"] == "debug"

    restored = client.post("/api/settings/restore-defaults")
    assert restored.status_code == 200
    assert restored.json()["default_build_mode"] == "release"


def test_export_import_team_config(tmp_path):
    from fastapi.testclient import TestClient
    from app.database import Base, SessionLocal, engine
    from app.main import app
    from app.models.client import Client

    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    c_test = TestClient(app)
    db = SessionLocal()
    try:
        c = Client(client_name="ExportClient", home_repository_path=str(tmp_path))
        db.add(c)
        db.commit()
    finally:
        db.close()

    exp = c_test.get("/api/settings/export-config")
    assert exp.status_code == 200
    data = exp.json()
    assert len(data["clients"]) == 1
    assert data["clients"][0]["client_name"] == "ExportClient"

    # Reset DB and import
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)
    imp = c_test.post("/api/settings/import-config", json=data)
    assert imp.status_code == 200
    assert imp.json()["imported_clients"] == 1


def test_clear_storage(tmp_path):
    from fastapi.testclient import TestClient
    from app.config import settings as app_settings
    from app.database import Base, SessionLocal, engine
    from app.main import app
    from app.models.build_history import BuildHistory
    from app.models.client import Client

    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    dummy_apk = app_settings.apk_output_dir / "cleanup_test.apk"
    dummy_apk.write_bytes(b"1234567890")

    db = SessionLocal()
    try:
        c = Client(client_name="CleanupClient", home_repository_path=str(tmp_path))
        db.add(c)
        db.commit()
        db.refresh(c)

        b = BuildHistory(client_id=c.id, build_mode="release", build_status="success")
        db.add(b)
        db.commit()
    finally:
        db.close()

    c_test = TestClient(app)
    res = c_test.post("/api/settings/clear-storage")
    assert res.status_code == 200
    data = res.json()
    assert data["deleted_apks"] >= 1
    assert data["freed_bytes"] >= 10
    assert data["cleared_history"] == 1
    assert not dummy_apk.exists()
