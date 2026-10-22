# MindFood Caraga — setup and run guide

This guide walks through setting up the prototype on **Windows**, loading the supplied delicacy data into PostgreSQL, running the Python API and Flutter interface, and installing a debug Android app on a phone. It assumes you have downloaded and extracted the `MindFood_Caraga` folder.

## Before you begin: what works and what is still a prototype

The five delicacy records and the allergen links supplied for this project are included in `database/data/001_seed_delicacies.sql`. The searchable directory and delicacy details can use those PostgreSQL records once you load them.

**Photo classification is not operational yet.** The trained CNN weights (`.pt`), exact class-index mapping, and model-specific inference adapter have not been supplied/connected. Uploading a photo will therefore return `MODEL_NOT_CONFIGURED`; the app must not guess a delicacy. Allergy and caution text is informational only, may not cover every vendor or preparation, and is not a guarantee of safety. Confirm ingredients and preparation with the vendor.

## 1. Extract the project and open it in VS Code

1. Extract the downloaded ZIP.
2. For Flutter development, put the folder in a normal local development directory such as `C:\dev\MindFood_Caraga`, rather than a OneDrive-synced folder. Sync/antivirus locks can sometimes prevent Flutter from replacing generated files under `build`.
3. Open Visual Studio Code.
4. Choose **File → Open Folder…** and select the extracted **`MindFood_Caraga`** folder. Select the project root, not just `frontend` or `backend`.
5. If VS Code recommends extensions, install the listed Flutter/Dart and Python extensions. You can also open `Extensions` and search for **Flutter** and **Python**.
6. Open **Terminal → New Terminal**. Commands below use PowerShell, which is the usual VS Code terminal on Windows. Open separate terminals when a step says “another terminal”; leave server terminals running.

Project outline:

```text
MindFood_Caraga/
├── frontend/       Flutter/Dart app (Web, Android, iOS source)
├── backend/        Python/FastAPI API
├── database/       PostgreSQL schema and supplied seed records
├── .env.example    safe settings template; copy to your private .env
└── .vscode/        suggested extensions and launch profiles
```

## 2. Install and verify the required tools

Install these before running the commands below:

