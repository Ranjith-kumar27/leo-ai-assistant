# Leo — AI-Powered Personal Assistant

A production-grade **Flutter** application for **Android & iOS** introducing **Leo**, an intelligent, privacy-first personal assistant combining conversational AI, task management, and note-taking in a clean, modular mobile architecture.

---

## Key Features

- **Multi-Provider AI Engine (Strategy Pattern)**
  - **Leo Local (default, offline):** Works immediately out of the box with zero API keys required. Supports natural-language task/note capture, task & note summarization, focus/deep-work blueprints, date/time awareness, and a safe recursive-descent arithmetic evaluator (no dynamic `eval`).
  - **Google Gemini:** Direct REST integration (`generateContent`) with `x-goog-api-key` header authentication (never exposed in URL query strings).
  - **OpenAI:** Direct Chat Completions REST integration (`Bearer` authentication).
- **Conversational Action Execution**
  - Say *"Add a task to submit sprint report tomorrow urgent"* or *"Save a note about Launch checklist: verify iOS signing"* and Leo automatically creates structured tasks or notes and attaches tappable action chips directly inside the chat thread.
- **Tasks & Notes Workspaces**
  - **Tasks:** Priority levels (`High` / `Medium` / `Low`), due dates with overdue detection, Leo-origin badges, `All` / `Open` / `Done` filters, swipe-to-delete, and modal creation/editing.
  - **Notes:** Pinning, tag normalization, live search across titles/content/tags, and clean modal editor.
- **Onboarding & Multi-Thread Chat History**
  - 3-slide personalized onboarding capturing user name and starting AI engine, plus full conversation thread management (new chat, switch threads, delete threads) and copy-to-clipboard.
- **Light & Dark Material 3 Design**
  - Refined obsidian-slate dark theme and cool porcelain light theme with `System` / `Dark` / `Light` toggle.
- **Security & Reliability by Design**
  - API keys encrypted on device via **iOS Keychain** & **Android Keystore** (`flutter_secure_storage`).
  - Android `android:allowBackup="false"` enabled to protect local assistant data from unintended cloud backup leaks.
  - Automatic secret/token redaction inside [`AppLogger`](lib/core/logging/app_logger.dart) and HTTP error mapping.
  - Bounded exponential backoff retries for transient `429`/`5xx`/network errors in [`ApiClient`](lib/core/network/api_client.dart).
  - Stale async response protection inside [`ChatController`](lib/features/chat/presentation/controllers/chat_controller.dart) using request sequence tokens.
  - Optimistic UI state updates with automatic rollback on persistence failure.

---

## Architecture

Leo follows **Clean Architecture** organized **feature-first** with strict separation between `domain`, `data`, and `presentation` layers:

```text
lib/
├── main.dart                     # Zone-guarded bootstrap & DI overrides
├── app.dart                      # MaterialApp.router & reactive theme mode
├── di/
│   └── providers.dart            # Riverpod 3 dependency injection graph
├── core/
│   ├── config/                   # --dart-define environment config (dev/staging/prod)
│   ├── constants/                # Design tokens, storage keys, limits, prompts
│   ├── errors/                   # Sealed AppException & domain Failure hierarchies
│   ├── logging/                  # Structured logger with secret redaction
│   ├── network/                  # ApiClient (timeouts, retries, backoff, error map)
│   ├── result/                   # Functional sealed Result<T> (Success / Err)
│   ├── router/                   # GoRouter with onboarding guard & stateful shell
│   ├── security/                 # SecretStore (iOS Keychain / Android Keystore)
│   ├── storage/                  # LocalStorage (SharedPreferences + safe JSON)
│   ├── theme/                    # Material 3 colors, typography, light/dark themes
│   └── utils/                    # DateFormatter & injectable UUID IdGenerator
└── features/
    ├── onboarding/               # 3-step intro & personalization flow
    ├── home/                     # Persistent bottom-navigation shell
    ├── chat/                     # Conversations, Leo Local/Gemini/OpenAI, intent parser
    ├── tasks/                    # Task CRUD, filtering, priority sorting
    ├── notes/                    # Note CRUD, pinning, tagging, search
    └── settings/                 # Profile, provider selection, encrypted API keys, theme
```

### Tech Stack

| Layer | Choice |
| :--- | :--- |
| **Framework** | Flutter `3.50+` (Dart `3.14+`), Android & iOS |
| **State Management & DI** | `flutter_riverpod` 3.x (`Notifier` / `NotifierProvider`) |
| **Navigation** | `go_router` 18.x (`StatefulShellRoute.indexedStack` + `refreshListenable`) |
| **UI System** | `material_ui` (Material 3) |
| **Networking** | `http` wrapped by resilient `ApiClient` |
| **Local Storage** | `shared_preferences` behind `LocalStorage` interface |
| **Secure Storage** | `flutter_secure_storage` behind `SecretStore` interface |
| **Equality & Utils** | `equatable`, `intl`, `uuid` |
| **Testing** | `flutter_test`, `mocktail` |

