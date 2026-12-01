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

            let calendar = WeekStartStore.calendar
            CalendarStrip(
                weekdays: CountdownProgress.weekdayInitials(calendar: calendar),
                days: CountdownProgress.strip(timing: snapshot.timing, now: entry.date, calendar: calendar)
            )

            let items = Array(snapshot.widgetChecklist(now: entry.date, calendar: calendar).prefix(3))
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
    let weekdays: [String]
    let days: [CountdownProgress.Day]

    var body: some View {
        let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
        LazyVGrid(columns: columns, spacing: 6) {
            ForEach(Array(weekdays.enumerated()), id: \.offset) { _, letter in
                Text(letter)
                    .font(.skUnit(.caption2))
                    .foregroundStyle(Color.skSlate)
                    .frame(maxWidth: .infinity)
            }
            ForEach(days, id: \.date) { day in
                Text(day.date, format: .dateTime.day())
                    .font(.skBody(.caption))
                    .monospacedDigit()
                    .frame(maxWidth: .infinity, minHeight: 22)
                    .foregroundStyle(day.isTarget ? Color.skIvory : (day.isPast ? Color.skSlate : Color.skText))
                    .background {
                        if day.isTarget {
                            Circle().fill(Color.skMulberry)
                        } else if day.isToday {
                            Circle().stroke(Color.skMulberry, lineWidth: 1.5)
                        } else if day.isPast {
                            // Crossed off: one soft stroke behind the number, so the
                            // number stays readable (an X on top hid it).
                            CrossOffStroke()
                                .stroke(Color.skLavender.opacity(0.7), style: StrokeStyle(lineWidth: 1.5, lineCap: .round))
                                .frame(width: 18, height: 18)
                        }
                    }
            }
        }
        .accessibilityHidden(true)
    }
}

/// A single diagonal stroke, bottom left to top right.
nonisolated private struct CrossOffStroke: Shape {
    func path(in rect: CGRect) -> Path {
        var path = Path()
        path.move(to: CGPoint(x: rect.minX, y: rect.maxY))
        path.addLine(to: CGPoint(x: rect.maxX, y: rect.minY))
        return path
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
