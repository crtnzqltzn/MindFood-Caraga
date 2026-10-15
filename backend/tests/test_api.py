from __future__ import annotations

import io

from fastapi.testclient import TestClient
from PIL import Image

from app.main import app


def _png_bytes() -> bytes:
    buffer = io.BytesIO()
    Image.new("RGB", (12, 12), color=(230, 210, 175)).save(buffer, format="PNG")
    return buffer.getvalue()


def test_health_reports_unconfigured_model_and_database() -> None:
    with TestClient(app) as client:
        response = client.get("/health")
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "ok"
    assert body["classification_ready"] is False
    assert body["database_state"] == "not_configured"


def test_scope_labels_are_only_scope_labels() -> None:
    with TestClient(app) as client:
        response = client.get("/scope")
    assert response.status_code == 200
    assert response.json()["labels"] == [
        "Binaga",
        "Bunta'a",
        "Sayongsong",
        "Kinilaw na Isda",
        "Palagsing",
    ]
    assert "not populated food records" in response.json()["message"]


def test_valid_image_returns_model_not_configured_without_prediction() -> None:
    with TestClient(app) as client:
        response = client.post(
            "/classify",
            files={"file": ("meal.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 503
    body = response.json()
    assert body["status"] == "model_not_configured"
    assert body["code"] == "MODEL_NOT_CONFIGURED"
    assert "prediction" not in body


def test_unsupported_image_is_rejected_before_model_state() -> None:
    with TestClient(app) as client:
        response = client.post(
            "/classify",
            files={"file": ("not-an-image.png", b"not image content", "image/png")},
        )
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_IMAGE"


def test_directory_does_not_fake_database_records() -> None:
    with TestClient(app) as client:
        response = client.get("/delicacies?search=Binaga")
    assert response.status_code == 503
    assert response.json()["code"] == "DATABASE_NOT_CONFIGURED"
