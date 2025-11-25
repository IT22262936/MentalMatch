//
//  MentalMatchTests.swift
//  MentalMatchTests
//
//  Created by STUDENT on 2025-11-21.
//

import Testing
@testable import MentalMatch

struct MentalMatchTests {

    @Test func generatorProducesUniquePrompts() async throws {
        var gen = QuestionGenerator()
        var seen = Set<String>()
        for _ in 0..<100 {
            let q = gen.next()
            #expect(!seen.contains(q.prompt))
            seen.insert(q.prompt)
        }
        #expect(seen.count == 100)
    }

    @Test func scoringSimplePlusTen() async throws {
        let game = GameState()
        game.startGame(names: ["A", "B"])
        game.currentQuestion = Question(prompt: "p", choices: ["a","b","c","d"], correctIndex: 2)
        #expect(game.players[0].score == 0)
        game.submitAnswer(index: 2)
        #expect(game.players[0].score == 10)
        game.beginNextTurn()
        game.currentQuestion = Question(prompt: "p2", choices: ["a","b","c","d"], correctIndex: 1)
        game.submitAnswer(index: 0)
        game.beginNextTurn()
        game.currentQuestion = Question(prompt: "p3", choices: ["a","b","c","d"], correctIndex: 3)
        game.submitAnswer(index: 3)
        #expect(game.players[0].score == 20)
        game.beginNextTurn()
        game.currentQuestion = Question(prompt: "p4", choices: ["a","b","c","d"], correctIndex: 0)
        game.submitAnswer(index: 1)
        game.beginNextTurn()
        game.currentQuestion = Question(prompt: "p5", choices: ["a","b","c","d"], correctIndex: 0)
        game.submitAnswer(index: 0)
        #expect(game.players[0].score == 30)
    }

    @Test func winnersComputedOnTie() async throws {
        let game = GameState()
        game.startGame(names: ["A", "B", "C"])
        game.players[0].score = 30
        game.players[1].score = 50
        game.players[2].score = 50
        let ws = game.winners.map { $0.name }.sorted()
        #expect(ws == ["B","C"])
    }

}
