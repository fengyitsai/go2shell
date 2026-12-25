import AppKit
import Go2ShellCore

/// Installs or removes `Go2ShellHelper.app` in Finder's browser toolbar.
enum FinderToolbarInstaller {
    static var helperBundleURL: URL {
        let bundleURL = Bundle.main.bundleURL
        if AppRole.detect(bundleIdentifier: Bundle.main.bundleIdentifier) == .helper {
            return bundleURL
        }
        return bundleURL.appendingPathComponent("Contents/MacOS/Go2ShellHelper.app")
    }

    static var isInstalled: Bool {
        let helper = helperBundleURL.resolvingSymlinksInPath()
        guard FileManager.default.fileExists(atPath: helper.path) else { return false }
        return FinderToolbarConfig.isInstalled(in: readConfig(), helperPath: helper.path)
    }

    static func install() throws {
        let helper = helperBundleURL
        guard FileManager.default.fileExists(atPath: helper.path) else {
            throw Go2ShellError.launchFailed("Go2ShellHelper.app could not be found inside Go2Shell.app.")
        }
        let urlString = (helper as NSURL).fileReferenceURL()?.absoluteString ?? helper.absoluteString
        let aliasData = try? helper.bookmarkData(
            options: .suitableForBookmarkFile,
            includingResourceValuesForKeys: nil,
            relativeTo: nil
        )
        let entry = FinderToolbarConfig.makeItemPlist(urlString: urlString, aliasData: aliasData)
        let updated = FinderToolbarConfig.installing(entry: entry, into: readConfig())
        try writeConfig(updated)
        restartFinder()
    }

    static func uninstall() throws {
        let updated = FinderToolbarConfig.removingGo2ShellItems(from: readConfig())
        try writeConfig(updated)
        restartFinder()
    }

    private static func readConfig() -> [String: Any] {
        CFPreferencesAppSynchronize(FinderToolbarConfig.finderDomain as CFString)
        return (CFPreferencesCopyAppValue(
            FinderToolbarConfig.configKey as CFString,
            FinderToolbarConfig.finderDomain as CFString
        ) as? [String: Any]) ?? [:]
    }

    private static func writeConfig(_ config: [String: Any]) throws {
        CFPreferencesSetAppValue(
            FinderToolbarConfig.configKey as CFString,
            config as CFPropertyList,
            FinderToolbarConfig.finderDomain as CFString
        )
        guard CFPreferencesAppSynchronize(FinderToolbarConfig.finderDomain as CFString) else {
            throw Go2ShellError.launchFailed("Could not update Finder preferences. You can still drag Go2ShellHelper.app into the Finder toolbar manually.")
        }
    }

    private static func restartFinder() {
        let process = Process()
        process.executableURL = URL(fileURLWithPath: "/usr/bin/killall")
        process.arguments = ["Finder"]
        if (try? process.run()) != nil {
            process.waitUntilExit()
        }
    }
}
