# MindFood Caraga — Flutter client

This folder contains the responsive Flutter/Dart web and mobile interface for MindFood Caraga. It connects to the FastAPI service for photo classification and PostgreSQL-backed delicacy, ingredient, source, and allergen records.

Use Flutter **3.47.0 or newer** (Dart **3.13 or newer**). For complete Windows installation, PostgreSQL setup, model readiness, phone access, and troubleshooting instructions, follow the [project setup guide](../README.md).

## Run the web app locally

Start the backend in a separate terminal first. From the project root, the backend commands are:

```powershell
Set-Location backend
uv sync --all-groups
uv run uvicorn app.main:app --reload --host 127.0.0.1 --port 8000
```

Then open a second terminal and run the Flutter web client:

```powershell
Set-Location frontend
flutter pub get
flutter run -d chrome --web-port=3000 --dart-define=API_BASE_URL=http://127.0.0.1:8000
```

Keep both terminals open. PostgreSQL must be configured and reachable for the directory and complete food details. See the main guide for same-Wi-Fi phone access and Android APK instructions.
