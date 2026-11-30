//
//  CountdownWatchWidgetBundle.swift
//  CountdownWatchWidget
//
//  Smart Stack (rectangular) first, then the watch face families. Configured on the
//  watch itself (see `recommendations()` in CountdownProvider).
//

import WidgetKit
import SwiftUI

@main
struct CountdownWatchWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWatchWidget()
    }
}

struct CountdownWatchWidget: Widget {
    static let kind = "CountdownWatchWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: CountdownWidgetIntent.self, provider: CountdownProvider()) { entry in
            CountdownWatchWidgetView(entry: entry)
        }
        .configurationDisplayName(SharedConstants.appName)
        .description("Count down to something you're waiting for.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryCorner, .accessoryInline])
    }
}

struct CountdownWatchWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: CountdownEntry

    var body: some View {
        Group {
            if let snapshot = entry.snapshot, let reading = entry.reading {
                switch family {
                case .accessoryCircular:
                    CircularCountdownView(reading: reading)
                case .accessoryCorner:
                    CornerCountdownView(snapshot: snapshot, reading: reading)
                case .accessoryInline:
                    InlineCountdownView(snapshot: snapshot, reading: reading)
                default:
                    RectangularCountdownView(snapshot: snapshot, reading: reading, note: entry.note)
                }
            } else {
                Label("Open Simply Countdown on your iPhone", systemImage: "hourglass")
                    .font(.caption2)
            }
        }
        .widgetURL(entry.snapshot.map { CountdownDeepLink.url(for: $0.id) })
        // The Smart Stack shows this behind the rectangular card; faces ignore it.
        .containerBackground(Color.skMulberry.gradient, for: .widget)
    }
}

#Preview(as: .accessoryRectangular) {
    CountdownWatchWidget()
} timeline: {
    CountdownEntry.placeholder(deviceDefaults: .watch)
}
