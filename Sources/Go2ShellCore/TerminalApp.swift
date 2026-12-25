import Foundation

/// How Go2Shell hands the folder to a terminal.
public enum LaunchStrategy: Equatable, Sendable {
    /// Scriptable via AppleScript; supports command templates and window/tab mode.
    case appleScript
    /// Opened through Launch Services with the folder as document.
    case openDirectory
}

/// A terminal application supported by Go2Shell.
public struct TerminalApp: Equatable, Hashable, Identifiable, Sendable {
    public let bundleIdentifier: String
    public let name: String
    public let strategy: LaunchStrategy

    public var id: String { bundleIdentifier }
    public var supportsCommand: Bool { strategy == .appleScript }

    public init(bundleIdentifier: String, name: String, strategy: LaunchStrategy) {
        self.bundleIdentifier = bundleIdentifier
        self.name = name
        self.strategy = strategy
    }

    public static let terminal = TerminalApp(bundleIdentifier: "com.apple.Terminal", name: "Terminal", strategy: .appleScript)
    public static let iTerm2 = TerminalApp(bundleIdentifier: "com.googlecode.iterm2", name: "iTerm2", strategy: .appleScript)
    public static let ghostty = TerminalApp(bundleIdentifier: "com.mitchellh.ghostty", name: "Ghostty", strategy: .openDirectory)
    public static let warp = TerminalApp(bundleIdentifier: "dev.warp.Warp-Stable", name: "Warp", strategy: .openDirectory)
    public static let wezTerm = TerminalApp(bundleIdentifier: "com.github.wez.wezterm", name: "WezTerm", strategy: .openDirectory)
    public static let alacritty = TerminalApp(bundleIdentifier: "org.alacritty", name: "Alacritty", strategy: .openDirectory)
    public static let kitty = TerminalApp(bundleIdentifier: "net.kovidgoyal.kitty", name: "kitty", strategy: .openDirectory)

    /// All supported terminals, in display order.
    public static let all: [TerminalApp] = [.terminal, .iTerm2, .ghostty, .warp, .wezTerm, .alacritty, .kitty]

    public static func with(bundleIdentifier: String) -> TerminalApp? {
        all.first { $0.bundleIdentifier.caseInsensitiveCompare(bundleIdentifier) == .orderedSame }
    }

    /// Filters the catalogue to installed terminals. `isInstalled` is injected for testability.
    public static func installed(isInstalled: (String) -> Bool) -> [TerminalApp] {
        all.filter { $0 == .terminal || isInstalled($0.bundleIdentifier) }
    }

    /// Returns the configured terminal if installed, otherwise Terminal.
    public static func resolve(bundleIdentifier: String, isInstalled: (String) -> Bool) -> TerminalApp {
        guard let app = with(bundleIdentifier: bundleIdentifier), app == .terminal || isInstalled(app.bundleIdentifier) else {
            return .terminal
        }
        return app
    }
}

/// Whether to open a new window or a new tab.
public enum OpenMode: String, CaseIterable, Sendable {
    case window
    case tab
}
