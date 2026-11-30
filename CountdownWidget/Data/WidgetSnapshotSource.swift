//
//  WidgetSnapshotSource.swift
//  CountdownWidget (iOS)
//
//  Where the shared widget code gets its data on iPhone/iPad: the App Group
//  SwiftData store, through WidgetFetchActor.
//

import Foundation

enum WidgetSnapshotSource {
    static func allSnapshots() async -> [CountdownSnapshot] {
        (try? await WidgetFetchActor.shared.allSnapshots()) ?? []
    }

    static func snapshot(id: UUID) async -> CountdownSnapshot? {
        try? await WidgetFetchActor.shared.snapshot(id: id)
    }

    static func defaultSnapshot(now: Date, calendar: Calendar) async -> CountdownSnapshot? {
        try? await WidgetFetchActor.shared.defaultSnapshot(now: now, calendar: calendar)
    }
}
