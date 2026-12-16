# document-scanning Specification

## Purpose

Enables users to capture single-page or multi-page physical documents using the device's on-device document scanner and confirm, name, or rescan the resulting PDF before saving it to the local archive.

## Requirements

### Requirement: Launch on-device document capture
The system SHALL launch the native on-device document scanner supporting automatic edge detection, perspective correction, lighting/color enhancement, and single-page or multi-page batch capture when the user initiates a scan.

#### Scenario: User initiates scan from navigation or empty state
- **WHEN** the user taps the "Scan" bottom navigation item or the "Capture First Page" button
- **THEN** the system launches the on-device document scanner interface

#### Scenario: User cancels capture before finishing
- **WHEN** the user dismisses or cancels the on-device scanner without completing a scan
- **THEN** the system returns to the previous screen without creating a document record

#### Scenario: Camera permission not yet granted when initiating scan
- **WHEN** the user initiates a scan while camera permission is denied
- **THEN** the system prompts for camera permission or directs the user to system app settings with a clear explanation

### Requirement: Confirm PDF review and naming
The system SHALL present a "Confirm PDF" screen after capture finishes, displaying a preview of the scanned page(s), technical quality/page metadata, an editable "File Title" field pre-populated with a sensible default name, a "Rescan" action, and a primary save/export action.

#### Scenario: Reviewing a single-page scan
- **WHEN** the user completes a 1-page capture in the scanner
- **THEN** the Confirm PDF screen displays the cleaned page preview, a default timestamped file title, and enabled "Rescan" and save actions

#### Scenario: Reviewing a multi-page batch scan
- **WHEN** the user completes a capture containing multiple pages
- **THEN** the Confirm PDF screen displays the first page preview along with the total page count and allows saving all pages into a single multi-page PDF

#### Scenario: User chooses to rescan
- **WHEN** the user taps "Rescan" or the back button on the Confirm PDF screen
- **THEN** the system discards the unconfirmed capture result and relaunches the document scanner

### Requirement: Save and export scanned PDF
The system SHALL persist the confirmed PDF and a thumbnail preview into the local archive under the user-provided title, optionally copy the PDF to the user's configured export folder, show confirmation feedback, and return to the document library.

#### Scenario: Saving with a custom file title
- **WHEN** the user enters a non-empty file title and taps the save/export button
- **THEN** the system saves the PDF and thumbnail to the local archive, increments the archived document count, displays saved confirmation feedback, and navigates to the document feed showing the new scan

#### Scenario: Saving with an empty or whitespace-only title
- **WHEN** the user clears the file title field and taps the save/export button
- **THEN** the system falls back to a default timestamped title (or prompts for a valid name) rather than failing or saving an unnamed file

#### Scenario: Export folder copy when configured
- **WHEN** the user saves a confirmed PDF and a default export folder is configured
- **THEN** the system writes a copy of the PDF into the configured export folder in addition to saving it in the local archive

#### Scenario: Export folder copy fails or permission expired
- **WHEN** writing the copy to the configured export folder fails while internal archive saving succeeds
- **THEN** the system preserves the document in the local archive and notifies the user that the external folder copy could not be written
