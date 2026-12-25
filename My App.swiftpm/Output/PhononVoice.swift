import Foundation

/// Every tunable number for the Phonon voice ([P]). 1 is the voice's own speed. Slower and faster keep the pitch.
struct PhononSettings {
    var slow: Float = 0.85
    var normal: Float = 1
    var fast: Float = 1.2
    var overlap: Float = 32   // of the time stretch, for slow and fast. Apple's own 8 makes this voice fuzzy
    var sampleRate = 24_000.0 // of the model: Phonon.sampleRate, which the tests cannot import. Not to tune
    var marker = 240          // samples of quiet, 0.01 s, that tell when the sound around them was heard
    var longestWait = 4.0     // seconds until the first sound, and of silence after the last sound that came. Then the model hangs, and
                              // Apple's voice reads. A short text is heard only when all of it is made, so all of that must fit in it
    var restAfter = 30.0      // seconds without a text until the player rests, and without a sound for SoundPlayer. Longer than the 8 s of silence in a session

    // The model leaves quiet around the words. More than this is cut off, so the pause between two texts is the one that was asked for.
    var quietBelow: Float = 0.002 // the height of a sample. A guess, not measured. Lower: soft sounds such as s, f and h are safer. Higher: more is cut
    var keptQuiet = 0.05          // seconds that always stay next to the speech, for the end of a soft sound

    // Short texts are made equally loud. For that all of it must be made first, about 0.1 s for each second of speech.
    var shortText = 30        // letters as written, not as spelled for the maker. Every answer of the starter sets is shorter, also with "Right: " before it
    var level: Float = 0.095  // the usual level of a question, measured: the same for Zoey, Toby and Easton within 0.6 dB
    var loudest: Float = 0.9  // no sample gets higher, or it would crack
    var part = 480            // samples, 0.02 s. The level is measured in parts this long
    var speaking: Float = 0.1 // a part counts as speaking above this share of the loudest part
    var silence: Float = 0.003  // if the loudest part is below this, nobody speaks

    // How a text of a few words is said. Vince picks it by ear: this one line chooses.
    var shortWay = ShortWay.today
    var shortWords = 3        // at most, and also not longer than shortText
    var calm: Float = 0.3     // temperature: higher varies more. The model's own is not known
    var calmest: Float = 0
    var leadIn = "The answer is:"  // no full stop: the model says each sentence on its own, and then the word would stand alone again

    // Where the word begins in that sentence. All guesses, not measured.
    var cutQuiet = 0.2            // seconds of quiet before the word, at least
    var cutBelow: Float = 0.005   // the height of a sample that still counts as quiet there. Higher than quietBelow, because a pause inside a sentence is less quiet
    var leadInLasts = 0.5...0.9   // seconds. A pause that comes sooner or later is not the one before the word
    var shortestWord = 0.2        // seconds from its first to its last speech
    var softestWord: Float = 0.25 // its loudest sample, as a share of the loudest one of the lead-in. Softer is only a breath
    var shownQuiet = 0.05         // seconds. shortcut: shorter quiet is not shown on the voice test page, remove with it
}

/// Turns text into sound, piece by piece. A protocol, so a fake can stand in during tests.
@MainActor
protocol SpeechMaking: AnyObject {
    /// The name of the voice that new texts are made with.
    var voice: String { get }
    /// Nil if there is no voice to say it with. Making starts at once, also when nobody reads the stream yet: it holds the pieces.
    /// It ends when the reading task is cancelled, or when nobody holds the stream any more.
    /// Temperature: how much the model varies. Nil is the model's own.
    func pieces(of text: String, temperature: Float?) -> AsyncThrowingStream<[Float], any Error>?
}

/// Plays pieces one after the other. A protocol, so a fake can stand in during tests.
@MainActor
protocol PiecePlaying: AnyObject {
    /// What was playing never comes back. True if iOS took the sound away, such as for a call or lost headphones.
    /// False if there is still a way to be heard, such as when other headphones were connected.
    var onLost: (_ isCutOff: Bool) -> Void { get set }
    /// False if iOS gives no sound now, such as during a call.
    func start(in ear: Ear, rate: Float) -> Bool
    /// `whenHeard` comes when this piece has been heard, or after stop().
    func add(_ samples: [Float], whenHeard: (@MainActor @Sendable () -> Void)?)
    func stop()
    /// Lets go of all that costs battery. The next start() works as always, only a little slower.
    func rest()
}

