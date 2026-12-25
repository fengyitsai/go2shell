# terminal-launching Specification

## Purpose
Defines how Go2Shell launches supported terminal applications.

## Requirements

### Requirement: Supported terminals
The system SHALL support these terminals, identified by bundle identifier, and only offer those installed on the Mac:
Terminal (`com.apple.Terminal`), iTerm2 (`com.googlecode.iterm2`), Ghostty (`com.mitchellh.ghostty`),
Warp (`dev.warp.Warp-Stable`), WezTerm (`com.github.wez.wezterm`), Alacritty (`org.alacritty`), kitty (`net.kovidgoyal.kitty`).

#### Scenario: Only installed terminals listed
- **WHEN** only Terminal and iTerm2 are installed
- **THEN** the terminal picker lists exactly Terminal and iTerm2

#### Scenario: Configured terminal missing
- **WHEN** the configured terminal is not installed at launch
- **THEN** the system falls back to Terminal

### Requirement: Command template with path substitution
For scriptable terminals (Terminal, iTerm2) the system SHALL run the configured command template, replacing every `%PATH%` with the resolved folder as a POSIX shell single-quoted string.

#### Scenario: Default template
- **WHEN** the template is `cd %PATH%; clear; pwd` and the path is `/Users/me/My Folder`
- **THEN** the executed command is `cd '/Users/me/My Folder'; clear; pwd`

#### Scenario: Path containing a single quote
- **WHEN** the path is `/tmp/it's`
- **THEN** the substituted value is `'/tmp/it'\''s'`

#### Scenario: Template without placeholder
- **WHEN** the template is `ls -la` (no `%PATH%`)
- **THEN** the executed command is `cd '<path>'; ls -la`

#### Scenario: Empty template
- **WHEN** the template is empty or whitespace
- **THEN** the executed command is `cd '<path>'`

### Requirement: AppleScript-safe command embedding
The system SHALL escape backslashes and double quotes when embedding commands in AppleScript string literals.

#### Scenario: Command with quotes and backslashes
- **WHEN** the command is `echo "a\b"`
- **THEN** the AppleScript literal is `"echo \"a\\b\""`

### Requirement: New window or new tab
The system SHALL open the command in a new window or a new tab of the scriptable terminal, according to the `Use Window` preference.

#### Scenario: Terminal new window
- **WHEN** terminal is Terminal and `Use Window` is true
- **THEN** Terminal runs `do script` with the command, creating a new window, and is activated

#### Scenario: Terminal new tab
- **WHEN** terminal is Terminal, `Use Window` is false and Terminal has a window
- **THEN** a new tab is created (⌘T via System Events) and the command runs in the front window

#### Scenario: iTerm2 new tab without windows
- **WHEN** terminal is iTerm2, `Use Window` is false and iTerm2 has no windows
- **THEN** a new window with the default profile is created and the command is written to its session

### Requirement: Directory-open terminals
For non-scriptable terminals (Ghostty, Warp, WezTerm, Alacritty, kitty) the system SHALL open the resolved folder with the terminal application via Launch Services; the command template and window/tab mode are not applied.

#### Scenario: Ghostty selected
- **WHEN** terminal is Ghostty and the path is `/Users/me/Projects`
- **THEN** the system asks Launch Services to open `/Users/me/Projects` with Ghostty

### Requirement: Error reporting
The system SHALL show an alert describing the failure when a launch fails, including a button to open Privacy & Security › Automation settings when the error is an Apple Events authorisation error (-1743).

#### Scenario: Automation permission denied
- **WHEN** the AppleScript execution fails with error -1743
- **THEN** an alert explains that Automation permission is needed and offers "Open System Settings"
