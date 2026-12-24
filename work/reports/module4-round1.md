# Module 4 check, round 1

**Result: PASS on e45bcff, for what a Simulator can show.** One app fail was found on cfe9203 and is fixed in e45bcff. Sound, voice on a real device, vibration and T-15 on an iPhone are not proven.

- Code: cfe9203 for Output/ and SoundCheckView.swift (unchanged since), e45bcff for the start screen, compared with main 1cc6290.
- Simulators: "Blyndfold module 4 check" (E6FB5F0D, 402x874, iOS 27.3, erased before the first run) and iPhone 17e (390x844, not erased; app and test runner uninstalled after; text size "large" before and after). Both are shut down.
- The app under test is a copy with volume 0 and logging added. The Mac's volume was not touched. Largest text was set with a launch argument, not in Settings.
- Scripts and logs: /Users/vincee_ong/.claude/jobs/e2adb38f/tmp/m4-check

| Check | Result |
| --- | --- |
| Logic tests (`swift test`, e45bcff) | pass, 90 tests |
| Build: Simulator, and generic iPhone without signing | pass. 2 tooling warnings (below) |
| The seven sound files are byte for byte the ui-kit Felt files | pass |
| Every row tapped, switch off and on, labels on every control (normal and largest text) | pass |
| Row names against ui-spec 6 | pass |
| Stop in the middle of the voice; a new text over an old one | pass |
| Home during the voice, then back | pass, 2 of 2 |
| Done and swipe down during the voice | pass, 2 of 2 each |
| Reopen after closing | pass (starts fresh: "Nothing read yet") |
| 20x open and close | pass: 19 of 20 freed, the last page's objects stay until the next one |
| Each text reports once, never before speak()/stop() returns, callbacks lose none (21 probe scenarios) | pass |
| Voice in use is Apple's (`com.apple.…`) | pass: com.apple.voice.super-compact.en-US.Samantha |
| 11 buffers load, engine runs | pass |
| answer-now.wav missing | pass: one error in the log, no crash, the rest plays |
| Call, headphones gone, media reset | pass, **simulated only** (notifications posted by hand) |
| Finger on the head while the page opens, cfe9203 | **FAIL (app)**, fixed in e45bcff |
| Same, e45bcff | pass: nothing read, the next drag reads "Next" |
| Start screen: head, words, switch where main has them; nothing overlaps (402x874 and 17e, normal and largest) | pass |
| Both sheets one after the other, twice (normal and largest, both sizes) | pass |
| Four drags after the page was closed | pass (e45bcff) |
| Largest text: page and start screen, 402x874 and 17e | pass |
| Wrong input | nothing to enter on these screens |
| No permission | none asked, Info.plist has no usage text |
| No network | no network code found; airplane mode not testable here |
| Reduce Motion | not run. The page has no animation of its own (read in the code) |
| Vibration | not testable here (the Simulator has no haptic hardware) |

## The app fail (cfe9203, fixed)
Steps: put a finger on the head and hold it still. With a second finger tap "Sounds and voice". With the page open, move the first finger down 60 points (or right 120) and lift. Tap Done.
Expected: nothing read. Actual: "Yes" (or "Next") read. The same finger without the second one reads the same, so the test works. Picture: module4-finger-old-read.png. On e45bcff the same test reads nothing.

## Fails that were the test tool, not the app
| First result | Cause | Rerun |
| --- | --- | --- |
| Home: "Last reading: finished" | Home was pressed about 1 s before the 2 s sentence ended, and iOS had not sent the app away yet | raw touch then Home at once: stopped, 2 of 2 |
| Swipe down during the voice: page stayed open | XCTest's drag was slower than the sentence; a raw flick in the same touch record as the tap did nothing | tap and flick sent apart: closed and stopped |
| Largest text: Voice and Sound and vibration rows "not reachable" | the row finder compared against the section header's edges, and Apple's audit moved the list; screenshots showed the rows | finder fixed: all 27 rows |
| Probe "did not reach the end" | the script waited 120 s, the scenarios take longer | 400 s: both probes finish |

## Seen, not counted as fails
- Apple's accessibility audit at largest text: "Stop" and "Done" do not grow with the text (system toolbar buttons), and it reports contrast on them. At normal text it also flagged contrast on some rows and the footer; it looks readable in the pictures.
- "Right, 6 in a row" plays the same as 5: the climb stops at B6, as ui-spec 6 says.
- Build warnings, also on main: AppIntents metadata skipped, and a duplicate Assets.xcassets in the generated project.
- The page is a stand-in with no picture, so there is no picture to compare it with.
- 17e already had the app and test runner installed before this check. Both are now uninstalled.

