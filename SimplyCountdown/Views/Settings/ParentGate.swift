//
//  ParentGate.swift
//  SimplyCountdown
//
//  A small "for grown-ups" check in front of anything that leaves the app (website,
//  email, legal pages). Apple's Kids Category rule is links out only behind a parental
//  gate; doing it now keeps that door open and is kinder for little kids anyway.
//
//  The question is multiplication written in words, answered on a number pad: easy for
//  an adult, a real stop for a young child, and not a guess-one-of-four. Not a lock:
//  an older kid who can do it is trusted. Reuse this for "lock the important ones"
//  if that ever gets built. A candidate for the base package once a second app needs it.
//

import SwiftUI

/// The pure part: a question and its check.
nonisolated struct ParentGateQuestion: Equatable {
    let left: Int
    let right: Int

    var answer: Int { left * right }

    var prompt: String {
        "What is \(Self.word(left)) times \(Self.word(right))?"
    }

    func isCorrect(_ typed: String) -> Bool {
        Int(typed.trimmingCharacters(in: .whitespaces)) == answer
    }

    /// Both numbers 6 to 9, so the answer is never a guessable 1 or 10 times table.
    static func random<G: RandomNumberGenerator>(using generator: inout G) -> ParentGateQuestion {
        ParentGateQuestion(left: Int.random(in: 6...9, using: &generator),
                           right: Int.random(in: 6...9, using: &generator))
    }

    static func random() -> ParentGateQuestion {
        var generator = SystemRandomNumberGenerator()
        return random(using: &generator)
    }

    /// "seven", so it can't be read off as digits.
    static func word(_ number: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = Locale(identifier: "en")
        return formatter.string(from: number as NSNumber) ?? "\(number)"
    }
}

/// Once passed, the gate stays open for a few minutes so going back and forth inside
/// About doesn't ask again. In memory only: a relaunch asks again.
@MainActor
enum ParentGateSession {
    static let openFor: TimeInterval = 5 * 60
    private static var passedAt: Date?

    static var isOpen: Bool {
        guard let passedAt else { return false }
        return Date.now.timeIntervalSince(passedAt) < openFor
    }

    static func markPassed() { passedAt = .now }
}

/// Shows the gate until it's passed, then the content.
struct ParentGated<Content: View>: View {
    @ViewBuilder let content: () -> Content
    @State private var isOpen = ParentGateSession.isOpen

    var body: some View {
        if isOpen {
            content()
        } else {
            ParentGateView {
                ParentGateSession.markPassed()
                isOpen = true
            }
        }
    }
}

struct ParentGateView: View {
    let onPass: () -> Void

    @State private var question = ParentGateQuestion.random()
    @State private var typed = ""
    @State private var missed = false
    @FocusState private var fieldFocused: Bool

    var body: some View {
        Form {
            Section {
                VStack(alignment: .leading, spacing: 8) {
                    Label("For grown-ups", systemImage: "person.2")
                        .font(.skTitle(.title3))
                        .foregroundStyle(Color.skMulberry)
                    Text("This part has links that leave the app. If you're a kid, ask a grown-up to help.")
                        .font(.skBody())
                        .foregroundStyle(Color.skText)
                }
                .padding(.vertical, 4)
            }

            Section {
                Text(question.prompt)
                    .font(.skBody(.headline))
                TextField("Answer", text: $typed)
#if os(iOS)
                    .keyboardType(.numberPad)
#endif
                    .focused($fieldFocused)
                    .onSubmit(check)
                    .accessibilityIdentifier("Parent Gate Answer")
                Button("Continue", action: check)
                    .disabled(typed.isEmpty)
            } footer: {
                if missed {
                    Text("Not quite. Here's a different one.")
                }
            }
        }
        .navigationTitle("Grown-ups")
#if os(iOS)
        .navigationBarTitleDisplayMode(.inline)
#endif
    }

    private func check() {
        if question.isCorrect(typed) {
            onPass()
        } else {
            missed = true
            typed = ""
            question = .random()
            fieldFocused = true
        }
    }
}

#Preview {
    NavigationStack {
        ParentGated {
            Text("Behind the gate")
        }
    }
}
