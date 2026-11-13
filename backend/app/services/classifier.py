from __future__ import annotations

import asyncio
import json
import logging
from dataclasses import dataclass
from pathlib import Path
from typing import Any

from PIL import Image

from app.core.scope import SCOPE_LABELS

logger = logging.getLogger(__name__)


@dataclass(frozen=True)
class ClassifierStatus:
    configured: bool
    code: str
    message: str


@dataclass(frozen=True)
class ClassifierPrediction:
    label: str
    confidence: float


class ClassifierService:
    """Load and run the verified MindFood EfficientNet-B0 inference checkpoint."""

    def __init__(self, model_path: Path, labels_path: Path) -> None:
        self.model_path = model_path
        self.labels_path = labels_path
        self._torch: Any = None
        self._model: Any = None
        self._transform: Any = None
        self._device: Any = None
        self._class_names: list[str] = []
        self._status = self._load()

    @property
    def status(self) -> ClassifierStatus:
        return self._status

    @property
    def device_name(self) -> str | None:
        return str(self._device) if self._device is not None else None

    def _load(self) -> ClassifierStatus:
        if not self.model_path.is_file():
            return ClassifierStatus(
                configured=False,
                code="MODEL_NOT_CONFIGURED",
                message="The trained image-classification model file is missing.",
            )
        if not self.labels_path.is_file():
            return ClassifierStatus(
                configured=False,
                code="MODEL_LABELS_NOT_CONFIGURED",
                message="The verified model label map is missing.",
            )

        try:
            import torch
            from torch import nn
            from torchvision.models import EfficientNet_B0_Weights, efficientnet_b0

            with self.labels_path.open(encoding="utf-8") as handle:
                raw_labels = json.load(handle)
            if not isinstance(raw_labels, dict):
                raise ValueError("The label map must be a JSON object.")
            indexed_labels = sorted(
                ((int(index), name) for index, name in raw_labels.items()),
                key=lambda item: item[0],
            )
            if [index for index, _ in indexed_labels] != list(range(len(SCOPE_LABELS))):
                raise ValueError("The label map indices must be contiguous and start at zero.")
            class_names = [name for _, name in indexed_labels]
            if class_names != list(SCOPE_LABELS):
                raise ValueError("The model label order does not match the supported class order.")

            checkpoint = torch.load(
                self.model_path,
                map_location="cpu",
                weights_only=True,
            )
            if not isinstance(checkpoint, dict):
                raise ValueError("The checkpoint is not a supported state dictionary package.")
            if checkpoint.get("architecture") != "efficientnet_b0":
                raise ValueError("The checkpoint architecture is not EfficientNet-B0.")
            if checkpoint.get("class_names") != class_names:
                raise ValueError("Checkpoint labels do not match the installed label map.")
            expected_class_to_idx = {name: index for index, name in enumerate(class_names)}
            if checkpoint.get("class_to_idx") != expected_class_to_idx:
                raise ValueError("The checkpoint class-to-index map is inconsistent.")
            if checkpoint.get("input_preprocessing") != (
                "EfficientNet_B0_Weights.DEFAULT.transforms()"
            ):
                raise ValueError(
                    "The checkpoint preprocessing does not match the supported pipeline."
                )

            state_dict = checkpoint.get("model_state_dict")
            if not isinstance(state_dict, dict):
                raise ValueError("The checkpoint has no model_state_dict.")

            device = torch.device("cuda" if torch.cuda.is_available() else "cpu")
            model = efficientnet_b0(weights=None)
            model.classifier[1] = nn.Linear(model.classifier[1].in_features, len(class_names))
            model.load_state_dict(state_dict, strict=True)
            model.to(device)
            model.eval()

            self._torch = torch
            self._model = model
            self._transform = EfficientNet_B0_Weights.DEFAULT.transforms()
            self._device = device
            self._class_names = class_names
            logger.info("MindFood classifier loaded on %s", device)
            return ClassifierStatus(
                configured=True,
                code="MODEL_READY",
                message="The image classifier is ready.",
            )
        except ImportError:
            logger.warning("PyTorch inference dependencies are unavailable")
            return ClassifierStatus(
                configured=False,
                code="INFERENCE_DEPENDENCIES_MISSING",
                message=(
                    "Install the backend PyTorch and TorchVision dependencies, "
                    "then restart the API."
                ),
            )
        except Exception as exc:
            logger.warning("The trained model could not be loaded (%s)", type(exc).__name__)
            return ClassifierStatus(
                configured=False,
                code="MODEL_LOAD_FAILED",
                message=(
                    "The trained model could not be loaded. "
                    "Check the model files and runtime versions."
                ),
            )

    def _predict_sync(self, image: Image.Image) -> ClassifierPrediction:
        if not self._status.configured or self._model is None:
            raise RuntimeError(self._status.code)
        tensor = self._transform(image.convert("RGB")).unsqueeze(0).to(self._device)
        with self._torch.inference_mode():
            probabilities = self._torch.softmax(self._model(tensor), dim=1)[0]
        index = int(self._torch.argmax(probabilities).item())
        return ClassifierPrediction(
            label=self._class_names[index],
            confidence=float(probabilities[index].item()),
        )

    async def predict(self, image: Image.Image) -> ClassifierPrediction:
        """Infer in a worker thread so CPU/GPU work does not block the API loop."""
        if not self._status.configured:
            raise RuntimeError(self._status.code)
        return await asyncio.to_thread(self._predict_sync, image.copy())
