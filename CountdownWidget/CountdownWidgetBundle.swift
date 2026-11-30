//
//  CountdownWidgetBundle.swift
//  CountdownWidget
//

import WidgetKit
import SwiftUI

@main
struct CountdownWidgetBundle: WidgetBundle {
    var body: some Widget {
        CountdownWidget()
    }
}

struct CountdownWidget: Widget {
    static let kind = "CountdownWidget"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(kind: Self.kind, intent: CountdownWidgetIntent.self, provider: CountdownProvider()) { entry in
            CountdownWidgetView(entry: entry)
        }
        .configurationDisplayName(SharedConstants.appName)
        .description("Count down to something you're waiting for.")
        .supportedFamilies([
            .systemSmall, .systemMedium, .systemLarge,
            .accessoryCircular, .accessoryRectangular, .accessoryInline,
        ])
    }
}

#Preview(as: .systemSmall) {
    CountdownWidget()
} timeline: {
    CountdownEntry.placeholder()
    CountdownEntry(date: .now, snapshot: .sample, widgetStyle: .timeLeft, deviceDefaults: .iPhone, relevanceScore: nil)
}

#Preview(as: .systemLarge) {
    CountdownWidget()
} timeline: {
    CountdownEntry.placeholder()
}
