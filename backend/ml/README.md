# EfficientNet-B0 training guide — use your existing manual split

This package trains EfficientNet-B0 with PyTorch for these three delicacies:

- Bunta'a
- Kinilaw na Isda
- Sayongsong

## Answer about your split

**Keep the 70/15/15 split you already made and checked. Do not create a new split.** This package reads your existing `MindFood_CNN_datasets` folders exactly as arranged. The validation script does not move, rename, resize, or reshuffle any photos; it only checks the files and writes a small manifest used by the training and cross-validation scripts.

Your expected counts are 300 original photos per class, arranged as 210 train, 45 validation, and 45 test photos per class.

## 1. Copy your dataset into this training package

1. Extract this ZIP to `C:\ML\ml_training_v2`.
2. Copy your **entire existing `MindFood_CNN_datasets` folder** into the package's `data` folder.
3. Make sure the result is exactly `C:\ML\ml_training_v2\data\MindFood_CNN_datasets\...`. Do not accidentally create an extra nested folder such as `data\MindFood_CNN_datasets\MindFood_CNN_datasets\...`.
4. Keep the folder names and class split structure shown below. Keep your current image filenames; there is no need to rename them.

```text
C:\ML\ml_training_v2\data\MindFood_CNN_datasets\
├── raw\
│   ├── Bunta'a\                 # 300 untouched original images
│   ├── Kinilaw na Isda\         # 300 untouched original images
│   └── Sayongsong\              # 300 untouched original images
└── split\
    ├── train\                   # 210 images in each class folder
    │   ├── Bunta'a\
    │   ├── Kinilaw na Isda\
    │   └── Sayongsong\
    ├── val\                     # 45 images in each class folder
    │   ├── Bunta'a\
    │   ├── Kinilaw na Isda\
    │   └── Sayongsong\
    └── test\                    # 45 images in each class folder
        ├── Bunta'a\
        ├── Kinilaw na Isda\
        └── Sayongsong\
```

Put each image inside the folder for its true delicacy. For example, Bunta'a files go in `raw\Bunta'a` and the manually assigned Bunta'a files go into the matching `split\train\Bunta'a`, `split\val\Bunta'a`, or `split\test\Bunta'a` folder. Use the same pattern for Kinilaw na Isda and Sayongsong. The package does not require `session_01` folders. You may keep optional group subfolders if you used them to organize related photos, but do not move images between your verified splits.

The training uses images from `split`; `raw` is retained as the untouched source set so the checker can confirm that the split contains the same images. The checker compares file contents, so the split copies should be copies of the originals—not resized or re-exported versions. It detects exact duplicate files, but it cannot tell whether two different photos look nearly identical; keep your visual duplicate check too.

## 2. Open PowerShell in the package folder

After extracting the ZIP into `C:\ML`, open PowerShell and run:

```powershell
PS C:\Users\chris> cd ..
PS C:\Users> cd ..
PS C:\> cd ML
PS C:\ML> cd ml_training_v3
PS C:\ML\ml_training_v3> python --version
```

Use 64-bit Python 3.11 or newer. If `python` is not recognized, install Python for Windows, select **Add python.exe to PATH**, reopen PowerShell, and check `python --version` again. This guide uses `python`, not the `py` launcher.

## 3. Create a fresh environment and install GPU PyTorch

Run these commands in the same PowerShell window. The execution-policy change applies only to that window.

```powershell
PS C:\ML\ml_training_v2> Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
PS C:\ML\ml_training_v2> python -m venv .venv
PS C:\ML\ml_training_v2> .\.venv\Scripts\Activate.ps1
(.venv) PS C:\ML\ml_training_v2> python -m pip install --upgrade pip
(.venv) PS C:\ML\ml_training_v2> python -m pip install torch==2.14.1 torchvision==0.29.1 --index-url https://download.pytorch.org/whl/cu126
(.venv) PS C:\ML\ml_training_v2> python -m pip install -r requirements.txt
```

The pinned command installs the CUDA 12.6 PyTorch/TorchVision wheels. Your NVIDIA driver needs to be installed and working. The first training or cross-validation run downloads the official ImageNet EfficientNet-B0 weights, so it needs internet access. PyTorch's official install selector and version table are linked at the end of this guide.

Before continuing, confirm that this virtual environment sees your NVIDIA GeForce RTX 2050:

```powershell
(.venv) PS C:\ML\ml_training_v2> python -c "import sys, torch, torchvision; print('Python:', sys.executable); print('PyTorch:', torch.__version__); print('TorchVision:', torchvision.__version__); print('CUDA build:', torch.version.cuda); print('CUDA available:', torch.cuda.is_available()); print('GPU:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'CPU only')"
```

