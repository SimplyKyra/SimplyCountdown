//
//  NavigationCoordinator.swift
//  SimplyCountdown
//
//  Same shape as Simply Remember It's coordinator, trimmed to two tabs.
//

import SwiftUI
import Observation
import AppBase
import UserSettings

@Observable
@MainActor
final class NavigationCoordinator: BaseNavigationCoordinator {
    /// Tab IDs match `StringConstants.entryTabControlsCountdown`: 0 Countdowns, 1 Settings.
    var selectedTab: Int = StringConstants.defaultSelectedTabID

    /// What the Countdowns split shows beside its list (or pushes, when collapsed).
    /// Held here so widget taps and deep links can set it.
    var countdownsSelection: StringConstants.entrySecondaryDestination? = nil

    var pathSettings = NavigationPath()

    override init() {}

    func goToDestination(tabNum: Int, dest: StringConstants.entrySecondaryDestination) {
        selectedTab = tabNum
        switch tabNum {
        case 0:
            countdownsSelection = dest
        case 1:
            pathSettings.append(dest)
        default:
            break
        }
    }
}
