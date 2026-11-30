//
//  CountdownChanges.swift
//  SimplyCountdown
//
//  One place to call after any committed change (save, delete, checklist tick, a
//  settings change, or changes synced in from another device), so this device's
//  widgets and the paired watch both catch up.
//

import WidgetKit

@MainActor
enum CountdownChanges {
    static func didChange() {
        WidgetCenter.shared.reloadAllTimelines()
        WatchSyncService.shared.pushSnapshot()
    }
}
