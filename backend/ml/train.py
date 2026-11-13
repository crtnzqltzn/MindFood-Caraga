from __future__ import annotations

import argparse
import csv
import sys

import torch
from common import (
    build_model,
    choose_device,
    fit_model,
    load_manifest,
    make_loader,
    save_checkpoint,
    seed_everything,
)
from dataset_config import CLASS_NAMES, OUTPUT_ROOT


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(
        description="Train a three-class EfficientNet-B0 transfer-learning model."
    )
    parser.add_argument("--epochs", type=int, default=30)
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--patience", type=int, default=4)
    parser.add_argument("--seed", type=int, default=42)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if min(args.epochs, args.batch_size, args.patience) < 1:
        print("ERROR: epochs, batch-size, and patience must be positive.", file=sys.stderr)
        return 1
    seed_everything(args.seed)
    device = choose_device()
    print(f"Device: {device}")
    if device.type == "cuda":
        print(f"GPU: {torch.cuda.get_device_name(0)}")
    else:
        print("WARNING: CUDA is unavailable; training will use CPU.")

    try:
        records = load_manifest({"train", "val"})
        train_records = [row for row in records if row.split == "train"]
        val_records = [row for row in records if row.split == "val"]
        if not train_records or not val_records:
            raise ValueError(
                "Both train and val splits must contain images. "
                "Run prepare_split.py and check_split.py."
            )
        found_classes = {row.class_name for row in records}
        if found_classes != set(CLASS_NAMES):
            raise ValueError(f"Expected classes {CLASS_NAMES}; found {sorted(found_classes)}")
        print("Class order:")
        for index, name in enumerate(CLASS_NAMES):
            print(f"  {index}: {name}")
        print("Using ImageNet EfficientNet-B0 preprocessing; random augmentation is disabled.")
        print("Downloading ImageNet weights on the first run requires internet access.")
        model = build_model(pretrained=True)
        train_loader = make_loader(train_records, args.batch_size, True, device)
        val_loader = make_loader(val_records, args.batch_size, False, device)
        model, history, best_epoch, best_val_loss = fit_model(
            model, train_loader, val_loader, device, args.epochs, args.patience
        )
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1

    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    checkpoint_path = OUTPUT_ROOT / "efficientnet_b0_best.pt"
    save_checkpoint(checkpoint_path, model, best_epoch, best_val_loss, args.seed)
    history_path = OUTPUT_ROOT / "training_history.csv"
    with history_path.open("w", newline="", encoding="utf-8") as handle:
        fields = ["epoch", "train_loss", "train_accuracy", "val_loss", "val_accuracy"]
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(history)
    print(f"Best validation-loss checkpoint: {checkpoint_path} (epoch {best_epoch})")
    print(f"Class map: {OUTPUT_ROOT / 'class_labels.json'}")
    print(f"Training history: {history_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
