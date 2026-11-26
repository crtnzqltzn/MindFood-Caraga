from __future__ import annotations

import csv
from pathlib import Path

import matplotlib.pyplot as plt
import numpy as np

from dataset_config import CLASS_NAMES, OUTPUT_ROOT


def main() -> int:
    csv_path = OUTPUT_ROOT / "confusion_matrix.csv"
    if not csv_path.is_file():
        raise SystemExit(f"Confusion matrix CSV not found: {csv_path}. Run evaluate.py first.")
    with csv_path.open(newline="", encoding="utf-8-sig") as handle:
        rows = list(csv.reader(handle))
    if len(rows) != len(CLASS_NAMES) + 1 or rows[0][1:] != list(CLASS_NAMES):
        raise SystemExit("Confusion-matrix CSV has unexpected labels or dimensions.")
    matrix = np.asarray([[int(value) for value in row[1:]] for row in rows[1:]], dtype=int)
    if matrix.shape != (len(CLASS_NAMES), len(CLASS_NAMES)):
        raise SystemExit("Confusion-matrix CSV has an invalid shape.")

    OUTPUT_ROOT.mkdir(parents=True, exist_ok=True)
    output = OUTPUT_ROOT / "confusion_matrix.png"
    fig, ax = plt.subplots(figsize=(8.5, 7.0), constrained_layout=True)
    image = ax.imshow(matrix, cmap="Blues")
    fig.colorbar(image, ax=ax, fraction=0.046, pad=0.04, label="Number of images")
    ax.set(
        xticks=np.arange(len(CLASS_NAMES)),
        yticks=np.arange(len(CLASS_NAMES)),
        xticklabels=CLASS_NAMES,
        yticklabels=CLASS_NAMES,
        xlabel="Predicted label",
        ylabel="Actual label",
        title="EfficientNet-B0: Held-out Test Confusion Matrix",
    )
    plt.setp(ax.get_xticklabels(), rotation=20, ha="right", rotation_mode="anchor")
    threshold = matrix.max() / 2 if matrix.size else 0
    for row in range(matrix.shape[0]):
        for column in range(matrix.shape[1]):
            ax.text(
                column,
                row,
                f"{matrix[row, column]}",
                ha="center",
                va="center",
                color="white" if matrix[row, column] > threshold else "black",
                fontsize=12,
            )
    fig.savefig(output, dpi=200, bbox_inches="tight")
    plt.close(fig)
    print(f"PNG saved: {output}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
