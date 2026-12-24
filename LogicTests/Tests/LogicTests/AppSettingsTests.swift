import Foundation
import Testing
@testable import Logic

struct AppSettingsTests {
    @Test func settingsStartAsInTheSpec() {
        let settings = AppSettings()
        #expect(settings.answerWith == nil)  // best available
        #expect(settings.strictness == .normal)
        #expect(settings.optionCount == 3)
        #expect(settings.voice == nil)       // automatic
        #expect(settings.voiceSpeed == .normal)
        #expect(settings.vibration)
    }

    @Test func appStateStartsWithNothingDone() {
        let state = AppState()
        #expect(!state.warmUpDone && !state.walkthroughDone && !state.bannerShown)
        #expect(state.currentSet == nil && state.breakEnds == nil && state.breakLeft == nil)
        #expect(state.bestGameScore == 0)
    }

    @Test func bothSurviveSaving() throws {
        #expect(try survivesSaving(AppSettings()))
        #expect(try survivesSaving(AppSettings(answerWith: .camera, strictness: .strict, optionCount: 4, voice: "com.apple.voice",
                                               voiceSpeed: .fast, vibration: false)))
        #expect(try survivesSaving(AppState()))
        #expect(try survivesSaving(AppState(warmUpDone: true, walkthroughDone: true, bannerShown: true, currentSet: UUID(),
                                            breakEnds: Date(timeIntervalSince1970: 1_798_000_000.5), breakLeft: 90.5, bestGameScore: 12)))
    }

    @Test func strictnessFollowsTheTable() {
        #expect([Strictness.relaxed, .normal, .strict].map(\.limitsFactor) == [0.8, 1, 1.25])
        #expect([Strictness.relaxed, .normal, .strict].map(\.cutOff) == [0.1, 0.2, 0.3])
        #expect([Strictness.relaxed, .normal, .strict].map(\.rawValue) == ["relaxed", "normal", "strict"])  // saved words
    }
}
