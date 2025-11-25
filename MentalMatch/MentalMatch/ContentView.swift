//
//  ContentView.swift
//  MentalMatch
//
//  Created by STUDENT on 2025-11-21.
//

import SwiftUI

enum Phase: Equatable {
    case splash
    case setup
    case question
    case feedback(Bool)
    case passRemote
    case gameOver
}

struct Player: Identifiable, Equatable {
    let id = UUID()
    var name: String
    var score: Int
}

enum QuestionCategory: String, CaseIterable, Equatable {
    case addition = "Addition"
    case subtraction = "Subtraction"
    case multiplication = "Multiplication"
    case division = "Division"
}

struct Question: Identifiable, Equatable {
    let id = UUID()
    var prompt: String
    var choices: [String]
    var correctIndex: Int
    var category: QuestionCategory = .addition
}

struct QuestionGenerator {
    var usedPrompts: Set<String> = []

    mutating func next() -> Question {
        // Try multiple times to avoid repeats
        for _ in 0..<50 {
            let q = makeMathQuestion()
            if usedPrompts.insert(q.prompt).inserted {
                return q
            }
        }
        // Fallback if we cannot find a unique prompt
        return makeMathQuestion()
    }

    private func makeMathQuestion() -> Question {
        enum Op: CaseIterable { case add, sub, mul, div }
        let op = Op.allCases.randomElement()!
        var a = Int.random(in: 2...20)
        var b = Int.random(in: 2...20)
        var prompt = ""
        var answer: Int = 0
        var category: QuestionCategory = .addition

        switch op {
        case .add:
            answer = a + b
            prompt = "\(a) + \(b) = ?"
            category = .addition
        case .sub:
            if b > a { swap(&a, &b) }
            answer = a - b
            prompt = "\(a) − \(b) = ?"
            category = .subtraction
        case .mul:
            a = Int.random(in: 2...12)
            b = Int.random(in: 2...12)
            answer = a * b
            prompt = "\(a) × \(b) = ?"
            category = .multiplication
        case .div:
            b = Int.random(in: 2...12)
            answer = Int.random(in: 2...12)
            a = b * answer
            prompt = "\(a) ÷ \(b) = ?"
            category = .division
        }

        var answers = Set<Int>()
        answers.insert(answer)
        while answers.count < 4 {
            let delta = Int.random(in: -5...5)
            let val = max(0, answer + (delta == 0 ? 1 : delta))
            answers.insert(val)
        }
        let shuffled = Array(answers).shuffled()
        let correctIndex = shuffled.firstIndex(of: answer) ?? 0
        return Question(prompt: prompt, choices: shuffled.map { String($0) }, correctIndex: correctIndex, category: category)
    }
}

final class GameState: ObservableObject {
    @Published var players: [Player] = []
    @Published var currentTurnIndex: Int = 0
    @Published var currentQuestion: Question?
    @Published var phase: Phase = .splash
    @Published var lastAnswerCorrect: Bool? = nil
    let questionsPerPlayer: Int = 10
    private(set) var totalAnswered: Int = 0
    private var generator = QuestionGenerator()
    @Published var timeRemaining: Int = 10
    @Published var timerActive: Bool = false
    @Published var timedOut: Bool = false
    private var timer: Timer?
    @Published var highScore: Int = 0
    @Published var highScoreHolders: [String] = []
    @Published var lastGameSetNewHighScore: Bool = false

