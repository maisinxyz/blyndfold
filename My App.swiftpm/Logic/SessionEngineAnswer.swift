import Foundation

/// What a movement, a tap or a skip does to the card, and what follows an answer (engineering-spec 4.4).
extension SessionEngine {
    // MARK: Movements

    func read(_ event: GestureEvent) {
        guard state.counts(event) else { return }
        switch state.phase {
        case .askingScope: beginAfterScope(onlyMissed: event.gesture == .nod)
        case .confirming: confirmed(event.gesture == .nod)
        case .finished: nextRound(onlyMissed: false)
        default: readForCard(event)
        }
    }

    private func readForCard(_ event: GestureEvent) {
        let isChoice = state.kind == .multipleChoice
        switch event.gesture {
        case .nod where isChoice:
            // Nothing to pick before the first option has started.
            if let option = state.litOption { answer(option, by: event) }
        case .nod, .leanLeft: answer(0, by: event)
        case .shake, .leanRight: answer(1, by: event)
        case .headDown: repeatCard()
        case .turnRight:
            sounds.play(.gotIt)
            readOption(min(state.litOption.map { $0 + 1 } ?? 0, state.answers.count - 1))
        case .turnLeft:
            if isChoice, let option = state.litOption, option > 0 {
                sounds.play(.gotIt)
                readOption(option - 1)
            } else {
                previousQuestion()
            }
        }
    }

    private func previousQuestion() {
        guard round?.canGoBack == true else { return }
        closeMicrophone()
        sounds.play(.gotIt)
        round?.goBack()
        save(.moved)
        present()
    }

    func repeatCard() {
        guard [.question, .option, .window, .listening].contains(state.phase) else { return }
        closeMicrophone()
        sounds.play(.gotIt)
        readQuestion()
    }

    func modeChanged() {
        guard ![.idle, .paused, .permissionBox].contains(state.phase) else { return }
        state.question = UUID()  // drops a half-done movement
        if state.phase == .window || state.phase == .confirming { openWindow() }
        if state.phase == .listening { startListening() }
    }

    // MARK: Answering

    /// From the first moment a movement could count. 0 for a tap before that.
    func seconds(until end: TimeInterval) -> Double { max(0, end - (countsSince ?? end)) }

    func tapped(_ answer: Int) {
        guard [.question, .option, .window].contains(state.phase), state.answers.indices.contains(answer) else { return }
        pick(answer, seconds: seconds(until: clock.now))
    }

    private func answer(_ answer: Int, by event: GestureEvent) {
        let seconds = seconds(until: event.end)
        guard !event.fromTouch, event.confidence < strictness.cutOff else { return pick(answer, seconds: seconds) }
        hush()
        state.phase = .confirming
        state.toConfirm = answer
        secondsToConfirm = seconds
        sounds.play(.gotIt)
        say("\(state.answers[answer])?", in: ear) { [weak self] in self?.waitForAnswer() }
    }

    func confirmed(_ yes: Bool) {
        guard state.phase == .confirming, let answer = state.toConfirm else { return }
        if yes { pick(answer, seconds: secondsToConfirm) } else { openWindow() }
    }

    private func pick(_ answer: Int, seconds: Double) {
        guard let card = state.card else { return }
        let isRight = card.kind == .trueFalse ? (answer == 0) == (card.answer == "true") : state.answers[answer] == card.answer
        hush()
        state.phase = .feedback
        state.toConfirm = nil
        state.picked = (answer, isRight)
        after(settle(isRight: isRight, seconds: seconds)) { [weak self] in self?.nextCard() }
    }

    /// Saves the answer, with its sound and vibration. Gives the seconds until something may follow.
    func settle(isRight: Bool, seconds: Double) -> Double {
        record(isRight ? .right : .wrong, seconds: seconds)
        var wait = settings.feedbackTime
        if isRight, let inARow = round?.rightInARow {
            let sound = Sound.right(inARow: inARow)
            sounds.play(sound)
            // The finale is heard to its end, also before Set finished (D-62). A missing sound has length 0.
            if RightStep.step(inARow: inARow) == RightStep.count { wait = max(wait, sounds.length(of: sound)) }
            vibration.right(inARow: inARow)
        } else {
            sounds.play(.wrong)
            vibration.wrong()
        }
        return wait
    }

    func skipCard() {
        switch state.phase {
        case .question, .option, .window, .confirming, .listening:
            hush()
            state.toConfirm = nil
            record(.skipped, seconds: seconds(until: clock.now))
            nextCard()
        case .feedback:  // it was answered already
            sounds.stop()  // or the finale would go on under the next question
            vibration.stop()
            nextCard()
        default: break
        }
    }

    /// Saves at once. After the last new card the round is saved as finished too, before its feedback plays.
    func record(_ result: Result, seconds: Double) {
        if let answer = round?.answer(result, seconds: seconds, mode: mode, picker: &picker) {
            save(.answered(answer))
        } else {
            save(.moved)
        }
        showProgress()
        if round?.isOver == true { finishRound() }
    }

    func nextCard() {
        if round?.isOver == true { showFinished() } else { present() }
    }
}
