from __future__ import annotations

import logging
from collections.abc import AsyncIterator
from contextlib import asynccontextmanager

from fastapi import FastAPI, Request
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import HTMLResponse
from fastapi.staticfiles import StaticFiles

from app.api.routes import router
from app.core.settings import (
    CORS_ORIGINS,
    DATABASE_URL,
    MODEL_LABELS_PATH,
    MODEL_PATH,
    WEB_BUILD_DIR,
)
from app.repositories.postgres import PostgresRepository
from app.services.classifier import ClassifierService

logging.basicConfig(level=logging.INFO, format="%(levelname)s %(name)s %(message)s")
logger = logging.getLogger(__name__)


@asynccontextmanager
async def lifespan(app: FastAPI) -> AsyncIterator[None]:
    catalog = PostgresRepository(DATABASE_URL)
    await catalog.connect()
    app.state.catalog = catalog
    app.state.classifier = ClassifierService(MODEL_PATH, MODEL_LABELS_PATH)
    yield
    await catalog.close()


app = FastAPI(
    title="MindFood Caraga API",
    description="Caraga delicacy image classification and allergen-aware food records.",
    version="0.1.0",
    lifespan=lifespan,
)
app.add_middleware(
    CORSMiddleware,
    allow_origins=CORS_ORIGINS,
    allow_credentials=False,
    allow_methods=["GET", "POST", "OPTIONS"],
    allow_headers=["Content-Type", "Accept"],
)
app.include_router(router)


@app.middleware("http")
async def add_safety_headers(request: Request, call_next):
    response = await call_next(request)
    response.headers.setdefault("X-Content-Type-Options", "nosniff")
    response.headers.setdefault("Referrer-Policy", "strict-origin-when-cross-origin")
    return response


@app.get("/readyz", include_in_schema=False)
async def ready() -> dict[str, str]:
    return {"status": "ready"}


if WEB_BUILD_DIR.is_dir() and (WEB_BUILD_DIR / "index.html").is_file():
    app.mount("/", StaticFiles(directory=str(WEB_BUILD_DIR), html=True), name="flutter-web")
else:

    @app.get("/", include_in_schema=False)
    async def preview_setup() -> HTMLResponse:
        page = (
            '<!doctype html><html lang="en"><meta charset="utf-8">'
            '<meta name="viewport" content="width=device-width,initial-scale=1">'
            "<title>MindFood Caraga</title>"
            '<body style="font-family:system-ui;max-width:720px;margin:12vh auto;'
            'padding:24px;color:#202435">'
            "<h1>MindFood Caraga</h1>"
            "<p>The MindFood Caraga API is running. Build the Flutter web client with "
            "<code>flutter build web</code> from the frontend folder to show the "
            "full interface here.</p>"
            "<p>The Flutter interface is not bundled into this API process yet. "
            "Check <code>/health</code> for model and database readiness.</p>"
            '<p><a href="/health">Check API health</a> · '
            '<a href="/docs">Open API docs</a></p></body></html>'
        )
        return HTMLResponse(page)
