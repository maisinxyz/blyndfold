import Foundation

/// A flashcard: listening, the match, turning the card, and the way without a microphone (engineering-spec 3.3, 4.4).
extension SessionEngine {
    // MARK: Permission

    /// Makes iOS ask for the microphone, if it never did. Only once, when the first flashcard comes up.
    /// Gives true while that box is open, so the card must wait. It can still be open from before, when the user paused or
    /// left and came back. Then the card waits for the same box.
    func askForSpeechIfNeeded() -> Bool {
        guard let listener = speech?.listener else { return false }
        if speechBox == .notYet, listener.access == .notAsked {
            speechBox = .open
            listener.askForAccess { [weak self] in
                self?.act {
                    self?.speechBox = .closed
                    self?.boxClosed()  // does nothing when the user paused or left meanwhile
                }
            }
        }
        return speechBox == .open
    }

    // MARK: Listening

    /// Answer now, and the microphone opens. Without one the same window as for other cards, and the buttons answer.
    func startListening() {
        guard let speech, state.flashcard?.canListen == true else { return openWindow() }
        hush()
        state.phase = .listening
        state.flashcard?.heard = []
        lastMatch = nil
        listeningSince = clock.now
        countsSince = countsSince ?? clock.now
        sounds.play(.answerNow)
        let number = listeningNumber
        speech.listener.listen { [weak self] text in
            guard let self, number == self.listeningNumber else { return }
            self.act { self.heard(text) }
        } whenDone: { [weak self] end in
            guard let self, number == self.listeningNumber else { return }
            self.act { self.listeningEnded(end) }
        }
        waitForAnswer()
    }

    /// What it reports after this is old. Every text, sound and pause comes after this, so the app never hears itself.
    func closeMicrophone() {
        listeningNumber += 1
        speech?.listener.stop()
    }

    private func heard(_ text: String) {
        guard let match = match(text) else { return }
        lastMatch = match
        lastHeard = clock.now
        state.flashcard?.heard = match.words
        // Only "um" so far: the 8 s that run already go on.
        if waitsForAnswer, !match.saysSomething { return }
        // A word starts the quiet time again. A word that turned into "um" was nothing after all, so the 8 s start again.
        // Neither goes past the longest time.
        waitsForAnswer = !match.saysSomething
        let wait = match.saysSomething ? settings.quietTime : settings.silence
        let longest = listeningSince + settings.listeningTime - clock.now
        after(max(0, min(wait, longest))) { [weak self] in self?.speechEnded() }
    }

    private func match(_ text: String) -> SpeechMatch? {
        guard let speech, let card = state.card, let flashcard = state.flashcard else { return nil }
        // The user says the side that did not show first.
        return speech.matcher.match(text, with: flashcard.termFirst ? card.answer : card.prompt, isTerm: !flashcard.termFirst)
    }

    /// The last text is the answer. Nothing, or only "um", is silence and never wrong.
    private func speechEnded() {
        guard let lastMatch, lastMatch.saysSomething else { return nothingHappened() }
        answerFlashcard(isRight: lastMatch.isRight, seconds: seconds(until: lastHeard))
    }

    private func listeningEnded(_ end: ListeningEnd) {
        switch end {
        case .finished: speechEnded()
        case .stopped, .cutOff: stopFor(.voiceCut)  // not by us, or the number would be old. So by iOS, as when it cuts the voice
        case .failed:  // on with the buttons. No second Answer now, the user heard one
            hush()
            state.phase = .window
            state.flashcard?.canListen = false
            state.flashcard?.heard = []
            waitForAnswer()
        }
    }

    // MARK: Answering

    /// Knew it and Missed it. Only without a microphone.
    func answeredMyself(knewIt: Bool) {
        guard state.flashcard?.canListen == false, [.question, .window].contains(state.phase) else { return }
        answerFlashcard(isRight: knewIt, seconds: seconds(until: clock.now))
    }

    private func answerFlashcard(isRight: Bool, seconds: Double) {
        hush()
        state.phase = .feedback
        state.flashcard?.result = isRight ? .right : .wrong
        let wait = settle(isRight: isRight, seconds: seconds)
        // Not quite turns nothing. The user may, with a tap.
        guard isRight else { return nextCardAfterLook() }
        state.flashcard?.isFlipped = true
        after(wait) { [weak self] in
            guard let self, let answer = self.state.shownSide else { return }
            self.say(answer, in: self.ear) { [weak self] in
                guard let self else { return }
                self.after(self.settings.feedbackTime) { [weak self] in self?.nextCard() }
            }
        }
    }

    private func nextCardAfterLook() {
        after(settings.flashcardLook) { [weak self] in self?.nextCard() }
    }

    // MARK: A tap on the card

    func tappedCard() {
        guard let flashcard = state.flashcard else { return }
        switch state.phase {
        case .listening where lastMatch?.saysSomething == true:  // the tap ends listening. What was heard so far is the answer
            speechEnded()
            // Right turned the card already. After Not quite it turns too, because the user asked for it.
            if state.flashcard?.isFlipped == false { turnCard() }
        case .question where flashcard.canListen, .listening:  // nothing was said yet: the user looked, so it counts as skipped
            hush()
            turnCard()
            state.phase = .feedback
            state.flashcard?.result = .skipped
            record(.skipped, seconds: seconds(until: clock.now))
            nextCardAfterLook()
        case .question:  // no microphone. The voice stops as for every touch, and the user can answer now
            turnCard()
            openWindow()
        case .window:
            turnCard()
            waitForAnswer()
        case .feedback:  // saved already. The user looks at the card, so nothing is read any more
            hush()
            turnCard()
            nextCardAfterLook()
        default: break
        }
    }
    private func turnCard() { state.flashcard?.isFlipped.toggle() }
}
