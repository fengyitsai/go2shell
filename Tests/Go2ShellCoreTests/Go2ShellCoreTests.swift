import XCTest
@testable import Go2ShellCore

final class EscapingTests: XCTestCase {
    func testSingleQuoteSimple() {
        XCTAssertEqual(ShellQuoting.singleQuote("/Users/me/My Folder"), "'/Users/me/My Folder'")
    }

    func testSingleQuoteEmbeddedQuote() {
        XCTAssertEqual(ShellQuoting.singleQuote("/tmp/it's"), "'/tmp/it'\\''s'")
    }

    func testSingleQuoteShellMetacharactersAreLiteral() {
        XCTAssertEqual(ShellQuoting.singleQuote("/tmp/$HOME `x` \"y\""), "'/tmp/$HOME `x` \"y\"'")
    }

    func testAppleScriptLiteral() {
        XCTAssertEqual(AppleScriptString.literal("echo \"a\\b\""), "\"echo \\\"a\\\\b\\\"\"")
    }

    func testDefaultTemplate() {
        XCTAssertEqual(CommandTemplate.render(template: CommandTemplate.defaultTemplate, path: "/Users/me/My Folder"),
                       "cd '/Users/me/My Folder'; clear; pwd")
    }

    func testMultiplePlaceholders() {
        XCTAssertEqual(CommandTemplate.render(template: "cd %PATH% && echo %PATH%", path: "/a"),
                       "cd '/a' && echo '/a'")
    }

    func testTemplateWithoutPlaceholder() {
        XCTAssertEqual(CommandTemplate.render(template: "ls -la", path: "/a b"), "cd '/a b'; ls -la")
    }

    func testEmptyTemplate() {
        XCTAssertEqual(CommandTemplate.render(template: "   \n", path: "/a"), "cd '/a'")
    }

    func testPathNormalizer() {
        XCTAssertEqual(PathNormalizer.normalize("/Users/me/Projects/"), "/Users/me/Projects")
        XCTAssertEqual(PathNormalizer.normalize("/Users/me//"), "/Users/me")
        XCTAssertEqual(PathNormalizer.normalize("/"), "/")
        XCTAssertEqual(PathNormalizer.normalize("/a"), "/a")
    }
}

final class TerminalAppTests: XCTestCase {
    func testOnlyInstalledListed() {
        let installed = TerminalApp.installed { $0 == "com.googlecode.iterm2" }
        XCTAssertEqual(installed, [.terminal, .iTerm2])
    }

    func testMissingTerminalFallsBackToTerminal() {
        XCTAssertEqual(TerminalApp.resolve(bundleIdentifier: "com.mitchellh.ghostty") { _ in false }, .terminal)
        XCTAssertEqual(TerminalApp.resolve(bundleIdentifier: "bogus") { _ in true }, .terminal)
        XCTAssertEqual(TerminalApp.resolve(bundleIdentifier: "com.googlecode.iterm2") { _ in true }, .iTerm2)
    }

    func testCaseInsensitiveLookup() {
        XCTAssertEqual(TerminalApp.with(bundleIdentifier: "com.apple.terminal"), .terminal)
    }

    func testStrategies() {
        XCTAssertTrue(TerminalApp.terminal.supportsCommand)
        XCTAssertTrue(TerminalApp.iTerm2.supportsCommand)
        for app in [TerminalApp.ghostty, .warp, .wezTerm, .alacritty, .kitty] {
            XCTAssertEqual(app.strategy, .openDirectory, app.name)
        }
    }
}

final class PreferencesTests: XCTestCase {
    private var suiteName: String!
    private var defaults: UserDefaults!

    override func setUp() {
        suiteName = "Go2ShellTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
    }

    func testFirstLaunchDefaults() {
        let prefs = PreferencesStore(defaults: defaults).load()
        XCTAssertEqual(prefs.terminalIdentifier, "com.apple.Terminal")
        XCTAssertEqual(prefs.command, "cd %PATH%; clear; pwd")
        XCTAssertEqual(prefs.openMode, .window)
    }

