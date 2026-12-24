# Module 4 review: voice, sounds, vibration

Commit 33393ff, 2026-12-23. Checked by reading, against the iOS 27.3 SDK headers and Apple's documentation. 77 logic tests pass. It builds for a real iPhone (generic destination, unsigned) with no Swift warnings. The two build notes left are about App Intents and a duplicate asset catalog, not this module. Nothing was run on a Simulator or iPhone, and no sound was played.

**Verdict:** three things to fix, all small. The rest of the design holds.

## Must fix

**1. `whenDone` can get lost, and then a session waits for ever.** `Output/Speaker.swift:37` and `:62`
- `speak()` first calls `stop()`, and `stop()` calls the old `whenDone(true)` straight away. If that callback starts a new text, the outer `speak()` then overwrites it at line 44. The new text is never read and its `whenDone` is never called.
- Reproduced on the Mac with the real `Speaker.swift` (one-ear lines removed, fake audio session that refuses). A is speaking, A's callback starts B, the app asks for C. Output: "A done", "C done", and nothing for B.
- `Logic/Outputs.swift:8` promises "always called once". Module 5 will build on that.
- Fix: in `stop()`, hand the old callback over with `DispatchQueue.main.async { old.whenDone(true) }`. Every callback then arrives later, never inside another call. Update the comment in `Outputs.swift`: after `stop()` the callback comes a moment later, so the engine must ignore one that belongs to an old question.

**2. Audio refused by iOS counts as "read to the end".** `Output/Speaker.swift:49-50`
- If `activate()` fails, such as during a call, `whenDone(false)` is sent. The session would think the question was heard and open the answer window in silence. If the call was already going on, no interruption message has to come to correct it.
- Engineering-spec 3.5 says a call pauses. `Outputs.swift:9` says true means cut off by iOS, a call included.
- Fix: split the guard. No voice or empty text stays `false`. Refused audio becomes `true`.

**3. A voice that is not Apple's can win.** `Logic/VoiceChoice.swift:12`, `Output/Speaker.swift:90`
- The default is the "Best installed Apple voice" (engineering-spec 3.12, D-44, settled). `speechVoices()` also lists voices from other apps, and the SDK header says so. One marked premium would beat Samantha. Such a voice may also need the internet, against D-43.
- Fix: also require `id.hasPrefix("com.apple.")`, with one test. The ids in the present tests need that prefix.

## Optional, by weight

1. **Module 5 cannot know whether one ear works.** `Speaker.swift:79-83` quietly uses both ears when there are no headphones. The spec wants the voice to say "left" and "right" then (3.3). The `Speaking` protocol does not tell the engine. Decide this when module 5 is planned. A Bluetooth speaker has the same port type as AirPods (`bluetoothA2DP`), so the code cannot tell them apart by type. AirPlay, HDMI and a car also count as ears now.
2. **Left and right by place in the list.** `Speaker.swift:82` says "left always comes first". Neither the header nor the documentation promises that. The channel says it itself: pick by `channelLabel` (`kAudioChannelLabel_Left`, `kAudioChannelLabel_Right`), and use the place in the list only if there is no label.
3. **No test for the `whenDone` promise.** All tests are for `Logic/`. Bug 1 shows this is the part that needs one. The order of calls could move to a small pure type in `Logic/`, or the fake voice of module 5 can keep the same promise and be tested there.
4. **The sound engine never rests.** `SoundPlayer.swift` keeps it running from the first sound until the app is left or the sound is lost. That costs battery but makes each sound start at once. Keep it for a session. In module 5, let go of it when a session ends.
5. **Vibration can hold up the screen for a moment.** `Haptics.swift:28` waits until the engine has started. After auto shutdown that happens at the next answer, after its sound has begun. If Vince feels it late, turn auto shutdown off during a session.
6. **A normal Xcode app may show a warning.** New Xcode projects can put everything on the main actor. With that setting `Speaker.swift:94` warns, and it is an error in Swift 6. `nonisolated struct VoiceChoice` solves it. `Inputs/ManualSource.swift:16` has a similar warning from before this module. With Swift 6 alone there are no messages.
7. **The same numbers twice.** `HapticSettings.firstTick`, `tickGap` and `tickDrop` copy `FeltSettings`. `mostInARow` already reads it. Do the same for these three.
8. **Button on the smallest screen.** By calculation it fits an iPhone SE at normal size (about y 578 to 622 of 667) and just fits at the largest text. With Display Zoom on an SE (320 by 568) it runs off the bottom. It covers nothing. It goes away in module 5, so leave it.

Nothing from "later" was built, and I found no code to delete. The [P] numbers are the speech rates (0.42, normal, 0.56) and all of `HapticSettings`. They still have to be listed in the module report.

## Checked and fine

| Question | Answer |
| --- | --- |
| Stop, a loss, no voice, stop during the voice lookup | One `whenDone` each. Only a callback that speaks again breaks it (must fix 1) |
| "Never before this returns" | Kept for the text being started |
| Late messages from an old text or synthesizer | Ignored, because the text itself is compared |
| `outputChannels` | Right use: channels from the current route, read after `activate()`, nil for both ears, set again for every text |
| `.interrupts` then `play()`, a stop right before a play | Correct. All buffers have one format, so no format crash |
| Engine configuration change | Correct. The engine is let go on the main queue, as the header asks, and a new one is not hit by the old message |
| Voice and sounds together | One shared session, so they mix. Neither stops the other |
| Playing by itself after a call or return | Nothing in the code does. It only reacts to the start of an interruption |
| Haptics stopped and reset handlers | Not needed: each play starts the engine and makes a new player |
| Memory | No lasting cycle. The page and the voice hold each other only while a text is read, and closing the page stops it. With Xcode 27 `@State` makes the three objects once, not on every redraw |
| `nonisolated(unsafe)` | Safe: the text is only compared |
| Sound files | Same bytes as the kit. Made note 1 matches `right.wav` |
| Page | Labels on every control, rows grow with the text |

**Control Center and lock.** Here the voice goes on under Control Center, and stops on a lock or when the app is left. That is right for this module. In module 5 the session must pause on "scene no longer active" (3.5, settled), not wait for `AudioSession.losses`. The exception is a permission box the app opened itself.

## Hard to explain in one minute

- `FeltSound.add` and `addConfetti`: explain as "three waves that fade, plus six ticks at places picked by fixed dice", then point to the test against the real file.
- `Speaker.speak`: explain why it waits for the voice and then checks "am I still the current text?".

## Only a real iPhone can tell

1. Left ear, then right ear, quickly after each other: AirPods, wired, and a Bluetooth speaker. Also at each speed.
2. Tap Slow, Normal, Fast very quickly: does the last one always finish? If iOS never reports the end, the code has no time limit and the page keeps the old "Last reading" text.
3. AirPods out while it reads: is there a short blip from the phone's speaker? The code only hears about it after the change.
4. Call, Siri, alarm, and Music started from Control Center while it reads: it stops, nothing comes back by itself, and the next tap works. The interruption message used here is deprecated from iOS 27 on, so test on iOS 27 too.
5. Music playing first: it pauses and stays paused, also after leaving Blyndfold. Does opening the page alone pause it? It should not.
6. First sound after a pause over Bluetooth: is the start cut off or late?
7. Do sound and vibration land together, also after a few minutes of nothing? Are the ticks, 21 ms apart, felt as confetti or as one buzz?
8. Does the screen stutter when a text starts? The audio session is switched on from the main thread each time.
9. Silent switch on: everything still sounds. Which voice name shows?
