# 17 The test recorder (module 13, part A1)

**Goal:** the separate test app of engineering-spec 6, Track A, A1, so Vince can record his AirPods movements at home early. It is not part of Blyndfold. Vince agreed to start it early (2026-12-24).
**Read:** CLAUDE.md, engineering-spec 3.11 (permission texts), 4.3 (signs and units), 5 (T-01, T-02, T-03, T-05, T-06, T-13), 6 Track A, 9.
**May touch:** only a new folder `Recorder/`, as an app playground like `My App.swiftpm`, and tests inside it.

Build all of A1: live head angles, spoken prompts at random times, saving head, phone, GPS and activity as JSON Lines exactly as in the spec, the no-prompt mode, a share button for AirDrop, and one simple page each for T-01, T-02, T-03, T-05, T-06 and T-13. Plain screens, large buttons.

- Its own bundle id, so it never replaces Blyndfold: `maisinxyz.blyndfoldrecorder`. Same team as in `My App.swiftpm/Package.swift`.
- Each page says in one or two plain sentences what Vince must do and shows a result he can read out: numbers against the pass line in section 5.
- All times from one clock. Lost headphones write `lost` and `back` and go on. A refused permission is named, and recording does not start.
- A recording is written while it runs, so a crash or a full disk loses little. Nothing leaves the phone except through the share button. No network calls, no third-party packages.
- Background modes and anything else the tests need: check what an app playground can declare. If something works only in a normal Xcode app, stop at that part and say so, do not work around it.
- The code that turns readings into lines, and the prompt order and timing, is pure and has tests. One test reads a made-up one-minute recording back and finds every prompt.
- Look up the current SDK headers for Core Motion, AVFoundation, Vision, ARKit and remote commands. Do not guess.

**Done when:** tests pass, it compiles for the generic iPhone without Swift warnings, and the report says what only a real iPhone with AirPods can show, plus a short guide for Vince: which test first, what to do, how long each one takes by the times in the spec.
