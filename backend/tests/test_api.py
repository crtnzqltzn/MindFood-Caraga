from __future__ import annotations

import asyncio
import io
import math
from typing import Any

import pytest
from fastapi.testclient import TestClient
from PIL import Image

import app.api.routes as api_routes
import app.main as main_module
from app.core.scope import SCOPE_LABELS
from app.main import app
from app.services.classifier import ClassifierPrediction, ClassifierStatus


def _png_bytes() -> bytes:
    buffer = io.BytesIO()
    Image.new("RGB", (12, 12), color=(230, 210, 175)).save(buffer, format="PNG")
    return buffer.getvalue()


@pytest.fixture(autouse=True)
def isolate_runtime_settings(monkeypatch: pytest.MonkeyPatch) -> None:
    project_root = main_module.WEB_BUILD_DIR.parents[2]
    monkeypatch.setattr(main_module, "DATABASE_URL", "")
    monkeypatch.setattr(api_routes, "DATABASE_URL", "")
    monkeypatch.setattr(
        main_module, "MODEL_PATH", project_root / "backend/models/efficientnet_b0_best.pt"
    )
    monkeypatch.setattr(
        main_module, "MODEL_LABELS_PATH", project_root / "backend/models/class_labels.json"
    )
    monkeypatch.setattr(api_routes, "MODEL_CONFIDENCE_THRESHOLD", 0.70)


class _StubClassifier:
    status = ClassifierStatus(True, "MODEL_READY", "The image classifier is ready.")

    def __init__(self, label: str, score: float) -> None:
        self.label = label
        self.score = score

    async def predict(self, image: Image.Image) -> ClassifierPrediction:
        assert image.mode == "RGB"
        return ClassifierPrediction(self.label, self.score)


class _StubCatalog:
    available = True

    def __init__(self, record: dict[str, Any] | None) -> None:
        self.record = record
        self.looked_up: list[str] = []

    async def get_delicacy_by_name(self, name: str) -> dict[str, Any] | None:
        self.looked_up.append(name)
        if self.record is not None and self.record["name"] == name:
            return self.record
        return None


def _record(name: str = "Sayongsong") -> dict[str, Any]:
    return {
        "id": 3,
        "name": name,
        "description": "Verified database description.",
        "ingredients": ["Rice", "Coconut milk", "Peanuts"],
        "caution_message": "Ask the vendor about ingredients.",
        "source_refs": ["https://example.org/food"],
        "image_ref": None,
        "created_at": None,
        "allergens": [{"name": "Peanuts", "presence": "CONTAINS", "notes": "Roasted peanuts"}],
    }


def _set_fake_dependencies(
    client: TestClient,
    *,
    label: str,
    score: float,
    record: dict[str, Any] | None,
) -> _StubCatalog:
    catalog = _StubCatalog(record)
    client.app.state.classifier = _StubClassifier(label, score)
    client.app.state.catalog = catalog
    return catalog


def test_health_reports_loaded_model_and_database_readiness() -> None:
    with TestClient(app) as client:
        body = client.get("/health").json()
    assert body["status"] == "ok"
    assert body["model_configured"] is True
    assert body["model_state"] == "MODEL_READY"
    assert body["database_configured"] is False
    assert body["database_state"] == "not_configured"
    assert body["classification_ready"] is False


def test_scope_matches_trained_output_order() -> None:
    with TestClient(app) as client:
        response = client.get("/scope")
    assert response.status_code == 200
    assert response.json()["labels"] == list(SCOPE_LABELS)
    assert "supports" in response.json()["message"]


def test_installed_checkpoint_runs_four_class_inference() -> None:
    with TestClient(app) as client:
        classifier = client.app.state.classifier
        prediction = asyncio.run(classifier.predict(Image.new("RGB", (64, 48), (120, 160, 210))))
    assert prediction.label in {"Bunta'a", "Kinilaw na Isda", "Sayongsong", "Other"}
    assert 0.0 <= prediction.confidence <= 1.0
    assert math.isfinite(prediction.confidence)


def test_classification_requires_database_even_when_model_is_ready() -> None:
    with TestClient(app) as client:
        response = client.post(
            "/classify",
            files={"file": ("meal.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 503
    assert response.json()["code"] == "DATABASE_NOT_CONFIGURED"
    assert "prediction" not in response.json()


def test_unsupported_image_is_rejected_before_inference() -> None:
    with TestClient(app) as client:
        response = client.post(
            "/classify",
            files={"file": ("not-an-image.png", b"not image content", "image/png")},
        )
    assert response.status_code == 400
    assert response.json()["code"] == "INVALID_IMAGE"


def test_found_result_requires_score_and_exact_database_record() -> None:
    with TestClient(app) as client:
        fake_catalog = _set_fake_dependencies(
            client,
            label="Sayongsong",
            score=0.91,
            record=_record(),
        )
        response = client.post(
            "/classify",
            files={"file": ("sayongsong.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "found"
    assert body["prediction"]["label"] == "Sayongsong"
    assert body["delicacy"]["name"] == "Sayongsong"
    assert body["delicacy"]["allergens"][0]["presence"] == "CONTAINS"
    assert fake_catalog.looked_up == ["Sayongsong"]


def test_other_prediction_returns_plain_language_no_match_without_catalog_lookup() -> None:
    with TestClient(app) as client:
        fake_catalog = _set_fake_dependencies(
            client,
            label="Other",
            score=0.94,
            record=_record(),
        )
        response = client.post(
            "/classify",
            files={"file": ("unrelated.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "not_found"
    assert body["code"] == "OTHER_IMAGE"
    assert "featured delicacies" in body["message"]
    assert body["prediction"]["label"] == "Other"
    assert "delicacy" not in body
    assert fake_catalog.looked_up == []


def test_low_match_score_returns_no_match_without_food_details() -> None:
    with TestClient(app) as client:
        fake_catalog = _set_fake_dependencies(
            client,
            label="Sayongsong",
            score=0.69,
            record=_record(),
        )
        response = client.post(
            "/classify",
            files={"file": ("unclear.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "not_found"
    assert body["code"] == "LOW_MATCH_SCORE"
    assert body["minimum_match_score"] == 0.70
    assert "delicacy" not in body
    assert fake_catalog.looked_up == []


def test_missing_exact_record_never_returns_another_food_record() -> None:
    with TestClient(app) as client:
        fake_catalog = _set_fake_dependencies(
            client,
            label="Bunta'a",
            score=0.90,
            record=_record("Sayongsong"),
        )
        response = client.post(
            "/classify",
            files={"file": ("buntaa.png", _png_bytes(), "image/png")},
        )
    assert response.status_code == 200
    body = response.json()
    assert body["status"] == "not_found"
    assert body["code"] == "DELICACY_RECORD_NOT_FOUND"
    assert "delicacy" not in body
    assert fake_catalog.looked_up == ["Bunta'a"]


def test_directory_does_not_fake_database_records() -> None:
    with TestClient(app) as client:
        response = client.get("/delicacies?search=Sayongsong")
    assert response.status_code == 503
    assert response.json()["code"] == "DATABASE_NOT_CONFIGURED"
