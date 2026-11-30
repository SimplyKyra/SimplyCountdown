//
//  CountdownWidgetIntents.swift
//  WidgetShared (iOS widget + watch widget)
//
//  Configuration for each widget instance: which countdown, and how to count. Each
//  instance is set separately, which is how the phone can show sleeps while the iPad
//  shows hours. Data comes from `WidgetSnapshotSource`, which each extension
//  defines for itself (SwiftData on iOS, the synced snapshot file on the watch).
//

import AppIntents
import WidgetKit

// MARK: - Countdown entity

struct CountdownEntity: AppEntity, Identifiable {
    static var typeDisplayRepresentation: TypeDisplayRepresentation { "Countdown" }
    static let defaultQuery = CountdownEntityQuery()

    var id: UUID
    var title: String
    var whenText: String

    var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(title: "\(title)", subtitle: "\(whenText)")
    }

    init(snapshot: CountdownSnapshot) {
        id = snapshot.id
        title = snapshot.title
        whenText = snapshot.timing.hasTime
            ? snapshot.timing.targetDate.formatted(.dateTime.month().day().hour().minute())
            : snapshot.timing.targetDate.formatted(.dateTime.month().day())
    }
}

struct CountdownEntityQuery: EntityQuery {
    func entities(for identifiers: [CountdownEntity.ID]) async throws -> [CountdownEntity] {
        await WidgetSnapshotSource.allSnapshots()
            .filter { identifiers.contains($0.id) }
            .map(CountdownEntity.init)
    }

    func suggestedEntities() async throws -> [CountdownEntity] {
        await WidgetSnapshotSource.allSnapshots().map(CountdownEntity.init)
    }

    func defaultResult() async -> CountdownEntity? {
        await WidgetSnapshotSource.defaultSnapshot(now: .now, calendar: .current).map(CountdownEntity.init)
    }
}

// MARK: - How to count

enum CountStyleOption: String, AppEnum {
    case auto, sleeps, days, timeLeft, sleepsThenTime

    static var typeDisplayRepresentation: TypeDisplayRepresentation { "How to Count" }

    static var caseDisplayRepresentations: [CountStyleOption: DisplayRepresentation] {
        [
            .auto: "Auto",
            .sleeps: "Sleeps",
            .days: "Days",
            .timeLeft: "Time left",
            .sleepsThenTime: "Sleeps, then time",
        ]
    }

    /// Nil for Auto, so the resolution order moves on to the countdown's own style.
    var countStyle: CountStyle? {
        self == .auto ? nil : CountStyle(rawValue: rawValue)
    }
}

// MARK: - Widget configuration

struct CountdownWidgetIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "Countdown" }
    static var description: IntentDescription { "Pick a countdown and how to count it." }

    /// Left empty, the widget shows whichever countdown is coming up next.
    @Parameter(title: "Countdown", description: "Leave empty to show the next one coming up.")
    var countdown: CountdownEntity?

    @Parameter(title: "How to count", default: .auto)
    var countStyle: CountStyleOption

    static var parameterSummary: some ParameterSummary {
        Summary("Show \(\.$countdown), counting in \(\.$countStyle)")
    }

    init() {}

    init(countdown: CountdownEntity?, countStyle: CountStyleOption = .auto) {
        self.countdown = countdown
        self.countStyle = countStyle
    }
}
