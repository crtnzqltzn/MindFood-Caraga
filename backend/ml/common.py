from __future__ import annotations

import csv
import json
import random
from dataclasses import dataclass
from pathlib import Path
from typing import Iterable, Sequence

import numpy as np
import torch
from PIL import Image, ImageOps
from torch import nn
from torch.utils.data import DataLoader, Dataset
from torchvision import transforms
from torchvision.models import EfficientNet_B0_Weights, efficientnet_b0

from dataset_config import CLASS_NAMES, OUTPUT_ROOT, ROOT, SPLIT_ROOT

AUGMENTATION_DESCRIPTION = (
    "training-only: RandomHorizontalFlip(p=0.5), RandomRotation(degrees=8), "
    "ColorJitter(brightness=0.1, contrast=0.1)"
)


@dataclass(frozen=True)
class ImageRecord:
    split: str
    class_name: str
    group_id: str
    split_path: str
    sha256: str


def seed_everything(seed: int) -> None:
    random.seed(seed)
    np.random.seed(seed)
    torch.manual_seed(seed)
    if torch.cuda.is_available():
        torch.cuda.manual_seed_all(seed)
    torch.backends.cudnn.deterministic = True
    torch.backends.cudnn.benchmark = False


def choose_device() -> torch.device:
    return torch.device("cuda" if torch.cuda.is_available() else "cpu")


def load_manifest(splits: Iterable[str] | None = None) -> list[ImageRecord]:
    manifest = SPLIT_ROOT / "split_manifest.csv"
    if not manifest.is_file():
        raise FileNotFoundError(f"Split manifest not found: {manifest}. Run check_split.py first.")
    selected = set(splits) if splits is not None else None
    records: list[ImageRecord] = []
    with manifest.open(newline="", encoding="utf-8-sig") as handle:
        reader = csv.DictReader(handle)
        required = {"split", "class_label", "group_id", "split_path", "sha256"}
        if not required.issubset(reader.fieldnames or []):
            raise ValueError(f"Manifest must contain these columns: {sorted(required)}")
        for row in reader:
            if selected is not None and row["split"] not in selected:
                continue
            if row["class_label"] not in CLASS_NAMES:
                raise ValueError(f"Unexpected class in manifest: {row['class_label']}")
            if row["split"] not in {"train", "val", "test"}:
                raise ValueError(f"Unexpected split in manifest: {row['split']}")
            file_path = ROOT / Path(row["split_path"])
            if not file_path.is_file():
                raise FileNotFoundError(f"Manifest image is missing: {file_path}")
            records.append(
                ImageRecord(
                    split=row["split"],
                    class_name=row["class_label"],
                    group_id=row["group_id"],
                    split_path=row["split_path"],
                    sha256=row["sha256"],
                )
            )
    return records


class ImageRecordsDataset(Dataset[tuple[torch.Tensor, int]]):
    def __init__(self, records: Sequence[ImageRecord], transform) -> None:
        self.records = list(records)
        self.transform = transform
        self.class_to_idx = {name: index for index, name in enumerate(CLASS_NAMES)}
        if not self.records:
            raise ValueError("No images were supplied to the dataset.")

    def __len__(self) -> int:
        return len(self.records)

    def __getitem__(self, index: int) -> tuple[torch.Tensor, int]:
        record = self.records[index]
        path = ROOT / Path(record.split_path)
        with Image.open(path) as source:
            image = ImageOps.exif_transpose(source).convert("RGB")
            tensor = self.transform(image)
        return tensor, self.class_to_idx[record.class_name]


def image_transform(augment: bool = False):
    # Uses the exact resize/crop/normalization expected by ImageNet EfficientNet-B0 weights.
    preprocessing = EfficientNet_B0_Weights.DEFAULT.transforms()
    if not augment:
        return preprocessing
    return transforms.Compose(
        [
            transforms.RandomHorizontalFlip(p=0.5),
            transforms.RandomRotation(degrees=8, fill=(128, 128, 128)),
            transforms.ColorJitter(brightness=0.1, contrast=0.1),
            preprocessing,
        ]
    )


