import Foundation

/// Before and after the cards: whole set or only the missed, the start, the end and leaving (engineering-spec 3.4).
extension SessionEngine {
    // MARK: Starting

    func begin(_ new: RoundRequest) {
        guard state.phase == .idle || state.phase == .finished else { return }
        var new = new
        new.cards = new.cards.filter(SessionRound.canBeAsked)
        guard !new.cards.isEmpty || new.place != nil else { return }
        hush()
        round = nil
        state = SessionState()
        state.name = new.name
        request = new
        state.missedCount = new.cards.filter { new.missed.contains($0.id) }.count
        if new.kind == .wholeSet, new.place == nil, state.missedCount > 0 {
            state.total = new.cards.count
            silences = 0
            askScope()
        } else {
            play(new)
        }
    }

    func askScope() {
        hush()
        if state.phase != .askingScope { state.question = UUID() }
        state.phase = .askingScope
        let missed = state.missedCount
        let nod = " Nod for only \(missed == 1 ? "that one" : "those"). Shake for the whole set."
        // In manual mode no head is read here, and the buttons answer.
        say("You missed \(missed) last time." + (mode == .manual ? "" : nod), in: .both) { [weak self] in self?.waitForAnswer() }
    }

    func beginAfterScope(onlyMissed: Bool) {
        guard state.phase == .askingScope, var request else { return }
        if onlyMissed {
            request.kind = .missedOnly
            request.cards.removeAll { !request.missed.contains($0.id) }
        }
        play(request)
    }

    private func play(_ request: RoundRequest) {
        self.request = nil
        // The first time through, no card may move to make room for practice.
        let difficulty = request.inSetOrder ? [:] : request.difficulty
        state.roundKind = request.kind
        if let old = request.place {
            let place = picker.repaired(old, cards: request.cards, difficulty: difficulty, optionCount: request.optionCount)
            round = SessionRound(set: request.set, kind: request.kind, cards: request.cards, difficulty: difficulty,
                                 queue: place.queue, position: place.position, answers: place.answers, seconds: place.activeSeconds)
        } else {
            let queue = picker.queue(for: request.cards, inSetOrder: request.inSetOrder, difficulty: difficulty,
                                     optionCount: request.optionCount)
            round = SessionRound(set: request.set, kind: request.kind, cards: request.cards, difficulty: difficulty, queue: queue)
        }
        if let round, round.isOver, round.answers.isEmpty {  // a place whose cards are gone or cannot be asked
            self.round = nil
            state = SessionState()
            return
        }
        save(.started)
        showProgress()
        if round?.isOver == true { finishRound() }  // a place with nothing left
        nextCard()
    }

    // MARK: Finishing

    /// `finished` is the last thing that is handed over of a round.
    func finishRound() {
        round?.time.stop(at: clock.now)
        save(.finished)
    }
    var isSavedAsFinished: Bool { round?.isOver == true }

    func showFinished() {
        hush()
        let score = Score(round?.answers ?? [])
        state.phase = .finished
        state.card = nil
        state.flashcard = nil
        state.answers = []
        state.litOption = nil
        state.picked = nil
        state.isPractice = false
        state.score = score
        sounds.play(.setFinished)
        guard pocketMode else { return }
        after(settings.finishedWordsDelay) { [weak self] in
            guard let self else { return }
            self.state.question = UUID()
            self.state.nodGoesAgain = true
            self.say("\(score.right) of \(score.total) right. Nod to go again.", in: .both) { [weak self] in self?.waitForAnswer() }
        }
    }

    /// The user looks at the phone again, left the app or did nothing for 8 s: the screen stays, the voice and the nod do not.
    func endPocketOffer() {
        guard state.phase == .finished else { return }
        hush()
        state.nodGoesAgain = false
    }

    func nextRound(onlyMissed: Bool) {
        guard state.phase == .finished, let round,
              let next = keeper.nextRound(after: round.snapshot(at: clock.now), onlyMissed: onlyMissed) else { return }
        begin(next)
    }

    // MARK: Leaving

    func leave() {
        guard state.phase != .idle else { return }
        hush()
        sounds.stop()
        vibration.stop()
        round?.time.stop(at: clock.now)
        if !isSavedAsFinished { save(.left) }
        round = nil
        request = nil
        state = SessionState()
    }
}
