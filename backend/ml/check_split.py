from __future__ import annotations

import csv
import hashlib
from collections import Counter, defaultdict
from pathlib import Path

from PIL import Image

from dataset_config import (
    CLASS_NAMES,
    DATASET_ROOT,
    EXPECTED_IMAGES_PER_CLASS,
    EXPECTED_SPLIT_COUNTS,
    IMAGE_EXTENSIONS,
    RAW_ROOT,
    ROOT,
    SPLITS,
    SPLIT_ROOT,
)

ALIASES = {
    "buntaa": "Bunta'a",
    "kinilawnaisda": "Kinilaw na Isda",
    "sayongsong": "Sayongsong",
    "other": "Other",
}


def normalize(value: str) -> str:
    return "".join(character for character in value.casefold() if character.isalnum())


def hash_file(path: Path) -> str:
    digest = hashlib.sha256()
    with path.open("rb") as handle:
        for block in iter(lambda: handle.read(1024 * 1024), b""):
            digest.update(block)
    return digest.hexdigest()


def image_files(folder: Path) -> list[Path]:
    return sorted(path for path in folder.rglob("*") if path.is_file() and path.suffix.casefold() in IMAGE_EXTENSIONS)


def class_folders(parent: Path, description: str, errors: list[str]) -> dict[str, Path]:
    if not parent.is_dir():
        errors.append(f"Missing folder: {parent}")
        return {}
    found: dict[str, Path] = {}
    for child in sorted(parent.iterdir()):
        if not child.is_dir():
            continue
        label = ALIASES.get(normalize(child.name))
        if label is None:
            errors.append(f"Unexpected {description} class folder: {child.name}")
        elif label in found:
            errors.append(f"More than one {description} folder maps to {label}.")
        else:
            found[label] = child
    for label in CLASS_NAMES:
        if label not in found:
            errors.append(f"Missing {description} folder for {label} under {parent}")
    return found


def group_for(path: Path, class_root: Path, label: str) -> str:
    relative = path.relative_to(class_root)
    if len(relative.parts) > 1:
        # If related photos are in a subfolder, keep that folder as one CV group.
        group_name = relative.parts[0].casefold()
    else:
        # Flat class folders treat each filename stem as an independent image group.
        group_name = relative.stem.casefold()
    return f"{label}|{group_name}"


def inspect_images(paths: list[Path], context: str, errors: list[str]) -> list[tuple[Path, str]]:
    checked: list[tuple[Path, str]] = []
    for path in paths:
        try:
            with Image.open(path) as image:
                image.verify()
        except Exception as error:
            errors.append(f"Unreadable image {path.relative_to(ROOT)} ({context}): {error}")
            continue
        checked.append((path, hash_file(path)))
    return checked


def main() -> int:
    errors: list[str] = []
    manifest_path = SPLIT_ROOT / "split_manifest.csv"
    # Do not let a stale manifest survive a failed validation.
    if manifest_path.exists():
        manifest_path.unlink()

    if not DATASET_ROOT.is_dir():
        errors.append(f"Dataset folder not found: {DATASET_ROOT}")
    raw_classes = class_folders(RAW_ROOT, "raw", errors)
    raw_hashes: dict[str, Counter[str]] = {label: Counter() for label in CLASS_NAMES}
    raw_counts: Counter[str] = Counter()
    for label, folder in raw_classes.items():
        paths = image_files(folder)
        checked = inspect_images(paths, f"raw/{label}", errors)
        raw_counts[label] = len(checked)
        raw_hashes[label].update(digest for _, digest in checked)
        if len(checked) != EXPECTED_IMAGES_PER_CLASS:
            errors.append(
                f"Raw {label}: expected {EXPECTED_IMAGES_PER_CLASS} readable images, found {len(checked)}."
            )

    rows: list[dict[str, str]] = []
    split_hashes: dict[str, Counter[str]] = {label: Counter() for label in CLASS_NAMES}
    duplicate_locations: dict[str, list[str]] = defaultdict(list)
    group_splits: dict[str, set[str]] = defaultdict(set)
    split_counts: dict[str, Counter[str]] = {split: Counter() for split in SPLITS}

    for split in SPLITS:
        split_root = SPLIT_ROOT / split
        split_classes = class_folders(split_root, split, errors)
        for label, folder in split_classes.items():
            paths = image_files(folder)
            checked = inspect_images(paths, f"{split}/{label}", errors)
            split_counts[split][label] = len(checked)
            expected = EXPECTED_SPLIT_COUNTS[split]
            if len(checked) != expected:
                errors.append(f"{split}/{label}: expected {expected} readable images, found {len(checked)}.")
            for path, digest in checked:
                split_hashes[label][digest] += 1
                location = path.relative_to(DATASET_ROOT).as_posix()
                duplicate_locations[digest].append(location)
                group_id = group_for(path, folder, label)
                group_splits[group_id].add(split)
                rows.append(
                    {
                        "split": split,
                        "class_label": label,
                        "group_id": group_id,
                        "source_path": "",
                        "split_path": path.relative_to(ROOT).as_posix(),
                        "sha256": digest,
                    }
                )

    for label in CLASS_NAMES:
        if raw_hashes[label] != split_hashes[label]:
            missing = raw_hashes[label] - split_hashes[label]
            extra = split_hashes[label] - raw_hashes[label]
            details = []
            if missing:
                details.append(f"{sum(missing.values())} raw image(s) are missing from split")
            if extra:
                details.append(f"{sum(extra.values())} split image(s) do not match the raw copies")
            errors.append(
                f"Raw/split content mismatch for {label}: {'; '.join(details)}. "
                "Keep split images as byte-for-byte copies of the originals; do not re-export them."
            )
    for digest, locations in duplicate_locations.items():
        if len(locations) > 1:
            errors.append(f"Byte-identical image appears more than once in the split: {locations[:5]}")
    for group_id, assigned_splits in group_splits.items():
        if len(assigned_splits) > 1:
            errors.append(f"Group appears in more than one split: {group_id} -> {sorted(assigned_splits)}")

    print("Existing manual split counts (no files are moved or reshuffled):")
    print(f"{'Class':<20} {'Train':>8} {'Val':>8} {'Test':>8} {'Raw':>8}")
    for label in CLASS_NAMES:
        print(
            f"{label:<20} {split_counts['train'][label]:>8} {split_counts['val'][label]:>8} "
            f"{split_counts['test'][label]:>8} {raw_counts[label]:>8}"
        )
    print(
        "Group note: images in named subfolders are grouped together; images directly inside a class folder "
        "are treated as separate groups by filename stem."
    )
    if errors:
        print("\nErrors to correct before training:")
        for error in errors:
            print(f"- {error}")
        return 1

    manifest_path.parent.mkdir(parents=True, exist_ok=True)
    fields = ["split", "class_label", "group_id", "source_path", "split_path", "sha256"]
    with manifest_path.open("w", newline="", encoding="utf-8") as handle:
        writer = csv.DictWriter(handle, fieldnames=fields)
        writer.writeheader()
        writer.writerows(sorted(rows, key=lambda row: (row["split"], row["class_label"], row["split_path"])))
    print(f"\nManual split passed. No images were changed.")
    print(f"Manifest created for training and CV: {manifest_path}")
    print("The checker finds byte-identical duplicates; it cannot identify visually similar photos, so keep your manual visual review.")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
