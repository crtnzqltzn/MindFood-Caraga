# Dataset slot

Training, validation, and test photos belong in the separate `ml_training` workspace after their source, ownership, licensing, and privacy have been reviewed. The FastAPI application does not read training photos at runtime; it uses the installed model checkpoint and class-label map under `backend/models/`.

This directory is intentionally empty in the application package. Do not place private or restricted images here or commit bulk training data to source control. Food and allergen facts shown by the app come from PostgreSQL records, not from model labels.
