from fastapi.testclient import TestClient

from app.database import Base, SessionLocal, engine
from app.main import app
from app.models.client import Client

client = TestClient(app)


def test_presets_crud(tmp_path):
    Base.metadata.drop_all(bind=engine)
    Base.metadata.create_all(bind=engine)

    db = SessionLocal()
    try:
        c = Client(client_name="PresetClient", home_repository_path=str(tmp_path))
        db.add(c)
        db.commit()
        db.refresh(c)
        client_id = c.id
    finally:
        db.close()

    # Create preset
    res = client.post(
        "/api/presets",
        json={
            "client_id": client_id,
            "name": "QA Debug",
            "build_mode": "debug",
            "build_flavour": "qa",
            "entry_point": "lib/main_qa.dart",
            "split_per_abi": True,
        },
    )
    assert res.status_code == 201
    preset = res.json()
    assert preset["name"] == "QA Debug"
    assert preset["build_mode"] == "debug"
    assert preset["split_per_abi"] is True

    # List presets for client
    list_res = client.get(f"/api/presets?client_id={client_id}")
    assert list_res.status_code == 200
    assert len(list_res.json()) == 1

    # Delete preset
    del_res = client.delete(f"/api/presets/{preset['id']}")
    assert del_res.status_code == 204

    list_res2 = client.get(f"/api/presets?client_id={client_id}")
    assert list_res2.status_code == 200
    assert list_res2.json() == []
