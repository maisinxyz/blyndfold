import SwiftUI

/// Hears the Phonon voice on this phone, next to the Apple voice.
/// shortcut: a page to test the voice, remove after the check in Swift Playground. Logic/VoiceTestCard and Logic/TrickyWords go with it.
struct VoiceTestView: View {
    /// What was tapped last under One word.
    private struct Take {
        let word: String
        let way: ShortWay
        var firstSound: Double?
        var alone: String?  // why it was not said in a sentence
    }
    private static let ways: [(way: ShortWay, letter: String, meaning: String)] = [
        (.today, "A", "as it is now"),
        (.calm, "B", "calmer, so it varies less"),
        (.calmest, "C", "as calm as it can be. Every take is probably the same"),
        (.sentence, "D", "said in a sentence, and you hear only the word"),
        (.calmSentence, "E", "D and B together"),
    ]
    let model: PhononModel
    @State private var phonon: PhononVoice
    @State private var apple = Speaker()
    @State private var speed = VoiceSpeed.normal
    @State private var ear = Ear.both
    @State private var card = 0
    @State private var next = 0  // the piece of the card that Next reads
    @State private var last: VoiceTestCard.Turn?
    @State private var reading = "Nothing read yet"
    @State private var readings = 0  // the number of the text that is read. The same text can be read twice in a row
    @State private var typed = "You missed 3 last time. Nod for only those. Shake for the whole set."
    @State private var firstSound: Double?
    @State private var slowest: Double?
    @State private var waits: [Double] = []  // of the card that was read in a row last
    @State private var take: Take?
    @State private var typedWord = ""
    @FocusState private var isTyping: Bool
    @FocusState private var isTypingWord: Bool
    @ScaledMetric private var wayWidth: CGFloat = 52  // at the least, for one letter. Five fit next to each other at the usual text size
    @Environment(\.dismiss) private var dismiss
    private let cards: [VoiceTestCard]

    init(cards: [Card], model: PhononModel) {
        self.cards = VoiceTestCard.oneOfEachKind(in: cards)
        self.model = model
        _phonon = State(initialValue: PhononVoice(maker: model, player: PiecePlayer()))
    }

