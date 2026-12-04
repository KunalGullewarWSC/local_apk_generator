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
