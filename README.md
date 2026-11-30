# MindFood Caraga

MindFood Caraga is a cross-platform Flutter application for image-based classification of selected Caraga Region delicacies: Bunta’a, Kinilaw na Isda, and Sayongsong.

The system uses a four-class EfficientNet-B0 model with an Other class for sampled non-target images. The FastAPI backend validates uploaded images, performs model inference, applies a minimum raw model-score threshold, and retrieves verified delicacy information from PostgreSQL.

The system provides descriptions, ingredients, caution messages, allergen-awareness information, and source references. It does not detect allergens directly from image pixels, diagnose allergies, or guarantee that a particular food serving is allergen-free.

## Technology Stack

- Flutter/Dart — Web and mobile application
- FastAPI/Python — Backend API and inference integration
- PyTorch/TorchVision — EfficientNet-B0 model training and inference
- PostgreSQL — Delicacy and allergen-awareness database
- Pillow — Image validation, orientation correction, and RGB conversion

## Supported Model Classes

- Bunta’a
- Kinilaw na Isda
- Sayongsong
- Other

The Other class produces a no-match response and is not stored as a delicacy record in the database

# MindFood Caraga — Windows Setup and Run Guide

This guide explains how to configure and run MindFood Caraga on Windows using Flutter/Dart, FastAPI/Python, PostgreSQL, and the included trained EfficientNet-B0 image classifier.

The classifier recognizes three supported delicacies—**Bunta'a**, **Kinilaw na Isda**, and **Sayongsong**—plus an **Other** model class for photos that do not match the supported delicacies. A complete result is shown only when the model's score reaches the configured minimum and PostgreSQL contains the matching delicacy record. Model scores are not calibrated probabilities. Ingredient and allergen records are informational; confirm ingredients and possible cross-contact with the food preparer.

The project ZIP contains the trained model, its label map, and the separate training code and outputs under `backend/ml`. It does not contain training photos or local database credentials. For training instructions, see [`backend/ml/README.md`](backend/ml/README.md).

## 1. Extract the project and open it in VS Code

1. Extract the downloaded `MindFood_Caraga_Phase5` ZIP.
2. For Flutter development, use a local folder such as `C:\dev\MindFood_Caraga_Phase5`, rather than a OneDrive-synced directory. Sync and antivirus locks can prevent Flutter from replacing generated build files.
3. Open Visual Studio Code. Choose **File → Open Folder…** and select the extracted `MindFood_Caraga_Phase5` folder, not just `frontend` or `backend`.
4. If VS Code recommends extensions, install the Flutter/Dart and Python extensions.
5. Choose **Terminal → New Terminal**. Commands below use PowerShell. Start separate terminals when instructed and leave server terminals open.

Project folders:

```text
MindFood_Caraga_Phase5/
├── frontend/       Flutter/Dart web and mobile app
├── backend/        FastAPI service and integrated model adapter
├── backend/models/ trained four-class EfficientNet-B0 checkpoint and class-label map
├── database/       PostgreSQL schema and the three supplied food records
├── backend/ml/    separate PyTorch training code, split checker, and metrics
├── .env.example    safe local settings template
└── README.md       this setup guide
```

The training workspace is optional for running the application. Its Python environment and files are separate from the FastAPI backend; no dataset images are included.

## 2. Install and verify the required tools

Install these before running the project:

