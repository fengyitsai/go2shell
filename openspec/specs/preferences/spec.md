# preferences Specification

## Purpose
Defines the preferences and toolbar installation behavior of Go2Shell.

## Requirements

### Requirement: Persisted settings
The system SHALL store settings in user defaults under `com.go2shell.native`:
`Terminal Identifier` = `com.apple.Terminal`, `Terminal Command` = `cd %PATH%; clear; pwd`, `Use Window` = `true`.

#### Scenario: First launch
- **WHEN** no settings are stored
- **THEN** the defaults above are used

#### Scenario: Settings persisted
- **WHEN** the user selects iTerm2 and "New Tab"
- **THEN** `Terminal Identifier` is `com.googlecode.iterm2` and `Use Window` is `false`

### Requirement: Preferences launch mode
The system SHALL show the preferences window when launched as the main app (`Go2Shell.app`), when the Option key is held at launch, or when launched with `--preferences`. When launched as the embedded toolbar helper (`Go2ShellHelper.app`, `com.go2shell.native.helper`) without modifiers, it SHALL launch the terminal and quit. Both bundles SHALL share preferences under the `com.go2shell.native` domain.

#### Scenario: Open main app
- **WHEN** the user opens `Go2Shell.app` from `/Applications` or Spotlight
- **THEN** the preferences window is shown without querying Finder

#### Scenario: Option-click toolbar button
- **WHEN** the user holds ⌥ while clicking `Go2ShellHelper.app` in the toolbar
- **THEN** the preferences window is shown

#### Scenario: Normal toolbar click
- **WHEN** the user clicks `Go2ShellHelper.app` in the toolbar in any folder (including `/Applications`) without modifiers
- **THEN** the terminal is launched and Go2ShellHelper quits without showing a window

### Requirement: Preferences window contents
The preferences window SHALL provide: a terminal picker (installed terminals), a New Window / New Tab choice, a command template field with "Restore Default", a "Test" button that launches the terminal at the home folder, one-click "Add to Finder Toolbar" / "Remove" actions with live installed status, and a "Reveal Helper" button for manual ⌘-dragging of `Go2ShellHelper.app`.

#### Scenario: Directory-open terminal selected
- **WHEN** the user selects Ghostty
- **THEN** the window/tab choice and command field are disabled with an explanatory note

#### Scenario: Restore default command
- **WHEN** the user clicks "Restore Default"
- **THEN** the command field becomes `cd %PATH%; clear; pwd`

#### Scenario: Closing preferences
- **WHEN** the user closes the preferences window
- **THEN** the application quits
