//
//  SharedConstants.swift
//  SimplyCountdown
//
//  Compiled into all four targets (iOS app, iOS widget, watch app, watch widget),
//  so keep it Foundation-only.
//

import Foundation

nonisolated enum SharedConstants {
    // MARK: App
    static let appName = "Simply Countdown"
    static let appNameShort = "Countdown"

    // MARK: Identity
    static let identityBaseID = "SimplyCountdown"
    static let identityBaseString = "com.SimplyKyra.\(identityBaseID)"

    /// The same identifier is used on iPhone/iPad and on the watch. An App Group never
    /// spans devices, so the watch's container is its own, separate one.
    static let appGroupID = "group.\(identityBaseString)"
    static let cloudKitContainerID = "iCloud.\(identityBaseString)"
    static let appGroupFilename = "\(identityBaseID).sqlite"

    // MARK: Widgets
    static let widgetURLScheme = "simplycountdown"
}
