import SwiftUI

/// A button for every sound, the voice and the vibration, so they can be heard and felt.
/// shortcut: stands in until the session plays them, remove in module 5.
struct SoundCheckView: View {
    @State private var sounds = SoundPlayer()
    @State private var speaker = Speaker()
    @State private var haptics = Haptics()
    @State private var vibrates = true
    @State private var voiceName = "Looking for a voice"
    @State private var reading = "Nothing read yet"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                Section("Sounds") {
                    row("Answer now", "Your turn to move") { sounds.play(.answerNow) }
                    row("Got it", "Your movement was read") { sounds.play(.gotIt) }
                    row("Wrong") { sounds.play(.wrong) }
                    row("Pause") { sounds.play(.pause) }
                    row("Play again") { sounds.play(.playAgain) }
                    row("Set finished") { sounds.play(.setFinished) }
                }
                Section("Right, sound only") {
                    ForEach(1..<7) { n in
                        row("Right, \(n) in a row") { sounds.play(.right(inARow: n)) }
                    }
                }
                Section {
                    row("Slow") { read(.slow) }
                    row("Normal") { read(.normal) }
                    row("Fast") { read(.fast) }
                    row("Left ear") { read(.normal, in: .left) }
                    row("Right ear") { read(.normal, in: .right) }
                } header: {
                    Text("Voice")
                } footer: {
                    Text("Voice in use: \(voiceName). \(reading). One ear needs headphones.")
                }
                Section("Vibration only") {
                    Toggle("Vibration", isOn: $vibrates)
                        .tint(.gray)
                        .onChange(of: vibrates) { haptics.isOn = vibrates }
                    row("Right, 1 in a row") { haptics.right(inARow: 1) }
                    row("Right, 5 in a row") { haptics.right(inARow: 5) }
                    row("Wrong") { haptics.wrong() }
                }
                Section("Sound and vibration") {
                    ForEach(1..<7) { n in
                        row("Right, \(n) in a row") {
                            sounds.play(.right(inARow: n))
                            haptics.right(inARow: n)
                        }
                    }
                    row("Wrong") {
                        sounds.play(.wrong)
                        haptics.wrong()
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color(red: 10 / 255, green: 10 / 255, blue: 11 / 255))  // Background #0A0A0B (ui-spec 3.1)
            .navigationTitle("Sounds and voice")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Stop", action: stop) }
                ToolbarItem(placement: .confirmationAction) { Button("Done") { dismiss() } }
            }
        }
        .tint(.white)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .task { voiceName = await speaker.voiceName ?? "none on this device" }
        .onDisappear(perform: stop)
    }

    private func row(_ name: String, _ about: String? = nil, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack {
                VStack(alignment: .leading) {
                    Text(name).foregroundStyle(.white)
                    if let about {
                        Text(about).font(.subheadline).foregroundStyle(Color(red: 164 / 255, green: 168 / 255, blue: 178 / 255))  // Muted text #A4A8B2
                    }
                }
                Spacer()
                Image(systemName: "play.fill").accessibilityHidden(true)
            }
        }
        .listRowBackground(Color(red: 19 / 255, green: 20 / 255, blue: 23 / 255))  // Card #131417
    }

    private func read(_ speed: VoiceSpeed, in ear: Ear = .both) {
        speaker.speed = speed
        speaker.speak("What is the powerhouse of the cell?", in: ear) { wasStopped in
            reading = wasStopped ? "Last reading: stopped" : "Last reading: finished"
        }
    }

    private func stop() {
        sounds.stop()
        speaker.stop()
        haptics.stop()
    }
}
