# MindFood Caraga — EfficientNet-B0 Four-Class Training

This workspace trains a four-class image classifier with PyTorch and EfficientNet-B0. The labels are **Bunta'a**, **Kinilaw na Isda**, **Sayongsong**, and **Other**. The `Other` label means only “not one of the three target delicacies among the examples included in this dataset.” It does not mean the model can recognize every possible unfamiliar image.

No image dataset or virtual environment is included in this ZIP. Add your own original and manually split images to the folders below. The old three-class checkpoint and old evaluation outputs were intentionally left out so they cannot be mistaken for results from this four-class experiment.

## 1. Prepare the four-class data folders

The package already contains empty folders at:

```text
data\MindFood_CNN_datasets\
├── raw\                           # untouched source copies, 300 per class
│   ├── Bunta'a\
│   ├── Kinilaw na Isda\
│   ├── Sayongsong\
│   └── Other\
└── split\
    ├── train\                      # 210 images per class
    │   ├── Bunta'a\
    │   ├── Kinilaw na Isda\
    │   ├── Sayongsong\
    │   └── Other\
    ├── val\                        # 45 images per class
    │   └── [same four class folders]
    └── test\                       # 45 images per class
        └── [same four class folders]
```

If you collect 300 images for each class, the dataset contains 1,200 images: 840 training, 180 validation, and 180 test images. Put the original image files under `raw` and byte-for-byte copies in the correct manually assigned `split` folder. Do not resize or re-export only the split copies; the checker compares file hashes.

For `Other`, first write down what image types you are collecting and where they came from. Include a varied, realistic set of non-target examples, which may include similar-looking foods, other foods, and non-food objects that users could plausibly upload. Do not include any of the three target delicacies in `Other`. A balanced 300-image class is a defined sample for this experiment, not comprehensive coverage of all out-of-scope data. The template `docs\other_class_inventory_template.csv` is provided to record its categories and sources.

### Keep related photos in groups

For group-aware cross-validation, place related photos in a named subfolder inside each class folder, for example:

```text
split\train\Bunta'a\photo_session_01\buntaa1.jpg
split\train\Bunta'a\photo_session_01\buntaa2.jpg
```

Keep every image from a group in only one split. The checker uses the first subfolder below the class folder as the group ID. If images are placed directly in the class folder, the checker treats each filename stem as its own group. That does not protect against related photos from the same session appearing in different folds, so use meaningful group folders whenever that information is available.

Where possible, reserve some entire `Other` subcategories or sources for the test set, rather than putting examples from every category into all three splits. This gives a stronger check on unfamiliar types. Keep the required image counts and group boundaries in mind; if group integrity prevents exact 210/45/45 counts, do not split a group just to force a percentage. If no categories are held out, describe the evaluation as testing new images from the represented `Other` sample, not as proof of recognizing unseen categories generally.

## 2. Install Python and PyTorch with CUDA

Extract the ZIP to `C:\ML\MindFood_Caraga_EfficientNetB0_Training_4Class`. Open PowerShell and run these commands from the extracted folder:

```powershell
Set-Location 'C:\ML\MindFood_Caraga_EfficientNetB0_Training_4Class'
python --version
python -m venv .venv
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
.\.venv\Scripts\Activate.ps1
python -m pip install --upgrade pip
python -m pip install torch torchvision --index-url https://download.pytorch.org/whl/cu126
python -m pip install -r requirements.txt
```