    var body: some View {
        NavigationStack {
            PlainPage {
                loading
                choices
                if !cards.isEmpty { cardToRead }
                ownText
                PlainButton { read(last ?? .init(text: typed), with: apple) } words: { Text("Same text, Apple voice") }
                    .accessibilityAddTraits(.startsMediaSession)
                Text(reading).accessibilityIdentifier("Reading")
                numbers
                oneWord
                trickyWords  // last, because it is long
            }
            .background(PlainLook.background)
            .navigationTitle("Voice test")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Stop", action: stop) }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .onDisappear(perform: stop)
        .onAppear {
            phonon.onFirstSound = {
                firstSound = $0
                slowest = max($0, slowest ?? 0)
                take?.firstSound = $0
            }
            phonon.onAlone = { take?.alone = $0.map(noCutWords) ?? "It has a mark between its words, so it was said alone." }
            phonon.onWait = { waits.append($0) }
        }
    }

    // MARK: Parts of the page

    @ViewBuilder private var loading: some View {
        if !model.isLoaded && !model.isBusy {  // it loads by itself, so this is only for after a failure
            Button(action: model.load) {
                Text("Load the voice")
                    .font(.headline)
                    .foregroundStyle(.black)
                    .frame(maxWidth: .infinity, minHeight: PlainLook.touch)
            }
            .buttonStyle(.borderedProminent)  // white, so it stands out from the other buttons
        }
        if model.isBusy { ProgressView() }
        Text(model.status).accessibilityIdentifier("Status")
        note("The voice loads by itself when the app opens. Until then, and when it fails, a study session uses the Apple voice.")
    }

    @ViewBuilder private var choices: some View {
        choice("Voice", Binding { model.voice } set: { stop(); model.use($0) }, AppSettings.phononVoices.map { ($0, $0) })
            .disabled(model.isBusy)
        choice("Speed", $speed, [("Slow", .slow), ("Normal", .normal), ("Fast", .fast)])
        choice("Ear", $ear, [("Left", .left), ("Right", .right), ("Both", .both)])
        note("One ear needs headphones.")
    }

    @ViewBuilder private var cardToRead: some View {
        heading("One card, piece by piece")
        choice("Card", $card, cards.indices.map { (name(of: cards[$0].kind), $0) })
            .onChange(of: card) { next = 0 }
        PlainButton(action: readNext) { Text(next == 0 ? "Read the question" : "Next") }
            .disabled(!isReady)
            .accessibilityAddTraits(.startsMediaSession)  // VoiceOver is silent then, so the voice can be heard
        PlainButton(action: readInARow) { Text("Read it as in a session") }
            .disabled(!isReady)
            .accessibilityAddTraits(.startsMediaSession)
        note("The question and its options in a row. Multiple choice stops after the first option. The waits are under Numbers.")
        note("With headphones, the two answers of This or that are read in their own ear.")
    }

    @ViewBuilder private var ownText: some View {
        heading("Any text")
        TextField("Any text", text: $typed, axis: .vertical)
            .focused($isTyping)
            .textFieldStyle(.roundedBorder)
        PlainButton { read(.init(text: typed), with: phonon) } words: { Text("Speak") }
            .disabled(!isReady)
            .accessibilityAddTraits(.startsMediaSession)
    }

    private var numbers: some View {
        VStack(alignment: .leading, spacing: PlainLook.gap) {
            heading("Numbers")
            Text("From tap to first sound: \(words(firstSound, "seconds"))")
            Text("Slowest so far: \(words(slowest, "seconds"))")
            Text("Waits between the texts: \(waits.isEmpty ? "not known yet" : waits.map { words($0, "seconds") }.joined(separator: ", "))")
            Text("Times faster than real time: \(words(model.timesFaster, "times"))")
            TimelineView(.periodic(from: .now, by: 1)) { _ in
                VStack(alignment: .leading, spacing: PlainLook.gap) {
                    Text("Memory in use: \(memory)")
                    Text("Heat: \(heat)")
                }
            }
        }
        .accessibilityIdentifier("Numbers")
    }

    @ViewBuilder private var oneWord: some View {
        heading("One word")
        note("Each letter is a way to say it. Every tap makes a new take.")
        ForEach(Self.ways, id: \.letter) { note("\($0.letter): \($0.meaning).") }
        if !model.isCalmLoaded {
            PlainButton(action: model.loadCalm) { Text("Load the calm voice for B, C and E") }
                .disabled(!isReady)
            note("It takes more memory. If it does not load, the top of this page says why.")
        }
        Text(takeWords).accessibilityIdentifier("Take")
        ForEach(TrickyWords.oneWord, id: \.self) { word in
            Text(word)
            wayButtons(for: word)
        }
        TextField("Another word", text: $typedWord)
            .focused($isTypingWord)
            .textFieldStyle(.roundedBorder)
        note("One to three words, at most \(PhononSettings().shortText) letters.")
        wayButtons(for: typedWord)
    }

    private func wayButtons(for word: String) -> some View {
        // It wraps when the letters are large.
        LazyVGrid(columns: [GridItem(.adaptive(minimum: wayWidth), spacing: PlainLook.gap)], spacing: PlainLook.gap) {
            ForEach(Self.ways, id: \.letter) { way, letter, _ in
                PlainButton { say(word, way) } words: { Text(letter).frame(maxWidth: .infinity) }
                    .disabled(!canSay(word, way))
                    .accessibilityLabel("\(word.isEmpty ? "Another word" : word), way \(letter)")
                    .accessibilityAddTraits(.startsMediaSession)
            }
        }
    }

    @ViewBuilder private var trickyWords: some View {
        heading("Tricky words")
        note("Tap a text to hear it as in a study session.")
        ForEach(TrickyWords.groups, id: \.name) { group in
            note(group.name)
            ForEach(group.texts, id: \.self) { text in
                PlainButton { read(.init(text: text), with: phonon) } words: { Text(text) }
                    .disabled(!isReady)
                    .accessibilityAddTraits(.startsMediaSession)
            }
        }
    }

    private func heading(_ words: String) -> some View {
        Text(words).font(.headline).padding(.top, PlainLook.gap).accessibilityAddTraits(.isHeader)
    }

    private func note(_ words: String) -> some View {
        Text(words).font(.footnote).foregroundStyle(PlainLook.muted)
    }

    private func choice<Value: Hashable>(_ title: String, _ value: Binding<Value>, _ options: [(name: String, value: Value)]) -> some View {
        // Not a bare Picker: its words overlap what is below them at the largest text sizes.
        Menu {
            Picker(title, selection: value) {
                ForEach(options, id: \.value) { Text($0.name).tag($0.value) }
            }
        } label: {
            Label("\(title): \(options.first { $0.value == value.wrappedValue }?.name ?? "")", systemImage: "chevron.up.chevron.down")
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: PlainLook.touch, alignment: .leading)
        }
    }

    // MARK: What the buttons do

    private var isReady: Bool { model.isLoaded && !model.isBusy }

