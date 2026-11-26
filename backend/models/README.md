# Integrated image-classification model

The Phase 6 backend loads the trained EfficientNet-B0 four-class checkpoint from `efficientnet_b0_best.pt` and its verified class-index map from `class_labels.json`.

## Model output order

| Index | Model label | Application meaning |
|---:|---|---|
| 0 | Bunta'a | Supported Caraga delicacy |
| 1 | Kinilaw na Isda | Supported Caraga delicacy |
| 2 | Sayongsong | Supported Caraga delicacy |
| 3 | Other | No supported delicacy identified |

`Other` is a model output, not a PostgreSQL delicacy record. The API returns a plain-language no-match response for it and does not show food, ingredient, or allergen details.

The checkpoint uses ImageNet-pretrained EfficientNet-B0 weights and the official `EfficientNet_B0_Weights.DEFAULT.transforms()` preprocessing for inference. The backend validates the architecture, label map, class order, preprocessing metadata, and state dictionary before loading the model.

The model's scores are softmax scores and are not calibrated probabilities. The test report describes performance on the represented evaluation examples; it does not guarantee rejection of every unfamiliar image.
