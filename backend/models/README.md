# Trained model slot

Place the trained PyTorch `.pt` file in this directory and set `MODEL_PATH` in the local `.env` (see `../..//.env.example`). The model architecture, preprocessing contract, output-index order, and safe loading method must match the training code before inference is enabled.

Expected class names supplied for this project:

- Binaga
- Bunta'a
- Sayongsong
- Kinilaw na Isda
- Palagsing

No `.pt` model or authoritative output-index mapping is included. Do not assume the order above is the model's output-index order. Add the verified mapping as `class_labels.json` and set `MODEL_LABELS_PATH` only after confirming it against the model training artifacts. Until a compatible inference adapter and mapping exist, the API intentionally reports `MODEL_NOT_CONFIGURED` or `MODEL_ADAPTER_NOT_CONFIGURED` and never claims a prediction.