- **Git** — [git-scm.com/download/win](https://git-scm.com/download/win)
- **Python 3.11 or newer** — [python.org/downloads/windows](https://www.python.org/downloads/windows/). In the installer, enable the option to add Python to PATH.
- **uv** — install using the Windows instructions at [docs.astral.sh/uv](https://docs.astral.sh/uv/getting-started/installation/).
- **Flutter SDK (stable)** — follow the Windows installation steps at [docs.flutter.dev/get-started/install/windows](https://docs.flutter.dev/get-started/install/windows). Add the Flutter `bin` folder to your Windows PATH, then close and reopen VS Code so it sees the updated PATH.
- **Visual Studio Code** — [code.visualstudio.com](https://code.visualstudio.com/).
- **PostgreSQL** (needed for actual directory/search data) — install for Windows from [postgresql.org/download/windows](https://www.postgresql.org/download/windows/). Remember the password you set for the PostgreSQL `postgres` account.
- **Android Studio and Android SDK** (only needed to build an Android APK) — install Android Studio from [developer.android.com/studio](https://developer.android.com/studio). In its SDK Manager, install Android SDK Platform-Tools and an Android SDK platform. Flutter may also request a particular Android SDK/NDK version during the first build; allow it to download the requested components.

Open a new VS Code terminal and verify the command-line tools:

```powershell
git --version
python --version
uv --version
flutter --version
flutter doctor -v
```

If `flutter` is not recognized, Flutter's `bin` directory is not on PATH (or VS Code has not been restarted since PATH changed). If `flutter doctor -v` reports Android toolchain problems, open Android Studio, finish its first-run SDK setup, then run:

```powershell
flutter doctor --android-licenses
flutter doctor -v
```

Accept the Android SDK license prompts. You can still run the Web app without Android Studio; Android Studio is required for building an APK.

## 3. Create your private local settings file

In the VS Code terminal, make sure the current directory is the project root (`MindFood_Caraga`), then copy the example settings:

```powershell
Copy-Item .env.example .env
```

Open `.env` in VS Code. This file is local and ignored by Git; **do not share or commit it**. At first, you can leave `DATABASE_URL=` blank. The API will start without a database, but the directory will not return database records.

To use a local PostgreSQL database, you will add a connection string in Step 4. Keep the current CORS default for computer-only development. For phone-browser access, Step 7 explains the additional origin you need.

## 4. Create the PostgreSQL database and load the supplied data

Do this if you want the **Caraga Delicacies** directory and detail pages to show the five provided records. The trained image classifier is separate and remains unconfigured.

### 4.1 Create an empty database

Open your Windows Start menu, search for SQL Shell (psql), and open it.
Press Enter 3 times on your keyboard to accept the default settings for Server, Database, Port, and Username.

When it asks for your Password, type the password you created when you installed PostgreSQL and press Enter. (Note: The screen won't show the letters as you type, this is normal!)

Once you see postgres=#, copy and paste this command and press Enter:
CREATE DATABASE mindfood;

Type \q and press Enter to close the program. You are done with the database setup!

### 4.2 Set the API's database connection

Open the project's `.env` file and set `DATABASE_URL`. Replace `YOUR_POSTGRES_PASSWORD` with your actual local PostgreSQL password:

```env
DATABASE_URL=postgresql://postgres:admin@localhost:5432/mindfood
```

### 4.3 Apply the schema, then the records

Open VS Code and open your project terminal (ensure you are in the main project folder).

Copy and paste this first command, press Enter, and type your PostgreSQL password when asked. This creates the blank tables:
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/migrations/001_initial_schema.sql
or
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/migrations/001_initial_schema.sql   

Copy and paste this second command, press Enter, and type your password again. This loads the 5 food delicacies (like Kinilaw na Isda and Palagsing) and their allergen data into those tables:
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql
or
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -v ON_ERROR_STOP=1 -f database/data/001_seed_delicacies.sql

To make sure everything loaded correctly, copy and paste these verification commands into your terminal:

Check 1: To confirm the 5 delicacy names were successfully saved, run this:
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT name FROM delicacies ORDER BY name;"
or
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT name FROM delicacies ORDER BY name;"

Check 2: To see the table linking the foods to their allergens (like Shellfish, Peanuts, Milk, Fish, and Soy), run this:
"C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT d.name, a.name AS allergen, da.presence, da.notes FROM delicacy_allergens da JOIN delicacies d ON d.id = da.delicacy_id JOIN allergens a ON a.id = da.allergen_id ORDER BY d.name, a.name;"
or
& "C:\Program Files\PostgreSQL\18\bin\psql.exe" -h localhost -p 5432 -U postgres -d mindfood -c "SELECT d.name, a.name AS allergen, da.presence, da.notes FROM delicacy_allergens da JOIN delicacies d ON d.id = da.delicacy_id JOIN allergens a ON a.id = da.allergen_id ORDER BY d.name, a.name;"

## 5. Install backend dependencies and start the API

In VS Code, open a new terminal at the project root. Run:

```powershell
cd backend
uv sync --all-groups (if not working try this first before that: $env:Path += ";$env:USERPROFILE\.local\bin")
uv run uvicorn app.main:app --reload --host 127.0.0.1 --port 8000

if it does not work try this:
uv run uvicorn app.main:app --reload --reload-dir app --host 127.0.0.1 --port 8000
```

Wait until Uvicorn reports that it is running. Leave this terminal open while using the app. Check these addresses in your computer browser:

- API health: `http://127.0.0.1:8000/health`
- Interactive API documentation: `http://127.0.0.1:8000/docs`

If you set `DATABASE_URL` and loaded the schema/data, the health response should report database readiness and directory data can be queried. Otherwise, a database-not-configured or unavailable status is expected. If you change `.env`, stop the API with **Ctrl+C** and start it again so it reloads the settings.

## 6. Run the Flutter app in Chrome on your computer

Open a **second** VS Code terminal. From the project root, run:

```powershell
cd frontend
flutter clean
rmdir /s /q build
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Flutter opens Chrome on your computer. Keep both terminals running. Stop the Flutter session with **Ctrl+C** when finished. The Flutter browser app calls the API on your computer at `127.0.0.1:8000`.

If Flutter reports it cannot delete files under `frontend\build`, stop any other Flutter run, close its Chrome window, run `flutter clean` from `frontend`, then run `flutter pub get` and retry. If the project is in OneDrive and the error returns, move/extract it to a local folder such as `C:\dev\MindFood_Caraga`.

## 7. Open the Web app in your phone's browser (same Wi-Fi)

This option needs no app installation. The phone and computer must be on the same Wi-Fi, and Windows Firewall must allow the backend and Flutter development server on a **Private** network.

1. On the computer, run `ipconfig` and find the Wi-Fi adapter's IPv4 address (for example, `192.168.1.9`). Use your current address; it may change when you reconnect to Wi-Fi.
2. Edit `.env` and add your computer's address to `CORS_ORIGINS`. Keep the existing entries and append the phone-browser origin. For example:

   ```env
   CORS_ORIGINS=http://localhost:3000,http://127.0.0.1:3000,http://localhost:5000,http://127.0.0.1:5000,http://192.168.1.9:3000
   ```

3. Stop the API with **Ctrl+C**, then restart it so the new CORS setting is read. This time bind the server to the local network interface:

   ```powershell
   cd backend
   uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
   ```

4. In another terminal, run Flutter's Web server with the same computer IP in the API URL:

   ```powershell
   cd frontend
   flutter run -d web-server --web-hostname 0.0.0.0 --web-port 3000 --dart-define=API_BASE_URL=http://192.168.1.9:8000
   ```

5. On the phone, open `http://192.168.1.9:3000` in Chrome or Safari. Replace `192.168.1.9` in both commands and the URL with the IPv4 address you found in Step 1.

If the page does not open, verify both devices are on the same Wi-Fi, allow ports `3000` and `8000` on Windows Firewall for Private networks, and check whether your router has client/AP isolation enabled. If the page opens but API requests fail, recheck the `CORS_ORIGINS` entry and confirm the backend is running with `--host 0.0.0.0`.

## 8. Install and open the app on an Android phone

This produces a debug APK you can install as an app. You do **not** install Flutter on the phone. You need Android Studio/SDK on the computer to build it, and the phone must be able to reach the computer's API over Wi-Fi.

1. Keep the phone and computer on the same Wi-Fi. Find the computer's current IPv4 address using `ipconfig` (the previous example address was `192.168.1.9`).
2. In a VS Code terminal at the project root, start the backend with network access:

   ```powershell
   cd backend
   uv run uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

   if it does not work try this:
   uv run uvicorn app.main:app --reload --reload-dir app --host 0.0.0.0 --port 8000
   ```

3. Open another terminal and build the debug APK. Change the example IP to the computer's current address:

   ```powershell
   cd frontend
   flutter pub get
   flutter build apk --debug --dart-define=API_BASE_URL=http://192.168.1.9:8000
   ```

4. Find the APK at:

   ```text
   frontend\build\app\outputs\flutter-apk\app-debug.apk
   ```

5. Transfer that APK to your Android phone (for example, with a USB cable or a file-sharing method you trust). On the phone, tap the APK and follow Android's prompts to install it. Android may ask you to allow installs from the app you used to open the APK; permit that only for a file you built/trust.
6. Open **MindFood Caraga** from the phone's app list. Keep the API terminal running. If Android cannot connect, allow port `8000` through Windows Firewall on the Private network and verify the IP is still correct.

The Android app calls the API directly; browser CORS settings are not used for this native app. The included Android **debug** configuration permits local HTTP for development. Do not expose this development API to the public Internet. A production app/API should use HTTPS and a separately configured production deployment.

### Android emulator instead of a physical phone

Start the backend on the computer. In an Android emulator, the computer is reachable at `10.0.2.2`, so run:

```powershell
cd frontend
flutter run -d emulator-5554 --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

Replace `emulator-5554` with the device ID shown by `flutter devices`.

### If the Android build fails on NDK download

If Flutter reports a malformed/incomplete Android NDK download, close the build and delete only the exact NDK version directory named in Flutter's error message under `%LOCALAPPDATA%\Android\sdk\ndk\`. Retry the build so Gradle can download that version again. Do not delete the entire Android SDK. If it fails again, keep the first error lines above `Gradle task assembleDebug failed` for diagnosis.

## 9. Add your trained model and training files later

The current photo classifier is an explicit placeholder. When the trained model is ready:

1. Put the approved weights in `backend/models/` (for example, `your_model.pt`). The repository ignores large model files by default.
2. Provide `backend/models/class_labels.json` with the exact index-to-label mapping used in training. Do not infer class order from the five names.
3. Implement the model-specific loader, preprocessing, and inference adapter in `backend/app/services/classifier.py` for the actual model architecture.
4. Confirm each returned class name exactly matches a `delicacies.name` record before the API returns a complete found result.
5. Set `MODEL_PATH`, `MODEL_LABELS_PATH`, and `MODEL_CONFIDENCE_THRESHOLD` in `.env` according to the evaluated model. Restart the backend and test its readiness/results.
6. Put separate training files under `backend/datasets/` only after confirming their source, ownership, licensing, and privacy requirements. Bulk data and model weights are not added to Git by default.

## 10. Run the automated checks

Open separate terminals from the project root.

Backend tests and style check:

```powershell
cd backend
uv run pytest -q
uv run ruff check app tests
```

Flutter static analysis and widget tests:

```powershell
cd frontend
flutter analyze
flutter test
```

A successful `flutter analyze` reports no issues; a successful `flutter test` reports that all tests passed.

## API routes

- `GET /health` — API, database, and model readiness details.
- `GET /scope` — the five in-scope class labels (not a claim that a model is connected).
- `GET /delicacies?search=<name>` — search database records by name.
- `GET /delicacies/{id}` — one database record with its allergen links.
- `POST /classify` — upload a photo as multipart field `file`; validation works, but inference reports model-not-configured until the model adapter and weights are connected.
- `GET /docs` — interactive local API documentation.

No login is required. The app is a prototype; neither its data nor its messages are medical advice or a food-safety guarantee.
