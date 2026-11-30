//
//  EntryRootView.swift
//  SimplyCountdown
//
//  Simply Remember It picks tabs (iPhone) or a sidebar (iPad) here, once per launch.
//  With only two sections, tabs everywhere is enough: the Countdowns tab is a split
//  view, so iPad still gets list-beside-detail. Add an EntrySidebar here if a native
//  Mac build or a third section arrives.
//

import SwiftUI
import SwiftData

struct EntryRootView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(NavigationCoordinator.self) private var nav

    var body: some View {
        EntryTab()
            .onOpenURL { url in
                // Tapping a widget opens its countdown.
                guard let id = CountdownDeepLink.countdownID(from: url) else { return }
                var descriptor = FetchDescriptor<Countdown>(predicate: #Predicate { $0.widgetUUID == id })
                descriptor.fetchLimit = 1
                if let countdown = try? modelContext.fetch(descriptor).first {
                    nav.goToDestination(tabNum: 0, dest: .countdownDetail(countdown))
                }
            }
    }
}

#Preview {
    EntryRootView()
        .environment(NavigationCoordinator())
        .modelContainer(PreviewSampleData.container)
}
