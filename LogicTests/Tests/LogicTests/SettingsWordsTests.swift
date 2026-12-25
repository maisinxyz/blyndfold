import Foundation
import Testing
@testable import Logic

struct SettingsWordsTests {
    private let all = AnswerModes(built: [.manual, .camera, .airPods], available: [.manual, .camera, .airPods])

    private func words<Value>(_ choices: [SettingsChoice<Value>]) -> [String] {
        choices.map { $0.name + ($0.line.map { ": " + $0 } ?? "") }
    }
    private func apple(_ name: String, _ language: String, maker: String = "com.apple.", special: Bool = false) -> VoiceChoice {
        VoiceChoice(id: maker + name, language: language, quality: 1, isUsual: false, isNoveltyOrPersonal: special, name: name)
    }

    // MARK: Which way of answering

    @Test func bestAvailableIsAirPodsElseManual() {
        #expect(all.toUse(chosen: nil) == .airPods)
        #expect(AnswerModes(built: all.built, available: [.manual, .camera]).toUse(chosen: nil) == .manual)  // the camera only by a tap
        #expect(AnswerModes(built: [.manual], available: all.available).toUse(chosen: nil) == .manual)
        #expect(AnswerModes(built: [], available: []).toUse(chosen: nil) == .manual)
    }