def build_model(pretrained: bool) -> nn.Module:
    weights = EfficientNet_B0_Weights.DEFAULT if pretrained else None
    model = efficientnet_b0(weights=weights)
    for parameter in model.features.parameters():
        parameter.requires_grad = False
    in_features = model.classifier[1].in_features
    model.classifier[1] = nn.Linear(in_features, len(CLASS_NAMES))
    return model


def make_loader(
    records: Sequence[ImageRecord],
    batch_size: int,
    shuffle: bool,
    device: torch.device,
    augment: bool = False,
) -> DataLoader:
    dataset = ImageRecordsDataset(records, image_transform(augment=augment))
    return DataLoader(
        dataset,
        batch_size=batch_size,
        shuffle=shuffle,
        num_workers=0,
        pin_memory=device.type == "cuda",
    )


def fit_model(
    model: nn.Module,
    train_loader: DataLoader,
    val_loader: DataLoader,
    device: torch.device,
    epochs: int,
    patience: int,
    learning_rate: float = 1e-3,
) -> tuple[nn.Module, list[dict[str, float | int]], int, float]:
    model.to(device)
    criterion = nn.CrossEntropyLoss()
    optimizer = torch.optim.AdamW(
        (parameter for parameter in model.parameters() if parameter.requires_grad),
        lr=learning_rate,
        weight_decay=1e-4,
    )
    best_state: dict[str, torch.Tensor] | None = None
    best_val_loss = float("inf")
    best_epoch = 0
    stale_epochs = 0
    history: list[dict[str, float | int]] = []

    for epoch in range(1, epochs + 1):
        values: dict[str, float] = {}
        for phase, loader in (("train", train_loader), ("val", val_loader)):
            if phase == "train":
                model.train()
                # The feature extractor is frozen; keep its batch-normalization statistics fixed.
                model.features.eval()
            else:
                model.eval()

            loss_sum = 0.0
            correct = 0
            total = 0
            for images, labels in loader:
                images = images.to(device, non_blocking=device.type == "cuda")
                labels = labels.to(device, non_blocking=device.type == "cuda")
                optimizer.zero_grad(set_to_none=True)
                with torch.set_grad_enabled(phase == "train"):
                    logits = model(images)
                    loss = criterion(logits, labels)
                    if phase == "train":
                        loss.backward()
                        optimizer.step()
                count = int(labels.size(0))
                loss_sum += float(loss.detach().item()) * count
                correct += int((logits.argmax(dim=1) == labels).sum().item())
                total += count
            values[f"{phase}_loss"] = loss_sum / max(total, 1)
            values[f"{phase}_accuracy"] = correct / max(total, 1)

        history.append({"epoch": epoch, **values})
        print(
            f"Epoch {epoch:02d}/{epochs}: "
            f"train loss={values['train_loss']:.4f}, train accuracy={values['train_accuracy']:.3f}, "
            f"val loss={values['val_loss']:.4f}, val accuracy={values['val_accuracy']:.3f}"
        )
        if values["val_loss"] < best_val_loss:
            best_val_loss = values["val_loss"]
            best_epoch = epoch
            stale_epochs = 0
            best_state = {key: value.detach().cpu().clone() for key, value in model.state_dict().items()}
        else:
            stale_epochs += 1
            if stale_epochs >= patience:
                print(f"Early stopping after {patience} epochs without validation-loss improvement.")
                break

    if best_state is None:
        raise RuntimeError("Training did not produce a valid best checkpoint.")
    model.load_state_dict(best_state)
    model.to(device)
    return model, history, best_epoch, best_val_loss


def confusion_matrix(model: nn.Module, loader: DataLoader, device: torch.device) -> list[list[int]]:
    matrix = [[0 for _ in CLASS_NAMES] for _ in CLASS_NAMES]
    model.eval()
    with torch.inference_mode():
        for images, labels in loader:
            logits = model(images.to(device, non_blocking=device.type == "cuda"))
            predictions = logits.argmax(dim=1).cpu().tolist()
            for actual, predicted in zip(labels.tolist(), predictions):
                matrix[actual][predicted] += 1
    return matrix


