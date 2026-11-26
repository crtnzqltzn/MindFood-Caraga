from __future__ import annotations

import logging
import math
from typing import Any

from fastapi import APIRouter, File, Query, Request, UploadFile
from fastapi.responses import JSONResponse

from app.core.scope import MODEL_LABELS, OTHER_LABEL, SCOPE_LABELS
from app.core.settings import (
    DATABASE_URL,
    MAX_UPLOAD_BYTES,
    MODEL_CONFIDENCE_THRESHOLD,
)
from app.services.image_service import ImageValidationError, validate_image

logger = logging.getLogger(__name__)
router = APIRouter()


def _error(status_code: int, status: str, code: str, message: str) -> JSONResponse:
    return JSONResponse(
        status_code=status_code,
        content={"status": status, "code": code, "message": message},
    )


@router.get("/health")
async def health(request: Request) -> dict[str, Any]:
    classifier = request.app.state.classifier
    catalog = request.app.state.catalog
    model_status = classifier.status
    database_state = (
        "ready" if catalog.available else ("unavailable" if DATABASE_URL else "not_configured")
    )
    return {
        "status": "ok",
        "model_configured": model_status.configured,
        "model_state": model_status.code,
        "database_configured": catalog.available,
        "database_state": database_state,
        "classification_ready": bool(model_status.configured and catalog.available),
    }


@router.get("/scope")
async def classification_scope() -> dict[str, Any]:
    return {
        "status": "ok",
        "message": "Photo recognition supports these three Caraga delicacies.",
        "labels": list(SCOPE_LABELS),
    }


@router.get("/delicacies")
async def list_delicacies(
    request: Request,
    search: str = Query(default="", max_length=100),
    limit: int = Query(default=50, ge=1, le=100),
) -> Any:
    catalog = request.app.state.catalog
    if not DATABASE_URL:
        return _error(
            503,
            "database_unavailable",
            "DATABASE_NOT_CONFIGURED",
            "PostgreSQL is not configured. No delicacy records are being shown as verified data.",
        )
    if not catalog.available:
        return _error(
            503,
            "database_unavailable",
            "DATABASE_UNAVAILABLE",
            "The PostgreSQL service is not available right now.",
        )
    try:
        items = await catalog.list_delicacies(search=search, limit=limit)
        return {"status": "ok", "items": items, "count": len(items)}
    except Exception as exc:
        logger.warning("Delicacy search failed (%s)", type(exc).__name__)
        return _error(
            503,
            "database_unavailable",
            "DATABASE_UNAVAILABLE",
            "Delicacy records could not be loaded right now.",
        )


@router.get("/delicacies/{delicacy_id}")
async def get_delicacy(request: Request, delicacy_id: int) -> Any:
    catalog = request.app.state.catalog
    if not DATABASE_URL:
        return _error(
            503,
            "database_unavailable",
            "DATABASE_NOT_CONFIGURED",
            "PostgreSQL is not configured. Verified food details are unavailable.",
        )
    if not catalog.available:
        return _error(
            503,
            "database_unavailable",
            "DATABASE_UNAVAILABLE",
            "The PostgreSQL service is not available right now.",
        )
    try:
        item = await catalog.get_delicacy(delicacy_id)
    except Exception as exc:
        logger.warning("Delicacy detail lookup failed (%s)", type(exc).__name__)
        return _error(
            503,
            "database_unavailable",
            "DATABASE_UNAVAILABLE",
            "Delicacy details could not be loaded right now.",
        )
    if item is None:
        return _error(404, "not_found", "DELICACY_NOT_FOUND", "No delicacy record was found.")
    return {"status": "ok", "item": item}


