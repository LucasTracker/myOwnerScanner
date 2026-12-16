# Tasks

## 1. Environment & Flutter Project Bootstrap

- [x] 1.1 Verify or install Flutter SDK, JDK 17, and Android SDK/ADB on the Linux host, and confirm `flutter doctor` reports Android toolchain readiness
- [x] 1.2 Scaffold the Android-focused Flutter project in the repository root (`flutter create --platforms=android --org com.myownscanner --project-name my_own_scanner .`) and verify `flutter analyze` exits cleanly
- [x] 1.3 Configure Android Gradle (`minSdk = 23`, `compileSdk = 35`, `targetSdk = 35`), declare `CAMERA` permission in `android/app/src/main/AndroidManifest.xml`, and add core dependencies (`provider`, `go_router`, `sqflite`, `path_provider`, `shared_preferences`, `google_mlkit_document_scanner`, `pdfrx`, `share_plus`, `permission_handler`, `saf_util`, `saf_stream`, `image_picker`, `uuid`) in `pubspec.yaml`, verifying `flutter pub get` succeeds

## 2. Stitch Material 3 Theme & Navigation Shell

- [x] 2.1 Bundle `Jost`, `Radio Canada Big`, and `Source Code Pro` font files under `assets/fonts/`, register them in `pubspec.yaml`, and implement `lib/core/theme/app_theme.dart` with the full Stitch light/dark `ColorScheme`, `AppSemanticColors` extension, typography scale, radii, spacing, and motion tokens; verify with a widget test checking both `AppTheme.light` and `AppTheme.dark` token values
- [x] 2.2 Implement `go_router` configuration (`lib/core/router/app_router.dart`) covering `/intro`, `/splash`, `/home`, `/profile`, `/confirm-pdf`, and `/viewer/:id`, plus the 3-tab Stitch bottom navigation dock (`Home`, `Scan`, `Profile`); verify navigation routing and active tab states with widget tests

## 3. Offline Storage, Preferences & SAF Export Services

- [x] 3.1 Implement `ScannedDocument` model and `DocumentDatabase` (`sqflite` `documents` table with CRUD ordered newest-first) plus `FileArchiveService` (storing `document.pdf` and `thumb.jpg` under `<appDocuments>/scans/<id>/`); verify create, list, rename, and delete (including file cleanup) with unit tests
- [x] 3.2 Implement `AppPreferencesService` (`shared_preferences` for `onboarding_completed`, `theme_mode`, `profile_name`, `profile_avatar_path`, `export_folder_uri`, `export_folder_label`) and `SafExportService` (`saf_util`/`saf_stream` tree picker and best-effort PDF copy with graceful failure reporting); verify persistence and fallback behavior with unit tests

## 4. Onboarding & Library Loading Flow

- [x] 4.1 Implement **Intro — Hero Sheet** (`lib/features/onboarding/intro_screen.dart`) matching the Stitch layout with the Camera permission card (`permission_handler`), optional Folders export card (`SafExportService`), and "Start Scanning" action; verify card status updates and skipping folder selection with widget tests
- [x] 4.2 Implement **Home — Bottom Dock** loading splash (`lib/features/onboarding/splash_screen.dart`) showing the centered brand mark, "Loading Library" heading, and sweeping progress bar while initializing storage, routing to populated feed or empty state; verify both startup routing outcomes with widget tests

## 5. Document Library Feed & Empty State

- [x] 5.1 Implement `LibraryController` (`ChangeNotifier`) and the **Documents — Clean Feed** (`lib/features/library/documents_screen.dart`) 2-column grid with pure paper-white (`surfaceContainerLowest`) 1px-bordered thumbnail cards and document titles under "All Scans"; verify newest-first rendering and card tap navigation with widget tests
- [x] 5.2 Implement **Empty Scans — Editorial** (`lib/features/library/empty_scans_screen.dart`) with "Nothing Scanned Yet" copy and the "Capture First Page" CTA, automatically switching when the archive is empty or after deleting the last document; verify empty-to-populated and populated-to-empty transitions with widget tests

## 6. Document Scanning & Confirm PDF Flow

- [x] 6.1 Implement `ScannerService` wrapping `google_mlkit_document_scanner` (`ScannerMode.full`, `DocumentFormat.pdf`, gallery import enabled) with camera permission gating and `PlatformException` error handling, plus fallback page-1 thumbnail rendering via `pdfx`; verify cancellation, permission-denied handling, and result mapping with unit tests using a mocked scanner interface
- [x] 6.2 Implement **Confirm PDF** (`lib/features/scan/confirm_pdf_screen.dart`) matching the Stitch review step (page preview, `300 DPI` / page count metadata, editable `File Title` input with timestamped default and blank-title fallback, `Rescan` action, and `Export Page` save action with saved feedback and best-effort SAF copy); verify save, empty-title fallback, rescan, and SAF-failure preservation with widget tests

## 7. Minimalist Document Viewer & Document Actions

- [x] 7.1 Implement **Document Viewer** (`lib/features/viewer/document_viewer_screen.dart`) styled with the Stitch design system using `pdfx` for pinch-zoomable single-page and multi-page viewing, page indicator, and missing-file recovery prompt; verify single-page, multi-page, and missing-file UI states with widget tests
- [x] 7.2 Add Viewer actions for Android Share Sheet (`share_plus`), Export to Folder (`SafExportService`), Rename dialog (rejecting empty/whitespace titles), and Delete confirmation dialog (removing SQLite record and files and updating archived count); verify rename validation, delete confirmation/cancel, and share invocation with widget tests

## 8. Local Profile & Appearance Preferences

- [x] 8.1 Implement **Profile — Editorial** (`lib/features/profile/profile_screen.dart`) displaying editable local display name, gallery-picked avatar (`image_picker` copied to app storage), live `Documents Archived` counter card ("Ready to export"), Light/Dark/System theme selector, and export folder selector/clear action; verify live count sync, profile editing, and theme switching across rebuilds with widget tests

## 9. Android Integration Verification

- [x] 9.1 Run `flutter analyze` and `flutter test` across the full project and verify zero analyzer errors and all unit/widget tests pass
- [x] 9.2 Build and install the debug APK on a physical Android phone (`flutter run`), and manually verify end-to-end offline operation: Intro onboarding -> ML Kit single & batch scan -> Confirm PDF save & rename -> All Scans feed -> PDF Viewer zoom/share/export/rename/delete -> Empty Scans return -> Profile avatar/name/count/Dark mode across an app restart with airplane mode enabled
