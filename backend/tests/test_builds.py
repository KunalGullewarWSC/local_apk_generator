from fastapi.testclient import TestClient

from app.database import Base, engine
from app.main import app

client = TestClient(app)


def test_build_endpoints_validation():
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    # Non-existent client
    res = client.post("/api/builds/start", json={"client_id": 999, "build_mode": "release"})
    assert res.status_code == 404

    # List builds empty
    list_res = client.get("/api/builds")
    assert list_res.status_code == 200
    assert list_res.json() == []


def test_build_cancel_and_failure(monkeypatch, tmp_path):
    import asyncio
    from app.database import SessionLocal
    from app.models.build_history import BuildHistory
    from app.models.client import Client
    from app.schemas.build import BuildStartRequest
    from app.services import build_service

    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        c = Client(client_name="TestClient", home_repository_path=str(tmp_path))
        db.add(c)
        db.commit()
        db.refresh(c)

        b = BuildHistory(client_id=c.id, build_mode="release", build_status="running", current_stage="Queued")
        db.add(b)
        db.commit()
        db.refresh(b)
        build_id = b.id
    finally:
        db.close()

    # Cancel running build
    cancel_res = client.post(f"/api/builds/{build_id}/cancel")
    assert cancel_res.status_code == 200

    # Mock flutter executable and _run_command to simulate cancelled pub get
    monkeypatch.setattr(build_service, "_find_flutter_executable", lambda: "flutter")

    async def fake_run_command(db_sess, b_id, cmd, cwd):
        return 0

    monkeypatch.setattr(build_service, "_run_command", fake_run_command)
    payload = BuildStartRequest(client_id=1, build_mode="release")
    asyncio.run(build_service._execute_build_task(build_id, "TestClient", str(tmp_path), payload))

    db = SessionLocal()
    try:
        updated = db.query(BuildHistory).filter(BuildHistory.id == build_id).first()
        assert updated is not None
        assert updated.build_status == "cancelled"
        assert updated.current_stage == "Cancelled"
    finally:
        db.close()
