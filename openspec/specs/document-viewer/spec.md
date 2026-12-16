# document-viewer Specification

## Purpose

Allows users to inspect saved single-page or multi-page PDF documents in full detail and manage them through share, folder export, rename, and delete actions.

## Requirements

### Requirement: Multi-page PDF preview
The system SHALL render all pages of a selected PDF document in a clean, scrollable viewer showing the document title and page indicator (for multi-page files).

#### Scenario: Opening a single-page document
- **WHEN** the user selects a 1-page document from the library
- **THEN** the viewer displays the document title and renders the page clearly with zoom and pan support

#### Scenario: Opening a multi-page document
- **WHEN** the user selects a multi-page document from the library
- **THEN** the viewer allows scrolling or paging through all pages and displays the current page out of total pages

#### Scenario: Underlying PDF file missing or unreadable
- **WHEN** the user opens a document whose PDF file is missing or corrupted on disk
- **THEN** the viewer displays a clear error state and offers the option to remove the broken entry from the library

### Requirement: Share PDF via OS share sheet
The system SHALL allow the user to share the viewed PDF file to other installed apps using the platform's native share sheet.

#### Scenario: Sharing a saved document
- **WHEN** the user taps the Share action in the Document Viewer
- **THEN** the system opens the Android share sheet attached with the document's PDF file and filename

### Requirement: Export PDF to device folder
The system SHALL allow the user to export or save a copy of the viewed PDF into a user-selected device folder.

#### Scenario: Exporting a document to a chosen folder
- **WHEN** the user triggers the Export to Folder action and confirms a destination
- **THEN** the system writes the PDF file to the chosen location and displays confirmation feedback

### Requirement: Rename saved document
The system SHALL allow the user to rename a document from the Document Viewer and immediately reflect the new title across the viewer and library feed.

#### Scenario: Renaming a document with a valid title
- **WHEN** the user edits the document's title to a non-empty value and confirms
- **THEN** the system persists the updated title and displays it in both the viewer and the "All Scans" feed

#### Scenario: Submitting an empty rename value
- **WHEN** the user attempts to confirm an empty or whitespace-only title
- **THEN** the system prevents saving the empty title and keeps the existing title intact

### Requirement: Delete saved document
The system SHALL require explicit confirmation before deleting a document, and upon confirmation SHALL remove its metadata record, stored PDF file, and thumbnail from the device.

#### Scenario: Confirming document deletion
- **WHEN** the user taps Delete and confirms the confirmation dialog
- **THEN** the system deletes the stored PDF, thumbnail, and metadata record, decrements the archived document count, and returns to the Home tab

#### Scenario: Canceling document deletion
- **WHEN** the user taps Delete and cancels the confirmation dialog
- **THEN** the document remains untouched and stays open in the viewer
