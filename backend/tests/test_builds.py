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