    /// Without the calm copy the first one would say it, and Vince would compare the wrong thing.
    private func canSay(_ word: String, _ way: ShortWay) -> Bool {
        let settings = PhononSettings()
        return isReady && ShortWay.fits(word, settings) && (way.temperature(settings) == nil || model.isCalmLoaded)
    }

    private func say(_ word: String, _ way: ShortWay) {
        read(.init(text: word), with: phonon, way: way)
        take = Take(word: word, way: way)
    }

    /// Before every text. All but One word use the way that a session uses.
    private func begin(_ way: ShortWay = PhononSettings().shortWay) {
        stop()
        isTyping = false
        isTypingWord = false
        take = nil
        phonon.shortWay = way
    }

    private func readNext() {
        let turns = cards[card].turns
        read(turns[next], with: phonon)
        next = (next + 1) % turns.count
    }

    private func read(_ turn: VoiceTestCard.Turn, with speaker: any Speaking, way: ShortWay = PhononSettings().shortWay) {
        begin(way)
        speaker.speed = speed
        let number = show(turn)
        speaker.speak(turn.text, in: turn.ear ?? ear) { wasStopped in
            // The report of a text that was stopped by the next one comes when that one is being read.
            if number == readings { showEnd(of: turn, wasStopped) }
        }
    }

    private func readInARow() {
        begin()
        waits = []
        phonon.speed = speed
        let chosen = cards[card]
        readOn(chosen.turns.prefix(chosen.kind == .multipleChoice ? 2 : chosen.turns.count), pause: SessionSettings().questionToOption)
    }

    /// Not read(): that calls stop(), which throws the prepared text away.
    private func readOn(_ turns: ArraySlice<VoiceTestCard.Turn>, pause: Double) {
        guard let turn = turns.first else { return }
        let rest = turns.dropFirst(), number = show(turn)
        phonon.speak(turn.text, in: turn.ear ?? ear) { wasStopped in
            guard number == readings else { return }  // something else is read by now
            showEnd(of: turn, wasStopped)
            if !wasStopped { readOn(rest, pause: SessionSettings().betweenOptions) }
        }
        if let next = rest.first { phonon.prepare(next.text, pause: pause) }
    }

    /// Gives back the number of this reading.
    private func show(_ turn: VoiceTestCard.Turn) -> Int {
        last = turn
        reading = "Reading: \(turn.text)"
        readings += 1
        return readings
    }

    private func showEnd(of turn: VoiceTestCard.Turn, _ wasStopped: Bool) {
        reading = "\(wasStopped ? "Stopped" : "Finished"): \(turn.text)"
    }

    private func stop() {
        phonon.stop()
        apple.stop()
    }

    // MARK: Words

    private func name(of kind: CardKind) -> String {
        switch kind {
        case .multipleChoice: "Multiple choice"
        case .trueFalse: "True or false"
        case .thisOrThat: "This or that"
        case .flashcard: "Flashcard"
        }
    }

    private var takeWords: String {
        guard let take else { return "No word tapped yet" }
        let text = "\(take.word), way \(letter(of: take.way)). From tap to first sound: \(words(take.firstSound, "seconds"))."
        guard let alone = take.alone else { return text }
        // Then E is said alone too, but still calm.
        return "\(text) \(alone) So this was \(letter(of: take.way == .calmSentence ? .calm : .today))."
    }

    /// With what was measured, so it is known which number in PhononSettings is wrong.
    private func noCutWords(_ pauses: [WordCut.Pause]) -> String {
        let seconds = { (samples: Int) in words(Double(samples) / PhononSettings().sampleRate, "seconds") }
        let quiet = pauses.map { "\(seconds($0.lasts)) of quiet, \(seconds($0.after)) after the voice began" }.joined(separator: "; ")
        return "No safe cut: \(quiet.isEmpty ? "no quiet in the sentence" : quiet)."
    }

    private func letter(of way: ShortWay) -> String { Self.ways.first { $0.way == way }?.letter ?? "" }

    private func words(_ number: Double?, _ unit: String) -> String {
        number.map { "\($0.formatted(.number.precision(.fractionLength(2)))) \(unit)" } ?? "not known yet"
    }

    private var heat: String {
        switch ProcessInfo.processInfo.thermalState {
        case .nominal: "normal"
        case .fair: "a little warm"
        case .serious: "hot"
        case .critical: "too hot"
        @unknown default: "not known"
        }
    }

    /// What iOS counts as the memory of this app.
    private var memory: String {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) {
            $0.withMemoryRebound(to: integer_t.self, capacity: Int(count)) {
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), $0, &count)
            }
        }
        return result == KERN_SUCCESS ? "\(info.phys_footprint / 1_000_000) MB" : "not known"
    }
}