    init() {
        loadHighScore()
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.2) {
            withAnimation { self.phase = .setup }
        }
    }

    var currentPlayerName: String {
        guard players.indices.contains(currentTurnIndex) else { return "" }
        return players[currentTurnIndex].name
    }

    var nextPlayerName: String {
        guard !players.isEmpty else { return "" }
        let idx = (currentTurnIndex + 1) % players.count
        return players[idx].name
    }

    func startGame(names: [String]) {
        let trimmed = names.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let valid = trimmed.filter { !$0.isEmpty }
        guard valid.count >= 2 else { return }
        players = valid.map { Player(name: $0, score: 0) }
        currentTurnIndex = 0
        generator = QuestionGenerator()
        totalAnswered = 0
        nextQuestion()
        phase = .question
    }

    func submitAnswer(index: Int) {
        guard let q = currentQuestion else { return }
        stopTimer()
        timedOut = false
        let correct = (index == q.correctIndex)
        if correct, players.indices.contains(currentTurnIndex) {
            players[currentTurnIndex].score += 10
        }
        totalAnswered += 1
        lastAnswerCorrect = correct
        withAnimation { phase = .feedback(correct) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation { self.phase = .passRemote }
        }
    }

    func beginNextTurn() {
        guard !players.isEmpty else { return }
        if totalAnswered >= players.count * questionsPerPlayer {
            updateHighScoreIfNeeded()
            withAnimation { phase = .gameOver }
            return
        }
        currentTurnIndex = (currentTurnIndex + 1) % players.count
        nextQuestion()
        lastAnswerCorrect = nil
        withAnimation { phase = .question }
    }

    private func nextQuestion() {
        currentQuestion = generator.next()
        startTimer()
    }

    func reset() {
        players = []
        currentTurnIndex = 0
        lastAnswerCorrect = nil
        phase = .setup
        totalAnswered = 0
        generator = QuestionGenerator()
        stopTimer()
        timedOut = false
    }

    var winners: [Player] {
        let top = players.map { $0.score }.max() ?? 0
        return players.filter { $0.score == top }
    }

    private func startTimer() {
        stopTimer()
        timeRemaining = 10
        timerActive = true
        timer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { [weak self] _ in
            guard let self = self else { return }
            if self.timeRemaining > 0 {
                self.timeRemaining -= 1
            } else {
                self.stopTimer()
                self.handleTimeout()
            }
        }
        if let t = timer { RunLoop.main.add(t, forMode: .common) }
    }

    private func stopTimer() {
        timer?.invalidate()
        timer = nil
        timerActive = false
    }

    private func handleTimeout() {
        timedOut = true
        lastAnswerCorrect = false
        totalAnswered += 1
        withAnimation { phase = .feedback(false) }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.9) {
            withAnimation { self.phase = .passRemote }
        }
    }

    private func loadHighScore() {
        let defaults = UserDefaults.standard
        highScore = defaults.integer(forKey: "HighScoreValue")
        let holderString = defaults.string(forKey: "HighScoreHolder") ?? ""
        if holderString.isEmpty {
            highScoreHolders = []
        } else {
            highScoreHolders = holderString.components(separatedBy: " | ")
        }
    }

    private func updateHighScoreIfNeeded() {
        guard !players.isEmpty else { return }
        lastGameSetNewHighScore = false
        let bestScore = players.map { $0.score }.max() ?? 0
        if bestScore > highScore {
            highScore = bestScore
            let winners = players.filter { $0.score == bestScore }.map { $0.name }
            highScoreHolders = winners
            let defaults = UserDefaults.standard
            defaults.set(highScore, forKey: "HighScoreValue")
            let holderString = winners.joined(separator: " | ")
            defaults.set(holderString, forKey: "HighScoreHolder")
            lastGameSetNewHighScore = true
        }
    }
}

struct ContentView: View {
    @StateObject private var game = GameState()
    @State private var playerInputs: [String] = ["", ""]

    var body: some View {
        ZStack(alignment: .topTrailing) {
            background.ignoresSafeArea()
            mainContent
            if game.phase != .setup && game.phase != .splash {
                scoreboard
                    .padding()
            }
        }
        
    }

