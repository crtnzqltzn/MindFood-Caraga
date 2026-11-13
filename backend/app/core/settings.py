from __future__ import annotations

import os
from pathlib import Path

from dotenv import load_dotenv

PROJECT_ROOT = Path(__file__).resolve().parents[3]
load_dotenv(PROJECT_ROOT / ".env", override=False)


def _path_from_env(name: str, default: str) -> Path:
    value = os.getenv(name, default).strip()
    path = Path(value).expanduser()
    return path if path.is_absolute() else (PROJECT_ROOT / path).resolve()


def _int_from_env(name: str, default: int) -> int:
    try:
        return int(os.getenv(name, str(default)))
    except (TypeError, ValueError):
        return default


def _float_from_env(name: str, default: float) -> float:
    try:
        value = float(os.getenv(name, str(default)))
        return value if 0.0 <= value <= 1.0 else default
    except (TypeError, ValueError):
        return default


DATABASE_URL = os.getenv("DATABASE_URL", "").strip()
MODEL_PATH = _path_from_env("MODEL_PATH", "backend/models/efficientnet_b0_best.pt")
MODEL_LABELS_PATH = _path_from_env("MODEL_LABELS_PATH", "backend/models/class_labels.json")
MAX_UPLOAD_BYTES = max(1, _int_from_env("MAX_UPLOAD_BYTES", 5 * 1024 * 1024))
MAX_IMAGE_PIXELS = max(1, _int_from_env("MAX_IMAGE_PIXELS", 20_000_000))
MODEL_CONFIDENCE_THRESHOLD = _float_from_env("MODEL_CONFIDENCE_THRESHOLD", 0.70)
CORS_ORIGINS = [
    origin.strip()
    for origin in os.getenv(
        "CORS_ORIGINS",
        "http://localhost:3000,http://127.0.0.1:3000,http://localhost:5000,http://127.0.0.1:5000",
    ).split(",")
    if origin.strip()
]
WEB_BUILD_DIR = PROJECT_ROOT / "frontend" / "build" / "web"
