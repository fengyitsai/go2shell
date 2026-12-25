import AppKit
import SwiftUI
import Go2ShellCore

enum NSHostingControllerFactory {
    static func make<V: View>(_ view: V) -> NSViewController {
        NSHostingController(rootView: view)
    }
}

final class PreferencesModel: ObservableObject {
    let installed: [TerminalApp]
    private let store: PreferencesStore

    @Published var terminalIdentifier: String { didSet { save() } }
    @Published var openMode: OpenMode { didSet { save() } }
    @Published var command: String { didSet { save() } }

    init(store: PreferencesStore, installed: [TerminalApp]) {
        self.store = store
        self.installed = installed
        let prefs = store.load()
        let resolved = TerminalApp.resolve(bundleIdentifier: prefs.terminalIdentifier) { id in
            installed.contains { $0.bundleIdentifier == id }
        }
        terminalIdentifier = resolved.bundleIdentifier
        openMode = prefs.openMode
        command = prefs.command
    }

    var selectedTerminal: TerminalApp {
        TerminalApp.with(bundleIdentifier: terminalIdentifier) ?? .terminal
    }

    func restoreDefaultCommand() {
        command = CommandTemplate.defaultTemplate
    }

    private func save() {
        store.save(Preferences(terminalIdentifier: terminalIdentifier, command: command, openMode: openMode))
    }
}

struct PreferencesView: View {
    @ObservedObject var model: PreferencesModel
    let onTest: () -> Void

    @State private var toolbarInstalled = FinderToolbarInstaller.isInstalled
    @State private var toolbarStatusMessage: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Form {
                Picker("Open in:", selection: $model.terminalIdentifier) {
                    ForEach(model.installed) { terminal in
                        Text(terminal.name).tag(terminal.bundleIdentifier)
                    }
                }

                Picker("Using:", selection: $model.openMode) {
                    Text("New Window").tag(OpenMode.window)
                    Text("New Tab").tag(OpenMode.tab)
                }
                .pickerStyle(.segmented)
                .disabled(!model.selectedTerminal.supportsCommand)

                HStack {
                    TextField("Command:", text: $model.command)
                        .font(.system(.body, design: .monospaced))
                    Button("Restore Default") { model.restoreDefaultCommand() }
                }
                .disabled(!model.selectedTerminal.supportsCommand)
            }

            Group {
                if model.selectedTerminal.supportsCommand {
                    Text("“%PATH%” is replaced with the quoted folder path. New Tab in Terminal requires Accessibility permission.")
                } else {
                    Text("\(model.selectedTerminal.name) opens directly at the folder; the command and window/tab options don’t apply.")
                }
            }
            .font(.caption)
            .foregroundStyle(.secondary)

            HStack {
                Spacer()
                Button("Test (open Home folder)", action: onTest)
            }

            Divider()

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Finder Toolbar").font(.headline)
                    Spacer()
                    Text(toolbarInstalled ? "Installed" : "Not installed")
                        .font(.caption)
                        .foregroundStyle(toolbarInstalled ? .green : .secondary)
                }
                Text("Add Go2Shell to the Finder toolbar with one click (restarts Finder briefly). Click the toolbar button to open a terminal, or ⌥-click it to open these preferences.")
                    .font(.callout)
                    .fixedSize(horizontal: false, vertical: true)

                HStack {
                    Button(toolbarInstalled ? "Reinstall to Finder Toolbar" : "Add to Finder Toolbar") {
                        performToolbarAction(expectedInstalled: true) { try FinderToolbarInstaller.install() }
                    }
                    if toolbarInstalled {
                        Button("Remove") {
                            performToolbarAction(expectedInstalled: false) { try FinderToolbarInstaller.uninstall() }
                        }
                    }
                    Spacer()
                    Button("Reveal Helper") {
                        let helper = FinderToolbarInstaller.helperBundleURL
                        let target = FileManager.default.fileExists(atPath: helper.path) ? helper : Bundle.main.bundleURL
                        NSWorkspace.shared.activateFileViewerSelecting([target])
                    }
                }

                if let toolbarStatusMessage {
                    Text(toolbarStatusMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
        }
        .padding(20)
        .frame(width: 520)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in
            toolbarInstalled = FinderToolbarInstaller.isInstalled
        }
    }

    private func performToolbarAction(expectedInstalled: Bool, _ action: () throws -> Void) {
        do {
            try action()
            toolbarInstalled = FinderToolbarInstaller.isInstalled
            if expectedInstalled {
                toolbarStatusMessage = toolbarInstalled
                    ? "Added to Finder toolbar."
                    : "Updated Finder preferences; reopen a Finder window to confirm."
            } else {
                toolbarStatusMessage = toolbarInstalled
                    ? "Could not confirm removal from Finder toolbar."
                    : "Removed from Finder toolbar."
            }
        } catch {
            toolbarStatusMessage = error.localizedDescription
        }
    }
}
