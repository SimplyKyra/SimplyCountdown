//
//  Extension-StringConstants-App.swift
//  SimplyCountdown
//

import Foundation
import UserSettings

extension StringConstants {
    // MARK: Contact
    static let myEmail = "mail@simplykyra.com"
    static func getEmailURL(addedString: String? = nil) -> URL {
        var components = URLComponents()
        components.scheme = "mailto"
        components.path = myEmail
        let subject = ["Simply Countdown App Help", addedString].compactMap { $0 }.joined(separator: " ")
        components.queryItems = [URLQueryItem(name: "subject", value: subject)]
        return components.url!
    }

    // MARK: Website (same slug pattern as Simply TBR; publish these pages before release)
    static let urlAppMainPage = URL(string: "https://www.simplykyra.com/simply-countdown/")!
    static let urlPrivacyPolicy = URL(string: "https://www.simplykyra.com/simply-countdown-privacy-policy/")!
    static let urlTermsConditions = URL(string: "https://www.simplykyra.com/simply-countdown-terms-and-conditions/")!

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
        case settingsWidgetsHelp
        case settingsAbout
    }
}
