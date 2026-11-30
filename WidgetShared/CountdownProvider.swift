//
//  CountdownProvider.swift
//  WidgetShared (iOS widget + watch widget)
//

import WidgetKit
import Foundation

nonisolated struct CountdownEntry: TimelineEntry, Sendable {
    let date: Date
    let snapshot: CountdownSnapshot?
    /// This widget instance's own "how to count", or nil for Auto.
    let widgetStyle: CountStyle?
    let deviceDefaults: DeviceCountDefaults
    /// Smart Stack relevance score (0–100). Stored as a plain number to keep the
    /// entry Sendable; WidgetKit reads `relevance` below.
    let relevanceScore: Float?

    var relevance: TimelineEntryRelevance? {
        relevanceScore.map { TimelineEntryRelevance(score: $0) }
    }

    var reading: CountdownReading? {
        guard let snapshot else { return nil }
        return CountdownCounter.reading(
            for: snapshot.timing,
            widgetStyle: widgetStyle,
            deviceDefaults: deviceDefaults,
            now: date,
            calendar: .autoupdatingCurrent
        )
    }

    var note: String? {
        guard let snapshot else { return nil }
        return CountdownCounter.note(
            notes: snapshot.notes,
            dayOfNote: snapshot.dayOfNote,
            timing: snapshot.timing,
            now: date,
            calendar: .autoupdatingCurrent
        )
    }

    static func placeholder(deviceDefaults: DeviceCountDefaults = .iPhone) -> CountdownEntry {
        CountdownEntry(date: .now, snapshot: .sample, widgetStyle: nil, deviceDefaults: deviceDefaults, relevanceScore: nil)
    }
}

nonisolated struct CountdownProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CountdownEntry {
        .placeholder()
    }

    func snapshot(for configuration: CountdownWidgetIntent, in context: Context) async -> CountdownEntry {
        if context.isPreview {
            return .placeholder(deviceDefaults: await MainActor.run { DeviceCountDefaultsStore.load() })
        }
        return await entries(for: configuration, now: .now).entries.first ?? .placeholder()
    }

#if os(watchOS)
    /// Empty on purpose: from watchOS 26, no recommendations means the widget is
    /// configured on the watch face or in the Smart Stack, so she can pick which
    /// countdown and how to count, the same as on the phone.
    func recommendations() -> [AppIntentRecommendation<CountdownWidgetIntent>] {
        []
    }
#endif

    func timeline(for configuration: CountdownWidgetIntent, in context: Context) async -> Timeline<CountdownEntry> {
        let result = await entries(for: configuration, now: .now)
        return Timeline(entries: result.entries, policy: .after(result.reloadAfter))
    }

    private func entries(for configuration: CountdownWidgetIntent, now: Date) async -> (entries: [CountdownEntry], reloadAfter: Date) {
        let calendar = Calendar.autoupdatingCurrent
        let deviceDefaults = await MainActor.run { DeviceCountDefaultsStore.load() }
        let widgetStyle = configuration.countStyle.countStyle

        let snapshot: CountdownSnapshot?
        if let id = configuration.countdown?.id {
            snapshot = await WidgetSnapshotSource.snapshot(id: id)
        } else {
            snapshot = await WidgetSnapshotSource.defaultSnapshot(now: now, calendar: calendar)
        }

        guard let snapshot else {
            // Nothing to show yet: check back in an hour (or when the app reloads us).
            let entry = CountdownEntry(date: now, snapshot: nil, widgetStyle: widgetStyle, deviceDefaults: deviceDefaults, relevanceScore: nil)
            return ([entry], now.addingTimeInterval(3_600))
        }

        let style = CountdownCounter.resolvedStyle(for: snapshot.timing, widgetStyle: widgetStyle, deviceDefaults: deviceDefaults)
        let plan = CountdownTimelinePlanner.plan(for: snapshot.timing, style: style, now: now, calendar: calendar)
        let entries = plan.entryDates.map { date in
            CountdownEntry(
                date: date,
                snapshot: snapshot,
                widgetStyle: widgetStyle,
                deviceDefaults: deviceDefaults,
                relevanceScore: Self.relevanceScore(for: snapshot.timing, at: date, calendar: calendar)
            )
        }
        return (entries, plan.reloadAfter)
    }

    /// Rises as the day gets close, so it moves up a Smart Stack; drops once done.
    static func relevanceScore(for timing: CountdownTiming, at date: Date, calendar: Calendar) -> Float {
        if CountdownCounter.isDone(timing, now: date, calendar: calendar) {
            return 0
        }
        let sleeps = CountdownCounter.sleeps(from: date, to: timing.targetDate, calendar: calendar)
        return switch sleeps {
        case 0: 100
        case 1: 80
        case 2...3: 50
        case 4...7: 25
        default: 5
        }
    }
}
