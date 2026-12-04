from fastapi.testclient import TestClient

from app.main import app

client = TestClient(app)


def test_environment_endpoints():
    res_status = client.get("/api/environment/status")
    assert res_status.status_code == 200
    data = res_status.json()
    assert "is_valid" in data
    assert "flutter" in data
    assert "android" in data
    assert "java" in data

    res_validate = client.post("/api/environment/validate")
    assert res_validate.status_code == 200

    res_flutter = client.get("/api/environment/flutter-version")
    assert res_flutter.status_code == 200
    assert "flutter_path" in res_flutter.json()

    res_android = client.get("/api/environment/android-sdk")
    assert res_android.status_code == 200
    assert "android_sdk_path" in res_android.json()
