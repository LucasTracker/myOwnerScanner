# Design

## Context

This is a greenfield personal Android application built in **Flutter (Dart)** on a Linux development host (see `proposal.md` for motivation and `specs/` for behavioral contracts). The visual design comes from Google Stitch project **MyOwnScanner Document App UI** (`projects/12973557548228980655`), which defines 6 screens and a Material 3 token-based light/dark design system (`myOwnScanner Design System`). All document scanning, storage, and profile data remain 100% offline on a single Android device.

## Goals / Non-Goals

**Goals:**
- Keep the codebase clean, modular, and beginner-friendly in idiomatic Dart/Flutter with zero custom Kotlin/Swift code beyond standard Gradle and `AndroidManifest.xml` configuration.
- Map the Stitch `myOwnScanner Design System` color, typography, shape, spacing, and motion tokens 1:1 into Flutter Material 3 `ThemeData` (both Light and Dark modes).
- Guarantee offline reliability by making app-private storage + SQLite the single source of truth, treating external Android folder exports as additive copies.
- Deliver pro-grade document edge detection, perspective flattening, enhancement filters, and batch scanning via Google ML Kit Document Scanner while preserving the custom Stitch **Confirm PDF** and library experience.

**Non-Goals:**
- Custom camera viewfinder / OpenCV live edge-detection pipeline (deferred; Option A uses Google ML Kit's native scanner UI).
- Multi-user authentication, cloud sync, or remote APIs.
- iOS build configuration, OCR text extraction, or folder/tag hierarchies (deferred to v2).

## Decisions

### 1. Feature-First Flutter Architecture & State Management
- **Decision:** Organize `lib/` by feature with a lightweight shared `core/` layer, using `provider` (`ChangeNotifier`) for state management and `go_router` for navigation.
- **Directory layout:**
  ```text
  lib/
    main.dart
    app.dart
    core/
      theme/        # Stitch Light/Dark ColorScheme, TextTheme, spacing/radius/motion tokens
      storage/      # SQLite database helper, file archive manager, SAF export service, prefs
      router/       # go_router routes (intro, splash, home, viewer, confirm-pdf, profile)
    features/
      onboarding/   # Intro Hero Sheet + Loading Library Splash
      library/      # Documents Clean Feed ("All Scans"), Empty Scans Editorial, Bottom Dock nav
      scan/         # ML Kit scanner launcher + Confirm PDF review/rename/save screen
      viewer/       # Minimalist PDF Viewer (render, share, export, rename, delete)
      profile/      # Profile Editorial (local name/avatar, archived count, theme, export folder)
  ```
- **Rationale:** `provider` + `ChangeNotifier` avoids code-generation (`build_runner`) overhead and is straightforward to learn for a first Dart/Flutter project while remaining cleanly testable via dependency-injected repositories.
- **Alternatives considered:**
  - *Riverpod (with codegen)* — powerful, but adds build-runner friction and steeper learning curve for a lean personal app.
  - *BLoC* — overly verbose boilerplate for 5 small local features.

### 2. Document Capture via Google ML Kit Document Scanner
- **Decision:** Use `google_mlkit_document_scanner` in `ScannerMode.base` with `DocumentFormat.jpeg`, `isGalleryImport: true`, and a generous `pageLimit` (e.g., `50`), offer non-destructive CamScanner-style filters (`Original`, `Magic`, `Grayscale`, `B&W`) via `DocumentEnhancer` on **Confirm PDF**, and assemble the multi-page PDF locally in pure Dart (`package:pdf`, `HighResPdfBuilder`) directly from full-resolution cropped JPEG bytes (A4-width `595.28 pt` proportional pages preserving ~300+ DPI).
- **Why `ScannerMode.base` + custom filters instead of `ScannerMode.full` + ML Kit PDF:** On-device testing showed two ML Kit issues on printed book pages: (1) ML Kit's built-in `DocumentFormat.pdf` downscales a `2615x3250` (689 KB) scan down to `1609x2000` (295 KB), and (2) `ScannerMode.full`'s aggressive ML stain/shadow cleaner erodes faint light-gray monospace code text into broken blobs. Using `ScannerMode.base` gives raw, razor-sharp perspective-corrected camera captures, and `DocumentEnhancer` lets the user optionally apply white-balanced sharpening without wiping out thin text.
- **Flow:**
  ```text
  [Scan tab / Capture CTA]
       |
       v (ensure CAMERA permission via permission_handler)
  [Google ML Kit Document Scanner (Android Play Services)]
       |  auto edge-lock, perspective crop, filters, single or batch
       v returns DocumentScanningResult (pdf URI + pageCount + images)
  [Confirm PDF screen (Stitch UI)]
       |  preview page 1, page count / "300 DPI" badge, editable File Title
       |  [Rescan] -> relaunch ML Kit
       |  [Export Page / Save PDF] -> copy PDF to archive + generate thumbnail + SQLite insert
       |                              + optional SAF folder copy
       v
  [Documents Feed ("All Scans")]
  ```
- **Thumbnail strategy:** If ML Kit returns page image paths (`result.images`), copy/resize page 1 as the document thumbnail; otherwise render page 1 of `result.pdf` via `pdfx` (Android's native `PdfRenderer`) and write it to `thumb.jpg` in the document's archive directory.
- **Rationale:** Gives CamScanner-quality capture and cleanup in ~20 lines of Dart without maintaining C++/OpenCV bindings.
- **Alternatives considered:**
  - *Custom `camera` + `opencv_dart`* — matches the Stitch corner-bracket camera screen pixel-for-pixel, but introduces heavy computer-vision tuning and native FFI complexity.

### 3. Local Storage Model & Android Scoped Storage (SAF)
- **Decision:**
  - **SQLite (`sqflite`)** at `<appData>/myownscanner.db` stores document metadata:
    ```sql
    CREATE TABLE documents (
      id TEXT PRIMARY KEY,
      title TEXT NOT NULL,
      pdf_path TEXT NOT NULL,
      thumbnail_path TEXT,
      page_count INTEGER NOT NULL DEFAULT 1,
      created_at INTEGER NOT NULL,
      updated_at INTEGER NOT NULL,
      exported_uri TEXT
    );
    ```
  - **App-private files (`path_provider`):** `<appDocuments>/scans/<id>/document.pdf` and `<appDocuments>/scans/<id>/thumb.jpg`. Deleting a document removes both the SQLite row and its `<id>/` directory.
  - **Optional External Export Folder (Android SAF):** Use `saf_util` + `saf_stream` (Android `ACTION_OPEN_DOCUMENT_TREE` with persisted URI permissions) so the user can choose a folder (e.g., `Documents/myOwnScanner`) on Intro or Profile without legacy `WRITE_EXTERNAL_STORAGE` permissions. Every save writes internally first, then performs a best-effort copy to the SAF tree URI if configured.
  - **User preferences (`shared_preferences`):** `onboarding_completed`, `theme_mode` (`light` | `dark` | `system`), `profile_name`, `profile_avatar_path`, `export_folder_uri`, and `export_folder_label`.
- **Rationale:** Works cleanly on Android 10–15 Scoped Storage without Play Store/system permission rejections, never loses a scan if an external folder is moved, and prepares SQLite cleanly for v2 search/OCR/tags.
- **Alternatives considered:**
  - *External storage as primary source of truth* — fragile under Android Scoped Storage and prone to broken URIs if the user edits files externally.
  - *JSON flat file instead of SQLite* — simpler initially, but worse for atomic updates, sorting, and future v2 querying.

### 4. PDF Viewing, Sharing, and Profile Avatar
- **Decision:**
  - **PDF Rendering:** `pdfx` (backed by Android's native `PdfRenderer` + `photo_view`) for fast, pinch-zoomable multi-page PDF viewing and fallback thumbnail rendering on Android without requiring Linux native-asset `clang` hooks or shipping a large PDFium binary.
  - **Sharing:** `share_plus` (`Share.shareXFiles`) to pass the archived PDF cleanly via Android's FileProvider and native Share Sheet.
  - **Profile Photo:** `image_picker` (gallery pick) copied into `<appDocuments>/profile/avatar.jpg` so the photo remains readable even if removed from the system gallery.

### 5. Stitch Design System -> Flutter Material 3 Theme Mapping
- **Decision:** Translate the Stitch `myOwnScanner Design System` tokens directly into `AppTheme.light` and `AppTheme.dark` using Flutter Material 3 `ColorScheme` plus a `ThemeExtension` (`AppSemanticColors`) for `success` (`#00867B`) / `onSuccess` (`#070707`).
- **Color tokens:**
  - **Light:** `primary: #00685F`, `onPrimary: #FFFFFF`, `primaryContainer: #008378`, `onPrimaryContainer: #F4FFFC`, `secondary: #3F6560`, `secondaryContainer: #C2EBE3`, `tertiary: #924628`, `error: #BA1A1A`, `surface: #F5FAF8`, `surfaceContainerLowest: #FFFFFF`, `surfaceContainerLow: #F0F5F2`, `surfaceContainer: #EAEFED`, `surfaceContainerHigh: #E4E9E7`, `surfaceContainerHighest: #DEE4E1`, `onSurface: #171D1C`, `onSurfaceVariant: #3D4947`, `outline: #6D7A77`, `outlineVariant: #BCC9C6`.
  - **Dark:** `primary: #6BD8CB`, `onPrimary: #003732`, `primaryContainer: #29A195`, `onPrimaryContainer: #00211D`, `secondary: #A6CFC8`, `secondaryContainer: #274D48`, `tertiary: #FFB59A`, `error: #FFB4AB`, `surface: #0F1413`, `surfaceContainerLowest: #0A0F0E`, `surfaceContainerLow: #171D1C`, `surfaceContainer: #1B2120`, `surfaceContainerHigh: #262B2A`, `surfaceContainerHighest: #303635`, `onSurface: #DEE4E1`, `onSurfaceVariant: #BCC9C6`, `outline: #879391`, `outlineVariant: #3D4947`.
- **Typography (`google_fonts`):**
  - Display / Headline: `Jost` (matching the rendered Stitch screens; note that `designMd` originally listed `Alata` before the screens updated to `Jost`).
  - Title / Body / Label: `Radio Canada Big` (rendered Stitch screens; originally `Instrument Sans`).
  - Mono metrics (archived count, DPI/page badges): `Source Code Pro` (rendered Stitch screens; originally `Spline Sans Mono`).
- **Layout, Elevation, Shapes & Motion:**
  - Page margin `16px`, grid gutters `12px`–`16px`, 2-column document card grid with pure paper-white (`surfaceContainerLowest`) thumbnails framed by 1px `outlineVariant` borders rather than heavy shadows.
  - Radii: `sm: 6`, `default: 12`, `md: 16`, `lg: 20`, `xl: 24`, `pill: 9999`.
  - Motion durations: `150ms` state changes, `280ms` surface enter, `400ms` scan pulse using `Cubic(0.2, 0.0, 0.0, 1.0)`.
- **Android Gradle baseline:** `minSdk = 23`, `compileSdk = 35`, `targetSdk = 35`, Kotlin Gradle DSL with `CAMERA` permission in `AndroidManifest.xml`.

## Risks / Trade-offs

- **[Google ML Kit requires Google Play Services]** -> Standard Android devices include Play Services and automatically cache the on-device document scanner module on first launch. Mitigation: catch `PlatformException` when launching the scanner and display an actionable error message if Play Services is unavailable or still downloading the module.
- **[ML Kit camera UI differs from Stitch Edge-Lock screen]** -> Accepted trade-off for v1 to get reliable edge detection and lighting cleanup immediately; Stitch UI governs Intro, Splash, Documents Feed, Empty Scans, Confirm PDF, Document Viewer, and Profile.
- **[SAF export folder permissions can expire or folder can be deleted]** -> Internal app storage is always written first as the authoritative archive. If SAF export fails, keep the saved document intact and surface a non-blocking snackbar letting the user re-select the folder in Profile.
- **[Linux host currently lacks Flutter SDK and Android SDK/ADB]** -> Local builds require installing Flutter SDK, Java (JDK 17), and Android SDK command-line tools / platform-tools first; `tasks.md` begins with toolchain setup and `flutter doctor` verification.
- **[Google Fonts offline availability]** -> `google_fonts` downloads fonts over HTTP by default if not bundled. Mitigation: bundle the `.ttf` font assets (`Jost`, `Radio Canada Big`, `Source Code Pro`) under `assets/fonts/` and declare them in `pubspec.yaml` so typography renders identically even when the phone is 100% offline from first install.