    func testPersistsSettings() {
        let store = PreferencesStore(defaults: defaults)
        store.save(Preferences(terminalIdentifier: "com.googlecode.iterm2", command: "ls", openMode: .tab))
        XCTAssertEqual(defaults.string(forKey: "Terminal Identifier"), "com.googlecode.iterm2")
        XCTAssertEqual(defaults.string(forKey: "Terminal Command"), "ls")
        XCTAssertEqual(defaults.object(forKey: "Use Window") as? Bool, false)
        XCTAssertEqual(store.load(), Preferences(terminalIdentifier: "com.googlecode.iterm2", command: "ls", openMode: .tab))
    }
}

final class LaunchPlannerTests: XCTestCase {
    func testTerminalWindow() {
        let plan = LaunchPlanner.plan(path: "/tmp/a b/", terminal: .terminal, preferences: .defaults)
        guard case let .appleScript(terminal, command, source) = plan else { return XCTFail() }
        XCTAssertEqual(terminal, .terminal)
        XCTAssertEqual(command, "cd '/tmp/a b'; clear; pwd")
        XCTAssertTrue(source.contains("do script \"cd '/tmp/a b'; clear; pwd\""))
        XCTAssertFalse(source.contains("System Events"))
        XCTAssertTrue(source.contains("activate"))
    }

    func testTerminalTab() {
        var prefs = Preferences.defaults
        prefs.openMode = .tab
        guard case let .appleScript(_, _, source) = LaunchPlanner.plan(path: "/a", terminal: .terminal, preferences: prefs) else { return XCTFail() }
        XCTAssertTrue(source.contains("keystroke \"t\" using command down"))
        XCTAssertTrue(source.contains("in front window"))
        XCTAssertTrue(source.contains("if (count of windows) is 0 then"))
    }

    func testITermWindow() {
        guard case let .appleScript(_, _, source) = LaunchPlanner.plan(path: "/a", terminal: .iTerm2, preferences: .defaults) else { return XCTFail() }
        XCTAssertTrue(source.contains("create window with default profile"))
        XCTAssertFalse(source.contains("create tab"))
        XCTAssertTrue(source.contains("write text \"cd '/a'; clear; pwd\""))
    }

    func testITermTabWithoutWindows() {
        var prefs = Preferences.defaults
        prefs.openMode = .tab
        guard case let .appleScript(_, _, source) = LaunchPlanner.plan(path: "/a", terminal: .iTerm2, preferences: prefs) else { return XCTFail() }
        XCTAssertTrue(source.contains("if (count of windows) is 0 then"))
        XCTAssertTrue(source.contains("create window with default profile"))
        XCTAssertTrue(source.contains("create tab with default profile"))
    }

    func testCommandEscapedForAppleScript() {
        var prefs = Preferences.defaults
        prefs.command = "echo \"%PATH%\" \\"
        guard case let .appleScript(_, command, source) = LaunchPlanner.plan(path: "/a", terminal: .terminal, preferences: prefs) else { return XCTFail() }
        XCTAssertEqual(command, "echo \"'/a'\" \\")
        XCTAssertTrue(source.contains(AppleScriptString.literal(command)))
    }

    func testOpenDirectory() {
        let plan = LaunchPlanner.plan(path: "/Users/me/Projects/", terminal: .ghostty, preferences: .defaults)
        XCTAssertEqual(plan, .openDirectory(terminal: .ghostty, path: "/Users/me/Projects"))
        XCTAssertTrue(plan.dryRunDescription.contains("strategy: openDirectory"))
    }

    func testGeneratedScriptsCompile() throws {
        // Compiling (not running) resolves each app's scripting dictionary without sending events.
        var tab = Preferences.defaults
        tab.openMode = .tab
        var terminals = [TerminalApp.terminal]
        if FileManager.default.fileExists(atPath: "/Applications/iTerm.app") {
            terminals.append(.iTerm2)
        }
        for terminal in terminals {
            for prefs in [Preferences.defaults, tab] {
                guard case let .appleScript(_, _, source) = LaunchPlanner.plan(path: "/tmp/it's \"x\" \\", terminal: terminal, preferences: prefs) else { return XCTFail() }
                let script = try XCTUnwrap(NSAppleScript(source: source))
                var error: NSDictionary?
                let compiled = script.compileAndReturnError(&error)
                if !compiled, (error?[NSAppleScript.errorNumber] as? Int) == -1728 {
                    // Launch Services lookup unavailable (e.g. sandboxed CI) – cannot load the dictionary.
                    throw XCTSkip("Cannot resolve \(terminal.bundleIdentifier) in this environment")
                }
                XCTAssertTrue(compiled, "\(terminal.name) \(prefs.openMode): \(String(describing: error))\n\(source)")
            }
        }
    }
}