    private var mainContent: some View {
        Group {
            switch game.phase {
            case .splash:
                splashView
            case .setup:
                setupView
            case .question:
                questionView
            case .feedback(let ok):
                feedbackView(isCorrect: ok)
            case .passRemote:
                passRemoteView
            case .gameOver:
                gameOverView
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var background: some View {
        LinearGradient(colors: [.blue.opacity(0.25), .purple.opacity(0.25)], startPoint: .topLeading, endPoint: .bottomTrailing)
    }

    private var splashView: some View {
        VStack(spacing: 24) {
            Image(systemName: "gamecontroller.fill")
                .font(.system(size: 120, weight: .regular))
                .foregroundStyle(.primary)
            Text("Mental Match")
                .font(.largeTitle)
                .bold()
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private var setupView: some View {
        VStack(spacing: 28) {
            Text("Mental Match").font(.largeTitle).bold()
            Text("Enter 2–4 player names").font(.title2).foregroundStyle(.secondary)
            VStack(spacing: 16) {
                ForEach(playerInputs.indices, id: \.self) { i in
                    HStack(spacing: 16) {
                        Text("Player \(i+1)")
                            .font(.title3)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                            .frame(width: 160, alignment: .leading)
                        TextField("Name", text: $playerInputs[i])
                            .textInputAutocapitalization(.words)
                            .submitLabel(.done)
                            .frame(maxWidth: 700)
                            .padding(16)
                            .background(RoundedRectangle(cornerRadius: 14).fill(.ultraThinMaterial))
                    }
                    .frame(maxWidth: 1000)
                }
            }
            HStack(spacing: 20) {
                if playerInputs.count < 4 {
                    Button("Add Player") { playerInputs.append("") }
                        .buttonStyle(.bordered)
                }
                if playerInputs.count > 2 {
                    Button("Remove Player") { _ = playerInputs.popLast() }
                        .buttonStyle(.bordered)
                }
                Button("Start Game") { game.startGame(names: playerInputs) }
                    .buttonStyle(.borderedProminent)
                    .disabled(!canStart)
            }
            .padding(.top, 8)
        }
        .padding(40)
    }

    private var questionView: some View {
        VStack(spacing: 32) {
            Text("It's \(game.currentPlayerName)'s Turn!")
                .font(.title2)
                .bold()
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
                .background(Capsule().fill(.thinMaterial))
                .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))

            if let q = game.currentQuestion {
                VStack(spacing: 12) {
                    Text(q.prompt)
                        .font(.largeTitle)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 24)
                    Text(q.category.rawValue)
                        .font(.headline)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 6)
                        .background(Capsule().fill(.thinMaterial))
                        .overlay(Capsule().stroke(Color.white.opacity(0.18), lineWidth: 1))
                }
                .padding(.vertical, 8)

                if game.timerActive {
                    VStack(spacing: 8) {
                        Text("Time: \(game.timeRemaining)s")
                            .font(.headline)
                            .foregroundStyle(.secondary)
                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.12))
                                Capsule()
                                    .fill(LinearGradient(colors: [.red.opacity(0.75), .orange.opacity(0.7)], startPoint: .leading, endPoint: .trailing))
                                    .frame(width: max(0, geo.size.width * CGFloat(game.timeRemaining) / 10.0))
                            }
                        }
                        .frame(height: 12)
                        .animation(.linear(duration: 1.0), value: game.timeRemaining)
                        .frame(maxWidth: 600)
                    }
                }

