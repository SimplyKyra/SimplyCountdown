//
//  Extension-StringConstants-App.swift
//  SimplyCountdown
//

import Foundation
import UserSettings

extension StringConstants {
    // MARK: Contact
    static let myEmail = "mail@simplykyra.com"

    // MARK: Navigation - Tab Controls
    static let entryTabControlsCountdown = [
        tabControl(id: 0, displayName: "Countdowns", systemImageName: "hourglass", usesSplitView: true),
        tabControl(id: 1, displayName: "Settings", systemImageName: "gearshape", usesSplitView: false),
    ]
    static let defaultSelectedTabID = 0

    // MARK: Navigation - Inner Destination
    enum entrySecondaryDestination: Hashable {
        // Default
        case empty
        // Countdowns
        case countdownDetail(Countdown)
        // Settings
        case settingsCounting
        case settingsWatch
        case settingsAbout
    }
}
