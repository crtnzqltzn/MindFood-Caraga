from __future__ import annotations

import argparse
import csv
import json
import sys
from pathlib import Path

from common import (
    choose_device,
    confusion_matrix,
    load_checkpoint,
    load_manifest,
    make_loader,
    metrics_from_confusion,
    rejection_rates_from_confusion,
)
from dataset_config import CLASS_NAMES, OUTPUT_ROOT


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Evaluate the selected EfficientNet-B0 checkpoint once on the held-out test set.")
    parser.add_argument("--checkpoint", type=Path, default=OUTPUT_ROOT / "efficientnet_b0_best.pt")
    parser.add_argument("--batch-size", type=int, default=16)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if args.batch_size < 1:
        print("ERROR: batch-size must be positive.", file=sys.stderr)
        return 1
    if not args.checkpoint.is_file():
        print(f"ERROR: checkpoint not found: {args.checkpoint}", file=sys.stderr)
        return 1
    try:
        records = load_manifest({"test"})
        if not records:
            raise ValueError("No test images found in split_manifest.csv.")
        if {record.class_name for record in records} != set(CLASS_NAMES):
            raise ValueError(f"The test split must contain all classes: {CLASS_NAMES}")
        device = choose_device()
        model, checkpoint = load_checkpoint(args.checkpoint, device)
        loader = make_loader(records, args.batch_size, False, device)
        matrix = confusion_matrix(model, loader, device)
        metrics = metrics_from_confusion(matrix)
        rejection_metrics = rejection_rates_from_confusion(matrix)
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1

    result = {
        "architecture": checkpoint["architecture"],
        "test_samples": metrics["samples"],
        "accuracy": metrics["accuracy"],
        "macro_precision": metrics["macro_precision"],
        "macro_recall": metrics["macro_recall"],
        "macro_f1": metrics["macro_f1"],
        "class_names": list(CLASS_NAMES),
        "per_class": metrics["per_class"],
        **rejection_metrics,
        "confusion_matrix_true_rows_predicted_columns": matrix,
        "checkpoint": str(args.checkpoint.resolve()),
    }
    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    metrics_path = OUTPUT_ROOT / "test_metrics.json"
    metrics_path.write_text(json.dumps(result, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    matrix_path = OUTPUT_ROOT / "confusion_matrix.csv"
    with matrix_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(["actual \\ predicted", *CLASS_NAMES])
        for name, row in zip(CLASS_NAMES, matrix):
            writer.writerow([name, *row])

    print(f"Device: {device}")
    print(f"Test accuracy: {metrics['accuracy']:.3f} ({metrics['samples']} images)")
    print(f"Macro precision: {metrics['macro_precision']:.3f}")
    print(f"Macro recall: {metrics['macro_recall']:.3f}")
    print(f"Macro F1: {metrics['macro_f1']:.3f}")
    for name, values in metrics["per_class"].items():
        print(
            f"{name}: precision={values['precision']:.3f}, recall={values['recall']:.3f}, "
            f"F1={values['f1']:.3f}, n={values['support']}"
        )
    print(
        "Other false-acceptance rate (Other predicted as a target): "
        f"{rejection_metrics['other_false_acceptance_rate']:.3f} "
        f"({rejection_metrics['other_test_support']} Other images)"
    )
    print(
        "Target false-rejection rate (target predicted as Other): "
        f"{rejection_metrics['target_false_rejection_rate']:.3f} "
        f"({rejection_metrics['target_test_support']} target images)"
    )
    print(f"Metrics: {metrics_path}")
    print(f"Confusion matrix: {matrix_path}")
    print("This test result is a final estimate only if the test split was not used to choose or tune the model.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