    @Test func aChosenModeCountsWhileItIsThere() {
        for mode in all.built { #expect(all.toUse(chosen: mode) == mode) }
        let noAirPods = AnswerModes(built: all.built, available: [.manual, .camera])
        #expect(noAirPods.toUse(chosen: .airPods) == .manual)
        #expect(noAirPods.toUse(chosen: .camera) == .camera)
        #expect(AnswerModes(built: all.built, available: [.manual, .airPods]).toUse(chosen: .camera) == .airPods)
        // Settings still shows what the user chose, but never a mode that is not built.
        #expect(noAirPods.shown(chosen: .airPods) == .airPods)
        #expect(noAirPods.shown(chosen: nil) == .manual)
        #expect(AnswerModes(built: [.manual], available: [.manual]).shown(chosen: .camera) == .manual)
    }

    // MARK: The choices (ui-spec 4.17)

    @Test func theChoicesWordForWord() {
        #expect(words(SettingsWords.answerModes(all)) == ["AirPods: Move your head", "Camera: Your phone watches your head", "Manual: Drag the head on the screen"])
        #expect(words(SettingsWords.answerModes(AnswerModes(built: [.manual], available: []))) == ["Manual: Drag the head on the screen"])
        #expect(words(SettingsWords.strictness) == ["Relaxed: Small movements count", "Normal", "Strict: Only big, clear movements count"])
        #expect(words(SettingsWords.optionCounts) == ["3 answers", "4 answers"])
        #expect(words(SettingsWords.voiceSpeeds) == ["Slow", "Normal", "Fast"])
        #expect(SettingsWords.strictness.map(\.value) == [.relaxed, .normal, .strict])
        #expect(SettingsWords.optionCounts.map(\.value) == [3, 4])
        #expect(SettingsWords.voiceSpeeds.map(\.value) == [.slow, .normal, .fast])
    }

    @Test func onlyTheSoundsThatAreBuilt() {
        #expect(words(SettingsWords.sounds) == ["Answer now: Your turn to move", "Got it: Your movement was read", "Right", "Wrong", "Pause",
                                                "Play again", "Set finished"])
        #expect(SettingsWords.sounds.map(\.value) == [.answerNow, .gotIt, .right(inARow: 1), .wrong, .pause, .playAgain, .setFinished])
    }

    @Test func ourVoicesFirstThenApples() {
        let voices = [apple("Samantha", "en-US"), apple("Daniel", "en-GB"), apple("Karen", "en-AU"), apple("Anna", "de-DE"),
                      apple("Bells", "en-US", special: true), apple("Robo", "en-US", maker: "com.example."), apple("Zed", "en-XX")]
        let expected = ["Zoey", "Toby", "Easton", "Daniel: British", "Karen: Australian", "Samantha: American", "Zed: English"]
        #expect(words(SettingsWords.voices(apple: voices)) == expected)
        #expect(words(SettingsWords.voices(apple: voices.reversed())) == expected)
        #expect(words(SettingsWords.voices(apple: [])) == ["Zoey", "Toby", "Easton"])
        #expect(SettingsWords.voices(apple: voices)[3].value == "com.apple.Daniel")

        #expect(SettingsWords.voice(chosen: nil, apple: voices)?.name == "Zoey")
        #expect(SettingsWords.voice(chosen: "Toby", apple: voices)?.name == "Toby")
        #expect(SettingsWords.voice(chosen: "com.apple.Daniel", apple: voices)?.name == "Daniel")
        #expect(SettingsWords.voice(chosen: "com.apple.Daniel", apple: [])?.name == "Zoey")  // it was deleted in iOS
    }

    @Test func aVoiceWithoutANameIsNoRow() {
        var nameless = apple("Samantha", "en-US")
        nameless.name = ""
        #expect(words(SettingsWords.voices(apple: [nameless, apple("Daniel", "en-GB")])) == ["Zoey", "Toby", "Easton", "Daniel: British"])
        #expect(SettingsWords.voice(chosen: nameless.id, apple: [nameless])?.name == "Zoey")
    }

    @Test func theNumberOfAnswersStaysThreeOrFour() {
        #expect([Int.min, 0, 3, 4, 5, Int.max].map { AppSettings(optionCount: $0).answerCount } == [3, 3, 3, 4, 4, 4])
    }

    // MARK: The rows (ui-spec 4.16)

    @Test func theRowsInTheirGroups() {
        let groups = SettingsRow.groups(of: SettingsRow.allCases)
        #expect(groups.map(\.name) == ["Studying", "Sound and feel", "Blyndfold"])
        #expect(groups.map { $0.rows.map(\.name) } == [
            ["Answer with", "Gesture strictness", "Multiple choice", "Redo the warm-up", "Replay the walkthrough"],
            ["Sounds", "Voice", "Voice speed", "Vibration"], ["About", "Reset stats"]])
        let few = SettingsRow.groups(of: [.resetStats, .voiceSpeed, .about])
        #expect(few.map(\.name) == ["Sound and feel", "Blyndfold"] && few.map(\.rows) == [[.voiceSpeed], [.about, .resetStats]])
    }

    @Test func theValuesBehindTheRows() {
        func values(_ settings: AppSettings) -> [String?] {
            SettingsRow.allCases.map { $0.value(in: settings, modes: all, appleVoices: [apple("Daniel", "en-GB")]) }
        }
        #expect(values(AppSettings()) == ["AirPods", "Normal", "3 answers", nil, nil, "Felt", "Zoey", "Normal", nil, nil, nil])
        #expect(values(AppSettings(answerWith: .manual, strictness: .strict, optionCount: 99, voice: "com.apple.Daniel", voiceSpeed: .fast))
            == ["Manual", "Strict", "4 answers", nil, nil, "Felt", "Daniel", "Fast", nil, nil, nil])
    }

    @Test func notesAndPagesWordForWord() {
        #expect(SettingsRow.answerWith.note == "You can also switch while you study.")
        #expect(SettingsRow.voice.note == "Zoey, Toby and Easton come with Blyndfold. The others are already on this iPhone.")
        #expect(SettingsRow.allCases.filter { $0.note != nil } == [.answerWith, .voice])
        #expect(SettingsWords.voiceSample == "What is the powerhouse of the cell?")
        #expect(SettingsWords.privacy == "Pictures and sound are never saved. A few numbers about how you move stay on this device.")

        #expect(SettingsRow.allCases.filter { $0.page != nil } == [.redoWarmUp, .replayWalkthrough, .about, .resetStats])
        #expect(SettingsRow.replayWalkthrough.page == SettingsPage(title: "See how it all works",
            text: "A spotlight shows you how to make a set, study it and use the starter sets. You can skip it at any time.", button: "Start the walkthrough"))
        #expect(SettingsRow.redoWarmUp.page == SettingsPage(title: "Six easy questions",
            text: "Blyndfold learns how you nod, shake, turn and lean your head. It takes about a minute.", button: "Start the warm-up"))
        #expect(SettingsRow.resetStats.page == SettingsPage(title: "Start over?",
            text: "This clears your streak, study time, past sessions and your place in each set. Your sets stay. You cannot undo it.", button: "Reset stats"))
        #expect(SettingsRow.about.page == SettingsPage(title: "Blyndfold", text: "Close your eyes. Use your head. Made by Vince Ong. "
            + "Pictures and sound are never saved. A few numbers about how you move stay on this device.", button: nil))
    }
}
