# Changelog

## [0.6.0] - Phase 6: Finalization & Packaging
- Added `ApplicationSetting` SQLite model and `/api/settings` endpoints (`GET`, `PUT`, `restore-defaults`, `backup-db`).
- Added backend unit tests for settings CRUD and restore defaults.
- Verified full backend test suite (6/6 passing), Flutter static analysis, widget tests, and macOS desktop build.

## [0.5.0] - Phase 5: Build History & File Management
- Added `/api/files/open-folder`, `/api/files/reveal-apk`, and `/api/files/delete-apk` endpoints with strict APK output directory path validation.
- Added `BuildHistoryScreen` and `BuildHistoryController` with status/mode filters, log viewer dialog, reveal/copy APK path, and safe record deletion.
- Added backend unit tests for file path restrictions.

## [0.4.0] - Phase 4: APK Generation
- Added `BuildHistory` and `BuildLog` SQLite models, Pydantic schemas, and `/api/builds` endpoints (`start`, `list`, `status`, `logs`, `cancel`, `delete`).
- Implemented async subprocess build service using argument lists only, with repository locking, live log streaming, stage tracking, cancellation, and safe APK output copying.
- Added `ApkGenerationScreen` and `ApkGenerationController` with build configuration, live terminal output, indeterminate progress, and Finder/path actions.

## [0.3.0] - Phase 3: Environment Management
- Added macOS environment detection service for Flutter SDK, Dart SDK, Android SDK, and Java/JDK.
- Added `/api/environment/status`, `/api/environment/validate`, `/api/environment/flutter-version`, and `/api/environment/android-sdk` endpoints.
- Added Settings screen with Flutter & Android Environment status and "Check Environment" action.
- Added backend unit tests for environment endpoints.

## [0.2.0] - Phase 2: Client Management
- Added `Client` SQLite model, Pydantic schemas, repository validation service, and `/api/clients` CRUD + `/api/clients/validate-repository` endpoints.
- Added Dashboard screen with summary cards, searchable client table (`SfDataGrid`), and quick actions.
- Added Add/Edit Client dialog with macOS folder picker, live repository validation, unverified draft option, and safe delete confirmation.
- Added backend unit tests for client CRUD and repository validation.

## [0.1.0] - Phase 1: Project Foundation
- Created Python FastAPI backend with SQLite database configuration and `/api/health` endpoint.
- Added `shared_component` Flutter UI package (`AppScaffold`, `AppButton`, `AppCard`, `AppTextField`, `AppDialog`, `AppLoader`, `SfDataGrid`).
- Created Flutter macOS desktop frontend with GetX architecture, desktop shell, and automatic local backend process management.
- Added `README.md` and `CHANGELOG.md`.
