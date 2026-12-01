//
//  ParentGateTests.swift
//  SimplyCountdownTests
//

import Testing
@testable import SimplyCountdown

struct ParentGateTests {
    @Test func promptIsInWords() {
        let question = ParentGateQuestion(left: 7, right: 8)
        #expect(question.prompt == "What is seven times eight?")
        #expect(question.answer == 56)
    }

    @Test(arguments: ["56", " 56 ", "56 "])
    func acceptsTheAnswer(_ typed: String) {
        #expect(ParentGateQuestion(left: 7, right: 8).isCorrect(typed))
    }

    @Test(arguments: ["", "15", "fifty-six", "5 6"])
    func rejectsAnythingElse(_ typed: String) {
        #expect(!ParentGateQuestion(left: 7, right: 8).isCorrect(typed))
    }

    @Test func randomStaysInTheHardTables() {
        for _ in 0..<200 {
            let question = ParentGateQuestion.random()
            #expect((6...9).contains(question.left))
            #expect((6...9).contains(question.right))
        }
    }
}