---

## Getting Started

### Prerequisites

- **Flutter SDK** `3.50.0` or newer (Dart `3.14+`)
- **Android Studio / Android SDK** (API 24+ / target API 35+) for Android builds
- **Xcode** (macOS only) with CocoaPods for iOS builds

### 1. Clone & Install Dependencies

```bash
git clone https://github.com/Ranjith-kumar27/leo-ai-assistant.git
cd leo-ai-assistant
flutter pub get
```

### 2. Run on Android or iOS

```bash
# Default (Leo Local offline mode — no API key needed)
flutter run

# Optional: pass compile-time environment config or keys
flutter run \
  --dart-define=APP_ENV=dev \
  --dart-define=GEMINI_API_KEY=your_gemini_key \
  --dart-define=OPENAI_API_KEY=your_openai_key
```

> **Security Tip:** Never commit API keys to Git. Enter keys at runtime in **Settings → Encrypted API Keys**, or supply them locally via `--dart-define` / `--dart-define-from-file` (excluded by `.gitignore`).

### 3. Supported `--dart-define` Flags

| Flag | Default | Description |
| :--- | :--- | :--- |
| `APP_ENV` | `dev` | Environment flavor (`dev`, `staging`, `prod`) |
| `GEMINI_API_KEY` | `""` | Optional default Gemini API key fallback |
| `GEMINI_MODEL` | `gemini-2.0-flash` | Default Gemini model |
| `GEMINI_BASE_URL` | `https://generativelanguage.googleapis.com/v1beta` | Gemini API base URL |
| `OPENAI_API_KEY` | `""` | Optional default OpenAI API key fallback |
| `OPENAI_MODEL` | `gpt-4o-mini` | Default OpenAI model |
| `OPENAI_BASE_URL` | `https://api.openai.com/v1` | OpenAI API base URL |

---

## Quality Checks & Testing

```bash
# Check formatting
dart format --output=none --set-exit-if-changed lib test

# Strict static analysis (strict-casts, strict-inference, strict-raw-types)
flutter analyze --fatal-infos

# Run unit, integration, and widget tests
flutter test --coverage
```

### Building Release Artifacts

```bash
# Android APK / App Bundle
flutter build apk --release --dart-define=APP_ENV=prod
flutter build appbundle --release --dart-define=APP_ENV=prod

# iOS (requires macOS + Xcode signing)
flutter build ipa --release --dart-define=APP_ENV=prod
```

---

## CI/CD

GitHub Actions ([`.github/workflows/ci.yml`](.github/workflows/ci.yml)) automatically runs on every push and pull request:

1. `dart format --output=none --set-exit-if-changed lib test`
2. `flutter analyze --fatal-infos`
3. `flutter test --coverage`
4. `flutter build apk --debug`

---

## Roadmap

- [x] Streaming token-by-token responses for Gemini & OpenAI (with Settings toggle)
- [x] Localization (`ARB` / `flutter_localizations` — English, Hindi, Spanish)
- [x] Voice input (speech-to-text) & spoken replies (text-to-speech)
- [x] Local push notifications for task due-date reminders
- [x] Opt-in encrypted backup & cloud sync (client-side AES-256-GCM + Firebase Auth/Firestore REST adapter; pass `FIREBASE_PROJECT_ID` and `FIREBASE_API_KEY` via `--dart-define` to enable cloud sync)

---

## Optional Firebase Encrypted Cloud Sync

No custom backend server is required. Leo encrypts tasks, notes, and chat history on device with **PBKDF2-HMAC-SHA256 + AES-256-GCM** before uploading only the ciphertext envelope to `users/{uid}/leo_sync/snapshot` in Cloud Firestore (API keys and passphrases are never uploaded).

Pass your Firebase project credentials at build time:

```bash
flutter build apk --release \
  --dart-define=APP_ENV=prod \
  --dart-define=FIREBASE_PROJECT_ID=your-project-id \
  --dart-define=FIREBASE_API_KEY=your-firebase-web-api-key
```

Recommended Firestore security rules:

```text
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /users/{uid}/leo_sync/{docId} {
      allow read, write: if request.auth != null && request.auth.uid == uid;
    }
  }
}
```

---

## Release Signing (Android)

Release builds in [`android/app/build.gradle.kts`](android/app/build.gradle.kts) automatically load signing credentials from `android/key.properties` (git-ignored) or from environment variables (`LEO_KEYSTORE_PATH`, `LEO_KEYSTORE_PASSWORD`, `LEO_KEY_ALIAS`, `LEO_KEY_PASSWORD`), falling back to debug signing for unsigned local/CI builds.

---

## License

This project is licensed under the MIT License — see the [LICENSE](LICENSE) file for details.
