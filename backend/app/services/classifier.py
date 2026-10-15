from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path


@dataclass(frozen=True)
class ClassifierStatus:
    configured: bool
    code: str
    message: str


class ClassifierService:
    """Honest prototype boundary; no trained model or training architecture was supplied."""

    def __init__(self, model_path: Path, labels_path: Path) -> None:
        self.model_path = model_path
        self.labels_path = labels_path

    @property
    def status(self) -> ClassifierStatus:
        if not self.model_path.is_file():
            return ClassifierStatus(
                configured=False,
                code="MODEL_NOT_CONFIGURED",
                message="No trained classification model is installed yet.",
            )
        if not self.labels_path.is_file():
            return ClassifierStatus(
                configured=False,
                code="MODEL_LABELS_NOT_CONFIGURED",
                message="The model's verified class-index mapping is not installed yet.",
            )
        return ClassifierStatus(
            configured=False,
            code="MODEL_ADAPTER_NOT_CONFIGURED",
            message=(
                "Model weights and labels exist, but the matching inference adapter "
                "is not configured."
            ),
        )

    async def predict(self, _image_bytes: bytes) -> None:
        """Replace with inference only after the exact model contract is supplied and verified."""
        raise RuntimeError(self.status.code)