def metrics_from_confusion(matrix: Sequence[Sequence[int]]) -> dict[str, object]:
    total = sum(sum(row) for row in matrix)
    correct = sum(matrix[index][index] for index in range(len(CLASS_NAMES)))
    per_class: dict[str, dict[str, float | int]] = {}
    precisions: list[float] = []
    recalls: list[float] = []
    f1_values: list[float] = []
    for index, name in enumerate(CLASS_NAMES):
        true_positive = matrix[index][index]
        support = sum(matrix[index])
        predicted = sum(matrix[row][index] for row in range(len(CLASS_NAMES)))
        precision = true_positive / predicted if predicted else 0.0
        recall = true_positive / support if support else 0.0
        f1 = 2 * precision * recall / (precision + recall) if precision + recall else 0.0
        per_class[name] = {"precision": precision, "recall": recall, "f1": f1, "support": support}
        precisions.append(precision)
        recalls.append(recall)
        f1_values.append(f1)
    return {
        "samples": total,
        "accuracy": correct / total if total else 0.0,
        "macro_precision": sum(precisions) / len(precisions),
        "macro_recall": sum(recalls) / len(recalls),
        "macro_f1": sum(f1_values) / len(f1_values),
        "per_class": per_class,
    }


def rejection_rates_from_confusion(matrix: Sequence[Sequence[int]]) -> dict[str, float | int]:
    """Report Other-to-target false acceptance and target-to-Other false rejection."""
    other_index = CLASS_NAMES.index("Other")
    other_support = sum(matrix[other_index])
    target_support = sum(sum(matrix[index]) for index in range(len(CLASS_NAMES)) if index != other_index)
    other_predicted_as_target = sum(
        matrix[other_index][index] for index in range(len(CLASS_NAMES)) if index != other_index
    )
    target_predicted_as_other = sum(
        matrix[index][other_index] for index in range(len(CLASS_NAMES)) if index != other_index
    )
    return {
        "other_test_support": other_support,
        "target_test_support": target_support,
        "other_false_acceptance_rate": (
            other_predicted_as_target / other_support if other_support else 0.0
        ),
        "target_false_rejection_rate": (
            target_predicted_as_other / target_support if target_support else 0.0
        ),
    }


def save_checkpoint(path: Path, model: nn.Module, best_epoch: int, best_val_loss: float, seed: int) -> None:
    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    index_to_class = {str(index): name for index, name in enumerate(CLASS_NAMES)}
    payload = {
        "format_version": 1,
        "architecture": "efficientnet_b0",
        "pretrained_weights": "EfficientNet_B0_Weights.DEFAULT",
        "model_state_dict": {key: value.detach().cpu() for key, value in model.state_dict().items()},
        "class_names": list(CLASS_NAMES),
        "class_to_idx": {name: index for index, name in enumerate(CLASS_NAMES)},
        "index_to_class": index_to_class,
        "input_preprocessing": "EfficientNet_B0_Weights.DEFAULT.transforms()",
        "augmentation": AUGMENTATION_DESCRIPTION,
        "best_epoch": best_epoch,
        "best_val_loss": best_val_loss,
        "seed": seed,
    }
    torch.save(payload, path)
    (OUTPUT_ROOT / "class_labels.json").write_text(
        json.dumps(index_to_class, ensure_ascii=False, indent=2) + "\n",
        encoding="utf-8",
    )


def load_checkpoint(path: Path, device: torch.device) -> tuple[nn.Module, dict[str, object]]:
    # Checkpoints contain tensors and simple JSON-like metadata only.
    checkpoint = torch.load(path, map_location="cpu", weights_only=True)
    if checkpoint.get("architecture") != "efficientnet_b0":
        raise ValueError(f"Expected EfficientNet-B0 checkpoint, found {checkpoint.get('architecture')!r}.")
    if tuple(checkpoint.get("class_names", ())) != CLASS_NAMES:
        raise ValueError(f"Checkpoint classes do not match the required order: {checkpoint.get('class_names')}.")
    model = build_model(pretrained=False)
    model.load_state_dict(checkpoint["model_state_dict"])
    model.to(device).eval()
    return model, checkpoint
