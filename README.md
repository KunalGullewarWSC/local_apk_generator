# Local APK Generator

Offline-first macOS desktop application for managing multiple Flutter client repositories and generating client-specific Android APKs locally.

## Architecture
- **Frontend**: Flutter Desktop (macOS) with GetX & `shared_component`
- **Backend**: Python FastAPI + SQLAlchemy + SQLite
- **Communication**: Localhost REST API (`127.0.0.1`)

## Setup & Execution (macOS)

### Backend
```bash
cd backend
python3 -m venv .venv
.venv/bin/pip install -r requirements.txt
.venv/bin/python -m pytest -v
```

### Frontend
```bash
cd frontend
flutter pub get
flutter run -d macos
```
