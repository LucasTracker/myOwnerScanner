# Proposal

## Why

Commercial mobile document scanners like CamScanner lock core utility behind subscriptions, ads, watermarks, and mandatory cloud accounts. **myOwnScanner** solves this by providing a private, 100% offline personal Android document scanner built in Flutter that faithfully implements the minimalist "MyOwnScanner Document App UI" designed in Google Stitch (`projects/12973557548228980655`).

## What Changes

- Bootstrap a new **Flutter (Dart)** application targeting **Android** with a Material 3 light and dark theme mapped directly from the Stitch `myOwnScanner Design System` tokens (`#00685F` deep teal primary, `#F5FAF8` paper-light canvas, `#0F1413` dark canvas, `Jost` / `Radio Canada Big` / `Source Code Pro` typography).
- Implement first-launch onboarding (**Intro — Hero Sheet**) for camera access and optional Android export folder selection via Storage Access Framework (SAF), followed by the **Home — Bottom Dock** loading transition.
- Implement the local document archive feed (**Documents — Clean Feed**) with a 2-column thumbnail grid, the **Empty Scans — Editorial** empty state, and the 3-tab bottom navigation (`Home`, `Scan`, `Profile`).
- Implement document capture using **Google ML Kit Document Scanner** (`google_mlkit_document_scanner`) for single-page and batch scanning with automatic edge detection, perspective correction, and image enhancement, returning captured results to the custom Stitch **Confirm PDF** screen for preview, title editing, rescanning, and PDF saving/export.
- Add a minimalist **Document Viewer** screen matching the Stitch design system so saved documents can be inspected page-by-page, shared via the Android Share Sheet, exported to a chosen folder, renamed, or deleted.
- Implement a local-only **Profile — Editorial** screen with editable display name/photo, live archived document count, and Light/Dark theme switching.
- **Explicitly out of scope for v1 (deferred to v2):** On-device OCR / text extraction, full-text search, custom subfolders/tags, user accounts/cloud sync, and iOS builds.

## Capabilities

### New Capabilities
- `onboarding-permissions`: First-launch camera and optional export folder onboarding flow, plus the startup library-loading transition.
- `document-scanning`: On-device document capture via Google ML Kit Document Scanner and the post-capture Confirm PDF review, naming, rescan, and save/export workflow.
- `document-library`: Offline local document archive persistence, 2-column "All Scans" thumbnail feed, empty state, and primary bottom navigation shell.
- `document-viewer`: Minimalist multi-page PDF viewer supporting Android Share Sheet sharing, export to folder, rename, and delete actions.
- `user-profile`: Single-user local profile management (name, avatar, live archived document count) and Light/Dark theme mode persistence.

### Modified Capabilities
<!-- None — this is a greenfield project with no pre-existing specs. -->

## Impact

- **New application codebase:** Creates a Flutter project under the repository root targeting Android (minSdk compatible with `google_mlkit_document_scanner`, Android 10+ Scoped Storage / SAF).
- **Dependencies:** Flutter SDK, `google_mlkit_document_scanner`, `pdf` / `printing` or PDF rendering plugin (e.g., `pdfrx` / `pdfx`), `sqflite`, `path_provider`, `shared_preferences`, `share_plus`, `permission_handler`, `file_picker` / SAF plugin, `image_picker`, `google_fonts`, and `go_router`.
- **Local dev environment:** Requires installing Flutter SDK and Android SDK / ADB on the Linux host before running builds on a physical Android device.
- **External services / backend:** None. All processing, PDF generation, and storage stay 100% on-device (Google ML Kit Document Scanner uses on-device Google Play Services models).
