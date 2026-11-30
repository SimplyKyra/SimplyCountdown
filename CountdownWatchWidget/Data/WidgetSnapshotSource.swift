//
//  WidgetSnapshotSource.swift
//  CountdownWatchWidget
//
//  Where the shared widget code gets its data on the watch: the snapshot file the
//  watch app saves when the iPhone sends one.
//

import Foundation

enum WidgetSnapshotSource {
    static func allSnapshots() async -> [CountdownSnapshot] {
        WatchSnapshotStore.load()?.countdowns ?? []
    }

    static func snapshot(id: UUID) async -> CountdownSnapshot? {
        await allSnapshots().first { $0.id == id }
    }

    static func defaultSnapshot(now: Date, calendar: Calendar) async -> CountdownSnapshot? {
        let all = await allSnapshots()
        return all.first { !CountdownCounter.isDone($0.timing, now: now, calendar: calendar) } ?? all.last
    }
}