final class LaunchModeDeciderTests: XCTestCase {
    func testRoleDetection() {
        XCTAssertEqual(AppRole.detect(bundleIdentifier: "com.go2shell.native.helper"), .helper)
        XCTAssertEqual(AppRole.detect(bundleIdentifier: "com.go2shell.native"), .main)
        XCTAssertEqual(AppRole.detect(bundleIdentifier: nil), .main)
    }

    func testMainAppAlwaysShowsPreferences() {
        XCTAssertEqual(LaunchModeDecider.decide(role: .main, optionKeyHeld: false, preferencesFlag: false), .preferences)
        XCTAssertEqual(LaunchModeDecider.decide(role: .main, optionKeyHeld: true, preferencesFlag: false), .preferences)
    }

    func testHelperLaunchesByDefault() {
        XCTAssertEqual(LaunchModeDecider.decide(role: .helper, optionKeyHeld: false, preferencesFlag: false), .launch)
    }

    func testHelperOptionKeyOrFlagShowsPreferences() {
        XCTAssertEqual(LaunchModeDecider.decide(role: .helper, optionKeyHeld: true, preferencesFlag: false), .preferences)
        XCTAssertEqual(LaunchModeDecider.decide(role: .helper, optionKeyHeld: false, preferencesFlag: true), .preferences)
    }
}

final class FinderToolbarConfigTests: XCTestCase {
    private let helperPath = "/Applications/Go2Shell.app/Contents/MacOS/Go2ShellHelper.app"

    func testInstallReplacesStaleAndDuplicateEntriesAndPreservesOtherCustomItems() {
        let staleAlias = Data("Applications/Go2Shell.app/Contents/MacOS/Go2ShellHelper.app".utf8)
        let config: [String: Any] = [
            FinderToolbarConfig.itemIdentifiersKey: [
                "com.apple.finder.BACK",
                FinderToolbarConfig.locationItemIdentifier, // index 1: stale Go2ShellHelper
                FinderToolbarConfig.locationItemIdentifier, // index 2: old Go2Shell.app
                FinderToolbarConfig.locationItemIdentifier, // index 3: unrelated user app
                FinderToolbarConfig.searchItemIdentifier,   // index 4: SRCH
            ],
            FinderToolbarConfig.itemPlistsKey: [
                "1": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=1.1/", aliasData: staleAlias),
                "2": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=1.2/", aliasData: nil),
                "3": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=1.3/", aliasData: nil),
            ],
        ]
        let resolver: (String) -> String? = { url in
            switch url {
            case "file:///.file/id=1.1/": return nil
            case "file:///.file/id=1.2/": return "/Applications/Go2Shell.app"
            case "file:///.file/id=1.3/": return "/Applications/Other.app"
            case "file:///.file/id=2.0/": return self.helperPath
            default: return nil
            }
        }

        XCTAssertFalse(FinderToolbarConfig.isInstalled(in: config, helperPath: helperPath, resolveURL: resolver))

        let newEntry = FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=2.0/", aliasData: nil)
        let updated = FinderToolbarConfig.installing(entry: newEntry, into: config, resolveURL: resolver)

        let ids = updated[FinderToolbarConfig.itemIdentifiersKey] as? [String]
        XCTAssertEqual(ids, [
            "com.apple.finder.BACK",
            FinderToolbarConfig.locationItemIdentifier, // index 1: Other.app shifted from 3 -> 1
            FinderToolbarConfig.locationItemIdentifier, // index 2: Go2ShellHelper inserted before SRCH
            FinderToolbarConfig.searchItemIdentifier,   // index 3: SRCH
        ])
        let plists = updated[FinderToolbarConfig.itemPlistsKey] as? [String: [String: Any]]
        XCTAssertEqual(plists?["1"]?[FinderToolbarConfig.urlStringKey] as? String, "file:///.file/id=1.3/")
        XCTAssertEqual(plists?["2"]?[FinderToolbarConfig.urlStringKey] as? String, "file:///.file/id=2.0/")
        XCTAssertNil(plists?["3"])
        XCTAssertTrue(FinderToolbarConfig.isInstalled(in: updated, helperPath: helperPath, resolveURL: resolver))
    }

