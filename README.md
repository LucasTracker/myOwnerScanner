# myOwnScanner

A private, 100% offline personal Android document scanner built with **Flutter (Dart)** and styled after the minimalist **myOwnScanner Design System** created in Google Stitch.

No subscriptions, no watermarks, no ads, and no cloud accounts — every scan, enhancement filter, PDF export, and metadata record stays locally on your device.

---

## Key Functionalities

### On-Device Document Scanning & Enhancement
- **Edge Lock & Perspective Flattening:** Powered by Google ML Kit Document Scanner (`ScannerMode.base`) supporting single-page capture, multi-page batch scanning (up to 50 pages), manual corner refinement, rotation, and gallery import.
- **CamScanner-Style Document Filters (`DocumentEnhancer`):**
  - **Magic (default):** Estimates the local page illumination field and divides out lighting/book-spine shadows so gray paper becomes crisp snow-white while keeping fine monospace text dark and shaded diagram boxes intact.
  - **Original:** Preserves the raw full-resolution cropped camera image with zero re-encoding.
  - **Grayscale:** Local illumination flattening with crisp sharpened monochrome output.
  - **B&W:** High-contrast black-and-white preset preserving anti-aliased strokes.
- **High-Resolution PDF Generation (`HighResPdfBuilder`):** Assembles multi-page PDFs locally in pure Dart (`package:pdf`) directly from full-resolution JPEG pages on A4-width (`595.28 pt`) proportional pages (~300+ DPI) without ML Kit's built-in PDF downscaling.

### Offline Local Library & Storage
- **SQLite + App-Private Archive:** Stores document metadata (`sqflite`) and private PDF + first-page thumbnail files (`path_provider`) so the entire library works with airplane mode enabled and survives restarts.
- **Optional Android Export Folder (SAF):** Uses Android's Storage Access Framework (`saf_util` + `saf_stream`) so you can optionally pick a device folder (e.g., `Documents/myOwnScanner`) and write PDF copies automatically without legacy storage permissions. If an external folder copy fails or permission expires, the internal archive copy is always preserved.

### Document Viewing & Management
- **High-DPI Multi-Page PDF Viewer:** Renders pages up to `2400px` wide in lossless PNG via `pdfx` (Android native `PdfRenderer`) with pinch-to-zoom, vertical scrolling, and a live `Page X of N` indicator for multi-page documents.
- **Document Actions:** Share via the Android Share Sheet (`share_plus`), export to a chosen SAF folder, rename with non-empty title validation, and permanently delete with explicit confirmation (cleaning up both SQLite rows and files on disk). Missing-file recovery lets you remove broken records cleanly.

### Personal Profile & Appearance
- **Local Identity:** Edit your display name and pick a profile photo from your gallery (copied into app-private storage) with zero sign-in required.
- **Live Archive Counter:** Displays the real-time `Documents Archived` count synchronized with every save and deletion.
- **Material 3 Light / Dark / System Theme:** Instant theme switching backed by full Stitch light (`#F5FAF8` / `#00685F`) and dark (`#0F1413` / `#6BD8CB`) color tokens and bundled offline fonts (`Jost`, `Radio Canada Big`, `Source Code Pro`).

---

## Screens & Navigation Flow

### Screen Gallery

| Intro — Hero Sheet | Splash — Loading Library | Empty Scans — Editorial | Documents — Clean Feed |
| :---: | :---: | :---: | :---: |
| <img src="docs/screens/01_intro.png" alt="Intro — Hero Sheet" width="210" /> | <img src="docs/screens/02_splash.png" alt="Splash — Loading Library" width="210" /> | <img src="docs/screens/03_empty_scans.png" alt="Empty Scans — Editorial" width="210" /> | <img src="docs/screens/04_documents_feed.png" alt="Documents — Clean Feed" width="210" /> |

| Confirm PDF (Magic Filter) | Document Viewer | Profile — Editorial (Light) | Profile — Editorial (Dark) |
| :---: | :---: | :---: | :---: |
| <img src="docs/screens/05_confirm_pdf.png" alt="Confirm PDF" width="210" /> | <img src="docs/screens/06_document_viewer.png" alt="Document Viewer" width="210" /> | <img src="docs/screens/07_profile_light.png" alt="Profile Light" width="210" /> | <img src="docs/screens/08_profile_dark.png" alt="Profile Dark" width="210" /> |

### Navigation Map

