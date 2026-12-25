# Task 36: the last fixes before Vince's test of modules 5 and 7

**Read:** `work/reports/35-voice-review.md`, and `work/reports/34-mac-check.md` if it is there (else branch `check-5-7-mac`). Leave out what `26-cloud-check.md` puts in a later module.
**May touch:** `Output/`, `App/SessionModel.swift`, their tests, and for point 5 `App/ContentView.swift`, `Screens/` and the session engine.

1. `PhononModel`: a load that fails deletes Phonon's prepared copy (`PhononModels.defaultDirectory`, nothing else) and loads once more. Today a first load that is broken off leaves Zoey silent until the app is deleted.
2. `PhononVoice`, the time limit: it must count from the end of the sound that is still waiting to play, also after all pieces are made. So it never cuts off sound that is playing, and a text whose end is never reported still ends. Two named timers instead of one with two meanings, and the reading loop in its own function.
3. `SessionVoice`: if other headphones are connected while Phonon reads, Phonon reads that text again once, before Apple does.
4. `SoundPlayer`: its engine also rests on the pause page and on Set finished, as the voice does.
5. From the Mac check, find the cause first, both are unproven:
   - 15 fast taps on Skip counted as 9 (Chemistry). The app or the test tool? If the app ignores taps on purpose, say so and change nothing.
   - With the pause page or exit card up, the accessibility tree still lists Back, Pause, Skip and Head from behind it (`ContentView`).
6. The build warning about a duplicate `Assets.xcassets`: known since the icon. Only fix it if it works in Swift Playground too, else leave it and note it.

Left until the voice test page goes: `onFirstSound`, `status`, `timesFaster`, the memory of that page.
**Done:** failing tests first, all tests pass, iPhone build without warnings from our code, nothing audible on the Mac.
