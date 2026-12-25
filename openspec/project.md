# Project Context

## Purpose
A native macOS app placed in the Finder toolbar that, when clicked, opens a terminal session whose working directory is the folder shown in the front-most Finder window.

## Tech Stack
- Swift (Swift Package Manager), AppKit + SwiftUI (preferences UI)
- Apple Events via `NSAppleScript` (Finder, Terminal, iTerm2)
- `NSWorkspace` for launching directory-based terminals
- `CFPreferences` for installing/removing the toolbar helper in Finder
- XCTest for unit tests
- Shell script (`scripts/build-app.sh`) to assemble, inside-out ad-hoc sign, and package `Go2Shell.app` (with embedded `Go2ShellHelper.app`)

## Architecture
- `Go2ShellCore` (pure, side-effect-free library): models (`TerminalApp`, `OpenMode`, `Preferences`, `AppRole`), quoting/escaping, command templating, AppleScript generation, launch-mode decision, Finder toolbar plist configuration.
- `Go2Shell` (executable): `AppDelegate`, `FinderPathResolver`, `TerminalLauncher`, `FinderToolbarInstaller`, `PreferencesView`.

## Testing Strategy
- `swift test` for all `Go2ShellCore` logic.
- `scripts/e2e-dryrun.sh` for end-to-end verification of the packaged main and helper binaries and deep code signature.

## Constraints
- macOS 13+ (Apple Silicon and Intel).
- Requires Automation (Apple Events) permission for Finder / Terminal / iTerm2.
- New-tab mode for Terminal.app requires Accessibility permission (System Events keystroke).
- No third-party dependencies.
