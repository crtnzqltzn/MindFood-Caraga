"""Canonical labels for the MindFood image model and verified food catalog."""

MODEL_LABELS: tuple[str, ...] = ("Bunta\'a", "Kinilaw na Isda", "Sayongsong", "Other")
SUPPORTED_DELICACY_LABELS: tuple[str, ...] = ("Bunta\'a", "Kinilaw na Isda", "Sayongsong")
OTHER_LABEL = "Other"

# Backward-compatible name for code that means database-supported delicacies.
SCOPE_LABELS = SUPPORTED_DELICACY_LABELS
