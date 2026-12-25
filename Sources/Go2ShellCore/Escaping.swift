import Foundation

public enum ShellQuoting {
    /// Quotes `value` as a POSIX shell single-quoted word. `'` becomes `'\''`.
    public static func singleQuote(_ value: String) -> String {
        "'" + value.replacingOccurrences(of: "'", with: "'\\''") + "'"
    }
}

public enum AppleScriptString {
    /// Returns an AppleScript string literal (including surrounding quotes).
    public static func literal(_ value: String) -> String {
        let escaped = value
            .replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
        return "\"" + escaped + "\""
    }
}

public enum CommandTemplate {
    public static let placeholder = "%PATH%"
    public static let defaultTemplate = "cd %PATH%; clear; pwd"

    /// Renders the command for `path`.
    /// - Every `%PATH%` is replaced by the single-quoted path.
    /// - Templates without a placeholder are prefixed with `cd '<path>'; `.
    /// - Empty templates become `cd '<path>'`.
    public static func render(template: String, path: String) -> String {
        let quoted = ShellQuoting.singleQuote(path)
        let trimmed = template.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            return "cd \(quoted)"
        }
        if trimmed.contains(placeholder) {
            return trimmed.replacingOccurrences(of: placeholder, with: quoted)
        }
        return "cd \(quoted); \(trimmed)"
    }
}

public enum PathNormalizer {
    /// Strips trailing slashes except for root.
    public static func normalize(_ path: String) -> String {
        var result = path
        while result.count > 1 && result.hasSuffix("/") {
            result.removeLast()
        }
        return result.isEmpty ? "/" : result
    }
}