## Pictures
module4-start-18pro.png, module4-start-18pro-largest.png, module4-start-17e-largest.png, module4-page-top-largest.png, module4-page-voice-largest.png, module4-page-bottom-largest.png, module4-page-top-17e-largest.png, module4-page-voice-17e-largest.png, module4-after-home.png, module4-finger-old-read.png

## T-15 output (erased Simulator)
```
T15 English voices: 25
T15 voice Samantha en-US quality=1 novelty=false com.apple.voice.super-compact.en-US.Samantha
T15 voice Albert en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Albert
T15 voice Bad News en-US quality=1 novelty=true com.apple.speech.synthesis.voice.BadNews
T15 voice Bahh en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Bahh
T15 voice Bells en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Bells
T15 voice Boing en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Boing
T15 voice Bubbles en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Bubbles
T15 voice Cellos en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Cellos
T15 voice Wobble en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Deranged
T15 voice Fred en-US quality=1 novelty=false com.apple.speech.synthesis.voice.Fred
T15 voice Good News en-US quality=1 novelty=true com.apple.speech.synthesis.voice.GoodNews
T15 voice Jester en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Hysterical
T15 voice Junior en-US quality=1 novelty=false com.apple.speech.synthesis.voice.Junior
T15 voice Kathy en-US quality=1 novelty=false com.apple.speech.synthesis.voice.Kathy
T15 voice Organ en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Organ
T15 voice Superstar en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Princess
T15 voice Ralph en-US quality=1 novelty=false com.apple.speech.synthesis.voice.Ralph
T15 voice Trinoids en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Trinoids
T15 voice Whisper en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Whisper
T15 voice Zarvox en-US quality=1 novelty=true com.apple.speech.synthesis.voice.Zarvox
T15 voice Daniel en-GB quality=1 novelty=false com.apple.voice.super-compact.en-GB.Daniel
T15 voice Karen en-AU quality=1 novelty=false com.apple.voice.super-compact.en-AU.Karen
T15 voice Moira en-IE quality=1 novelty=false com.apple.voice.super-compact.en-IE.Moira
T15 voice Rishi en-IN quality=1 novelty=false com.apple.voice.super-compact.en-IN.Rishi
T15 voice Tessa en-ZA quality=1 novelty=false com.apple.voice.super-compact.en-ZA.Tessa
T15 SFSpeechRecognizer en-US exists=true isAvailable=true supportsOnDeviceRecognition=false
T15 SpeechTranscriber.isAvailable=false
T15 SpeechTranscriber installed=[] supports en-US=false
T15 DictationTranscriber installed=[] supports en-US=true
T15 SpeechTranscriber en-US model status=unsupported
T15 DictationTranscriber en-US model status=supported
T15 transcription not tried: model not installed, and this test downloads nothing
T15 END
```
**Proves (for this Simulator only):** English voices are there right after erasing, but only basic ones (quality 1). SpeechTranscriber is not available. DictationTranscriber supports en-US, its model is not installed. SFSpeechRecognizer exists but cannot recognise on the device (`supportsOnDeviceRecognition=false`).
**Does not prove:** anything about an iPhone, or "never went online after setup" (the Simulator shares the Mac's network). No flashcard was answered by speaking. T-15 has no pass or fail yet.

## Only the iPhone can tell
- How every sound and the voice sound, their loudness, the climbing notes against the file for 1 in a row.
- Vibration: right (and how it builds up), wrong, and the switch.
- Left ear and right ear with headphones.
- Silent switch on, other apps' audio pausing, a real call or Siri, headphones pulled out.
- Airplane mode.
- T-15: voices, speech models and on-device recognition on a freshly set up phone that stayed offline.

# Round 2: new Right sounds (8040c1c)

Only what changed. Simulator "Blyndfold module 4 check" (3F826974), volume 0, logging added to a copy of the app. Speaker and the start screen were not rechecked.

- 6, `swift test`: pass, 89 tests, no Swift warnings in the app build (the two tooling warnings only). right-1 to right-5 are the same bytes as `ui-kit/sounds/felt`: five stereo, six mono, all 44,100 Hz.