/// Reads text aloud with a voice whose sound is made while it plays. Keeps the promises of `Speaking`, as `Speaker` does.
@MainActor
final class PhononVoice: Speaking {
    private final class Reading {
        let rate: Float
        let asked = ContinuousClock.now
        var hasSound = false
        var soundEnds: TimeInterval = 0  // on the clock: when all sound the player got so far will have been heard
        let gap: Gap?                    // nil if it does not follow another text
        init(rate: Float, gap: Gap?) {
            self.rate = rate
            self.gap = gap
        }
    }
    private struct Gap {
        let pause: Double                 // seconds between the speech of two texts, as asked for
        var speechEnded: TimeInterval = 0 // on the clock: the last speech of the first one. Known when that was heard
    }
    /// The text that probably follows. Its stream is never read here: letting go of it ends its making.
    private struct Next {
        let text: String
        var gap: Gap
        var made: (pieces: AsyncThrowingStream<[Float], any Error>, voice: String)?  // nil until the text before it is all made
    }

    var speed = VoiceSpeed.normal { didSet { if speed != oldValue { next = nil } } }
    /// How a text of a few words is said.
    var shortWay = PhononSettings().shortWay { didSet { if shortWay != oldValue { next = nil } } }
    var onFirstSound: (_ seconds: Double) -> Void = { _ in }  // from speak() until it was heard. Not of a text that follows another
    /// The seconds between the speech of two texts in a row, when both were heard.
    /// shortcut: only for the voice test page, remove with it.
    var onWait: (_ seconds: Double) -> Void = { _ in }
    /// A text that should be said in a sentence is made alone. With the quiet parts of the sentence if none of them was a safe cut,
    /// or nil if it has a mark between its words. shortcut: only for the voice test page, remove with it.
    var onAlone: (_ pauses: [WordCut.Pause]?) -> Void = { _ in }
    /// About the last text: the voice failed, so another one can still read it. Not when it was stopped or iOS took the sound away.
    private(set) var couldNotRead = false
    /// Only together with couldNotRead: other headphones ended it, and the voice itself is fine. So it can read the text again.
    private(set) var canReadAgain = false
    private let settings = PhononSettings()
    private let maker: any SpeechMaking
    private let player: any PiecePlaying
    private let now = NowReading<Reading>()
    private let clock: any SessionClock
    private var next: Next?  // stays only when the text before it was heard to its end
    private var work: Task<Void, Never>?
    private var giveUpTimer: (any SessionTimer)?  // while it reads: the model hangs, or the player never says it was heard
    private var restTimer: (any SessionTimer)?    // after a text: the player can rest

    init(maker: any SpeechMaking, player: any PiecePlaying, clock: (any SessionClock)? = nil) {
        self.maker = maker
        self.player = player
        self.clock = clock ?? LiveClock()
        player.onLost = { [weak self] in self?.cutOff(couldNotRead: !$0, canReadAgain: !$0) }
    }

    func speak(_ text: String, in ear: Ear, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        if !now.isIdle { stop() }  // between two texts it would throw the next one away
        var next = self.next?.text == text ? self.next : nil
        self.next = nil
        // Let go of here and not in the task: the model makes one text at a time, so the old making must end first.
        if next?.made?.voice != maker.voice { next?.made = nil }
        let made = next?.made
        let rate = switch speed {
        case .slow: settings.slow
        case .normal: settings.normal
        case .fast: settings.fast
        }
        let reading = Reading(rate: rate, gap: next?.gap)
        couldNotRead = false
        canReadAgain = false
        restTimer?.cancel()
        now.start(reading, whenDone: whenDone)
        work = Task {
            guard now.isReading(reading) else { return }  // stopped before it began
            // Nothing to say it with, or nothing to say: go on as if it was read, or the session would wait for ever.
            let isBlank = !text.contains { !$0.isWhitespace }
            guard !isBlank, let pieces = (made ?? make(text))?.pieces else {
                self.next = nil  // another voice reads now, or nobody
                couldNotRead = !isBlank
                end(wasStopped: false)
                return
            }
            guard player.start(in: ear, rate: reading.rate) else { return cutOff(couldNotRead: true) }  // nobody heard it, so it counts as cut off
            giveUpLater(reading)
            await play(pieces, of: reading, isShort: text.count <= settings.shortText)
        }
    }

    func prepare(_ text: String, pause: Double) {
        if !now.isIdle { next = Next(text: text, gap: Gap(pause: pause)) }
    }

    private func make(_ text: String) -> (pieces: AsyncThrowingStream<[Float], any Error>, voice: String)? {
        let words = Spelling.forVoice(text), way = ShortWay.fits(text, settings) ? shortWay : .today
        let temperature = way.temperature(settings)
        let pieces = way.isSentence
            ? WordInSentence.pieces(of: words, temperature: temperature, from: maker, settings) { [weak self] in self?.onAlone($0) }
            : maker.pieces(of: words, temperature: temperature)
        return pieces.map { ($0, maker.voice) }
    }

