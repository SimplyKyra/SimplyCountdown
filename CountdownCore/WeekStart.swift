//
//  WeekStart.swift
//  SimplyCountdown
//
//  Which day the large widget's calendar rows start on. Automatic follows the
//  device's region (Sunday in the US, Monday in much of Europe). A device setting,
//  kept in the App Group like the count defaults, never synced.
//

import Foundation

nonisolated enum WeekStart: String, CaseIterable, Identifiable, Codable, Sendable {
    case automatic
    case sunday
    case monday

    var id: String { rawValue }

    var displayName: String {
        switch self {
        case .automatic: "Automatic"
        case .sunday: "Sunday"
        case .monday: "Monday"
        }
    }

    /// `calendar` with its first weekday set to match.
    func applied(to calendar: Calendar) -> Calendar {
        var calendar = calendar
        switch self {
        case .automatic: break
        case .sunday: calendar.firstWeekday = 1
        case .monday: calendar.firstWeekday = 2
        }
        return calendar
    }
}

nonisolated enum WeekStartStore {
    private static let key = "weekStart"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: SharedConstants.appGroupID) ?? .standard
    }

    static func load() -> WeekStart {
        defaults.string(forKey: key).flatMap(WeekStart.init(rawValue:)) ?? .automatic
    }

    static func save(_ value: WeekStart) {
        defaults.set(value.rawValue, forKey: key)
    }

    /// The current calendar, starting its weeks on this device's chosen day.
    static var calendar: Calendar {
        load().applied(to: .autoupdatingCurrent)
    }
}
