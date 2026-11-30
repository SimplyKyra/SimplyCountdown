//
//  CountdownChanges.swift
//  SimplyCountdown
//
//  One place to call after any committed change (save, delete, checklist tick), so
//  widgets refresh. Step 7 adds pushing the watch snapshot here too.
//

import WidgetKit

@MainActor
enum CountdownChanges {
    static func didChange() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