    func testRemoveShiftsSubsequentCustomItemIndices() {
        let config: [String: Any] = [
            FinderToolbarConfig.itemIdentifiersKey: [
                FinderToolbarConfig.locationItemIdentifier, // index 0: Go2ShellHelper
                FinderToolbarConfig.locationItemIdentifier, // index 1: Other.app
                FinderToolbarConfig.searchItemIdentifier,
            ],
            FinderToolbarConfig.itemPlistsKey: [
                "0": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=2.0/", aliasData: nil),
                "1": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=1.3/", aliasData: nil),
            ],
        ]
        let resolver: (String) -> String? = { url in
            url == "file:///.file/id=2.0/" ? self.helperPath : "/Applications/Other.app"
        }

        let updated = FinderToolbarConfig.removingGo2ShellItems(from: config, resolveURL: resolver)
        let ids = updated[FinderToolbarConfig.itemIdentifiersKey] as? [String]
        XCTAssertEqual(ids, [
            FinderToolbarConfig.locationItemIdentifier,
            FinderToolbarConfig.searchItemIdentifier,
        ])
        let plists = updated[FinderToolbarConfig.itemPlistsKey] as? [String: [String: Any]]
        XCTAssertEqual(plists?["0"]?[FinderToolbarConfig.urlStringKey] as? String, "file:///.file/id=1.3/")
        XCTAssertNil(plists?["1"])
        XCTAssertFalse(FinderToolbarConfig.isInstalled(in: updated, helperPath: helperPath, resolveURL: resolver))
    }

    func testInstallIntoEmptyConfigUsesDefaults() {
        let entry = FinderToolbarConfig.makeItemPlist(urlString: "file:///Applications/Go2Shell.app/Contents/MacOS/Go2ShellHelper.app", aliasData: nil)
        let updated = FinderToolbarConfig.installing(entry: entry, into: [:])
        let ids = updated[FinderToolbarConfig.itemIdentifiersKey] as? [String] ?? []
        XCTAssertEqual(ids.last, FinderToolbarConfig.searchItemIdentifier)
        XCTAssertEqual(ids[ids.count - 2], FinderToolbarConfig.locationItemIdentifier)
    }

    func testInstallShiftsCustomItemAfterSearchUpward() {
        let config: [String: Any] = [
            FinderToolbarConfig.itemIdentifiersKey: [
                "com.apple.finder.BACK",
                FinderToolbarConfig.searchItemIdentifier,   // index 1
                FinderToolbarConfig.locationItemIdentifier, // index 2: after SRCH
            ],
            FinderToolbarConfig.itemPlistsKey: [
                "2": FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=9.9/", aliasData: nil),
            ],
        ]
        let resolver: (String) -> String? = { $0 == "file:///.file/id=9.9/" ? "/Applications/AfterSearch.app" : self.helperPath }
        let entry = FinderToolbarConfig.makeItemPlist(urlString: "file:///.file/id=2.0/", aliasData: nil)
        let updated = FinderToolbarConfig.installing(entry: entry, into: config, resolveURL: resolver)

        let ids = updated[FinderToolbarConfig.itemIdentifiersKey] as? [String]
        XCTAssertEqual(ids, [
            "com.apple.finder.BACK",
            FinderToolbarConfig.locationItemIdentifier, // index 1: inserted Go2ShellHelper
            FinderToolbarConfig.searchItemIdentifier,   // index 2
            FinderToolbarConfig.locationItemIdentifier, // index 3: shifted from 2 -> 3
        ])
        let plists = updated[FinderToolbarConfig.itemPlistsKey] as? [String: Any]
        XCTAssertEqual((plists?["1"] as? [String: Any])?[FinderToolbarConfig.urlStringKey] as? String, "file:///.file/id=2.0/")
        XCTAssertEqual((plists?["3"] as? [String: Any])?[FinderToolbarConfig.urlStringKey] as? String, "file:///.file/id=9.9/")
        XCTAssertNil(plists?["2"])
    }
}
