from fastapi.testclient import TestClient

from app.config import settings
from app.main import app

client = TestClient(app)


def test_delete_apk_path_restriction():
    # Reject path outside apk_output_dir
    res = client.post("/api/files/delete-apk", json={"path": "/tmp/outside.apk"})
    assert res.status_code == 403

    # Allow deleting .apk inside apk_output_dir
    dummy_apk = settings.apk_output_dir / "test_dummy.apk"
    dummy_apk.write_bytes(b"dummy")
    res_ok = client.post("/api/files/delete-apk", json={"path": str(dummy_apk)})
    assert res_ok.status_code == 200
    assert not dummy_apk.exists()
