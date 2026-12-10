# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project overview

This is the **Drivemond / HexaRide Driver app** — the driver-side Flutter client for a ride-sharing platform (6amTech). The Dart package name is `ride_sharing_user_app` (a legacy name shared with the sibling customer app codebase — do not confuse it with the customer/user app). It talks to a Laravel-style REST backend under `/api/driver/...` plus Pusher-based websockets for realtime trip events and location tracking.

## Commands

```bash
flutter pub get                 # install dependencies (run after any pubspec.yaml change)
flutter analyze                 # static analysis (uses analysis_options.yaml / flutter_lints)
flutter test                    # run all tests
flutter test test/widget_test.dart   # run a single test file
flutter run                     # run on a connected device/emulator
flutter build apk --release     # release Android build
flutter build ios --release     # release iOS build
```

There is only one test file (`test/widget_test.dart`) — the project has essentially no automated test coverage, so don't assume behavior is verified by tests; rely on `flutter analyze` and manual verification.

### Release build script

`get_demo_app.sh` is the maintainer's release helper: it reads the app name/version out of `lib/util/app_constants.dart`, runs `flutter pub get`, builds a release APK, renames the output to `<AppName> V<version>.apk`, and can produce a "changed files" diff zip against a hardcoded base commit for client updates. It also hardcodes base URLs, deep-link domains, and Maps API keys per build target (demo/dev/install/test/update/codecanyon). Treat it as a one-off ops script, not something to refactor casually — flags and hardcoded values at the top must be updated in place when target environments change.

## Architecture

### Feature-based layering

All app code lives under `lib/features/<feature_name>/`, each following the same layered structure:

```
features/<feature>/
  controllers/          GetX controllers (state + UI logic)
  domain/
    models/             Plain Dart data classes (fromJson/toJson)
    enums/              Feature-specific enums
    repositories/
      <feature>_repository_interface.dart   abstract contract
      <feature>_repository.dart             implementation, talks to ApiClient
    services/
      <feature>_service_interface.dart      abstract contract
      <feature>_service.dart                implementation, delegates to repository
  screens/               Full-page widgets
  widgets/               Feature-local reusable widgets
```

The call chain is strictly **Controller → Service (interface) → Repository (interface) → ApiClient**. Services mostly pass calls straight through to repositories (an indirection layer, not business logic); business/UI logic lives in controllers. When adding a new feature or endpoint, follow this same four-file pattern (interface + impl for both repository and service) rather than calling `ApiClient` directly from a controller.

Existing features: `auth`, `availability`, `chat`, `dashboard`, `face_verification`, `help_and_support`, `home`, `html`, `leaderboard`, `location`, `maintainance_mode`, `map`, `notification`, `out_of_zone`, `profile`, `realtime_location_trac`, `refer_and_earn`, `review`, `ride`, `safety_setup`, `setting`, `splash`, `trip`, `wallet`.

### Dependency injection

All dependencies (SharedPreferences, `ApiClient`, every repository/service/controller) are registered in `lib/helper/di_container.dart`'s `init()` using GetX's `Get.lazyPut`, called once from `main()` before `runApp`. When adding a new repository/service/controller, register it here in the existing Interface → Service → Repository → Controller block order — the file also loads and returns the localized language JSON maps used by `Messages`.

### State management & navigation

State management is **GetX** throughout: controllers extend `GetxController` (many also implement `GetxService` so they persist for the app's lifetime), screens are wrapped in `GetBuilder<T>` and call `update()` after mutating state (not `Obx`/reactive `.obs` patterns). Navigation uses `Get.to()`/`Get.find()` rather than named routes for most flows; `lib/helper/route_helper.dart` only defines a couple of literal routes used for deep-link/notification launch of the splash screen.

### Networking

`lib/data/api_client.dart` (`ApiClient`, a `GetxService`) wraps `package:http` with `getData`/`postData`/`putData`/`deleteData`/`postMultipartData*` helpers, attaches auth/localization/zone headers, and normalizes every response into a GetX `Response`. `lib/data/api_checker.dart` (`ApiChecker.checkApi`) is the shared place that inspects a `Response` for 401 (forces logout via `LoginHelper`) and 403 (shows the server's error message) — call it after API calls that need standard error handling instead of writing bespoke status-code checks. All API endpoint paths are string constants in `lib/util/app_constants.dart` (`AppConstants`), which also holds shared-prefs keys, ride status string constants, supported languages, and misc config (image size limits, allowed file extensions, map zoom, etc.). Add new endpoints there rather than inlining URL strings.

### Realtime layer

`lib/helper/pusher_helper.dart` (`PusherHelper`) manages a `dart_pusher_channels` websocket connection (config — host/key/port — comes from `SplashController.config`) for realtime trip-request push, chat, and connection-status; `features/realtime_location_trac/` is the separate feature for periodically pushing the driver's live GPS location to the backend/socket while online.

### App bootstrap

`lib/main.dart` initializes Firebase (Android uses a hardcoded `FirebaseOptions`; other platforms use the platform config files), fetches `cameras` (for `face_verification`), runs `di.init()`, sets up FCM background/foreground notification handling via `lib/helper/notification_helper.dart`, and initializes `flutter_downloader`. `SplashScreen` → `SplashController` then loads remote app configuration (`AppConstants.configUri`) before the rest of the app can function — most global state (maintenance mode, websocket config, ongoing-ride flags) hangs off `Get.find<SplashController>().config`.

### Localization & theming

`lib/localization/` implements GetX translations (`Messages`) fed by JSON files in `assets/language/` (English + Arabic per `AppConstants.languages`); `LocalizationController` persists the chosen locale. `lib/theme/` holds `light_theme.dart`/`dark_theme.dart`/`custom_theme_colors.dart` with `ThemeController` (backed by `SharedPreferences`) toggling between them; `lib/util/dimensions.dart`, `lib/util/styles.dart`, and `lib/util/images.dart` centralize spacing, text styles, and asset paths respectively — prefer these over hardcoded values/paths in widgets.

## Git branching convention

This repo uses `release-<major>.<minor>` branches for shipped versions and `release-<major>.<minor>-dev-<name>` personal working branches off of them (e.g. this checkout is on `release-3.4-dev-mahibul`). `client-<ticket>-<name>` branches hold one-off client customizations. `main` tracks the latest stable release.
