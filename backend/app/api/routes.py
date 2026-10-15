from __future__ import annotations

import logging
from typing import Any

from fastapi import APIRouter, File, Query, Request, UploadFile
from fastapi.responses import JSONResponse

from app.core.settings import DATABASE_URL, MAX_UPLOAD_BYTES
from app.services.image_service import ImageValidationError, validate_image

logger = logging.getLogger(__name__)
router = APIRouter()

SCOPE_LABELS = ["Binaga", "Bunta'a", "Sayongsong", "Kinilaw na Isda", "Palagsing"]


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
        "classification_ready": False,
    }


@router.get("/scope")
async def classification_scope() -> dict[str, Any]:
    return {
        "status": "ok",
        "message": "These are scope labels only; they are not populated food records.",
        "labels": SCOPE_LABELS,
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
            "database_not_configured",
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
            "database_not_configured",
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
        validate_image(bytes(payload))
    except ImageValidationError as exc:
        return _error(exc.status_code, "error", exc.code, exc.message)

    classifier = request.app.state.classifier
    state = classifier.status
    return _error(
        503,
        "model_not_configured",
        state.code,
        state.message + " No food has been identified.",
    )
