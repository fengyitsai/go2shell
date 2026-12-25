import AppKit
import Go2ShellCore

// Entry point. `--dry-run [path]` prints the launch plan without side effects.
let arguments = Array(CommandLine.arguments.dropFirst())

if arguments.contains("--help") || arguments.contains("-h") {
    print("""
    Usage: Go2Shell [--preferences] [--install-toolbar|--uninstall-toolbar] [--dry-run [path] [--terminal <bundle-id>] [--tab|--window] [--command <template>]]
    """)
    exit(0)
}

if arguments.contains("--install-toolbar") {
    do {
        try FinderToolbarInstaller.install()
        print("Installed Go2ShellHelper to Finder toolbar.")
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

if arguments.contains("--uninstall-toolbar") {
    do {
        try FinderToolbarInstaller.uninstall()
        print("Removed Go2Shell from Finder toolbar.")
        exit(0)
    } catch {
        FileHandle.standardError.write(Data("Error: \(error.localizedDescription)\n".utf8))
        exit(1)
    }
}

if let index = arguments.firstIndex(of: "--dry-run") {
    exit(DryRun.run(arguments: arguments, dryRunIndex: index))
}

let app = NSApplication.shared
let delegate = AppDelegate()
app.delegate = delegate
app.run()
