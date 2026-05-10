# Project Map - AI Chat Application

## [TECH_STACK]
- Framework: Flutter 3.41+ (Dart 3.5+)
- State Management: Provider ^6.1.2
- HTTP Client: http ^1.6.0
- Media: image_picker ^1.2.1, record ^6.2.0
- Permissions: permission_handler ^11.4.0
- Persistence: shared_preferences ^2.5.5
- Markdown: flutter_markdown_plus ^1.0.7

## [SYSTEM_FLOW]
1. Start -> `main` initializes `shared_preferences` & loads `ConfigState`
2. `ConfigScreen` -> Input Endpoint/API Key (pre-filled if saved) -> `ApiClient` (/health & /v1/models)
3. Success -> Navigate to `ChatScreen`
4. `ChatScreen` -> Select Model (Moved to Chat UI) & Input Message (Text/Media)
5. `ChatState` -> `ApiClient` (/v1/chat/completions) with combined media
6. Streaming Model Response -> `ChatScreen` real-time rendering (Supports Markdown)

## [ARCHITECTURE]
- `lib/core/`: Shared logic (API, Logging).
- `lib/features/config/`: Configuration setup, health checks, and model fetching. Persistent state via shared_preferences.
- `lib/features/chat/`: Chat interface, deferred media handling, streaming messages, and model selection.

## [ORPHANS & PENDING]
- [DONE] `ConfigState` implementation (Health check, Model fetching, & Persistence).
- [DONE] `ConfigScreen` UI modernized.
- [DONE] `main.dart` async initialization and wiring.
- [DONE] `ChatState` implementation (Streaming support & Deferred media).
- [DONE] `ChatScreen` UI modernized (Model selector moved to chat input area).
- [DONE] Media integration (Image/Voice).
- [DONE] Permission handling logic.
- [DONE] Markdown rendering for model messages.
- [DONE] Stop generation support (Interrupt active streaming).

## [API_INTEGRATION]
- Base URL: Configurable (e.g., https://faucet-retread-magical.ngrok-free.dev)
- Health: `/health` (GET)
- Models: `/v1/models` (GET)
- Chat Completions: `/v1/chat/completions` (POST, supports streaming)
