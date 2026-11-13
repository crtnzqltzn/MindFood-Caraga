from __future__ import annotations

from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA_ROOT = ROOT / "data"
DATASET_ROOT = DATA_ROOT / "MindFood_CNN_datasets"
RAW_ROOT = DATASET_ROOT / "raw"
SPLIT_ROOT = DATASET_ROOT / "split"
OUTPUT_ROOT = ROOT / "outputs"

# Stable label order used by every training and evaluation script.
CLASS_NAMES = ("Bunta'a", "Kinilaw na Isda", "Sayongsong")
SPLITS = ("train", "val", "test")
EXPECTED_IMAGES_PER_CLASS = 300
EXPECTED_SPLIT_COUNTS = {"train": 210, "val": 45, "test": 45}
IMAGE_EXTENSIONS = {".jpg", ".jpeg", ".png", ".bmp", ".tif", ".tiff", ".webp"}
