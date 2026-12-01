//
//  CountdownForm.swift
//  SimplyCountdown
//
//  Shared by CountdownAdd and CountdownEdit. Edits only the draft.
//

import SwiftUI

struct CountdownForm: View {
    @Binding var draft: CountdownDraft
    @Binding var disableSave: Bool
    /// Shown only when adding: opens the calendar picker.
    var onPickFromCalendar: (() -> Void)? = nil

    @FocusState private var focusedLine: UUID?

    var body: some View {
        Form {
            if let onPickFromCalendar {
                Section {
                    Button("Pick from my calendar", systemImage: "calendar", action: onPickFromCalendar)
                } footer: {
                    if draft.calendarEventIdentifier != nil {
                        Text("Copied from your calendar. If it moves there, you'll be asked before anything changes here.")
                    }
                }
            }

            Section("What are you waiting for?") {
                TextField("Ortho, beach trip, birthday", text: $draft.title)
                    .font(.skHandwritten(.title3))
                    .accessibilityIdentifier("Countdown Name")
            }

            Section("When") {
                Picker("Kind", selection: $draft.hasTime) {
                    Text("Just the day").tag(false)
                    Text("Exact time").tag(true)
                }
                .pickerStyle(.segmented)
                .labelsHidden()

                DatePicker(
                    draft.hasTime ? "Date and time" : "Date",
                    selection: $draft.targetDate,
                    displayedComponents: draft.hasTime ? [.date, .hourAndMinute] : [.date]
                )
            }

            Section {
                Picker("Count in", selection: $draft.countStyle) {
                    ForEach(CountStyle.options(hasTime: draft.hasTime)) { style in
                        Text(style == .auto ? "Auto (this device decides)" : style.displayName)
                            .tag(style)
                    }
                }
                if draft.hasTime {
                    Toggle("Show seconds", isOn: $draft.showSeconds)
                }
            } header: {
                Text("How to count")
            } footer: {
                Text(countStyleFooter)
            }

            Section {
                ForEach($draft.notes) { $line in
                    LimitedLineField(placeholder: "You've got this", text: $line.text, limit: CountdownNote.suggestedMaxLength)
                        .focused($focusedLine, equals: line.id)
                }
                .onDelete { draft.notes.remove(atOffsets: $0) }
                .onMove { draft.notes.move(fromOffsets: $0, toOffset: $1) }

                Button("Add a note", systemImage: "plus") {
                    let line = CountdownDraft.NoteLine()
                    draft.notes.append(line)
                    focusedLine = line.id
                }
            } header: {
                Text("Little notes")
            } footer: {
                Text("One shows each day on your widgets.")
            }

            Section {
                LimitedLineField(placeholder: "Today's the day", text: $draft.dayOfNote, limit: CountdownNote.suggestedMaxLength)
            } header: {
                Text("Day-of note")
            } footer: {
                Text("Shows on the day itself, instead of the little notes.")
            }

            Section {
                ForEach($draft.checklist) { $line in
                    HStack {
                        Button {
                            line.isDone.toggle()
                        } label: {
                            Image(systemName: line.isDone ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(line.isDone ? Color.skMulberry : .secondary)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel(line.isDone ? "Done" : "Not done")

                        TextField("Pack a book", text: $line.text)
                            .strikethrough(line.isDone)
                            .foregroundStyle(line.isDone ? .secondary : .primary)
                            .focused($focusedLine, equals: line.id)
                    }
                }
                .onDelete { draft.checklist.remove(atOffsets: $0) }
                .onMove { draft.checklist.move(fromOffsets: $0, toOffset: $1) }

                Button("Add something", systemImage: "plus") {
                    let line = CountdownDraft.ChecklistLine()
                    draft.checklist.append(line)
                    focusedLine = line.id
                }

                if !draft.checklist.isEmpty {
                    Picker("On widgets", selection: $draft.checklistWidgetTiming) {
                        ForEach(ChecklistWidgetTiming.allCases) { timing in
                            Text(timing.displayName).tag(timing)
                        }
                    }
                }
            } header: {
                Text("Getting ready")
            } footer: {
                Text(draft.checklist.isEmpty || draft.checklistWidgetTiming == .always
                     ? "Drag to reorder. Checked things stay, crossed out."
                     : "Drag to reorder. The big widget waits to show this list until then. It's always here in the app.")
            }
        }
        .onChange(of: draft.hasTime) {
            draft.hasTimeChanged()
        }
        .onChange(of: draft.title, initial: true) {
            disableSave = !draft.canSave
        }
    }

    private var countStyleFooter: String {
        switch draft.countStyle {
        case .auto: "Each device and widget can pick its own way to count."
        case .sleeps: "Counts the nights until the day. Tomorrow is 1 sleep."
        case .days: "Counts the days until the day."
        case .timeLeft: "Counts the hours and minutes."
        case .sleepsThenTime: "Counts sleeps, then hours and minutes on the day itself."
        }
    }
}

/// A one-line field that gently shows a character count once it nears the limit.
/// It doesn't block typing; long lines just get trimmed on small widgets.
private struct LimitedLineField: View {
    let placeholder: String
    @Binding var text: String
    let limit: Int

    var body: some View {
        HStack {
            TextField(placeholder, text: $text)
            if text.count > limit - 10 {
                Text("\(text.count)/\(limit)")
                    .font(.caption)
                    .monospacedDigit()
                    .foregroundStyle(text.count > limit ? Color.skMulberry : .secondary)
            }
        }
    }
}

#Preview {
    @Previewable @State var draft = CountdownDraft.blank()
    @Previewable @State var disableSave = true
    CountdownForm(draft: $draft, disableSave: $disableSave)
}
