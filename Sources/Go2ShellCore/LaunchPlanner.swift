import Foundation

/// A fully resolved description of what to launch.
public enum LaunchPlan: Equatable, Sendable {
    case appleScript(terminal: TerminalApp, command: String, source: String)
    case openDirectory(terminal: TerminalApp, path: String)

    public var terminal: TerminalApp {
        switch self {
        case .appleScript(let terminal, _, _), .openDirectory(let terminal, _):
            return terminal
        }
    }

    /// Human readable description used by `--dry-run`.
    public var dryRunDescription: String {
        switch self {
        case let .appleScript(terminal, command, source):
            return """
            terminal: \(terminal.name) (\(terminal.bundleIdentifier))
            strategy: appleScript
            command: \(command)
            script:
            \(source)
            """
        case let .openDirectory(terminal, path):
            return """
            terminal: \(terminal.name) (\(terminal.bundleIdentifier))
            strategy: openDirectory
            path: \(path)
            """
        }
    }
}

public enum LaunchPlanner {
    public static func plan(path: String, terminal: TerminalApp, preferences: Preferences) -> LaunchPlan {
        let path = PathNormalizer.normalize(path)
        switch terminal.strategy {
        case .openDirectory:
            return .openDirectory(terminal: terminal, path: path)
        case .appleScript:
            let command = CommandTemplate.render(template: preferences.command, path: path)
            let source: String
            if terminal == .iTerm2 {
                source = iTerm2Script(command: command, mode: preferences.openMode)
            } else {
                source = terminalScript(command: command, mode: preferences.openMode)
            }
            return .appleScript(terminal: terminal, command: command, source: source)
        }
    }

    static func terminalScript(command: String, mode: OpenMode) -> String {
        let cmd = AppleScriptString.literal(command)
        switch mode {
        case .window:
            return """
            tell application id "com.apple.Terminal"
                do script \(cmd)
                activate
            end tell
            """
        case .tab:
            return """
            tell application id "com.apple.Terminal"
                if (count of windows) is 0 then
                    do script \(cmd)
                else
                    activate
                    tell application "System Events" to tell process "Terminal" to keystroke "t" using command down
                    delay 0.2
                    do script \(cmd) in front window
                end if
                activate
            end tell
            """
        }
    }

    static func iTerm2Script(command: String, mode: OpenMode) -> String {
        let cmd = AppleScriptString.literal(command)
        let create: String
        switch mode {
        case .window:
            create = "set newWindow to (create window with default profile)"
        case .tab:
            create = """
            if (count of windows) is 0 then
                    set newWindow to (create window with default profile)
                else
                    set newWindow to current window
                    tell newWindow to create tab with default profile
                end if
            """
        }
        return """
        tell application id "com.googlecode.iterm2"
            activate
            \(create)
            tell current session of newWindow
                write text \(cmd)
            end tell
        end tell
        """
    }
}

/// Identifies whether the executable is running as the main app or the toolbar helper.
public enum AppRole: Equatable, Sendable {
    case main
    case helper

    public static let helperBundleIdentifier = "com.go2shell.native.helper"

    public static func detect(bundleIdentifier: String?) -> AppRole {
        bundleIdentifier == helperBundleIdentifier ? .helper : .main
    }
}

/// Decides whether a launch should show preferences or open a terminal.
public enum LaunchModeDecider {
    public enum Mode: Equatable, Sendable {
        case preferences
        case launch
    }

    public static func decide(role: AppRole,
                              optionKeyHeld: Bool,
                              preferencesFlag: Bool) -> Mode {
        if optionKeyHeld || preferencesFlag {
            return .preferences
        }
        switch role {
        case .main:
            return .preferences
        case .helper:
            return .launch
        }
    }
}
