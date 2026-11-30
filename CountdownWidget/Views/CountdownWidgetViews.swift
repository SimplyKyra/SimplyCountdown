//
//  CountdownWidgetViews.swift
//  CountdownWidget
//

import SwiftUI
import WidgetKit
import AppIntents

struct CountdownWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot, let reading = entry.reading {
                switch family {
                case .systemSmall:
                    SmallCountdownView(snapshot: snapshot, reading: reading)
                case .systemMedium:
                    MediumCountdownView(entry: entry, snapshot: snapshot, reading: reading)
                case .systemLarge:
                    LargeCountdownView(entry: entry, snapshot: snapshot, reading: reading)
                case .accessoryCircular:
                    CircularCountdownView(reading: reading)
                case .accessoryRectangular:
                    RectangularCountdownView(snapshot: snapshot, reading: reading, note: entry.note)
                case .accessoryInline:
                    InlineCountdownView(snapshot: snapshot, reading: reading)
                default:
                    SmallCountdownView(snapshot: snapshot, reading: reading)
                }
            } else {
                EmptyCountdownView()
            }
        }
        .widgetURL(entry.snapshot.map { CountdownDeepLink.url(for: $0.id) })
        .containerBackground(for: .widget) {
            Color.skIvory
        }
    }
}

// MARK: - Number text (live seconds when asked for)

/// The big number. With seconds on, a live system timer; otherwise the reading's text,
/// refreshed by timeline entries.
private struct CountNumberText: View {
    let reading: CountdownReading

    var body: some View {
        if case .timeLeft(let left) = reading, left.seconds != nil {
            Text(timerInterval: Date.now...max(left.until, .now), countsDown: true)
                .monospacedDigit()
        } else if let number = reading.numberText {
            Text(number)
        }
    }
}

// MARK: - Home Screen

struct SmallCountdownView: View {
    let snapshot: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        CountdownTagView(title: snapshot.title, reading: reading, numberStyle: .title)
            .padding(4)
    }
}

struct MediumCountdownView: View {
    let entry: CountdownEntry
    let snapshot: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        let dots = CountdownProgress.dots(created: snapshot.created, timing: snapshot.timing, now: entry.date, calendar: .autoupdatingCurrent)
        HStack(spacing: 16) {
            CountdownTagView(title: snapshot.title, reading: reading, numberStyle: .title)

            VStack(alignment: .leading, spacing: 10) {
                DotsRow(filled: dots.filled, total: dots.total)
                if let note = entry.note {
                    Text(note)
                        .font(.skHandwritten(.headline))
                        .foregroundStyle(Color.skMulberry)
                        .lineLimit(2)
                        .minimumScaleFactor(0.7)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

private struct DotsRow: View {
    let filled: Int
    let total: Int

    var body: some View {
        // Wraps to two rows when there are many dots.
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: min(total, 7))
        LazyVGrid(columns: columns, alignment: .leading, spacing: 4) {
            ForEach(0..<total, id: \.self) { index in
                Circle()
                    .fill(index < filled ? Color.skMulberry : Color.skLavender.opacity(0.45))
                    .frame(width: 10, height: 10)
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(filled) of \(total) days gone")
    }
}

struct LargeCountdownView: View {
    let entry: CountdownEntry
    let snapshot: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(alignment: .center, spacing: 16) {
                CountdownTagView(title: snapshot.title, reading: reading, numberStyle: .title)
                if let note = entry.note {
                    Text(note)
                        .font(.skHandwritten(.title3))
                        .foregroundStyle(Color.skMulberry)
                        .lineLimit(3)
                        .minimumScaleFactor(0.7)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }

            CalendarStrip(days: CountdownProgress.strip(timing: snapshot.timing, now: entry.date, calendar: .autoupdatingCurrent))

            let items = Array(snapshot.uncheckedItems.prefix(3))
            if !items.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Getting ready")
                        .font(.skUnit(.caption))
                        .foregroundStyle(Color.skSlate)
                    ForEach(items) { item in
                        Button(intent: ToggleChecklistItemIntent(itemID: item.id)) {
                            HStack(alignment: .firstTextBaseline, spacing: 8) {
                                Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                                    .foregroundStyle(Color.skMulberry)
                                Text(item.text)
                                    .font(.skBody(.subheadline))
                                    .foregroundStyle(Color.skText)
                                    .lineLimit(1)
                            }
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            Spacer(minLength: 0)
        }
    }
}

private struct CalendarStrip: View {
    let days: [CountdownProgress.Day]

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(days, id: \.date) { day in
                Text(day.date, format: .dateTime.day())
                    .font(.skBody(.caption))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: 22)
                    .foregroundStyle(day.isTarget ? Color.skIvory : (day.isPast ? Color.skSlate.opacity(0.6) : Color.skText))
                    .background {
                        if day.isTarget {
                            Circle().fill(Color.skMulberry)
                        } else if day.isToday {
                            Circle().stroke(Color.skMulberry, lineWidth: 1.5)
                        }
                    }
                    .overlay {
                        if day.isPast {
                            // Crossed off.
                            Image(systemName: "xmark")
                                .font(.caption2)
                                .foregroundStyle(Color.skLavender)
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }
}

struct EmptyCountdownView: View {
    var body: some View {
        VStack(spacing: 6) {
            Image(systemName: "hourglass")
                .foregroundStyle(Color.skMulberry)
            Text("Add a countdown in the app")
                .font(.skBody(.caption))
                .foregroundStyle(Color.skText)
                .multilineTextAlignment(.center)
        }
    }
}

// MARK: - Lock Screen

struct CircularCountdownView: View {
    let reading: CountdownReading

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            VStack(spacing: -2) {
                if reading.numberText != nil {
                    CountNumberText(reading: reading)
                        .font(.system(.title3, design: .serif).bold())
                        .minimumScaleFactor(0.5)
                        .widgetAccentable()
                    Text(reading.unitText.uppercased())
                        .font(.system(size: 8, weight: .bold, design: .rounded))
                } else {
                    Image(systemName: reading == .done ? "checkmark" : "star.fill")
                        .font(.title3)
                        .widgetAccentable()
                }
            }
            .padding(4)
        }
    }
}

struct RectangularCountdownView: View {
    let snapshot: CountdownSnapshot
    let reading: CountdownReading
    let note: String?

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(snapshot.title)
                .font(.headline)
                .widgetAccentable()
                .lineLimit(1)
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                CountNumberText(reading: reading)
                    .font(.system(.title2, design: .serif).bold())
                Text(reading.numberText == nil ? reading.unitText : reading.unitText.uppercased())
                    .font(.caption.bold())
            }
            .lineLimit(1)
            .minimumScaleFactor(0.6)
            if let note {
                Text(note)
                    .font(.caption)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct InlineCountdownView: View {
    let snapshot: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        if let number = reading.numberText {
            Text("\(snapshot.title) · \(number) \(reading.unitText)")
        } else {
            Text("\(snapshot.title) · \(reading.unitText)")
        }
    }
}
