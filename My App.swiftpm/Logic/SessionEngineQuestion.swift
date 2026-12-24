import Foundation

/// Reading one card, and the 8 seconds of nothing after it (engineering-spec 4.4).
extension SessionEngine {
    // MARK: Reading

    /// Presents the card at the position from the start.
    func present() {
        guard let turn = round?.turn, let card = round?.cards[turn.card] else { return }
        hush()
        round?.time.start(at: clock.now)
        silences = 0
        countsSince = nil
        state.question = UUID()
        state.card = card
        state.isPractice = turn.isPractice
        state.answers = card.kind == .trueFalse ? ["True", "False"] : turn.shownAnswers
        state.litOption = nil
        state.picked = nil
        state.number = round?.number ?? 0
        showProgress()
        state.flashcard = nil
        if card.kind == .flashcard {
            let isAsking = askForSpeechIfNeeded()
            state.flashcard = FlashcardState(termFirst: turn.termFirst, canListen: isAsking || speech?.listener.access == .ready)
            if isAsking {
                state.phase = .question  // waitForBox() looks where it came from
                return waitForBox()      // then the card comes again from the start
            }
        }
        readQuestion()
    }

    func showProgress() {
        guard let round else { return }
        state.bar = round.bar
        state.total = state.bar.count
    }

    var ear: Ear { state.isPractice && hasHeadphones ? settings.practiceEar : .both }

    func readQuestion() {
        guard let card = state.card else { return }
        hush()
        state.phase = .question
        state.toConfirm = nil
        state.flashcard?.isFlipped = false  // the side it reads shows
        state.flashcard?.heard = []
        say(state.shownSide ?? card.prompt, in: ear) { [weak self] in
            guard let self else { return }
            switch card.kind {
            case .multipleChoice: self.readOption(self.state.litOption ?? 0)
            case .trueFalse: self.after(self.settings.answerNowDelay) { [weak self] in self?.openWindow() }
            case .thisOrThat: self.readSides()
            case .flashcard: self.after(self.settings.answerNowDelay) { [weak self] in self?.startListening() }
            }
        }
    }

    func readOption(_ option: Int) {
        hush()
        state.phase = .option
        state.litOption = option
        countsSince = countsSince ?? clock.now
        say(state.answers[option], in: ear) { [weak self] in self?.openWindow() }
    }

    private func readSides() {
        state.phase = .option
        countsSince = countsSince ?? clock.now
        let left = state.answers[0], right = state.answers[1]
        say(hasHeadphones ? left : "Left: \(left)", in: hasHeadphones ? .left : .both) { [weak self] in
            guard let self else { return }
            self.say(self.hasHeadphones ? right : "Right: \(right)", in: self.hasHeadphones ? .right : .both) { [weak self] in
                self?.openWindow()
            }
        }
    }

    func openWindow() {
        hush()
        state.phase = .window
        state.toConfirm = nil
        countsSince = countsSince ?? clock.now
        sounds.play(.answerNow)
        waitForAnswer()
    }

    // MARK: 8 seconds of nothing

    func waitForAnswer() {
        waitsForAnswer = true
        startSilence()
    }
    /// The input comes or goes. Listening goes on: the microphone is the input then, and head tracking can stop under it (T-02).
    func inputChanged() {
        if state.phase != .listening { startSilence() }
    }
    /// The 8 s only run while the input is live.
    private func startSilence() {
        guard waitsForAnswer else { return }
        timer?.cancel()
        if inputIsLive || state.phase == .listening { after(settings.silence) { [weak self] in self?.nothingHappened() } }
    }
    func nothingHappened() {
        silences += 1
        switch state.phase {
        case .askingScope: if silences == 1 { askScope() } else { hush() }  // the sheet stays
        case .finished: stopFor(.noAnswer)  // the offer of pocket mode ends, the page stays
        default: if silences == 1 { readQuestion() } else { stopFor(.noAnswer) }
        }
    }
}
