import SwiftUI

/// Hears the Phonon voice on this phone, next to the Apple voice.
/// shortcut: a page to test the voice, remove when Vince has decided.
/// With it go the xn-ptts package, Output/VoiceModel, Output/Phonon*, Output/PiecePlayer, Logic/VoiceTestCard and work/voice-test.
struct VoiceTestView: View {
    @State private var model: PhononModel
    @State private var phonon: PhononVoice
    @State private var apple = Speaker()
    @State private var status = "The voice is not loaded yet."
    @State private var isBusy = false
    @State private var voice = PhononModel.voices[0]
    @State private var speed = VoiceSpeed.normal
    @State private var ear = Ear.both
    @State private var card = 0
    @State private var next = 0  // the piece of the card that Next reads
    @State private var last: VoiceTestCard.Turn?
    @State private var reading = "Nothing read yet"
    @State private var typed = "You missed 3 last time. Nod for only those. Shake for the whole set."
    @State private var firstSound: Double?
    @State private var slowest: Double?
    @FocusState private var isTyping: Bool
    @Environment(\.dismiss) private var dismiss
    private let cards: [VoiceTestCard]

    init(cards: [Card]) {
        self.cards = VoiceTestCard.oneOfEachKind(in: cards)
        let model = PhononModel()
        _model = State(initialValue: model)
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
        .onChange(of: voice) { change(to: voice) }
        .onAppear {
            phonon.onFirstSound = {
                firstSound = $0
                slowest = max($0, slowest ?? 0)
            }
        }
    }

    // MARK: Parts of the page

    @ViewBuilder private var loading: some View {
        if !model.isLoaded {
            PlainButton(action: load) { Text("Load the voice") }.disabled(isBusy)
        }
        if isBusy { ProgressView() }
        Text(status).accessibilityIdentifier("Status")
    }

    @ViewBuilder private var choices: some View {
        choice("Voice", $voice, PhononModel.voices.map { ($0, $0) }).disabled(isBusy)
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

    private var isReady: Bool { model.isLoaded && !isBusy }

    private func load() {
        status = "Loading. The first time takes longer."
        work {
            let start = ContinuousClock.now
            let isFirst = try await model.load(voice: voice)
            let seconds = (ContinuousClock.now - start) / .seconds(1)
            status = "Loaded in \(words(seconds, "seconds")). " + (isFirst ? "This was the first load." : "Not the first load.")
        }
    }

    private func change(to voice: String) {
        stop()
        guard model.isLoaded else { return }  // Load takes the voice that is chosen then
        work {
            try await model.use(voice)
            status = "\(voice) is ready."
        }
    }

    private func work(_ action: @escaping () async throws -> Void) {
        isBusy = true
        Task {
            do { try await action() } catch { status = "That did not work. \(String(describing: error))" }
            isBusy = false
        }
    }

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
        phonon.isOption = turn.isOption
        reading = "Reading: \(turn.text)"
        speaker.speak(turn.text, in: turn.ear ?? ear) { wasStopped in
            // The report of a text that was stopped by the next one comes when that one is being read.
            if reading == "Reading: \(turn.text)" || !wasStopped { reading = "\(wasStopped ? "Stopped" : "Finished"): \(turn.text)" }
        }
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