```text
+-----------------------+       +-------------------------+
|  Intro - Hero Sheet   |       |  Splash - Loading       |
|  - Camera permission  | ----> |  - Brand mark           |
|  - Optional SAF folder|       |  - "Loading Library"    |
+-----------------------+       +------------+------------+
                                             |
                        +--------------------+--------------------+
                        | (0 docs)                                | (1+ docs)
                        v                                         v
         +-----------------------------+           +-----------------------------+
         |  Empty Scans - Editorial    |           |  Documents - Clean Feed     |
         |  - "Nothing Scanned Yet"    |           |  - "All Scans" 2-col grid   |
         |  - [Capture First Page] CTA |           |  - Paper thumbnail cards    |
         +--------------+--------------+           +--------------+--------------+
                        |                                         |
                        +--------------------+--------------------+
                                             |
          Floating Bottom Dock:   [ Home ]   [ Scan ]   [ Profile ]
                                                |            |
                                                |            v
                                                |   +-----------------------------+
                                                |   |  Profile - Editorial        |
                                                |   |  - Local name & avatar      |
                                                |   |  - Documents Archived count |
                                                |   |  - Light/Dark/System theme  |
                                                |   |  - Export folder settings   |
                                                |   +-----------------------------+
                                                v
         +------------------------------------------------------------------+
         |  ML Kit Document Scanner -> Confirm PDF                          |
         |  - Zoomable preview + 300 DPI / page count badge                 |
         |  - Filter strip: [Magic] [Original] [Grayscale] [B&W]            |
         |  - Editable File Title (timestamped fallback)                    |
         |  - [Rescan] / [Export Page]                                      |
         +------------------------------------------------------------------+

         Tap any card in "All Scans":
         +------------------------------------------------------------------+
         |  Document Viewer                                                 |
         |  - High-DPI multi-page PDF rendering + pinch-zoom                |
         |  - Share Sheet | Export to Folder | Rename | Delete              |
         +------------------------------------------------------------------+
```

| Screen | Route | Purpose |
|---|---|---|
| **Intro — Hero Sheet** | `/intro` | First-launch onboarding for Camera permission and optional SAF export folder setup (`Start Scanning` enters even if folder is skipped). |
| **Splash — Loading Library** | `/splash` | Centered brand logo and progress indicator while initializing the local SQLite archive. |
| **Empty Scans — Editorial** | `/home` (0 docs) | Calm editorial empty state with the `Capture First Page` action. |
| **Documents — Clean Feed** | `/home` (1+ docs) | Scrollable 2-column grid of saved PDFs ordered newest-first with paper-white bordered thumbnail cards and multi-page badges. |
| **Confirm PDF** | `/confirm-pdf` | Post-capture review screen with `300 DPI` / page badge, live `Magic`/`Original`/`Grayscale`/`B&W` filters, editable file title, `Rescan`, and `Export Page`. |
| **Document Viewer** | `/viewer/:id` | Minimalist high-DPI PDF viewer with page indicator, Android Share Sheet, SAF folder export, rename dialog, delete confirmation, and broken-file recovery. |
| **Profile — Editorial** | `/profile` | Local display name and gallery avatar editor, live `Documents Archived` counter, Light/Dark/System appearance selector, and SAF export folder management. |

---

## Design System

- **Palette:** Deep teal primary (`#00685F` light / `#6BD8CB` dark) paired with pure paper-white document containers (`#FFFFFF` light / `#0A0F0E` dark) on calm off-white (`#F5FAF8`) and obsidian (`#0F1413`) surfaces, framed by subtle 1px `outlineVariant` borders.
- **Offline Bundled Fonts (`assets/fonts/`):** `Jost` (display/headlines), `Radio Canada Big` (titles/body/labels), and `Source Code Pro` (document counts, DPI/page badges).
- **Android Adaptive Launcher Icon:** Vector adaptive + monochrome icon matching the folded-page scan glyph (`android/app/src/main/res/mipmap-anydpi-v26/ic_launcher.xml`).

---

## Project Structure

```text
lib/
  main.dart                       # App bootstrap (SharedPreferences, DB, Services)
  app.dart                        # MultiProvider, GoRouter, global ML Kit scan flow
  core/
    router/app_router.dart        # Declarative GoRouter routes and shell navigation
    storage/                      # ScannedDocument, DocumentDatabase, FileArchiveService,
                                  # AppPreferencesService, SafExportService
    theme/app_theme.dart          # Stitch Material 3 light/dark themes and tokens
    widgets/                      # AppBrandLogo, BottomDockNav, PrimaryNavigationShell
  features/
    onboarding/                   # IntroScreen, SplashScreen
    library/                      # LibraryController, HomeScreen, DocumentsScreen, EmptyScansScreen
    scan/                         # ScannerService, DocumentEnhancer, HighResPdfBuilder, ConfirmPdfScreen
    viewer/                       # DocumentViewerScreen
    profile/                      # ProfileController, ProfileScreen
openspec/
  specs/                          # Durable OpenSpec specifications for all 5 capabilities
test/                             # Unit & widget test suites (24 tests)
```

---

## Development & Running on Android

### Prerequisites
- Flutter SDK (`stable`, Dart `^3.14.3`)
- Android SDK (API 37 compileSdk, minSdk 23, targetSdk 35) & `adb`
- Physical Android device with Google Play Services (required by Google ML Kit Document Scanner)

### Common Commands
```bash
# Install dependencies
flutter pub get

# Static analysis
flutter analyze

# Run all unit and widget tests
flutter test

# Build debug APK
flutter build apk --debug

# Run directly on a connected Android phone
flutter run
```

---

## Roadmap (Planned for v2)
- On-device OCR text extraction and searchable PDFs
- Full-text search, custom folders, and tags
- Optional cloud backup/sync
