# Task 48.1: the microphone and speech to text (module 6)

**Goal.** The real `Listening` of `Logic/SpeechPorts.swift`. Its comments are the promises: keep every one.

**Read.** engineering-spec 3.3, 3.5, 3.11, 4.1, 4.2, 5 (T-02, T-15). `work/reports/27-flashcards.md`, "What the Mac must do" 1. `Logic/SpeechPorts`, `Logic/SessionEngineFlashcard`, `Output/AudioSession`, `SoundPlayer`, `PiecePlayer`. D-73, D-79, D-90, D-161, D-164.

**Files.** New `Inputs/SpeechListener.swift` (and one more in `Inputs/` if it gets long). New `Logic/HeardText.swift` with tests `LogicTests/Tests/LogicTests/HeardTextTests.swift`. Change `Output/AudioSession.swift`, `App/Info.plist`.

- `SFSpeechRecognizer`, English (en-US), `requiresOnDeviceRecognition = true`, partial results on. If `supportsOnDeviceRecognition` is false, access is `no`. Never a server, never a download. Task hint dictation. Nothing is saved.
- Its own `AVAudioEngine` for the input only, with a tap that hands buffers to the request. The tap runs on an audio thread: nothing in it may touch the main actor. A format with 0 channels or 0 samples a second must not crash: that is `failed`.
- `HeardText` in Logic, pure: joins pieces when Apple starts its text again after a short silence, says if the text changed, never blank. Test it hard: growing text, corrected words, a restart with a shorter text, the same text again, only spaces.
- Giving up in silence starts recognition again by itself, without closing the microphone. A guard against restarting forever when it fails at once: a few quick failures in a row are `failed`.
- Each `listen` has a number, so late callbacks of an old one do nothing. `whenDone` exactly once, never before `listen` or `stop` returns.
- `cutOff`: `AudioSession.causes`, and an engine configuration change that stops the input.
- `AudioSession` gets one switch, such as `isRecording`-ready: off is exactly today's `.playback`. On is play and record, kept on while a round with flashcards is played, so nothing changes between voice and microphone. Options: the voice stays in the AirPods in full quality (A2DP) and never comes out of the ear speaker. So the phone's own microphone listens. **That choice waits for T-02:** keep it in one line, mark it so, and build nothing else on it. Its cost (route changes, `causes`) must never look like lost headphones.
- `Info.plist`: the microphone and speech words of 3.11, letter for letter.
- Swift 5 language mode, lowest iOS 26.0. Callbacks of Apple come on any thread.

**Done means.** The tests for `HeardText` pass with all old ones. App files pass `swiftc -parse` and were read line by line for compile errors. Every [P] is listed, and what only the iPhone can show.
