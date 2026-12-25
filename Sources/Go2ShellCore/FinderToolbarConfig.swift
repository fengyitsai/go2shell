import Foundation

/// Pure manipulation of Finder's `NSToolbar Configuration Browser` dictionary.
public enum FinderToolbarConfig {
    public static let finderDomain = "com.apple.finder"
    public static let configKey = "NSToolbar Configuration Browser"
    public static let itemIdentifiersKey = "TB Item Identifiers"
    public static let defaultItemIdentifiersKey = "TB Default Item Identifiers"
    public static let itemPlistsKey = "TB Item Plists"
    public static let locationItemIdentifier = "com.apple.finder.loc "
    public static let searchItemIdentifier = "com.apple.finder.SRCH"

    public static let urlStringKey = "_CFURLString"
    public static let urlStringTypeKey = "_CFURLStringType"
    public static let aliasDataKey = "_CFURLAliasData"
    public static let urlStringTypeFileURL = 15

    public static let fallbackDefaultIdentifiers: [String] = [
        "com.apple.finder.BACK",
        "com.apple.finder.SWCH",
        "NSToolbarSpaceItem",
        "com.apple.finder.ARNG",
        "NSToolbarSpaceItem",
        "com.apple.finder.SHAR",
        "com.apple.finder.LABL",
        "com.apple.finder.ACTN",
        "NSToolbarSpaceItem",
        "com.apple.finder.SRCH",
    ]

    /// Builds a `TB Item Plists` entry dictionary for a custom toolbar app/folder.
    public static func makeItemPlist(urlString: String, aliasData: Data?) -> [String: Any] {
        var entry: [String: Any] = [
            urlStringKey: urlString,
            urlStringTypeKey: urlStringTypeFileURL,
        ]
        if let aliasData {
            entry[aliasDataKey] = aliasData
        }
        return entry
    }

    /// Returns true if a `TB Item Plists` entry refers to any Go2Shell or Go2ShellHelper bundle
    /// (including broken/stale aliases left behind by an earlier installation).
    public static func isGo2ShellEntry(_ entry: [String: Any],
                                       resolveURL: (String) -> String? = defaultResolveURL) -> Bool {
        if let urlString = entry[urlStringKey] as? String {
            if matchesGo2ShellName(urlString) {
                return true
            }
            if let resolved = resolveURL(urlString), matchesGo2ShellName(resolved) {
                return true
            }
        }
        if let aliasData = entry[aliasDataKey] as? Data {
            let ascii = String(decoding: aliasData, as: UTF8.self)
            if matchesGo2ShellName(ascii) {
                return true
            }
        }
        return false
    }

    /// Returns true when the toolbar contains a valid item resolving to `helperPath`.
    public static func isInstalled(in config: [String: Any],
                                   helperPath: String,
                                   resolveURL: (String) -> String? = defaultResolveURL) -> Bool {
        let target = PathNormalizer.normalize(helperPath)
        guard let identifiers = config[itemIdentifiersKey] as? [String],
              let plists = config[itemPlistsKey] as? [String: Any] else {
            return false
        }
        for (index, identifier) in identifiers.enumerated() where identifier == locationItemIdentifier {
            guard let entry = plists[String(index)] as? [String: Any],
                  let urlString = entry[urlStringKey] as? String,
                  let resolved = resolveURL(urlString) else {
                continue
            }
            if PathNormalizer.normalize(resolved) == target {
                return true
            }
        }
        return false
    }

    /// Removes all Go2Shell / Go2ShellHelper entries and inserts a single entry for the helper,
    /// keeping `TB Item Plists` indices synchronized for all other custom toolbar items.
    public static func installing(entry: [String: Any],
                                  into config: [String: Any],
                                  resolveURL: (String) -> String? = defaultResolveURL) -> [String: Any] {
        var updated = removingGo2ShellItems(from: config, resolveURL: resolveURL)
        var identifiers = (updated[itemIdentifiersKey] as? [String])
            ?? (updated[defaultItemIdentifiersKey] as? [String])
            ?? fallbackDefaultIdentifiers
        let oldPlists = (updated[itemPlistsKey] as? [String: Any]) ?? [:]

        let insertIndex = identifiers.firstIndex(of: searchItemIdentifier) ?? identifiers.count
        identifiers.insert(locationItemIdentifier, at: insertIndex)

        var newPlists: [String: Any] = [:]
        for (key, value) in oldPlists {
            if let oldIndex = Int(key) {
                let shifted = oldIndex >= insertIndex ? oldIndex + 1 : oldIndex
                newPlists[String(shifted)] = value
            } else {
                newPlists[key] = value
            }
        }
        newPlists[String(insertIndex)] = entry

        updated[itemIdentifiersKey] = identifiers
        updated[itemPlistsKey] = newPlists
        return updated
    }

    /// Removes all Go2Shell / Go2ShellHelper entries from the toolbar configuration,
    /// re-indexing `TB Item Plists` for any remaining custom items.
    public static func removingGo2ShellItems(from config: [String: Any],
                                             resolveURL: (String) -> String? = defaultResolveURL) -> [String: Any] {
        guard let identifiers = config[itemIdentifiersKey] as? [String] else {
            return config
        }
        let oldPlists = (config[itemPlistsKey] as? [String: Any]) ?? [:]

        var newIdentifiers: [String] = []
        var newPlists: [String: Any] = [:]

        for (key, value) in oldPlists where Int(key) == nil {
            newPlists[key] = value
        }

        for (oldIndex, identifier) in identifiers.enumerated() {
            let key = String(oldIndex)
            if identifier == locationItemIdentifier,
               let entry = oldPlists[key] as? [String: Any],
               isGo2ShellEntry(entry, resolveURL: resolveURL) {
                continue
            }
            let newIndex = newIdentifiers.count
            newIdentifiers.append(identifier)
            if let value = oldPlists[key] {
                newPlists[String(newIndex)] = value
            }
        }

        var updated = config
        updated[itemIdentifiersKey] = newIdentifiers
        updated[itemPlistsKey] = newPlists
        return updated
    }

    public static func defaultResolveURL(_ urlString: String) -> String? {
        guard let url = URL(string: urlString) else { return nil }
        return (url as NSURL).filePathURL?.path
    }

    private static func matchesGo2ShellName(_ text: String) -> Bool {
        let lower = text.lowercased()
        return lower.contains("go2shellhelper.app") || lower.contains("go2shell.app")
    }
}
