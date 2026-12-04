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


def test_apk_share_and_download(tmp_path):
    from app.database import Base, SessionLocal, engine
    from app.models.build_history import BuildHistory
    from app.models.client import Client

    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    apk_file = settings.apk_output_dir / "share_test.apk"
    apk_file.write_bytes(b"PK\x03\x04dummyapk")

    db = SessionLocal()
    try:
        c = Client(client_name="ShareClient", home_repository_path=str(tmp_path))
        db.add(c)
        db.commit()
        db.refresh(c)

        b = BuildHistory(
            client_id=c.id,
            build_mode="release",
            build_status="success",
            apk_file_name="share_test.apk",
            apk_file_path=str(apk_file),
        )
        db.add(b)
        db.commit()
        db.refresh(b)
        build_id = b.id
    finally:
        db.close()

    try:
        share_res = client.get(f"/api/files/apk/{build_id}/share-info")
        assert share_res.status_code == 200
        data = share_res.json()
        assert data["file_name"] == "share_test.apk"
        assert f"/api/files/apk/{build_id}/download" in data["download_url"]

        dl_res = client.get(f"/api/files/apk/{build_id}/download")
        assert dl_res.status_code == 200
        assert dl_res.content == b"PK\x03\x04dummyapk"
    finally:
        if apk_file.exists():
            apk_file.unlink()
