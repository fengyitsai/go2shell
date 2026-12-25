import AppKit
import Go2ShellCore

enum Go2ShellError: LocalizedError {
    case appleScript(number: Int, message: String)
    case terminalNotFound(String)
    case launchFailed(String)

    static let automationDenied = -1743
    static let accessibilityErrors: Set<Int> = [-1719, -25211, -25200]

    var errorDescription: String? {
        switch self {
        case let .appleScript(number, message):
            if number == Self.automationDenied {
                return "Go2Shell is not allowed to control this application.\n\nEnable Go2Shell in System Settings › Privacy & Security › Automation. (\(number))"
            }
            if Self.accessibilityErrors.contains(number) {
                return "Opening a new tab needs Accessibility permission.\n\nEnable Go2Shell in System Settings › Privacy & Security › Accessibility, or switch to “New Window”. (\(number))"
            }
            return "\(message) (\(number))"
        case let .terminalNotFound(name):
            return "\(name) could not be found."
        case let .launchFailed(message):
            return message
        }
    }

    var settingsURL: URL? {
        guard case let .appleScript(number, _) = self else { return nil }
        if number == Self.automationDenied {
            return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Automation")
        }
        if Self.accessibilityErrors.contains(number) {
            return URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")
        }
        return nil
    }
}

enum AppleScriptRunner {
    @discardableResult
    static func run(_ source: String) throws -> NSAppleEventDescriptor {
        guard let script = NSAppleScript(source: source) else {
            throw Go2ShellError.launchFailed("Invalid AppleScript.")
        }
        var errorInfo: NSDictionary?
        let result = script.executeAndReturnError(&errorInfo)
        if let errorInfo {
            let number = (errorInfo[NSAppleScript.errorNumber] as? Int) ?? -1
            let message = (errorInfo[NSAppleScript.errorMessage] as? String) ?? "AppleScript error"
            throw Go2ShellError.appleScript(number: number, message: message)
        }
        return result
    }
}

/// Resolves the folder shown in the front Finder window.
enum FinderPathResolver {
    static let script = """
    tell application id "com.apple.finder"
        if (count of Finder windows) is 0 then
            set targetItem to desktop
        else
            set targetItem to target of front Finder window
        end if
        return POSIX path of (targetItem as alias)
    end tell
    """

    /// Returns the resolved directory. Throws only for permission errors; other failures fall back to Home.
    static func resolve() throws -> String {
        let raw: String
        do {
            raw = try AppleScriptRunner.run(script).stringValue ?? ""
        } catch let error as Go2ShellError {
            if case let .appleScript(number, _) = error, number == Go2ShellError.automationDenied {
                throw error
            }
            return NSHomeDirectory()
        }
        guard !raw.isEmpty else { return NSHomeDirectory() }

        var isDirectory: ObjCBool = false
        let path = PathNormalizer.normalize(raw)
        guard FileManager.default.fileExists(atPath: path, isDirectory: &isDirectory) else {
            return NSHomeDirectory()
        }
        return isDirectory.boolValue ? path : (path as NSString).deletingLastPathComponent
    }
}

/// Executes a `LaunchPlan`.
enum TerminalLauncher {
    static func launch(_ plan: LaunchPlan, completion: @escaping (Error?) -> Void) {
        switch plan {
        case let .appleScript(_, _, source):
            do {
                try AppleScriptRunner.run(source)
                completion(nil)
            } catch {
                completion(error)
            }
        case let .openDirectory(terminal, path):
            guard let appURL = NSWorkspace.shared.urlForApplication(withBundleIdentifier: terminal.bundleIdentifier) else {
                completion(Go2ShellError.terminalNotFound(terminal.name))
                return
            }
            let configuration = NSWorkspace.OpenConfiguration()
            configuration.activates = true
            NSWorkspace.shared.open([URL(fileURLWithPath: path, isDirectory: true)],
                                    withApplicationAt: appURL,
                                    configuration: configuration) { _, error in
                DispatchQueue.main.async { completion(error) }
            }
        }
    }

    /// Plans and launches; if Terminal's tab mode fails for lack of Accessibility, retries as a new window.
    static func launch(path: String, preferences: Preferences, completion: @escaping (Error?) -> Void) {
        let terminal = InstalledTerminals.resolve(preferences.terminalIdentifier)
        let plan = LaunchPlanner.plan(path: path, terminal: terminal, preferences: preferences)
        launch(plan) { error in
            if let error = error as? Go2ShellError,
               case let .appleScript(number, _) = error,
               Go2ShellError.accessibilityErrors.contains(number),
               terminal == .terminal, preferences.openMode == .tab {
                var fallback = preferences
                fallback.openMode = .window
                launch(LaunchPlanner.plan(path: path, terminal: terminal, preferences: fallback), completion: completion)
                return
            }
            completion(error)
        }
    }
}

enum ErrorPresenter {
    static func present(_ error: Error) {
        NSApp.activate(ignoringOtherApps: true)
        let alert = NSAlert()
        alert.alertStyle = .warning
        alert.messageText = "Go2Shell"
        alert.informativeText = error.localizedDescription
        alert.addButton(withTitle: "OK")
        let settingsURL = (error as? Go2ShellError)?.settingsURL
        if settingsURL != nil {
            alert.addButton(withTitle: "Open System Settings")
        }
        if alert.runModal() == .alertSecondButtonReturn, let settingsURL {
            NSWorkspace.shared.open(settingsURL)
        }
    }
}
