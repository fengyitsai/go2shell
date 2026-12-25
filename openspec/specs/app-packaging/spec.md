# app-packaging Specification

## Purpose
Defines how Go2Shell and its embedded helper bundle are built, signed, and verified.

## Requirements

### Requirement: Reproducible app bundle build
The project SHALL provide `scripts/build-app.sh` that builds a release universal (arm64 + x86_64) binary with SwiftPM, assembles `build/Go2Shell.app` with an embedded `Contents/MacOS/Go2ShellHelper.app` helper bundle, ad-hoc code-signs both inside-out, and produces `build/Go2Shell.zip`.

#### Scenario: Build succeeds
- **WHEN** `scripts/build-app.sh` is run on a Mac with Xcode
- **THEN** `build/Go2Shell.app` and `build/Go2Shell.app/Contents/MacOS/Go2ShellHelper.app` exist, `codesign --verify --strict --deep` passes, and `lipo -archs` lists `x86_64 arm64`

#### Scenario: Universal build unavailable
- **WHEN** a universal build fails
- **THEN** the script falls back to a native-architecture build and prints a warning

### Requirement: Bundle metadata
The main bundle Info.plist SHALL declare `CFBundleIdentifier` `com.go2shell.native`, `LSUIElement` true, `LSMinimumSystemVersion` 13.0, and an `NSAppleEventsUsageDescription`. The embedded helper bundle Info.plist SHALL declare `CFBundleIdentifier` `com.go2shell.native.helper`, `CFBundleDisplayName` `Go2Shell`, `LSUIElement` true, `LSMinimumSystemVersion` 13.0, and an `NSAppleEventsUsageDescription`.

#### Scenario: Automation prompt text
- **WHEN** macOS first asks for Automation permission
- **THEN** the prompt shows Go2Shell's usage description

### Requirement: Dry-run mode
The executable SHALL support `--dry-run [path]` which prints the resolved launch plan (terminal, strategy, command/AppleScript) to stdout and exits with status 0 without sending Apple Events or launching applications. When `path` is omitted the front Finder path is not queried and the home directory is used.

#### Scenario: Dry run with path
- **WHEN** `Go2Shell --dry-run "/tmp/a b"` is executed with default preferences
- **THEN** stdout contains `cd '/tmp/a b'; clear; pwd` and the exit status is 0
