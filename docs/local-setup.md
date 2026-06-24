# Smart Capture Platform - Local Development Setup

> 🛠️ Complete guide for setting up the development environment

---

## Table of Contents

- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Backend Setup](#backend-setup)
- [Mobile App Setup](#mobile-app-setup)
- [Running Tests](#running-tests)
- [Verification](#verification)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

### Required Software

| Software | Version | Purpose | Download |
|----------|---------|---------|----------|
| **Python** | 3.11+ | Backend runtime | [python.org](https://python.org) |
| **Flutter** | 3.16+ | Mobile development | [flutter.dev](https://flutter.dev) |
| **Git** | 2.30+ | Version control | [git-scm.com](https://git-scm.com) |
| **VS Code** | Latest | Recommended IDE | [code.visualstudio.com](https://code.visualstudio.com) |

### Optional but Recommended

| Software | Purpose | Download |
|----------|---------|----------|
| **Docker** | Containerization | [docker.com](https://docker.com) |
| **Android Studio** | Android emulator | [developer.android.com/studio](https://developer.android.com/studio) |
| **Xcode** | iOS development (macOS only) | Mac App Store |
| **Postman** | API testing | [postman.com](https://postman.com) |

---

## Quick Start

For experienced developers, run these commands:

```bash
# Clone the repository
git clone <repository-url>
cd smart_capture_platform

# Setup backend
cd services/api
python -m venv venv
source venv/bin/activate  # Windows: venv\Scripts\activate
pip install -r requirements.txt
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000

# In a new terminal, setup mobile
cd apps/mobile
flutter pub get
flutter run
```

---

## Backend Setup

### Step 1: Install Python 3.11+

**macOS (using Homebrew)**

```bash
brew install python@3.11
```

**Ubuntu/Debian**

```bash
sudo apt update
sudo apt install python3.11 python3.11-venv python3.11-dev
```

**Windows**

Download and install from [python.org](https://python.org/downloads/)

**Verify installation**

```bash
python3 --version
# or
python --version
```

### Step 2: Setup Virtual Environment

```bash
# Navigate to backend directory
cd services/api

# Create virtual environment
python -m venv venv

# Activate virtual environment
# macOS/Linux:
source venv/bin/activate

# Windows:
venv\Scripts\activate

# Verify activation (should show venv path)
which python
```

### Step 3: Install Dependencies

```bash
# Ensure you're in the virtual environment
pip install --upgrade pip

# Install requirements
pip install -r requirements.txt
```

**Expected output:**

```
Successfully installed fastapi-0.104.1 uvicorn-0.24.0 ...
```

### Step 4: Configure Environment Variables

Create a `.env` file in `services/api/`:

```bash
cd services/api
touch .env
```

Add the following content:

```env
# Application Settings
APP_NAME=Smart Capture API
APP_VERSION=1.0.0
DEBUG=true

# Server Settings
HOST=0.0.0.0
PORT=8000

# CORS Settings
CORS_ORIGINS=["*"]

# File Upload Settings
UPLOAD_DIR=uploads
MAX_FILE_SIZE=10485760
ALLOWED_EXTENSIONS=[".jpg", ".jpeg", ".png", ".gif", ".bmp", ".webp"]

# Image Processing
MAX_IMAGE_WIDTH=4096
MAX_IMAGE_HEIGHT=4096
THUMBNAIL_SIZE=300
```

### Step 5: Run the Backend Server

```bash
# From services/api directory
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

**Expected output:**

```
INFO:     Will watch for changes in these directories: ['.../services/api']
INFO:     Uvicorn running on http://0.0.0.0:8000 (Press CTRL+C to quit)
INFO:     Started reloader process [xxxxx]
INFO:     Started server process [xxxxx]
INFO:     Waiting for application startup.
INFO:     Application startup complete.
```

### Step 6: Verify Backend is Running

Open your browser or use curl:

```bash
# Health check
curl http://localhost:8000/health

# Expected response:
# {"status":"healthy","timestamp":"2024-01-15T10:30:00Z","service":"smart-capture-api","version":"1.0.0"}

# API info
curl http://localhost:8000/

# Expected response:
# {"name":"Smart Capture API","version":"1.0.0","docs":"/docs"}
```

**Interactive API Documentation:**

- Swagger UI: http://localhost:8000/docs
- ReDoc: http://localhost:8000/redoc

---

## Mobile App Setup

### Step 1: Install Flutter

**macOS (using Homebrew)**

```bash
brew install flutter
```

**Manual Installation**

1. Download Flutter SDK from [flutter.dev](https://flutter.dev/docs/get-started/install)
2. Extract to desired location (e.g., `~/development/flutter`)
3. Add to PATH:

```bash
# Add to ~/.bashrc, ~/.zshrc, or ~/.bash_profile
export PATH="$PATH:~/development/flutter/bin"
```

**Verify installation**

```bash
flutter doctor
```

**Expected output:**

```
[✓] Flutter (Channel stable, 3.16.0, ...)
[✓] Android toolchain - develop for Android devices
[✓] Xcode - develop for iOS and macOS
[✓] Chrome - develop for the web
[✓] Android Studio
[✓] VS Code
```

### Step 2: Install IDE Extensions

**VS Code Extensions:**

1. **Flutter** - Dart and Flutter support
2. **Dart** - Dart language support
3. **Flutter Tree** - Widget tree visualization
4. **Awesome Flutter Snippets** - Code snippets

**Install via command line:**

```bash
code --install-extension Dart-Code.flutter
code --install-extension Dart-Code.dart-code
```

### Step 3: Get Dependencies

```bash
# Navigate to mobile app directory
cd apps/mobile

# Get Flutter dependencies
flutter pub get
```

**Expected output:**

```
Running "flutter pub get" in mobile...
Resolving dependencies...
Got dependencies!
```

### Step 4: Configure API URL

Edit `apps/mobile/lib/utils/constants.dart`:

```dart
class ApiConfig {
  // For Android emulator, use 10.0.2.2 instead of localhost
  // For iOS simulator, use localhost
  // For physical device, use your computer's IP address
  
  static const String baseUrl = 'http://localhost:8000/api/v1';
  
  // Android emulator:
  // static const String baseUrl = 'http://10.0.2.2:8000/api/v1';
  
  // Physical device (replace with your IP):
  // static const String baseUrl = 'http://192.168.1.100:8000/api/v1';
  
  // ... rest of config
}
```

### Step 5: Run the Mobile App

**Option A: Using VS Code**

1. Open `apps/mobile` folder in VS Code
2. Press `F5` or go to Run > Start Debugging
3. Select target device when prompted

**Option B: Using Command Line**

```bash
# List available devices
flutter devices

# Run on specific device
flutter run -d <device_id>

# Run on all connected devices
flutter run -d all
```

**Expected output:**

```
Launching lib/main.dart on iPhone 15 Pro in debug mode...
Running Xcode build...
Xcode build done.                                           15.2s
Syncing files to device iPhone 15 Pro...                    123ms

Flutter run key commands:
r Hot reload.
R Hot restart.
h List all available interactive commands.
d Detach (terminate "flutter run" but leave application running).
c Clear the screen.
q Quit (terminate the application on the device).
```

### Step 6: Hot Reload

While the app is running, you can make changes and press `r` in the terminal or save in VS Code to see changes instantly.

---

## Running Tests

### Backend Tests

```bash
# Navigate to backend directory
cd services/api

# Ensure virtual environment is activated
source venv/bin/activate

# Run all tests
pytest

# Run with verbose output
pytest -v

# Run specific test file
pytest tests/test_api.py
pytest tests/test_quality_engine.py

# Run with coverage report
pytest --cov=app --cov-report=html

# Run tests matching a pattern
pytest -k "test_create_document"
```

**Expected output:**

```
============================= test session starts ==============================
platform darwin -- Python 3.11.0
rootdir: .../services/api
collected 45 items

tests/test_api.py ..............................................       [ 88%]
tests/test_quality_engine.py .....                                      [100%]

============================== 45 passed in 2.34s ==============================
```

### Mobile Tests

```bash
# Navigate to mobile directory
cd apps/mobile

# Run all tests
flutter test

# Run with coverage
flutter test --coverage

# Run specific test file
flutter test test/widget_test.dart

# Run tests matching a pattern
flutter test --name "Counter"
```

**Expected output:**

```
00:00 +0: Counter increments smoke test
00:01 +1: All tests passed!
```

---

## Verification

### Backend Verification Checklist

| Check | Command | Expected Result |
|-------|---------|-----------------|
| Server running | `curl http://localhost:8000/health` | `{"status":"healthy"}` |
| API docs | Open browser to `http://localhost:8000/docs` | Swagger UI loads |
| Image upload | Use Postman or curl to POST to `/api/v1/images/upload` | Returns image ID |
| Document creation | POST to `/documents` | Returns document with ITSE- ID |
| Tests pass | `pytest` | All tests pass |

### Mobile Verification Checklist

| Check | Steps | Expected Result |
|-------|-------|-----------------|
| App launches | `flutter run` | App opens on device |
| Camera works | Navigate to capture screen | Camera preview visible |
| API connection | Check network tab or logs | Successful API calls |
| Document creation | Create new document | Document appears in list |
| Image capture | Capture a page | Image saved and uploaded |

### End-to-End Test

1. **Start the backend:**
   ```bash
   cd services/api
   uvicorn app.main:app --reload
   ```

2. **Start the mobile app:**
   ```bash
   cd apps/mobile
   flutter run
   ```

3. **Test the flow:**
   - Create a new document
   - Capture a page
   - Review the captured page
   - Submit the document

4. **Verify in backend:**
   ```bash
   curl http://localhost:8000/documents/ITSE-2024-000001
   ```

---

## Troubleshooting

### Backend Issues

#### Issue: `ModuleNotFoundError: No module named 'app'`

**Cause:** Running from wrong directory or virtual environment not activated

**Solution:**

```bash
# Ensure you're in services/api directory
cd services/api

# Activate virtual environment
source venv/bin/activate

# Run with correct module path
python -m uvicorn app.main:app --reload
```

#### Issue: `ImportError: libGL.so.1: cannot open shared object file`

**Cause:** OpenCV dependencies missing on Linux

**Solution:**

```bash
# Ubuntu/Debian
sudo apt-get install libgl1-mesa-glx

# CentOS/RHEL
sudo yum install mesa-libGL
```

#### Issue: Port 8000 already in use

**Solution:**

```bash
# Find process using port 8000
lsof -i :8000

# Kill the process
kill -9 <PID>

# Or use a different port
uvicorn app.main:app --reload --port 8001
```

#### Issue: Tests fail with `cv2` import error

**Cause:** OpenCV not installed in virtual environment

**Solution:**

```bash
# Activate virtual environment
source venv/bin/activate

# Install opencv-python
pip install opencv-python-headless

# Or reinstall all requirements
pip install -r requirements.txt
```

### Mobile Issues

#### Issue: `flutter doctor` shows Android toolchain issues

**Solution:**

```bash
# Accept Android licenses
flutter doctor --android-licenses

# Install Android SDK command line tools from Android Studio
# SDK Manager > SDK Tools > Android SDK Command-line Tools
```

#### Issue: App can't connect to backend

**Cause:** Wrong API URL in constants

**Solution:**

```dart
// For Android emulator, use 10.0.2.2
static const String baseUrl = 'http://10.0.2.2:8000/api/v1';

// For physical device, use your computer's IP
// Find your IP: ifconfig (macOS/Linux) or ipconfig (Windows)
static const String baseUrl = 'http://192.168.1.100:8000/api/v1';
```

#### Issue: Camera permission denied

**Solution:**

Add to `android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.CAMERA" />
<uses-permission android:name="android.permission.INTERNET" />
```

Add to `ios/Runner/Info.plist`:

```xml
<key>NSCameraUsageDescription</key>
<string>This app needs camera access to capture documents</string>
```

#### Issue: Build fails with CocoaPods error (iOS)

**Solution:**

```bash
cd ios
pod install --repo-update
cd ..
flutter clean
flutter pub get
flutter run
```

#### Issue: Hot reload not working

**Solution:**

```bash
# Stop the app
# Run with hot reload explicitly enabled
flutter run --hot

# Or use IDE's hot reload button
```

### Common Issues

#### Issue: CORS errors in mobile app

**Cause:** Backend not allowing cross-origin requests

**Solution:**

Check `app/main.py` CORS configuration:

```python
app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],  # Or specific origins
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)
```

#### Issue: Large image uploads fail

**Cause:** File size exceeds limit

**Solution:**

Increase limit in `.env`:

```env
MAX_FILE_SIZE=20971520  # 20MB
```

Or compress images before upload in mobile app.

---

## Development Workflow

### Daily Development

```bash
# Terminal 1: Backend
cd services/api
source venv/bin/activate
uvicorn app.main:app --reload

# Terminal 2: Mobile
cd apps/mobile
flutter run

# Terminal 3: Tests (optional)
cd services/api
pytest -f  # Watch mode
```

### Before Committing

```bash
# Run backend tests
cd services/api
pytest

# Run mobile tests
cd apps/mobile
flutter test

# Format code
flutter format lib/

# Analyze code
flutter analyze
```

---

## Useful Commands Reference

### Backend

| Command | Description |
|---------|-------------|
| `uvicorn app.main:app --reload` | Start development server |
| `pytest` | Run all tests |
| `pytest -v` | Run tests with verbose output |
| `pytest --cov=app` | Run tests with coverage |
| `pip list` | List installed packages |
| `pip freeze > requirements.txt` | Update requirements |

### Mobile

| Command | Description |
|---------|-------------|
| `flutter run` | Run app on connected device |
| `flutter run -d all` | Run on all devices |
| `flutter test` | Run all tests |
| `flutter analyze` | Analyze code |
| `flutter format lib/` | Format code |
| `flutter clean` | Clean build artifacts |
| `flutter pub get` | Get dependencies |
| `flutter pub upgrade` | Upgrade dependencies |
| `flutter doctor` | Check environment |
| `flutter devices` | List available devices |

---

## Getting Help

If you encounter issues not covered here:

1. Check the [API documentation](http://localhost:8000/docs) for endpoint details
2. Review [Architecture documentation](architecture.md) for system understanding
3. Check [API Contracts](api-contracts.md) for request/response formats
4. File an issue with:
   - Error message
   - Steps to reproduce
   - Environment details (OS, versions)

---

*Happy coding! 🚀*
