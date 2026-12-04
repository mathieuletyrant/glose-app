import Foundation

/// The settings and the month's spending, in the defaults the app and its extensions share (the App Group).
public struct SettingsStore: @unchecked Sendable {
    public static let appGroup = "group.com.mathieuletyrant.glose"

    private let defaults: UserDefaults
    private static let settingsKey = "settings"
    private static let spendingKey = "spending"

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

    /// Adds what a call cost, in dollars, to its month.
    public func addCost(_ dollars: Double, on date: Date = .now) {
        var spending = defaults.dictionary(forKey: Self.spendingKey) as? [String: Double] ?? [:]
        spending[Self.month(of: date), default: 0] += dollars
        defaults.set(spending, forKey: Self.spendingKey)
    }

    /// What the provider's calls cost in the month of `date`, in dollars. Zero for a month without a call.
    public func cost(inMonthOf date: Date = .now) -> Double {
        (defaults.dictionary(forKey: Self.spendingKey) as? [String: Double])?[Self.month(of: date)] ?? 0
    }

    /// "2026-12", in the iPhone's own time zone: a month starts when its user sees it start.
    static func month(of date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month], from: date)
        return String(format: "%04d-%02d", parts.year ?? 0, parts.month ?? 0)
    }
}
