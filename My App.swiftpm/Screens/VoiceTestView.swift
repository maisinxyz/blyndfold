import SwiftUI

/// Hears the Phonon voice on this phone, next to the Apple voice.
/// shortcut: a page to test the voice, remove after the check in Swift Playground. Logic/VoiceTestCard and Logic/TrickyWords go with it.
struct VoiceTestView: View {
    let model: PhononModel
    @State private var phonon: PhononVoice
    @State private var apple = Speaker()
    @State private var speed = VoiceSpeed.normal
    @State private var ear = Ear.both
    @State private var card = 0
    @State private var next = 0  // the piece of the card that Next reads
    @State private var last: VoiceTestCard.Turn?
    @State private var reading = "Nothing read yet"
    @State private var run = 0  // every stop() begins a new one, so late reports of an old one are ignored
    @State private var typed = "You missed 3 last time. Nod for only those. Shake for the whole set."
    @State private var firstSound: Double?
    @State private var slowest: Double?
    @State private var waits: [Double] = []  // of the card that was read in a row last
    @FocusState private var isTyping: Bool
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
            }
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

    private func readNext() {
        let turns = cards[card].turns
        read(turns[next], with: phonon)
        next = (next + 1) % turns.count
    }

    private func read(_ turn: VoiceTestCard.Turn, with speaker: any Speaking) {
        stop()
        isTyping = false
        last = turn
        speaker.speed = speed
        reading = "Reading: \(turn.text)"
        let thisRun = run
        speaker.speak(turn.text, in: turn.ear ?? ear) { wasStopped in
            guard run == thisRun else { return }
            reading = "\(wasStopped ? "Stopped" : "Finished"): \(turn.text)"
        }
    }

    private func readInARow() {
        stop()
        isTyping = false
        waits = []
        phonon.speed = speed
        let chosen = cards[card]
        readOn(chosen.turns.prefix(chosen.kind == .multipleChoice ? 2 : chosen.turns.count), pause: SessionSettings().questionToOption)
    }

    /// Not read(): that calls stop(), which throws the prepared text away.
    private func readOn(_ turns: ArraySlice<VoiceTestCard.Turn>, pause: Double) {
        guard let turn = turns.first else { return }
        let rest = turns.dropFirst(), thisRun = run
        last = turn
        reading = "Reading: \(turn.text)"
        phonon.speak(turn.text, in: turn.ear ?? ear) { wasStopped in
            guard run == thisRun else { return }  // also ends the row
            reading = "\(wasStopped ? "Stopped" : "Finished"): \(turn.text)"
            if !wasStopped { readOn(rest, pause: SessionSettings().betweenOptions) }
        }
        if let next = rest.first { phonon.prepare(next.text, pause: pause) }
    }

    private func stop() {
        run += 1
        if reading.hasPrefix("Reading") { reading = "Stopped" + reading.dropFirst("Reading".count) }  // its own report comes too late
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