                LazyVGrid(columns: [GridItem(.flexible(), spacing: 24), GridItem(.flexible(), spacing: 24)], spacing: 24) {
                    ForEach(0..<q.choices.count, id: \.self) { idx in
                        Button(action: { game.submitAnswer(index: idx) }) {
                            AnswerCard(letter: letter(for: idx), text: q.choices[idx])
                        }
                        .buttonStyle(.plain)
                        .contentShape(RoundedRectangle(cornerRadius: 20))
                        .focusEffectDisabled(false)
                    }
                }
                .frame(maxWidth: 1200)
                .padding(.top, 8)
            } else {
                Text("No questions available")
            }
        }
        .padding(40)
    }

    private func feedbackView(isCorrect: Bool) -> some View {
        ZStack {
            LinearGradient(colors: [
                (isCorrect ? Color.green : Color.red).opacity(0.85),
                Color.black.opacity(0.85)
            ], startPoint: .topLeading, endPoint: .bottomTrailing)
            .ignoresSafeArea()
            VStack(spacing: 16) {
                Image(systemName: isCorrect ? "checkmark.seal.fill" : (game.timedOut ? "hourglass" : "xmark.seal.fill"))
                    .font(.system(size: 120, weight: .regular))
                    .foregroundStyle(.white)
                Text(isCorrect ? "Correct!" : (game.timedOut ? "Time is over" : "Incorrect"))
                    .font(.largeTitle)
                    .bold()
                    .foregroundStyle(Color.white)
                if let q = game.currentQuestion {
                    Text("Answer: \(q.choices[q.correctIndex])")
                        .font(.title3)
                        .foregroundStyle(Color.white.opacity(0.85))
                }
            }
            .padding(40)
            .background(.ultraThinMaterial.opacity(0.2))
            .clipShape(RoundedRectangle(cornerRadius: 32))
            .shadow(color: Color.black.opacity(0.6), radius: 30, x: 0, y: 20)
            .scaleEffect(1.05)
        }
        .transition(.opacity.combined(with: .scale))
    }

    private var passRemoteView: some View {
        VStack(spacing: 20) {
            Text("Pass the Remote")
                .font(.largeTitle)
                .bold()
            Text("to \(game.nextPlayerName)")
                .font(.title)
                .foregroundStyle(.secondary)
            Button("Start Turn") { game.beginNextTurn() }
                .buttonStyle(.borderedProminent)
                .padding(.top, 8)
        }
        .padding(40)
        .background(RoundedRectangle(cornerRadius: 28).fill(.ultraThinMaterial))
    }

    private var gameOverView: some View {
        VStack(spacing: 24) {
            Text("Round Complete")
                .font(.largeTitle)
                .bold()
            if !game.players.isEmpty {
                let top = game.players.map { $0.score }.max() ?? 0
                let champNames = game.players.filter { $0.score == top }.map { $0.name }
                let champs = champNames.joined(separator: ", ")
                if champNames.count == game.players.count {
                    Text("Match is a tie")
                        .font(.title)
                        .foregroundStyle(.secondary)
                } else {
                    Text(game.winners.count > 1 ? "Winners: \(champs)" : "Winner: \(champs)")
                        .font(.title)
                        .foregroundStyle(.secondary)
                }
                if game.lastGameSetNewHighScore {
                    Text("New High Score!")
                        .font(.headline)
                        .foregroundStyle(.yellow)
                }
            }
            VStack(spacing: 12) {
                Text("Game Summary")
                    .font(.headline)
                    .foregroundStyle(.secondary)
                let totalQuestions = game.players.count * game.questionsPerPlayer
                Text("Total Questions: \(totalQuestions)")
                    .font(.subheadline)
                Text("Questions per Player: \(game.questionsPerPlayer)")
                    .font(.subheadline)
                if game.highScore > 0 {
                    VStack(spacing: 4) {
                        Text("All-Time High Score")
                            .font(.headline)
                        let holdersText = game.highScoreHolders.joined(separator: ", ")
                        Text("\(game.highScore) by \(holdersText)")
                            .font(.subheadline)
                    }
                    .padding(.top, 4)
                }
            }

            VStack(spacing: 8) {
                ForEach(game.players.sorted(by: { $0.score > $1.score })) { p in
                    let correctCount = p.score / 10
                    let accuracy = game.questionsPerPlayer > 0 ? Int((Double(correctCount) / Double(game.questionsPerPlayer)) * 100.0) : 0
                    let isAllTimeHigh = (game.highScoreHolders.contains(p.name) && p.score == game.highScore && game.highScore > 0)
                    HStack {
                        VStack(alignment: .leading, spacing: 4) {
                            HStack(spacing: 8) {
                                Text(p.name)
                                    .font(.title3)
                                if isAllTimeHigh {
                                    Text("🏆 High Score")
                                        .font(.footnote)
                                        .foregroundStyle(.yellow)
                                }
                            }
                            Text("Correct: \(correctCount)/\(game.questionsPerPlayer) (\(accuracy)%)")
                                .font(.footnote)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Text("\(p.score)")
                            .bold()
                    }
                    .padding(.vertical, 6)
                    .padding(.horizontal, 12)
                    .background(RoundedRectangle(cornerRadius: 12).fill(.thinMaterial))
                }
            }
            .frame(maxWidth: 700)

            Button("Restart") {
                game.reset()
                playerInputs = ["", ""]
            }
            .buttonStyle(.borderedProminent)
            .padding(.top, 8)
        }
        .padding(40)
    }

    private var scoreboard: some View {
        HStack(spacing: 12) {
            ForEach(game.players) { p in
                VStack(spacing: 4) {
                    Text(p.name)
                        .font(.headline)
                    Text("\(p.score)")
                        .font(.title3)
                        .bold()
                }
                .padding(.vertical, 8)
                .padding(.horizontal, 12)
                .background(
                    Group {
                        if isCurrentPlayer(p) {
                            RoundedRectangle(cornerRadius: 12).fill(Color.blue.opacity(0.28))
                        } else {
                            RoundedRectangle(cornerRadius: 12).fill(.thinMaterial)
                        }
                    }
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(
                            (isCurrentPlayer(p))
                            ? Color.blue.opacity(0.6)
                            : Color.white.opacity(0.10), lineWidth: 1
                        )
                )
                .shadow(color: isCurrentPlayer(p) ? Color.blue.opacity(0.35) : .clear, radius: 10, x: 0, y: 6)
            }
        }
    }

    private func isCurrentPlayer(_ p: Player) -> Bool {
        guard game.players.indices.contains(game.currentTurnIndex) else { return false }
        return p.id == game.players[game.currentTurnIndex].id
    }

    struct AnswerCard: View {
        let letter: String
        let text: String
        @Environment(\.isFocused) private var isFocused: Bool

        var body: some View {
            HStack(spacing: 16) {
                Text(letter)
                    .font(.title2)
                    .bold()
                    .frame(width: 44, height: 44)
                    .background(
                        Circle().fill(
                            LinearGradient(colors: [.blue.opacity(0.95), .purple.opacity(0.9)], startPoint: .topLeading, endPoint: .bottomTrailing)
                        )
                    )
                    .foregroundStyle(.white)
                Text(text)
                    .font(.title2)
                    .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
            }
            .padding(24)
            .frame(maxWidth: .infinity, minHeight: 120)
            .background(
                RoundedRectangle(cornerRadius: 22)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        LinearGradient(colors: [Color.white.opacity(0.06), Color.white.opacity(0.0)], startPoint: .topLeading, endPoint: .bottomTrailing)
                            .clipShape(RoundedRectangle(cornerRadius: 22))
                    )
            )
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(isFocused ? Color.blue.opacity(0.8) : Color.white.opacity(0.12), lineWidth: isFocused ? 3 : 1)
            )
            .shadow(color: isFocused ? Color.blue.opacity(0.7) : Color.black.opacity(0.25), radius: isFocused ? 22 : 14, x: 0, y: isFocused ? 14 : 8)
            .scaleEffect(isFocused ? 1.07 : 1.0)
            .animation(.spring(response: 0.3, dampingFraction: 0.8), value: isFocused)
        }
    }

    private var canStart: Bool {
        let valid = playerInputs.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        return (2...4).contains(valid.count)
    }

    private func letter(for index: Int) -> String {
        let letters = ["A", "B", "C", "D", "E", "F"]
        return index < letters.count ? letters[index] : "?"
    }
}

#Preview {
    ContentView()
}
