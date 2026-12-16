# onboarding-permissions Specification

## Purpose

Guides first-time users through granting camera access and optionally selecting a default local export folder, then transitions through the library loading screen into the document archive.

## Requirements

### Requirement: First-launch onboarding hero sheet
The system SHALL display an onboarding screen on the user's first launch presenting the app title, value summary ("Instant PDF Capture"), a Camera permission card, a Folders export-location card, and a "Start Scanning" action.

#### Scenario: First app launch shows onboarding
- **WHEN** the user launches the application for the first time with onboarding not yet completed
- **THEN** the system displays the onboarding screen with Camera and Folders action cards in their initial unconfigured state

#### Scenario: Subsequent launches skip onboarding
- **WHEN** the user launches the application after completing onboarding previously
- **THEN** the system skips the onboarding screen and proceeds directly to the library loading transition

### Requirement: Camera permission request
The system SHALL allow the user to request camera access from the onboarding Camera card and SHALL reflect the resulting permission status on the card.

#### Scenario: User grants camera permission
- **WHEN** the user taps the Camera card and approves the OS camera permission dialog
- **THEN** the Camera card updates its status indicator to show that access is granted

#### Scenario: User denies camera permission
- **WHEN** the user taps the Camera card and denies the OS camera permission dialog
- **THEN** the Camera card remains ungranted and informs the user that camera access is needed to scan documents

### Requirement: Optional export folder selection
The system SHALL allow the user to optionally select a device folder for exported PDFs from the Folders card, without blocking entry into the app if skipped.

#### Scenario: User selects a default export folder
- **WHEN** the user taps the Folders card and selects a writable directory via the system folder picker
- **THEN** the system persists the chosen directory reference and updates the Folders card to show it is configured

#### Scenario: User skips export folder selection
- **WHEN** the user taps "Start Scanning" without configuring an export folder
- **THEN** the system marks onboarding complete and enters the app using internal archive storage by default

### Requirement: Library loading transition
The system SHALL display a centered brand splash screen with a "Loading Library" status indicator while initializing the local document archive before routing to the document library.

#### Scenario: Archive initializes with saved documents
- **WHEN** library initialization finishes and at least one scanned document exists
- **THEN** the system routes the user to the populated document feed

#### Scenario: Archive initializes with no saved documents
- **WHEN** library initialization finishes and zero scanned documents exist
- **THEN** the system routes the user to the empty scans screen
