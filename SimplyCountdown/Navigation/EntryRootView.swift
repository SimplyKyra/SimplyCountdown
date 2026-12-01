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
    @Environment(\.scenePhase) private var scenePhase
    @Environment(NavigationCoordinator.self) private var nav

    @State private var moveChecker = CalendarMoveChecker()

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
            // A linked calendar event moved: ask, never change it silently.
            .task {
                moveChecker.check(in: modelContext)
            }
            .onChange(of: scenePhase) { _, phase in
                if phase == .active {
                    moveChecker.check(in: modelContext)
                }
            }
            .alert(
                moveChecker.current.map { "\($0.title) moved on your calendar" } ?? "",
                isPresented: Binding(
                    get: { moveChecker.current != nil },
                    // The buttons handle the answer. Acting here too would also answer the
                    // next queued move, since `current` has already advanced.
                    set: { _ in }
                ),
                presenting: moveChecker.current
            ) { move in
                Button("Update the countdown") {
                    moveChecker.accept(move, in: modelContext)
                }
                Button("Keep it as is", role: .cancel) {
                    moveChecker.decline(move, in: modelContext)
                }
            } message: { move in
                Text(move.message)
            }
    }
}

#Preview {
    EntryRootView()
        .environment(NavigationCoordinator())
        .modelContainer(PreviewSampleData.container)
}
