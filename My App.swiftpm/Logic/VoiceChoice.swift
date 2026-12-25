/// One voice on this device, and which of them is the best (D-43, D-44).
/// Not tied to the main thread: the voices are looked up away from it.
nonisolated struct VoiceChoice {
    var id: String
    var language: String           // such as en-US
    var quality: Int               // 1 default, 2 enhanced, 3 premium
    var isUsual: Bool              // the one iOS itself takes for its language
    var isNoveltyOrPersonal: Bool
    var name = ""                  // such as Samantha. Only Settings needs it

    /// Other apps can add voices too, and those may need the internet (D-43, D-44).
    var isAppleEnglish: Bool { id.hasPrefix("com.apple.") && (language == "en" || language.hasPrefix("en-")) && !isNoveltyOrPersonal }

    /// The best English voice made by Apple, or nil if there is none. `region` is the language of the device, such as en-GB.
    static func best(of voices: [VoiceChoice], region: String) -> VoiceChoice? {
        voices
            .filter(\.isAppleEnglish)
            .max { $0.rank(region) < $1.rank(region) }
    }

    /// Quality first. Between equals: the user's own English, then American, then the usual voice, because a new iPhone
    /// has robot-like voices of the same quality. The name comes last, so the answer never depends on the order of the list.
    private func rank(_ region: String) -> (Int, Int, Int, String) {
        (quality, language == region ? 2 : language == "en-US" ? 1 : 0, isUsual ? 1 : 0, id)
    }
}
