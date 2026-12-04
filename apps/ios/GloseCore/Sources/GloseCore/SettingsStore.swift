import Foundation

/// The settings, in the defaults the app and its extensions share (the App Group).
public struct SettingsStore: @unchecked Sendable {
    public static let appGroup = "group.com.mathieuletyrant.glose"

    private let defaults: UserDefaults
    private static let settingsKey = "settings"

    public init(defaults: UserDefaults) {
        self.defaults = defaults
    }

    /// The App Group's defaults; the app's own when the group isn't granted (an unsigned build).
    public static var shared: SettingsStore {
        SettingsStore(defaults: UserDefaults(suiteName: appGroup) ?? .standard)
    }

    /// The defaults of an iPhone that saved nothing yet, or whose saved settings can't be read.
    public var settings: GloseSettings {
        get {
            guard let data = defaults.data(forKey: Self.settingsKey),
                  let settings = try? JSONDecoder().decode(GloseSettings.self, from: data)
            else { return GloseSettings() }
            return settings
        }
        nonmutating set {
            guard let data = try? JSONEncoder().encode(newValue) else { return }
            defaults.set(data, forKey: Self.settingsKey)
        }
    }
}
