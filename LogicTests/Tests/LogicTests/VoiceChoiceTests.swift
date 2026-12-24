import Testing
@testable import Logic

struct VoiceChoiceTests {
    private func voice(_ id: String, _ language: String = "en-US", quality: Int = 1, usual: Bool = false, special: Bool = false) -> VoiceChoice {
        VoiceChoice(id: id, language: language, quality: quality, isUsual: usual, isNoveltyOrPersonal: special)
    }
    private func best(_ voices: [VoiceChoice], region: String = "en-US") -> String? { VoiceChoice.best(of: voices, region: region)?.id }

    @Test func premiumBeforeEnhancedBeforeDefault() {
        let all = [voice("default", usual: true), voice("premium", "en-IN", quality: 3), voice("enhanced", quality: 2)]
        #expect(best(all) == "premium")
        #expect(best(all.filter { $0.id != "premium" }) == "enhanced")
        #expect(best([all[0]]) == "default")
    }

    @Test func neverNoveltyPersonalOrAnotherLanguage() {
        let wrong = [voice("Bells", quality: 3, special: true), voice("Xander", "nl-NL", quality: 3), voice("Eno", "eno-XX", quality: 3)]
        #expect(best(wrong + [voice("Samantha")]) == "Samantha")
        #expect(best(wrong) == nil)
        #expect(best([]) == nil)
    }

    @Test func equallyGoodTakesTheUsersRegionThenAmerican() {
        let all = [voice("Karen", "en-AU"), voice("Samantha", "en-US"), voice("Daniel", "en-GB")]
        #expect(best(all, region: "en-GB") == "Daniel")
        #expect(best(all, region: "nl-NL") == "Samantha")
        #expect(best([all[0]], region: "nl-NL") == "Karen")
    }

    @Test func equallyGoodInOneRegionTakesApplesUsualVoice() {
        // A new iPhone has robot-like voices such as Eddy next to Samantha, with the same quality.
        let all = [voice("Eddy"), voice("Samantha", usual: true), voice("Rocko")]
        #expect(best(all) == "Samantha")
        #expect(best(all.reversed()) == "Samantha")
    }

    @Test func theOrderOfTheListNeverMatters() {
        let all = [voice("B"), voice("A"), voice("C")]
        #expect(best(all) == best(all.reversed()))
    }
}
