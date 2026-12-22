from fastapi.testclient import TestClient
from main import app

client = TestClient(app)

def test_healthz():
    assert client.get("/healthz").status_code == 200

def test_readyz():
    body = client.get("/readyz").json()
    assert body["status"] == "ready"

def test_status_api():
    body = client.get("/api/status").json()
    assert "results" in body
