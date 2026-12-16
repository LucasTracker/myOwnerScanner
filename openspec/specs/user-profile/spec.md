# user-profile Specification

## Purpose

Provides a minimalist personal profile view displaying the user's local identity, live archived document statistics, and local appearance preferences without requiring an account or cloud service.

## Requirements

### Requirement: Local user identity display and editing
The system SHALL display the "Your Profile" screen with the user's locally stored display name and profile avatar, and SHALL allow editing both locally on the device.

#### Scenario: Viewing default local profile
- **WHEN** the user opens the Profile tab before customizing their profile
- **THEN** the system displays a default display name and placeholder avatar without requiring sign-in

#### Scenario: Editing display name
- **WHEN** the user edits their display name and saves
- **THEN** the system persists the updated name locally and displays it across app restarts

#### Scenario: Updating profile photo
- **WHEN** the user selects an image from the device gallery for their avatar
- **THEN** the system saves a local copy of the avatar image and displays it in the profile header

### Requirement: Live archived documents summary
The system SHALL display a "Documents Archived" card showing the exact count of documents currently stored in the local archive alongside status copy ("Ready to export").

#### Scenario: Archived count stays synchronized
- **WHEN** the user saves a new scan or deletes an existing scan and navigates to the Profile tab
- **THEN** the "Documents Archived" counter reflects the updated total immediately

### Requirement: Appearance theme preference
The system SHALL allow the user to switch between Light, Dark, and System appearance modes from the Profile screen and SHALL persist the chosen preference locally using the app's light and dark color palettes.

#### Scenario: Switching to Dark mode
- **WHEN** the user selects Dark mode in Profile settings
- **THEN** the application immediately applies the dark color palette across all screens and retains the preference after restarting the app

#### Scenario: Switching back to Light mode
- **WHEN** the user selects Light mode in Profile settings
- **THEN** the application immediately applies the paper-light color palette across all screens and retains the preference after restarting the app

### Requirement: Export folder management
The system SHALL allow the user to view, configure, or clear their default export folder preference from the Profile screen.

#### Scenario: Updating default export folder after onboarding
- **WHEN** the user selects or changes the default export folder from Profile
- **THEN** subsequent scans use the newly configured export folder when saving PDF copies
