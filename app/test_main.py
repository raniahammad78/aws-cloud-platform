import os
import tempfile
from pathlib import Path

# Point tests to a fresh temporary SQLite file so they work in Docker & GitHub Actions
db_file = Path(tempfile.gettempdir()) / "test_tickets.db"
if db_file.exists():
    db_file.unlink()
os.environ["DATABASE_URL"] = f"sqlite:///{db_file.as_posix()}"

from fastapi.testclient import TestClient  # noqa: E402
from main import app  # noqa: E402


def test_health():
    with TestClient(app) as client:
        response = client.get("/health")
    assert response.status_code == 200
    assert response.json() == {"status": "ok"}


def test_ready():
    with TestClient(app) as client:
        response = client.get("/ready")
    assert response.status_code == 200
    assert response.json()["database"] == "connected"


def test_create_list_and_update_ticket():
    with TestClient(app) as client:
        create_res = client.post("/tickets", json={"title": "Deploy to AWS"})
        assert create_res.status_code == 201
        ticket = create_res.json()
        assert ticket["title"] == "Deploy to AWS"
        assert ticket["status"] == "open"

        list_res = client.get("/tickets")
        assert list_res.status_code == 200
        assert any(t["id"] == ticket["id"] for t in list_res.json())

        patch_res = client.patch(
            f"/tickets/{ticket['id']}",
            json={"status": "closed"},
        )
        assert patch_res.status_code == 200
        assert patch_res.json()["status"] == "closed"