@router.post("/classify")
async def classify(request: Request, file: UploadFile = File(...)) -> JSONResponse:
    content_length = request.headers.get("content-length")
    if content_length:
        try:
            if int(content_length) > MAX_UPLOAD_BYTES + 128_000:
                return _error(
                    413,
                    "error",
                    "FILE_TOO_LARGE",
                    "Choose an image that is 5 MB or smaller.",
                )
        except ValueError:
            return _error(400, "error", "INVALID_CONTENT_LENGTH", "The upload request is invalid.")

    payload = bytearray()
    while True:
        chunk = await file.read(64 * 1024)
        if not chunk:
            break
        if len(payload) + len(chunk) > MAX_UPLOAD_BYTES:
            await file.close()
            return _error(
                413,
                "error",
                "FILE_TOO_LARGE",
                "Choose an image that is 5 MB or smaller.",
            )
        payload.extend(chunk)
    await file.close()

    try:
        validated = validate_image(bytes(payload))
    except ImageValidationError as exc:
        return _error(exc.status_code, "error", exc.code, exc.message)

    classifier = request.app.state.classifier
    model_status = classifier.status
    if not model_status.configured:
        return _error(
            503,
            "model_not_configured",
            model_status.code,
            model_status.message,
        )

    catalog = request.app.state.catalog
    if not catalog.available:
        if not DATABASE_URL:
            return _error(
                503,
                "service_error",
                "DATABASE_NOT_CONFIGURED",
                "The PostgreSQL database is not configured. No food details were returned.",
            )
        return _error(
            503,
            "service_error",
            "DATABASE_UNAVAILABLE",
            "The PostgreSQL service is not available right now. No food details were returned.",
        )

    try:
        prediction = await classifier.predict(validated.rgb_image)
    except Exception as exc:
        logger.warning("Image inference failed (%s)", type(exc).__name__)
        return _error(
            500,
            "service_error",
            "INFERENCE_FAILED",
            "The photo could not be analyzed. Try again with a clear, well-lit photo.",
        )

    if (
        prediction.label not in MODEL_LABELS
        or not math.isfinite(prediction.confidence)
        or not 0.0 <= prediction.confidence <= 1.0
    ):
        logger.error("Classifier returned an invalid prediction payload")
        return _error(
            500,
            "service_error",
            "INVALID_MODEL_OUTPUT",
            "The photo result could not be verified. Please try again.",
        )

    prediction_payload = {
        "label": prediction.label,
        "confidence": prediction.confidence,
    }
    if prediction.label == OTHER_LABEL:
        return JSONResponse(
            status_code=200,
            content={
                "status": "not_found",
                "code": "OTHER_IMAGE",
                "message": (
                    "This photo doesn't match any of our featured delicacies. "
                    "Please try a clear photo of Bunta'a, Kinilaw na Isda, or Sayongsong."
                ),
                "prediction": prediction_payload,
            },
        )
    if prediction.confidence < MODEL_CONFIDENCE_THRESHOLD:
        return JSONResponse(
            status_code=200,
            content={
                "status": "not_found",
                "code": "LOW_MATCH_SCORE",
                "message": (
                    "This photo did not reach the minimum match score for a supported "
                    "Caraga delicacy. Try a clear photo showing one dish."
                ),
                "prediction": prediction_payload,
                "minimum_match_score": MODEL_CONFIDENCE_THRESHOLD,
            },
        )

    try:
        record = await catalog.get_delicacy_by_name(prediction.label)
    except Exception as exc:
        logger.warning("Classified delicacy lookup failed (%s)", type(exc).__name__)
        return _error(
            503,
            "service_error",
            "DATABASE_UNAVAILABLE",
            "The verified delicacy record could not be loaded. Please retry shortly.",
        )
    if record is None:
        return JSONResponse(
            status_code=200,
            content={
                "status": "not_found",
                "code": "DELICACY_RECORD_NOT_FOUND",
                "message": (
                    "The image label has no matching supported delicacy record in PostgreSQL. "
                    "No ingredient or allergen details were returned."
                ),
                "prediction": prediction_payload,
            },
        )

    return JSONResponse(
        status_code=200,
        content={
            "status": "found",
            "message": f"Matched {record['name']}.",
            "prediction": prediction_payload,
            "delicacy": record,
        },
    )
