# MentalMatch (tvOS)

MentalMatch is a party-style quiz game for Apple TV (tvOS) that turns the living room into a shared learning experience. Players take turns answering fast math questions under time pressure while competing for the all‑time high score.

The app is built with SwiftUI and uses a simple MVVM-style architecture with a `GameState` `ObservableObject` that drives all UI phases.

## Concept

- 2–4 local players on Apple TV.
- Each player gets a fixed number of timed questions.
- Correct answers award points; the highest total score wins the round.
- The app tracks an **all‑time high score** (score + player name) across rounds and app launches.

This concept demonstrates an engaging, social learning game specifically designed for a large screen and remote‑based interaction.

## Core Features

- **Setup phase**
  - Enter 2–4 player names.
  - Dynamic add/remove player fields.
  - Validation so the game only starts with at least 2 named players.

- **Question phase**
  - Automatically generated math questions with four choices.
  - Questions are categorized into **Addition, Subtraction, Multiplication, Division**.
  - Per-turn countdown timer with a shrinking progress bar.
  - Clear focus and selection states for answer buttons, optimized for tvOS focus engine.

- **Feedback phase**
  - Full-screen feedback overlay with color and icon:
    - Green checkmark for correct.
    - Red / hourglass for incorrect or timeout.
  - Shows the correct answer before moving on.

- **Pass-remote phase**
  - "Pass the Remote" screen telling who plays next.
  - Requires a button press to start the next player’s turn.

- **Game over & high scores**
  - Displays winners for the round.
  - Shows a **summary**: total questions, questions per player.
  - Per-player stats: final score, number of correct answers, and accuracy percentage.
  - Tracks and persists an **all‑time high score** using `UserDefaults`:
    - Stores best score and the player name.
    - Highlights the player row with the all‑time high score in the summary.
    - Indicates when a new high score is achieved in the round.

## tvOS-specific UX & Interaction

- Uses **focus-based navigation**; answer cards are highly visible when focused:
  - Scale up slightly.
  - Stronger outline and glow shadow.
- Large, high-contrast typography suitable for viewing from a distance.
- Clear layout for multiple players with a **top-right scoreboard** that stays visible during the game.
- Short, readable labels and buttons for the Siri Remote.

## Architecture & Technical Notes

- **SwiftUI + ObservableObject**
  - `GameState` holds all game logic and state:
    - Players, scores, current player index.
    - Current question and category.
    - Phase (`splash`, `setup`, `question`, `feedback`, `passRemote`, `gameOver`).
    - Timer state (`timeRemaining`, `timerActive`, `timedOut`).
    - High-score data.

- **Question generation**
  - `QuestionGenerator` generates random math questions.
  - Avoids repeating prompts within a session using a `Set` of used prompts.

- **Timing**
  - Uses a `Timer` scheduled on the main run loop to count down per question.
  - On timeout, the question is marked incorrect and flows into feedback.

- **Persistence**
  - High score and holder name are persisted via `UserDefaults`.

## How This Supports the Assignment Rubric

- **Concept Innovation**
  - A local, social quiz game for tvOS that encourages quick mental calculation and friendly competition.
  - Uses the TV as a shared screen with turns, scoreboard, and high-score meta-game.

- **Prototype Functionality**
  - Fully functional flow: setup → per-turn questions → feedback → pass-remote → end-of-round summary.
  - Demonstrates advanced behaviour like question generation, timers, and persistent high score.

- **User Experience Design**
  - Focus-aware answer cards and large, clear typography.
  - Distinct phases with visual separation (backgrounds, overlays, and materials).
  - Feedback screen that immediately communicates success/failure and the correct answer.

- **Technical Proficiency**
  - Organized SwiftUI code with MVVM-style `GameState` model.
  - Uses `@Published` and property observers correctly to drive view updates.
  - Custom timer logic, random question generation, and disk persistence.

## How to Run

1. Open `MentalMatch.xcodeproj` in Xcode.
2. Select the **tvOS** target (Apple TV simulator).
3. Build and run.
4. Use the Siri Remote (or simulator remote) to:
   - Enter player names.
   - Navigate focus between answers.
   - Press Select to choose an answer and advance turns.

## Demo Flow for Presentation

1. Show the splash and setup screens; explain the concept and player input.
2. Start a game with 2–4 players.
3. Play a few turns to demonstrate:
   - Question categories.
   - Timer and answer selection.
   - Feedback overlays.
   - Pass-remote interaction.
4. Finish a round and show:
   - Winner.
   - Per-player accuracy.
   - All-time high score marker.
5. Optionally play a second round to show how the high score persists and may be beaten.