The PyTorch command above matches the CUDA 12.6 installation command previously used for this project. If that wheel command is unavailable for your installed Python, use the current command from the official [PyTorch installation selector](https://pytorch.org/get-started/locally/) for Windows, Pip, your Python version, and CUDA. Do not install CPU-only PyTorch if you intend to train on the RTX 2050.

Confirm CUDA is detected before starting:

```powershell
python -c "import torch, torchvision; print('PyTorch:', torch.__version__); print('TorchVision:', torchvision.__version__); print('CUDA:', torch.cuda.is_available()); print('GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'CPU only')"
```

Continue with GPU training only if the command prints `CUDA: True` and the expected NVIDIA GPU. The first training run downloads the official ImageNet EfficientNet-B0 weights and therefore needs internet access.

## 3. Validate the manual split

Run:

```powershell
python check_split.py
```

The checker verifies that each raw class has 300 readable images; every split class has 210/45/45 images; the split contains byte-for-byte copies of the raw set; image files are readable; no exact duplicate appears more than once in the split; and a named group does not cross splits. It writes `data\MindFood_CNN_datasets\split\split_manifest.csv`. It does not move or rename images and cannot detect visually similar but differently encoded photographs, so keep your visual duplicate review.

Fix all reported errors before continuing. The checker requires these exact class labels after folder-name normalization: Bunta'a, Kinilaw na Isda, Sayongsong, and Other.

## 4. Run five-fold stratified group cross-validation

Run cross-validation on the combined train and validation images. The test split is excluded:

```powershell
python cross_validate.py --folds 5 --epochs 60 --batch-size 16 --patience 4
```

Each fold trains a fresh ImageNet-pretrained EfficientNet-B0. Class proportions are stratified and groups remain together. With 210 train plus 45 validation images per class, the development pool has 1,020 images; each fold is approximately 816 training and 204 validation images, but group boundaries may change exact fold counts. Mild augmentation is applied only to the training portion of each fold. Fold validation images are not augmented.

Review the fold scores and their mean and standard deviation. The maximum of 60 epochs is a ceiling, not a requirement to run all 60. Early stopping stops a run after four epochs without validation-loss improvement and restores the checkpoint with the best validation loss.

## 5. Train the final candidate model

After the training settings are fixed, train a new candidate using the train split and use the validation split for early stopping:

```powershell
python train.py --epochs 60 --batch-size 16 --patience 4
```

The feature extractor remains frozen for this first four-class experiment; only the four-output classifier layer is trained. This keeps the first comparison focused on the added `Other` examples and the mild training augmentation. AdamW, cross-entropy loss, and the existing learning-rate/weight-decay values are retained. The best validation-loss checkpoint is saved under `outputs\efficientnet_b0_best.pt` with its four-class label order in `outputs\class_labels.json`.

### Augmentation used

Augmentation is performed on the fly, so a training image can receive a different mild transformation in different epochs. The starting transforms are a random horizontal flip, a small rotation (up to 8 degrees), and modest brightness/contrast changes (0.1). These transforms are applied only to training data, before the standard EfficientNet-B0 resize, center crop, and ImageNet normalization. Validation and test use only the standard deterministic preprocessing. Review a sample of transformed images to ensure the changes do not distort the delicacy.

## 6. Evaluate once on the untouched test split

When the cross-validation and training settings are settled, run the held-out evaluation once:

```powershell
python evaluate.py
python plot_confusion_matrix.py
```

The evaluation writes `outputs\test_metrics.json` and `outputs\confusion_matrix.csv`. The plotter writes `outputs\confusion_matrix.png`. The confusion matrix is 4 × 4, with actual labels in rows and predictions in columns. The metrics include accuracy, macro and per-class precision/recall/F1, the rate at which `Other` images are accepted as one of the target delicacies, and the rate at which target delicacies are rejected as `Other`.

Do not adjust the model using the final test results and then report the same set as an untouched final evaluation. If a confidence cutoff such as 0.70 is considered for the app, choose or compare it using validation data only, record the choice, then freeze it before the final test. Softmax scores are not calibrated probabilities. Even a four-class model may confidently assign a truly unfamiliar image to a target class.

## 7. What this experiment can claim

The experiment can report performance on the three target delicacies and on the documented `Other` examples represented in its evaluation data. A separate test made from entire food/object categories excluded from training is needed to assess generalization to those unseen categories. Neither the `Other` class nor a confidence cutoff proves rejection of every possible out-of-scope image.

## Output files

- `outputs\efficientnet_b0_best.pt` — best validation-loss four-class checkpoint.
- `outputs\class_labels.json` — class index order for the checkpoint.
- `outputs\training_history.csv` — final train/validation history.
- `outputs\cross_validation_metrics.json` and `cross_validation_folds.csv` — fold results and summary.
- `outputs\test_metrics.json` — held-out test metrics and rejection rates.
- `outputs\confusion_matrix.csv` and `confusion_matrix.png` — held-out test matrix.
