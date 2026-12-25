# Go2Shell

A native Swift macOS app for the Finder toolbar: click the button in any Finder window to open a terminal in the current folder.

- Universal binary (Apple Silicon + Intel), macOS 13+
- Supports Terminal, iTerm2 (new window / new tab, custom command template), Ghostty, Warp, WezTerm, Alacritty, and kitty
- Embedded `Go2ShellHelper.app` for the Finder toolbar + one-click **Add to Finder Toolbar** / **Remove** in Preferences
- Zero third-party dependencies

## Build

```bash
scripts/build-app.sh          # -> build/Go2Shell.app and build/Go2Shell.zip
swift test                    # unit tests
scripts/e2e-dryrun.sh         # packaged binary dry-run and signature checks
```

## Install

1. Copy `build/Go2Shell.app` to `/Applications`.
2. Open `Go2Shell.app` from `/Applications` (right-click › Open on first launch, since it is ad-hoc signed) to configure your terminal and options.
3. Click **Add to Finder Toolbar** (restarts Finder briefly). You can also click **Reveal Helper** and hold **⌘** to drag `Go2ShellHelper.app` into a Finder toolbar manually.
4. Click the toolbar button in any folder (including `/Applications`). When macOS asks to allow Go2Shell to control Finder and your terminal, click **Allow**.

To open preferences again: open `Go2Shell.app` from `/Applications`, or **⌥-click** the toolbar button.

## Command Template

`%PATH%` is replaced with the POSIX single-quoted folder path. Default: `cd %PATH%; clear; pwd`.
A template without `%PATH%` is prefixed with `cd '<folder>'; `.

## Permissions

| Feature | Permission |
|---|---|
| Read Finder folder, drive Terminal / iTerm2 | Automation |
| Terminal.app **New Tab** (⌘T keystroke) | Accessibility (falls back to new window if denied) |

## Command Line

```bash
Go2Shell.app/Contents/MacOS/Go2Shell --preferences
Go2Shell.app/Contents/MacOS/Go2Shell --install-toolbar
Go2Shell.app/Contents/MacOS/Go2Shell --uninstall-toolbar
Go2Shell.app/Contents/MacOS/Go2Shell --dry-run "/some/path" [--terminal com.googlecode.iterm2] [--tab] [--command 'ls']
```

## License

Released under the [MIT License](LICENSE).

*Disclaimer: This is an independent open-source project and is not affiliated with or endorsed by ZipZapMac.*
