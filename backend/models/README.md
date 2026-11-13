# Integrated image-classification model

The Phase 5 backend loads the trained EfficientNet-B0 checkpoint from `efficientnet_b0_best.pt` and its verified class-index map from `class_labels.json`. The runtime checkpoint is stored once, in this directory.

The checkpoint was trained with ImageNet-pretrained EfficientNet-B0 weights, a three-output classifier head, frozen feature-extractor weights, and no random data augmentation. Inference applies the matching `EfficientNet_B0_Weights.DEFAULT.transforms()` preprocessing and runs on CUDA when the backend's PyTorch runtime detects a compatible GPU; otherwise it runs on CPU.

The verified output order is:

| Index | Database delicacy name |
|---:|---|
| 0 | Bunta'a |
| 1 | Kinilaw na Isda |
| 2 | Sayongsong |

The default minimum match score is `0.70`, configurable with `MODEL_CONFIDENCE_THRESHOLD`. Softmax scores are not calibrated probabilities and do not prove that a photo is one of the supported delicacies. A complete result is returned only when the score meets the configured threshold and an exact supported delicacy record is available from PostgreSQL. Ingredient and allergen information is informational; users should confirm ingredients and cross-contact with the food preparer.

The FastAPI loader uses `torch.load(..., weights_only=True)`, reconstructs the EfficientNet-B0 classifier head, checks checkpoint metadata against the JSON map and supported scope, and strictly loads the state dictionary. Keep the `.pt` file and label map together. Do not substitute weights from another training run without updating and verifying this contract.

Training code and evaluation evidence are included separately under `backend/ml`; the running application uses only the checkpoint and class map in this directory. The submitted metrics report 99.26% accuracy and macro F1 on 135 held-out test images. The test images themselves are not included in the application package, so those metrics were not independently recalculated here.
