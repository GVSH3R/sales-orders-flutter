# Sales Orders Flutter

Flutter frontend (iOS, Android, macOS) for the Sales Orders Spring Boot API. Built with **Riverpod 3**, **go_router**, **Dio**, and **Material 3**, mirroring the clean feature-first architecture of the Angular frontend.

## Features

- **JWT Auth & Guards:** Sign in against `/api/auth/token`, persist tokens with `flutter_secure_storage`, check JWT `exp` claims on startup, and auto-logout on HTTP `401`.
- **Catalog Management:** Paginated item list, add item form, and inline price editing (surfaces `409 Conflict` on concurrent updates).
- **Sales Orders:** Create orders mixing catalog and manual lines with UUID `Idempotency-Key` retry safety, filter by date range (`dd/MM/yyyy` to API), paginate via `go_router` query params, inspect order breakdown (Subtotal, 16% IVA, Total), and soft-cancel with inline confirmation.

## Requirements

- Flutter 3.27+ / Dart 3.6+ (built and verified with Flutter 3.50 / Dart 3.14)
- Sales Orders API running on `http://localhost:8080` (`docker compose up --build`)

## Run Locally

```bash
flutter pub get

# macOS Desktop or iOS Simulator (defaults to http://localhost:8080)
flutter run -d macos
flutter run -d ios

# Android Emulator (defaults to http://10.0.2.2:8080)
flutter run -d android

# Override API URL explicitly (e.g., physical device on local Wi-Fi)
flutter run --dart-define=API_BASE_URL=http://192.168.1.50:8080
```

## Quality Checks

```bash
flutter analyze
flutter test
```

## Project Structure

```text
lib/
├── core/
│   ├── api_config.dart          # API_BASE_URL via --dart-define + Android/iOS/macOS defaults
│   ├── api_error.dart           # RFC 9457 ProblemDetail -> user-friendly messages
│   ├── auth_service.dart        # Riverpod AuthNotifier + JWT exp check
│   ├── dio_client.dart          # Dio + AuthInterceptor (Bearer header, 401 logout)
│   ├── idempotency.dart         # UUID v4 key generator
│   ├── models.dart              # PageResponse, TokenResponse, ProblemDetail
│   ├── token_storage.dart       # flutter_secure_storage with memory fallback
│   └── validators.dart          # Blank, price, and positive integer validators
├── shared/
│   ├── app_banner.dart          # Error / warning / success banner
│   ├── app_shell.dart           # Responsive top bar / bottom navigation bar
│   ├── app_theme.dart           # Material 3 theme
│   ├── currency_format.dart     # MXN currency formatting
│   └── pagination_bar.dart      # Previous / Next controls
├── features/
│   ├── login/login_screen.dart
│   ├── items/                   # item_models, items_repository, item_list_screen
│   └── orders/                  # order_models, order_request_mapper, orders_repository,
│                                # order_create_form, order_list_screen, order_detail_screen
├── app_router.dart              # go_router routes + auth redirect guards
└── main.dart                    # ProviderScope + session restore
```

## Ecosystem Repositories

- **Backend API (Spring Boot):** https://github.com/GVSH3R/sales-orders-api
- **Web Client (Angular 22):** https://github.com/GVSH3R/sales-orders-web