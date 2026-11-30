//
//  CountdownDisplay.swift
//  SimplyCountdown
//
//  Display/Edit/Delete via BaseViews' DisplayView. One agreed exception to "no
//  auto-save": ticking a getting-ready item saves straight away, the same as the
//  widget checkbox does.
//

import SwiftUI
import SwiftData
import BaseViews

struct CountdownDisplay: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(NavigationCoordinator.self) private var nav

    @Bindable var countdown: Countdown

    @State private var isDeleted = false
    @State private var showUpdateForm = false

    var body: some View {
        DisplayView(
            content: content,
            editForm: CountdownEdit(countdownID: countdown.persistentModelID),
            deleteItem: delete,
            whenDisappearing: {},
            whenEditFormDisappearing: {},
            // Also treat the model disappearing (deleted on another device) as deleted.
            isDeleted: Binding(
                get: { isDeleted || countdown.isDeleted || countdown.modelContext == nil },
                set: { isDeleted = $0 }
            ),
            showUpdateForm: $showUpdateForm,
            itemName: "countdown"
        )
        .navigationTitle(countdown.title)
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }

    private var content: some View {
        // Re-read every minute (every second with seconds on) so the count stays live.
        TimelineView(.periodic(from: .now, by: countdown.showSeconds ? 1 : 60)) { context in
            let timing = countdown.timing
            let calendar = Calendar.autoupdatingCurrent
            let reading = CountdownCounter.reading(
                for: timing,
                deviceDefaults: DeviceCountDefaultsStore.load(),
                now: context.date,
                calendar: calendar
            )
            ScrollView {
                VStack(spacing: 28) {
                    CountdownTagView(title: countdown.title, reading: reading)
                        .padding(.top, 24)

                    Text(countdown.whenText)
                        .font(.skBody(.subheadline))
                        .foregroundStyle(Color.skSlate)

                    if let note = CountdownCounter.note(
                        notes: countdown.sortedNotes.map(\.text),
                        dayOfNote: countdown.dayOfNote,
                        timing: timing,
                        now: context.date,
                        calendar: calendar
                    ) {
                        Text(note)
                            .font(.skHandwritten(.title3))
                            .foregroundStyle(Color.skMulberry)
                            .multilineTextAlignment(.center)
                    }

                    if !countdown.sortedChecklistItems.isEmpty {
                        ChecklistSection(items: countdown.sortedChecklistItems, onToggle: toggle)
                    }
                }
                .frame(maxWidth: 520)
                .padding()
                .frame(maxWidth: .infinity)
            }
            .background(Color.skIvory)
        }
    }

    private func toggle(_ item: ChecklistItem) {
        item.isDone.toggle()
        item.lastUpdated = .now
        countdown.lastUpdated = .now
        try? modelContext.save()
        CountdownChanges.didChange()
    }

    private func delete() {
        modelContext.delete(countdown)
        try? modelContext.save()
        isDeleted = true
        nav.countdownsSelection = nil
        CountdownChanges.didChange()
    }
}

private struct ChecklistSection: View {
    let items: [ChecklistItem]
    let onToggle: (ChecklistItem) -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Getting ready")
                .font(.skTitle(.headline))
                .foregroundStyle(Color.skText)

            ForEach(items) { item in
                Button {
                    onToggle(item)
                } label: {
                    HStack(alignment: .firstTextBaseline) {
                        Image(systemName: item.isDone ? "checkmark.circle.fill" : "circle")
                            .foregroundStyle(item.isDone ? Color.skMulberry : Color.skSlate)
                        Text(item.text)
                            .font(.skBody())
                            .strikethrough(item.isDone)
                            .foregroundStyle(item.isDone ? Color.skSlate : Color.skText)
                            .multilineTextAlignment(.leading)
                        Spacer(minLength: 0)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityValue(item.isDone ? "Done" : "Not done")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Countdown helpers used by app views

extension Countdown {
    var timing: CountdownTiming {
        CountdownTiming(targetDate: targetDate, hasTime: hasTime, countStyle: countStyle, showSeconds: showSeconds)
    }

    /// "Thursday, December 4" or "Thursday, December 4 at 9:30 AM".
    var whenText: String {
        if hasTime {
            targetDate.formatted(.dateTime.weekday(.wide).month(.wide).day().hour().minute())
        } else {
            targetDate.formatted(.dateTime.weekday(.wide).month(.wide).day())
        }
    }
}

#Preview {
    let container = PreviewSampleData.container
    let countdown = (try? container.mainContext.fetch(FetchDescriptor<Countdown>()))?.first ?? Countdown(title: "Ortho")
    return NavigationStack {
        CountdownDisplay(countdown: countdown)
    }
    .environment(NavigationCoordinator())
    .modelContainer(container)
}