- **Python 3.11 or newer** — [python.org/downloads/windows](https://www.python.org/downloads/windows/). Python 3.13 is supported by current PyTorch/TorchVision releases.
- **uv** — install using the Windows instructions at [docs.astral.sh/uv](https://docs.astral.sh/uv/getting-started/installation/).
- **Flutter SDK 3.47.0 or newer (Dart 3.13 or newer)** — follow [Flutter's Windows setup guide](https://docs.flutter.dev/get-started/install/windows). Add Flutter's `bin` folder to the Windows PATH, then close and reopen VS Code.
- **PostgreSQL 18** (or another supported local PostgreSQL version) — install from [postgresql.org/download/windows](https://www.postgresql.org/download/windows/). Remember the password for the `postgres` account.
- **Visual Studio Code** — [code.visualstudio.com](https://code.visualstudio.com/).
- **Android Studio and Android SDK** only if you intend to build/install an Android APK — [developer.android.com/studio](https://developer.android.com/studio).

Open a new VS Code terminal and check the tools:

```powershell
python --version
uv --version
flutter --version
flutter doctor -v
```

If a command is not recognized, install that tool or add its installation folder to PATH, then close and reopen VS Code. Android Studio is not required to run the web app. To prepare an Android build, install Android SDK Platform-Tools and an SDK platform through Android Studio's SDK Manager, then run `flutter doctor --android-licenses` and accept the license prompts.

## 3. Create the local `.env` file

From the project root (`MindFood_Caraga_Phase5`), copy the example settings:

```powershell
Copy-Item .env.example .env
```

Open `.env` in VS Code. Replace `YOUR_POSTGRES_PASSWORD` in `DATABASE_URL` with the password for your local PostgreSQL `postgres` account. Keep `.env` private; it is ignored by Git and should not be sent to others.

The model paths in the example file already point to the included model and label map. Keep the other defaults unless you have a reason to change them. `MODEL_CONFIDENCE_THRESHOLD=0.70` is the minimum softmax match score; it is not a calibrated probability.

## 4. Create the PostgreSQL database and load the records

PostgreSQL is required for the directory, food details, and complete classification results. If you already created the tables for an earlier MindFood setup, do not run the schema migration a second time; proceed to the repeatable seed command below.

### 4.1 Create the empty database

Open **SQL Shell (psql)** from the Windows Start menu. Press Enter to accept the default server, database, port, and username, then enter the password you chose when installing PostgreSQL. The password will not appear as you type; that is normal.

At the `postgres=#` prompt, run:

```sql
CREATE DATABASE mindfood;
```

If PostgreSQL says the database already exists, do not create another one. Type `\q` to close SQL Shell.

### 4.2 Apply the schema and seed records

Open a VS Code terminal at the project root. The commands below assume PostgreSQL 18 is installed in its default folder. If your installed version or location differs, update the path to `psql.exe`.

Run the schema command first. When prompted, enter your PostgreSQL password:

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/migrations/001_initial_schema.sql
```

After it succeeds, load the supplied records and allergen links:

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql
```

The database-backed application scope contains exactly these three delicacies: Bunta'a, Kinilaw na Isda, and Sayongsong. If an older database contains Binaga or Palagsing rows, the API will not return them in search or classification details.

### 4.3 Verify the records

Run this from the project root:

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT name FROM delicacies ORDER BY name;"
```

The results should include the three current scope names. To verify the recorded allergen associations:

```powershell
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT d.name, a.name AS allergen, da.presence, da.notes FROM delicacy_allergens da JOIN delicacies d ON d.id = da.delicacy_id JOIN allergens a ON a.id = da.allergen_id ORDER BY d.name, a.name;"
```

If PowerShell reports that `psql.exe` cannot be found, check the PostgreSQL installation folder and replace only the path portion of the commands.

## 5. Install and start the FastAPI backend

Open a new VS Code terminal at the project root and run:

```powershell
Set-Location backend
uv sync --all-groups
uv run uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

The first `uv sync` downloads the backend packages, including PyTorch and TorchVision, so it needs an internet connection and may take a few minutes. It does not download or need the training photos; inference uses the model files already in `backend/models/`.

Leave this terminal open. In a browser, visit:

- `http://127.0.0.1:8000/health` — service, database, and model readiness.
- `http://127.0.0.1:8000/docs` — interactive API documentation.
- `http://127.0.0.1:8000/scope` — the three supported delicacy names.

When the model files and PyTorch runtime load successfully, `model_configured` should be `true` and `model_state` should be `MODEL_READY`. After the database is reachable, `database_configured` should also be `true`, and `classification_ready` should become `true`. The API can report the model ready while the database is unavailable, but it will not return an unverified complete food result.

The backend automatically uses CUDA when its PyTorch runtime detects a compatible NVIDIA GPU. Otherwise, it runs on CPU. CPU inference is supported; a CUDA GPU is optional and does not affect model compatibility.

To check the device visible to the backend environment, run this from the `backend` folder after `uv sync`:

```powershell
uv run python -c "import torch; print('CUDA available:', torch.cuda.is_available()); print('Device:', torch.cuda.get_device_name(0) if torch.cuda.is_available() else 'CPU')"
```

The ML-training folder has its own Python environment; installing CUDA-enabled PyTorch there does not automatically change the backend environment.

## 6. Run the Flutter web app on the computer

Open a **second** VS Code terminal. From the project root, run:

```powershell
Set-Location frontend
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Keep both the backend and Flutter terminals running. Flutter opens Chrome. Stop a running process by pressing **Ctrl+C in that terminal**; closing Chrome by itself does not stop the backend.

If Flutter reports that it cannot delete files under `frontend\build`, first stop other Flutter runs and close their Chrome windows, then run `flutter clean` from `frontend`, `flutter pub get`, and retry. If the problem continues in a OneDrive-synced folder, move the project to a local folder such as `C:\dev\MindFood_Caraga_Phase5`. Do not delete the Android SDK or NDK unless Flutter's error names one exact version directory.

## 7. Open the web app on a phone over the same Wi-Fi

No app needs to be installed on the phone for this option. Both devices must be on the same Wi-Fi network.

1. On the computer, run `ipconfig` and note the Wi-Fi adapter's IPv4 address, for example `192.168.1.9`. Use your current address; it can change.
2. In `.env`, add the phone's web origin to `CORS_ORIGINS`, keeping the existing entries. Example:

   ```env
   CORS_ORIGINS=http://localhost:3000,http://127.0.0.1:3000,http://localhost:5000,http://127.0.0.1:5000,http://192.168.1.9:3000
   ```

3. Stop the backend with **Ctrl+C** and restart it from the `backend` folder so it reads the updated `.env`:

   ```powershell
   uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

4. In a second terminal, start Flutter's web server. Replace the sample IP with your computer's current IPv4 address:

   ```powershell
   Set-Location frontend
   flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000 --dart-define=API_BASE_URL=http://192.168.1.9:8000
   ```

5. On the phone, open `http://192.168.1.9:3000` in Chrome or Safari.

If the page does not open, confirm both devices are on the same Wi-Fi and permit ports 3000 and 8000 through Windows Firewall for **Private** networks. If the page opens but requests fail, check the CORS origin and make sure the backend uses `--host 0.0.0.0`. Do not expose this development server to the public internet.

## 8. Install a debug Android app on a phone

This creates a debug APK that you can install as an app. Flutter is not required on the phone. Android Studio/SDK is required on the computer, and the phone must be able to reach the computer's backend over Wi-Fi.

1. Keep the phone and computer on the same Wi-Fi and note the computer's current IPv4 address with `ipconfig`.
2. Start the backend from a terminal in `backend`:

   ```powershell
   uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

3. In another terminal, build the APK. Replace the sample IP with the computer's address:

   ```powershell
   Set-Location frontend
   flutter pub get
   flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.21:8000
   ```

4. The APK will be at `frontend\build\app\outputs\flutter-apk\app-debug.apk`. Transfer it to the phone using a method you trust, tap the file, and follow Android's installation prompts.
5. Keep the backend running. If the app cannot connect, check that the IP is current and allow port 8000 through Windows Firewall on the Private network.

The Android debug build permits local HTTP for development. A production deployment should use HTTPS and a separately configured production server.

For an Android emulator, the computer is usually reachable at `10.0.2.2`. For example:

```powershell
Set-Location frontend
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Replace `emulator-5554` with the device ID shown by `flutter devices`.

If Flutter reports a malformed NDK download, close the build and delete only the exact NDK version folder named in the error under `%LOCALAPPDATA%\Android\sdk\ndk\`. Retry so Gradle can download that version again; do not delete the entire Android SDK.

## 9. How image results work

- The backend accepts JPG/JPEG, PNG, and WebP images up to 5 MB and applies the EfficientNet-B0 ImageNet preprocessing used during training.
- The model's verified class-index map is `backend/models/class_labels.json`: `0 = Bunta'a`, `1 = Kinilaw na Isda`, `2 = Sayongsong`, and `3 = Other`.
- The default minimum match score is 0.70. A result below the threshold is returned as “not found”; it does not display delicacy details.
- A prediction of `Other` returns a plain-language no-match message and never performs a food-record lookup. For a supported target prediction at or above the threshold, the backend looks up the exact class name in the supported PostgreSQL records. Ingredients, allergens, caution text, and source references come from that record, not from the classifier.
- The image is processed in memory and is not saved by the classification route.
- A high test-set score is not a guarantee for every camera, vendor, serving, or background. The submitted training/evaluation package reports 99.26% accuracy and macro F1 on 135 held-out test images; those image files were not included with this application ZIP, so the metrics were not independently recalculated here.
- Allergen information is not a guarantee of safety. Ask the vendor about ingredients, substitutions, and cross-contact.

The separate training workspace in `backend/ml` is not required to run the app. Keep it separate if you retrain; after replacing model files, verify the class order, preprocessing, and checkpoint format together.

## 10. Run the automated checks

From a terminal in `backend`:

```powershell
uv run pytest -q
uv run ruff check app tests
```

From a separate terminal in `frontend`:

```powershell
flutter analyze
flutter test
```

The backend tests cover model loading/inference, image validation, readiness, database-gated results, exact-scope records, and low-score responses. The Flutter tests cover the responsive user interface and its existing photo-selection flow.

## API routes

- `GET /health` — API, database, and classifier readiness.
- `GET /scope` — the exact three supported class names.
- `GET /delicacies?search=<name>` — search the three supported PostgreSQL records.
- `GET /delicacies/{id}` — one supported database record and its allergen links.
- `POST /classify` — multipart field `file`; returns a database-backed `found` response, a threshold-related `not_found` response, or an actionable service error.
- `GET /docs` — interactive API documentation.

No account is required. The classifier and food records are informational and are not medical advice or a food-safety guarantee. A no-match result means the image was not verified as one of the supported delicacies.
