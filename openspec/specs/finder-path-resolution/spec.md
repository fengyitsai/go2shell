# finder-path-resolution Specification

## Purpose
Defines how Go2Shell resolves the target folder from Finder or dropped items.

## Requirements

### Requirement: Resolve front Finder window folder
The system SHALL determine the POSIX path of the folder displayed in the front-most Finder window when launched.

#### Scenario: Front Finder window shows a folder
- **WHEN** Go2Shell is launched while the front Finder window shows `/Users/me/Projects`
- **THEN** the resolved path is `/Users/me/Projects`

#### Scenario: No Finder window open
- **WHEN** Go2Shell is launched and Finder has no open windows
- **THEN** the resolved path is the user's Desktop folder

#### Scenario: Non file-system target
- **WHEN** the front Finder window shows a virtual location (e.g. Recents, search results) or resolution fails
- **THEN** the resolved path is the user's home directory

#### Scenario: Target is a file
- **WHEN** the resolved target is a file rather than a directory
- **THEN** the parent directory of the file is used

### Requirement: Folder dropped on app icon
The system SHALL open the terminal at a folder (or a file's parent folder) dropped onto or opened with Go2Shell, bypassing Finder window resolution.

#### Scenario: Folder dropped on Dock / toolbar icon
- **WHEN** the folder `/tmp/x` is dropped onto Go2Shell
- **THEN** the terminal opens at `/tmp/x`

### Requirement: Automation permission denied
The system SHALL report an Automation permission error (instead of silently falling back) when Finder cannot be queried because Go2Shell lacks permission.

#### Scenario: Finder automation denied
- **WHEN** querying Finder fails with error -1743
- **THEN** an alert is shown and no terminal is opened

### Requirement: Trailing slash normalisation
The system SHALL strip a trailing `/` from resolved paths, except for the root path `/`.

#### Scenario: Finder returns trailing slash
- **WHEN** Finder returns `/Users/me/Projects/`
- **THEN** the path used is `/Users/me/Projects`
