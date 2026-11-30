//
//  DeviceCountDefaultsStore.swift
//  SimplyCountdown
//
//  What `auto` means on this device. Kept in the App Group's UserDefaults so this
//  device's widgets read the same value, and deliberately not synced: the iPhone
//  counts sleeps while the iPad counts hours.
//

import Foundation
#if canImport(UIKit) && !os(watchOS)
import UIKit
#endif

nonisolated enum DeviceCountDefaultsStore {
    private static let key = "deviceCountDefaults"

    private static var defaults: UserDefaults {
        UserDefaults(suiteName: SharedConstants.appGroupID) ?? .standard
    }

    /// The saved value, or this platform's default if nothing has been saved.
    @MainActor
    static func load() -> DeviceCountDefaults {
        guard
            let data = defaults.data(forKey: key),
            let saved = try? JSONDecoder().decode(DeviceCountDefaults.self, from: data)
        else {
            return platformDefault
        }
        return saved.sanitized
    }

    static func save(_ value: DeviceCountDefaults) {
        guard let data = try? JSONEncoder().encode(value.sanitized) else { return }
        defaults.set(data, forKey: key)
    }

    /// iPhone counts sleeps; iPad and watch count time left.
    @MainActor
    static var platformDefault: DeviceCountDefaults {
#if os(watchOS)
        return .watch
#elseif canImport(UIKit)
        return UIDevice.current.userInterfaceIdiom == .pad ? .iPad : .iPhone
#else
        return .iPad
#endif
    }
}
