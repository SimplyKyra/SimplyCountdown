//
//  AccessoryCountdownViews.swift
//  WidgetShared (iOS widget + watch widget)
//
//  Lock Screen and watch face families. Plain system fonts here: these render in
//  the system's own tinted styles, where the brand fonts would fight the face.
//

import SwiftUI
import WidgetKit

// MARK: - Number text (live seconds when asked for)

/// The big number. With seconds on, a live system timer; otherwise the reading's text,
/// refreshed by timeline entries.
struct CountNumberText: View {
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

/// Watch face corner: the number in the corner, the name curved along the edge.
struct CornerCountdownView: View {
    let snapshot: CountdownSnapshot
    let reading: CountdownReading

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if reading.numberText != nil {
                CountNumberText(reading: reading)
                    .font(.system(.title3, design: .serif).bold())
                    .minimumScaleFactor(0.5)
                    .widgetAccentable()
            } else {
                Image(systemName: reading == .done ? "checkmark" : "star.fill")
                    .widgetAccentable()
            }
        }
        .widgetLabel {
            Text("\(snapshot.title) · \(reading.unitText)")
        }
    }
}
