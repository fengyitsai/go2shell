import Foundation

/// User settings stored in UserDefaults under `com.go2shell.native`.
public struct Preferences: Equatable, Sendable {
    public static let domain = "com.go2shell.native"

    public enum Key {
        public static let terminalIdentifier = "Terminal Identifier"
        public static let terminalCommand = "Terminal Command"
        public static let useWindow = "Use Window"
    }

    public var terminalIdentifier: String
    public var command: String
    public var openMode: OpenMode

    public init(terminalIdentifier: String = TerminalApp.terminal.bundleIdentifier,
                command: String = CommandTemplate.defaultTemplate,
                openMode: OpenMode = .window) {
        self.terminalIdentifier = terminalIdentifier
        self.command = command
        self.openMode = openMode
    }

    public static let defaults = Preferences()

    public static var registrationDefaults: [String: Any] {
        [
            Key.terminalIdentifier: defaults.terminalIdentifier,
            Key.terminalCommand: defaults.command,
            Key.useWindow: true,
        ]
    }
}

/// Reads / writes `Preferences` in a `UserDefaults` domain.
public final class PreferencesStore {
    public static var sharedDefaults: UserDefaults {
        if Bundle.main.bundleIdentifier == Preferences.domain {
            return .standard
        }
        return UserDefaults(suiteName: Preferences.domain) ?? .standard
    }

    private let defaults: UserDefaults

    public init(defaults: UserDefaults = PreferencesStore.sharedDefaults) {
        self.defaults = defaults
        defaults.register(defaults: Preferences.registrationDefaults)
    }

    public func load() -> Preferences {
        Preferences(
            terminalIdentifier: defaults.string(forKey: Preferences.Key.terminalIdentifier) ?? Preferences.defaults.terminalIdentifier,
            command: defaults.string(forKey: Preferences.Key.terminalCommand) ?? Preferences.defaults.command,
            openMode: defaults.bool(forKey: Preferences.Key.useWindow) ? .window : .tab
        )
    }

    public func save(_ prefs: Preferences) {
        defaults.set(prefs.terminalIdentifier, forKey: Preferences.Key.terminalIdentifier)
        defaults.set(prefs.command, forKey: Preferences.Key.terminalCommand)
        defaults.set(prefs.openMode == .window, forKey: Preferences.Key.useWindow)
    }
}
