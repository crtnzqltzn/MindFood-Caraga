from __future__ import annotations

import argparse
import csv
import json
import statistics
import sys

import numpy as np

from common import (
    build_model,
    choose_device,
    confusion_matrix,
    fit_model,
    load_manifest,
    make_loader,
    metrics_from_confusion,
    rejection_rates_from_confusion,
    seed_everything,
)
from dataset_config import CLASS_NAMES, OUTPUT_ROOT
from sklearn.model_selection import StratifiedGroupKFold


def parse_args() -> argparse.Namespace:
    parser = argparse.ArgumentParser(description="Run stratified group cross-validation on train+validation images only.")
    parser.add_argument("--folds", type=int, default=5)
    parser.add_argument("--epochs", type=int, default=60, help="Maximum epochs per fold; early stopping may stop sooner.")
    parser.add_argument("--batch-size", type=int, default=16)
    parser.add_argument("--patience", type=int, default=4)
    parser.add_argument("--seed", type=int, default=42)
    return parser.parse_args()


def main() -> int:
    args = parse_args()
    if args.folds < 2 or min(args.epochs, args.batch_size, args.patience) < 1:
        print("ERROR: folds must be at least 2; epochs, batch-size, and patience must be positive.", file=sys.stderr)
        return 1
    try:
        records = load_manifest({"train", "val"})
        if not records:
            raise ValueError("No train/validation images found. Run check_split.py first.")
        if {record.class_name for record in records} != set(CLASS_NAMES):
            raise ValueError(f"Cross-validation requires all classes: {CLASS_NAMES}")
        y = np.asarray([CLASS_NAMES.index(record.class_name) for record in records], dtype=np.int64)
        groups = np.asarray([record.group_id for record in records], dtype=object)
        minimum_groups = min(len(set(groups[y == index])) for index in range(len(CLASS_NAMES)))
        if minimum_groups < args.folds:
            raise ValueError(
                f"The smallest class has only {minimum_groups} distinct groups, fewer than --folds {args.folds}. "
                "Use fewer folds or collect more independent groups; do not split a group between folds."
            )
    except Exception as error:
        print(f"ERROR: {error}", file=sys.stderr)
        return 1

    splitter = StratifiedGroupKFold(n_splits=args.folds, shuffle=True, random_state=args.seed)
    device = choose_device()
    print(f"Cross-validation device: {device}")
    if device.type == "cuda":
        print(f"GPU: {__import__('torch').cuda.get_device_name(0)}")
    print(f"Using {args.folds}-fold StratifiedGroupKFold over train+validation only ({len(records)} images).")
    print("The held-out test split is not used by cross-validation.")

    fold_rows: list[dict[str, object]] = []
    total_matrix = [[0 for _ in CLASS_NAMES] for _ in CLASS_NAMES]
    for fold, (train_indices, val_indices) in enumerate(splitter.split(np.zeros(len(y)), y, groups), start=1):
        seed_everything(args.seed + fold)
        train_records = [records[int(index)] for index in train_indices]
        val_records = [records[int(index)] for index in val_indices]
        train_loader = make_loader(train_records, args.batch_size, True, device, augment=True)
        val_loader = make_loader(val_records, args.batch_size, False, device)
        try:
            model = build_model(pretrained=True)
            model, history, best_epoch, best_val_loss = fit_model(
                model, train_loader, val_loader, device, args.epochs, args.patience
            )
            matrix = confusion_matrix(model, val_loader, device)
        except Exception as error:
            print(f"ERROR in fold {fold}: {error}", file=sys.stderr)
            return 1
        metrics = metrics_from_confusion(matrix)
        rejection_metrics = rejection_rates_from_confusion(matrix)
        for row in range(len(CLASS_NAMES)):
            for column in range(len(CLASS_NAMES)):
                total_matrix[row][column] += matrix[row][column]
        fold_rows.append(
            {
                "fold": fold,
                "train_images": len(train_records),
                "validation_images": len(val_records),
                "best_epoch": best_epoch,
                "best_validation_loss": best_val_loss,
                "accuracy": metrics["accuracy"],
                "macro_precision": metrics["macro_precision"],
                "macro_recall": metrics["macro_recall"],
                "macro_f1": metrics["macro_f1"],
                "other_false_acceptance_rate": rejection_metrics["other_false_acceptance_rate"],
                "target_false_rejection_rate": rejection_metrics["target_false_rejection_rate"],
            }
        )
        print(
            f"Fold {fold}/{args.folds}: accuracy={metrics['accuracy']:.3f}, "
            f"macro F1={metrics['macro_f1']:.3f}, best epoch={best_epoch}"
        )

    accuracy_values = [float(row["accuracy"]) for row in fold_rows]
    f1_values = [float(row["macro_f1"]) for row in fold_rows]
    false_accept_values = [float(row["other_false_acceptance_rate"]) for row in fold_rows]
    false_reject_values = [float(row["target_false_rejection_rate"]) for row in fold_rows]
    summary = {
        "architecture": "efficientnet_b0",
        "folds": args.folds,
        "development_images": len(records),
        "test_split_used": False,
        "accuracy_mean": statistics.mean(accuracy_values),
        "accuracy_std_population": statistics.pstdev(accuracy_values),
        "macro_f1_mean": statistics.mean(f1_values),
        "macro_f1_std_population": statistics.pstdev(f1_values),
        "other_false_acceptance_rate_mean": statistics.mean(false_accept_values),
        "other_false_acceptance_rate_std_population": statistics.pstdev(false_accept_values),
        "target_false_rejection_rate_mean": statistics.mean(false_reject_values),
        "target_false_rejection_rate_std_population": statistics.pstdev(false_reject_values),
        "fold_results": fold_rows,
        "aggregate_confusion_matrix_true_rows_predicted_columns": total_matrix,
        "class_names": list(CLASS_NAMES),
        "seed": args.seed,
    }
    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    json_path = OUTPUT_ROOT / "cross_validation_metrics.json"
    json_path.write_text(json.dumps(summary, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    csv_path = OUTPUT_ROOT / "cross_validation_folds.csv"
    with csv_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=list(fold_rows[0].keys()))
        writer.writeheader()
        writer.writerows(fold_rows)
    matrix_path = OUTPUT_ROOT / "cross_validation_confusion_matrix.csv"
    with matrix_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.writer(handle)
        writer.writerow(["actual \\ predicted", *CLASS_NAMES])
        for name, row in zip(CLASS_NAMES, total_matrix):
            writer.writerow([name, *row])
    print(f"Mean accuracy: {summary['accuracy_mean']:.3f} ± {summary['accuracy_std_population']:.3f}")
    print(f"Mean macro F1: {summary['macro_f1_mean']:.3f} ± {summary['macro_f1_std_population']:.3f}")
    print(
        "Mean Other false-acceptance rate: "
        f"{summary['other_false_acceptance_rate_mean']:.3f} ± "
        f"{summary['other_false_acceptance_rate_std_population']:.3f}"
    )
    print(f"Fold metrics: {csv_path}")
    print(f"Summary: {json_path}")
    print(f"Aggregate CV confusion matrix: {matrix_path}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