    /// Gives the player every piece as it comes, or a short text as one piece. Ends when all is made. The player goes on after that.
    private func play(_ pieces: AsyncThrowingStream<[Float], any Error>, of reading: Reading, isShort: Bool) async {
        var whole: [Float] = []  // of a short text
        var edges = QuietEdges(settings)
        do {
            for try await piece in pieces {
                guard now.isReading(reading) else { return }
                let sound = edges.cut(piece)
                if isShort { whole += sound } else { add(sound, of: reading, quietBefore: edges.before) }
            }
            guard now.isReading(reading) else { return }  // a cancelled loop ends as if all was made
            let after = edges.after
            add(isShort ? Loudness.even(whole + after, settings) : after, of: reading, quietBefore: edges.before)
            guard reading.hasSound else { return cutOff(couldNotRead: true) }  // it made no sound at all, or only quiet
            if let next { self.next?.made = make(next.text) }  // the model is free now, and this text still plays
            queue(quiet(settings.marker), of: reading) { [self] in
                guard now.isReading(reading) else { return }
                next?.gap.speechEnded = clock.now - seconds(after.count + settings.marker, of: reading)
                end(wasStopped: false)
            }
        } catch {
            if now.isReading(reading) { cutOff(couldNotRead: true) }
        }
    }

    private func add(_ piece: [Float], of reading: Reading, quietBefore: Int) {
        guard !piece.isEmpty else { return }
        if !reading.hasSound {
            reading.hasSound = true
            // The marker is the end of the pause, so it is heard when the text begins.
            queue(quiet(pause(before: reading, quietBefore) + settings.marker), of: reading) { [self] in
                guard now.isReading(reading) else { return }
                if let gap = reading.gap {
                    onWait(clock.now + seconds(quietBefore, of: reading) - gap.speechEnded)
                } else {
                    onFirstSound((ContinuousClock.now - reading.asked) / .seconds(1))
                }
            }
        }
        queue(piece, of: reading)
    }

    /// The samples of quiet that are still missing between the speech of the last text and of this one.
    /// last speech | kept quiet, marker, time gone | MISSING | marker, kept quiet | first speech. All between the two is gap.pause.
    private func pause(before reading: Reading, _ quietBefore: Int) -> Int {
        guard let gap = reading.gap else { return 0 }
        let missing = gap.pause - (clock.now - gap.speechEnded) - seconds(settings.marker + quietBefore, of: reading)
        return max(0, Int((missing * settings.sampleRate * Double(reading.rate)).rounded()))
    }

    /// How long it takes to hear them. Slow and fast stretch the quiet too.
    private func seconds(_ samples: Int, of reading: Reading) -> Double {
        Double(samples) / settings.sampleRate / Double(reading.rate)
    }

    private func quiet(_ samples: Int) -> [Float] { [Float](repeating: 0, count: samples) }

    /// All sound goes to the player here, so it is known how long it will play.
    private func queue(_ samples: [Float], of reading: Reading, whenHeard: (@MainActor @Sendable () -> Void)? = nil) {
        player.add(samples, whenHeard: whenHeard)
        // Behind what still plays, or from now if that is over.
        reading.soundEnds = max(reading.soundEnds, clock.now) + seconds(samples.count, of: reading)
        giveUpLater(reading)
    }

    func stop() { cutOff(couldNotRead: false) }

    private func cutOff(couldNotRead: Bool, canReadAgain: Bool = false) {
        next = nil
        // Ended first, so what the player says about it later is ignored.
        guard end(wasStopped: true) else { return }
        self.couldNotRead = couldNotRead
        self.canReadAgain = canReadAgain
        work?.cancel()
        player.stop()
    }

    /// Before this ends the next sound must come, or the news that all was heard. It never cuts off sound that plays.
    private func giveUpLater(_ reading: Reading) {
        giveUpTimer?.cancel()
        let left = max(0, reading.soundEnds - clock.now)
        giveUpTimer = clock.after(left + settings.longestWait) { [weak self] in self?.cutOff(couldNotRead: true) }
    }

    /// Every text ends here, so the player always gets its rest.
    @discardableResult
    private func end(wasStopped: Bool) -> Bool {
        guard now.end(wasStopped: wasStopped) else { return false }
        giveUpTimer?.cancel()
        restTimer = clock.after(settings.restAfter) { [weak self] in
            self?.next = nil
            self?.player.rest()
        }
        return true
    }
}