Continue only if it prints `CUDA available: True` and `NVIDIA GeForce RTX 2050`. If it prints `False`, check `nvidia-smi`, check that `(.venv)` is shown, and reinstall the CUDA command above inside this environment. Do not start GPU training until CUDA is detected.

## 4. Check the existing split — this does not reshuffle it

Run:

```powershell
(.venv) PS C:\ML\ml_training_v2> python check_split.py
```

It checks that:

- the raw folders have 300 readable images per class;
- each split has the expected counts: 210 train, 45 validation, and 45 test per class;
- raw originals and split images contain the same file contents;
- there are no byte-identical duplicate images in the split; and
- any optional subfolder group is not spread across different splits.

If everything passes, it writes `data\MindFood_CNN_datasets\split\split_manifest.csv`. It does not change your image folders. If it reports a missing image, wrong class, count mismatch, corrupted file, duplicate, or raw/split mismatch, correct that issue first and run the checker again. If two photos only look similar but are not byte-identical, the script may not catch them; your visual check is still important.

## 5. Run five-fold stratified cross-validation

Run:

```powershell
(.venv) PS C:\ML\ml_training_v2> python cross_validate.py --folds 5 --epochs 30 --batch-size 16 --patience 4
```

This runs five-fold **stratified group cross-validation** using only the existing train and validation images. It keeps the test split completely out of cross-validation. Each fold preserves the three class proportions; when you have placed related photos in group subfolders, the group is kept together in one fold. If images are directly inside a class folder, each filename stem is treated as its own group.

With your counts, the cross-validation development pool contains 255 images per class (train plus validation). Each fold uses approximately 204 images per class for fitting and 51 per class for fold validation. It trains five independent EfficientNet-B0 models, so it takes about five training runs. Keep the laptop plugged in. If batch size 16 runs out of GPU memory, use batch size 8 consistently for cross-validation and training.

Cross-validation outputs are saved under `outputs\`: fold scores, mean and standard deviation for accuracy and macro-F1, and an aggregate CV confusion-matrix CSV.

## 6. Train the final checkpoint

After reviewing cross-validation, train the final candidate on the existing train split and use the existing validation split to select the best epoch:

```powershell
(.venv) PS C:\ML\ml_training_v2> python train.py --epochs 30 --batch-size 16 --patience 4
```

The model starts from ImageNet-pretrained EfficientNet-B0 weights, freezes the feature extractor, and trains the three-class output layer. This is transfer-learning feature extraction. It uses the official EfficientNet-B0 preprocessing and does not apply random augmentation. The first run needs internet access to fetch pretrained weights.

The model and training records are saved in `outputs\`:

- `efficientnet_b0_best.pt` — best validation-loss checkpoint;
- `class_labels.json` — label order for the checkpoint; and
- `training_history.csv` — train/validation history.

## 7. Evaluate once on the untouched test split

After deciding the settings and selecting the checkpoint, run:

```powershell
(.venv) PS C:\ML\ml_training_v2> python evaluate.py
```

This evaluates the checkpoint on the test split and writes `outputs\test_metrics.json` and `outputs\confusion_matrix.csv`, including per-class metrics and macro-F1. Do not repeatedly change the model based on the test result and then report that same test set as an untouched final evaluation.

## 8. Save the confusion matrix as a PNG

Install Matplotlib and generate the image:

```powershell
(.venv) PS C:\ML\ml_training_v2> python -m pip install matplotlib
(.venv) PS C:\ML\ml_training_v2> python plot_confusion_matrix.py
```

The PNG will be `outputs\confusion_matrix.png`.

## Important model limitations

This training uses only the three delicacy labels. EfficientNet-B0, like MobileNetV2, may still choose one of those labels with a high softmax score for an unrelated object. Stratified cross-validation and the held-out test here assess the three known classes; they do **not** prove rejection of out-of-scope images.

The Phase 5 backend is configured for the EfficientNet-B0 checkpoint at `backend/models/efficientnet_b0_best.pt` and applies the matching TorchVision preprocessing. The project includes the checkpoint and its matching `class_labels.json`; it does not include dataset photos or a virtual environment. Do not replace the runtime model and label map independently.

## Official installation references

- [PyTorch installation selector](https://pytorch.org/get-started/locally/)
- [PyTorch previous-version commands](https://pytorch.org/get-started/previous-versions/)
