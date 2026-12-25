import AppKit
import Go2ShellCore

final class AppDelegate: NSObject, NSApplicationDelegate {
    private var preferencesWindow: NSWindow?
    private var handledOpenRequest = false

    func applicationDidFinishLaunching(_ notification: Notification) {
        installMainMenu()
        let role = AppRole.detect(bundleIdentifier: Bundle.main.bundleIdentifier)
        let optionHeld = NSEvent.modifierFlags.contains(.option)
        let preferencesFlag = CommandLine.arguments.contains("--preferences")

        // Let `application(_:open:)` run first when folders were dropped on the icon.
        DispatchQueue.main.async { [self] in
            guard !handledOpenRequest else { return }
            let mode = LaunchModeDecider.decide(role: role,
                                                optionKeyHeld: optionHeld,
                                                preferencesFlag: preferencesFlag)
            switch mode {
            case .preferences:
                showPreferences()
            case .launch:
                let path: String
                do {
                    path = try FinderPathResolver.resolve()
                } catch {
                    ErrorPresenter.present(error)
                    NSApp.terminate(nil)
                    return
                }
                launchAndQuit(path: path)
            }
        }
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        handledOpenRequest = true
        guard let url = urls.first else { return }
        var isDirectory: ObjCBool = false
        FileManager.default.fileExists(atPath: url.path, isDirectory: &isDirectory)
        let path = isDirectory.boolValue ? url.path : url.deletingLastPathComponent().path
        if preferencesWindow == nil {
            launchAndQuit(path: path)
        } else {
            launch(path: path, quitAfterwards: false)
        }
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }

    // MARK: - Actions

    private func launchAndQuit(path: String) {
        launch(path: path, quitAfterwards: true)
    }

    func launch(path: String, quitAfterwards: Bool) {
        TerminalLauncher.launch(path: path, preferences: PreferencesStore().load()) { error in
            if let error {
                ErrorPresenter.present(error)
            }
            if quitAfterwards {
                NSApp.terminate(nil)
            }
        }
    }

    private func showPreferences() {
        NSApp.setActivationPolicy(.regular)
        if preferencesWindow == nil {
            let model = PreferencesModel(store: PreferencesStore(), installed: InstalledTerminals.list)
            let view = PreferencesView(model: model, onTest: { [weak self] in
                self?.launch(path: NSHomeDirectory(), quitAfterwards: false)
            })
            let window = NSWindow(contentViewController: NSHostingControllerFactory.make(view))
            window.title = "Go2Shell Preferences"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            preferencesWindow = window
        }
        preferencesWindow?.makeKeyAndOrderFront(nil)
        NSApp.activate(ignoringOtherApps: true)
    }

    private func installMainMenu() {
        let mainMenu = NSMenu()

        let appItem = NSMenuItem()
        let appMenu = NSMenu()
        appMenu.addItem(withTitle: "About Go2Shell", action: #selector(NSApplication.orderFrontStandardAboutPanel(_:)), keyEquivalent: "")
        appMenu.addItem(.separator())
        appMenu.addItem(withTitle: "Hide Go2Shell", action: #selector(NSApplication.hide(_:)), keyEquivalent: "h")
        appMenu.addItem(withTitle: "Quit Go2Shell", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q")
        appItem.submenu = appMenu
        mainMenu.addItem(appItem)

        let editItem = NSMenuItem()
        let editMenu = NSMenu(title: "Edit")
        editMenu.addItem(withTitle: "Undo", action: Selector(("undo:")), keyEquivalent: "z")
        editMenu.addItem(withTitle: "Redo", action: Selector(("redo:")), keyEquivalent: "Z")
        editMenu.addItem(.separator())
        editMenu.addItem(withTitle: "Cut", action: #selector(NSText.cut(_:)), keyEquivalent: "x")
        editMenu.addItem(withTitle: "Copy", action: #selector(NSText.copy(_:)), keyEquivalent: "c")
        editMenu.addItem(withTitle: "Paste", action: #selector(NSText.paste(_:)), keyEquivalent: "v")
        editMenu.addItem(withTitle: "Select All", action: #selector(NSText.selectAll(_:)), keyEquivalent: "a")
        editItem.submenu = editMenu
        mainMenu.addItem(editItem)

        let windowItem = NSMenuItem()
        let windowMenu = NSMenu(title: "Window")
        windowMenu.addItem(withTitle: "Close", action: #selector(NSWindow.performClose(_:)), keyEquivalent: "w")
        windowItem.submenu = windowMenu
        mainMenu.addItem(windowItem)

        NSApp.mainMenu = mainMenu
    }
}
