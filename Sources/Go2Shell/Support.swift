import AppKit
import Go2ShellCore

enum InstalledTerminals {
    static func isInstalled(_ bundleIdentifier: String) -> Bool {
        NSWorkspace.shared.urlForApplication(withBundleIdentifier: bundleIdentifier) != nil
    }

    static var list: [TerminalApp] {
        TerminalApp.installed(isInstalled: isInstalled)
    }

    static func resolve(_ bundleIdentifier: String) -> TerminalApp {
        TerminalApp.resolve(bundleIdentifier: bundleIdentifier, isInstalled: isInstalled)
    }
}

enum DryRun {
    /// Prints the launch plan and returns the process exit status.
    static func run(arguments: [String], dryRunIndex: Int) -> Int32 {
        var prefs = PreferencesStore().load()
        var path = NSHomeDirectory()
        var terminal: TerminalApp?

        let next = dryRunIndex + 1
        if next < arguments.count, !arguments[next].hasPrefix("--") {
            path = arguments[next]
        }
        if let i = arguments.firstIndex(of: "--terminal"), i + 1 < arguments.count {
            guard let t = TerminalApp.with(bundleIdentifier: arguments[i + 1]) else {
                FileHandle.standardError.write(Data("Unknown terminal: \(arguments[i + 1])\n".utf8))
                return 2
            }
            terminal = t
        }
        if let i = arguments.firstIndex(of: "--command"), i + 1 < arguments.count {
            prefs.command = arguments[i + 1]
        }
        if arguments.contains("--tab") { prefs.openMode = .tab }
        if arguments.contains("--window") { prefs.openMode = .window }

        let resolved = terminal ?? InstalledTerminals.resolve(prefs.terminalIdentifier)
        print(LaunchPlanner.plan(path: path, terminal: resolved, preferences: prefs).dryRunDescription)
        return 0
    }
}
