# Review of the test recorder (task 17, module 13 A1)

Read at commit d2270d9, 2026-12-24. Paths are under `Recorder/Recorder.swiftpm/`.
Run here: the 16 logic tests pass, the app builds for the generic iPhone with no Swift warnings, the built `Info.plist` was read, and two small throwaway programs ran the real file name and scoring code on the Mac.
Not run: the app itself. "Seen" means shown by running code or stated in an SDK header (iOS 27.3). "Reasoned" means read from the code only.

**Verdict: not ready for Vince.** One page never starts, and some pages can show a wrong result.

## Must fix

1. **T-02 never starts.** `Output/Recording.swift:30`. Seen.
   Every T-02 choice holds " / " ("iPhone microphone / in the hand"). It goes into the file name, where "/" means a folder that does not exist. All six choices end with "The file ... doesn't exist". Fix: replace "/" too. Make the name in `Logic/` and test it for every page and choice.

2. **A recording stops when the phone is locked or the app is left, and nobody says so.** `App/TestPages.swift:26-48`. Reasoned.
   Only T-01 (lock ones), T-03, T-06 and T-13 play a tone. In "Record with prompts" nothing plays between two prompts, and in "Record without prompts" nothing plays at all, so iOS puts the app to sleep. The texts do not warn. Someone who "behaves as always" for 10 minutes will press the side button. Fix: play silence during both recordings, or say "Do not lock the phone or leave the app" on both pages. In either case add the time spent in the background to the result, with "record this again".

3. **All head lines can be dropped while everything looks fine.** `Output/Recording.swift:44, 48-56`. Reasoned.
   A line is written only if the reading's own time is after the start. The header says that time is "Mach absolute time", which is our clock, but nobody has seen it for AirPods. If it runs behind, every head line is thrown away, the live angles still move, T-01 can still say PASS (it counts arrivals, line 49), and Vince learns it after 13 minutes. Fix: when Start waits for the first reading, compare its time with `Clock.now`. If they differ by more than a second, stop and show both numbers. Also show the number of saved head lines while recording.

4. **T-01 says PASS when the screen was never dark.** `App/TestPages.swift:86-87`. Reasoned.
   The first word depends only on the gap. A phone left on the table, or upside down with a sensor that does not react, gives "PASS ... Screen dark for 0.00 of 10.00 minutes". The last sentence leaves it to Vince to notice. Fix: say "DOES NOT COUNT" when the dark time is under a share set in the settings struct.

5. **T-02 can say PASS with the microphone dead.** `Inputs/Microphone.swift:47-53`, `App/TestPages.swift:112-136`. The stop is seen in the header, the rest reasoned.
   `AVAudioEngine` stops itself when the sample rate or channel count changes. Changing to the AirPods microphone does just that. `Tone` starts again after it, `Microphone` does not. Then the page measures head motion with no microphone running and says "Heard 0 of 10". T-03 with a microphone has the same hole. A call or Siri does it too. Fix: count the sound buffers that arrive. Start again after a change. If the buffers stop, the result is "DOES NOT COUNT".
   Also: `listen` and `stopListening` install a new tap on the same engine for each question (lines 66-76, 88-95). After a change of route the old format may not fit, and that crash cannot be caught in Swift (iOS 27 has a new version of the call that gives an error instead). Fix: one tap for as long as the microphone is open, and only swap the speech request it feeds.

6. **T-02 blames the AirPods for the app's own pause.** `Inputs/Sensors.swift:29`, `Output/Recording.swift:49`, `App/TestPages.swift:111-126`. Seen in the header that `setActive` blocks, how long is not known.
   Head readings arrive on the main thread and get their arrival time there. Opening and closing the microphone blocks that same thread. A block of over a second shows as a gap in head motion and can write a false `lost`. If both opening and closing do it, the page says FAIL. Otherwise the numbers for choosing a microphone are still wrong. Fix: take the head readings on their own queue, stamp the arrival there, then pass them on.

7. **T-13 can say FAIL although the app can tell.** `App/TestPages.swift:228-232`. Seen in the header and by running the scoring.
   Each sign has to come 10 of 10 on its own. The likeliest sign is the sensor changing ears, and that has two names: "head sensor: right" when the left one is out, and "left" when the right one is out. A perfect run gives 5 of 10 for each and FAIL. Fix: count per ear (5 of 5 for the left, 5 of 5 for the right, 0 when put back).

8. **T-13 is too fast.** `App/TestPages.swift:225`, `Logic/RecorderSettings.swift:10`. Reasoned.
   The next prompt can come 3 seconds after the last. Taking an AirPod out, or putting one back, can take that long before iOS notices. The sign then counts for the next prompt, which gives FAIL twice over. Fix: its own pause, about 7 to 9 seconds. The page then takes about 3 minutes.

## Should fix, small

9. **The mode in the header is not the one in the spec.** `App/Recorder.swift:84` writes "prompts: home". The spec has "prompts". A reader that looks for "prompts" finds nothing. Write the plain mode and put the choice in its own field or the notes.
10. **"All 140 prompts are recorded" is also said when no head readings came.** `App/TestPages.swift:37`. Say how many prompts had head readings without a gap.
11. **T-02 hides speech errors.** `Inputs/Microphone.swift:67`. An error goes only to the file, so a broken recogniser looks like a microphone that hears badly. Name errors in the result.
12. **T-03 hides what did arrive.** `App/TestPages.swift:155-158`. With a microphone on, iOS may use one press to mute. The event is saved but the result only says "0 of 10". List the other signs that came, as T-13 does. A press that sends a wrong command as well as the right one also counts as a pass now.
13. **T-06 has nothing to compare with.** `App/TestPages.swift:195-211`. It does not measure the silence between tones, so a FAIL can be Vince moving or normal drift. It also never checks that the sound goes to the AirPods, so a tone from the iPhone's own speaker can pass. Show the silence number and the output.
14. **"Lock or leave" is tight.** `Logic/RecorderSettings.swift:17`. iOS reports a lock about 10 seconds later (not in the headers, from Apple's documentation as I remember it) and the pause is 14 to 16. A slow hand gives a miss. Use 20 to 22.
15. **Reconnecting is trusted.** `Inputs/Sensors.swift:101`. No header promises that readings start again by themselves after a disconnect. Ask for them again in `DidConnect`. Line 29 also ignores the error iOS gives with a missing reading: write it as an event.

## Optional

- After a full disk half a line can stay behind, and the result line is glued to it (`Recording.swift:45, 90`). Everything before it is safe.
- `back` can be written without `lost` when the AirPods connect during T-03 or T-05 (`Recorder.swift:62`), and with a time just before its `lost`.
- GPS stops when the phone is locked: there is no location background mode. It does not stop with a dark screen in the pocket. Decide before the bus rides.
- iOS 27 marks the old interruption notification as deprecated. `Tone.swift:29` and `Signals.swift:30` depend on it. If the tone does not come back after a call on iOS 27, look here first.
- The notes stay "home, sitting" on a bus until changed (`RunView.swift:9`).
- `Score.heard` takes a list of answers but always gets one. `CaseIterable` on `MicChoice` is unused.
- Numbers outside the settings struct: only the polling times 0.1 and 0.2 s, the wait of 60 s and the buffer size. Fine.

**Missing tests:** the file name (would have caught 1), the T-13 and T-03 results, the T-01 verdict. The page results are worked out inside `App/TestPages.swift`, where no test reaches them. Move those sums to `Logic/Score.swift`.

**Hard to explain in a minute:** `Voice.say` (a voice, a time limit and Stop, whichever ends first) and `Score.turningPoints` (finds where the head changes direction and skips small wiggles). Both are right and worth keeping.

## One clock

| Line | Time comes from | State |
| --- | --- | --- |
| phone, camera | Stamp from iOS | Phone: header says Mach absolute time. ARKit: its header gives no clock, so not proven |
| head | Stamp from iOS | Same header, not proven for AirPods, see 3 |
| prompt | Clock when the voice reports start and end | Same clock. The sound is heard a little later over Bluetooth |
| activity | Clock when iOS tells the app | Same clock, on purpose, for T-09 |
| gps | Date turned into the clock when it arrives | Right. Wrong only if the phone slept, or set its date, in between |

`CLOCK_UPTIME_RAW` is the same as Mach absolute time (man page) and stands still in sleep. Gaps use a second clock that does not, so a sleep cannot hide a gap in T-01 or T-02. After a sleep, `t` is shorter than real time.

## Signs, units and axes

- Units are right: radians, rad/s and g. `rate` is pitch, yaw, roll for the head and x, y, z for the phone. The quaternion is w, x, y, z.
- The change for AirPods fits together **if** x points right, y forward and z up. The header does not say which way the axes point on AirPods. The spec's example has gravity near -1 on y, this code expects it on z. The home screen proves the three angles. It does not show `rate` or gravity, so check those on the Mac in the first file: during a nod down, the first number of `rate` must be plus.
- Vision and ARKit match their headers. Whether Vision sees a mirrored picture is not proven, which would swap left and right. That does not change the nod and shake result.

## Checked and fine

- All five permission texts and background audio are in the built app, so no crash from a missing text. A refusal is named and nothing starts.
- Bundle id `maisinxyz.blyndfoldrecorder` is a different app from Blyndfold. The recorder commit changes nothing outside `Recorder/`.
- No network code. Speech has `requiresOnDeviceRecognition`, and is skipped if the device cannot do it.
- Audio options fit the headers: HFP for the AirPods microphone, A2DP for the iPhone one, high quality alone with default mode. If iOS does not switch, the page stops and says so.
- Callbacks land on the main thread where the code assumes it. ARKit owns the camera and Vision reads its pictures, so they do not fight.
- Lines go to the file at once, so a crash loses at most one. Stop keeps the file. A second Start is not possible while one runs. A prompt cut off by a call is said again.
- Every line is valid JSON and matches the spec's examples, always with three decimals.

**For whoever writes the reader:** skip unknown types (`camera`, `event`, `result`), allow `null`, and sort by `t`, because a prompt is written after it was spoken. T-01, T-03 and T-13 also write `prompt` lines ("press once"), so check the mode.

# Round 2

Read at commit 08e6900, compared with d2270d9. Only the 8 must-fix findings and the new code. The 30 logic tests pass and the app builds for the generic iPhone with no Swift warnings. I also fed made-up recordings to the real scoring code on the Mac. The app itself was still not run.

**Verdict: all 8 are fixed. Two new problems to fix before Vince installs it, both a few lines.**

| Finding | State |
| --- | --- |
| 1 T-02 never starts | Fixed. A test makes the file for every page and choice |
| 2 Recording stops when locked | Fixed in code: silent sound, a warning on the page, time away in the result. That iOS keeps the app awake for silence needs the iPhone |
| 3 Head lines dropped without a word | Fixed. Start compares the clocks, the screen counts saved lines, too few saved lines never pass |
| 4 T-01 PASS with a bright screen | Fixed. Under 90% dark does not count |
| 5 T-02 with a dead microphone | Fixed. New engine after a change, one tap per engine, sound pieces are counted. T-03 too |
| 6 Main thread shows as a gap | Fixed. Arrival is stamped on its own queue, one reading at a time, behind a lock. Order is kept, and I found no unsafe sharing |
| 7 T-13 counts per ear | Fixed |
| 8 T-13 too fast | Fixed, 7 to 9 s |

The small points 9 to 15 are done as well.

## New, must fix

A. **Asking for head readings again can go round for ever.** `Inputs/Sensors.swift:138-143`. Reasoned, not proven.
   One second after "connected" with no reading, it stops and starts the readings. If iOS answers a start with another "connected" (the header does not say), this repeats every second. AirPods that need more than a second for their first reading would then be cut off each time and never deliver one. The comment says it cannot call itself for ever, but that holds only once a reading has come. Fix: ask only once until a reading comes, and wait about 5 seconds, not `lostAfter`.

B. **"Check first" says READY TO RECORD with the wrong speed axis.** `Logic/Results.swift:107`. Seen.
   It only compares the sign of the angle with the sign of the added-up speed. With speeds of 3% of the right size it still said READY. A wrong axis gives small numbers with a sign by luck. This page is the only proof of the AirPods axes, and the movement reader depends on the speed. Fix: the added-up speed must be at least half the angle, and at most one and a half times.

## Should fix, same change if possible

C. **"Check first" can say NOT READY on a good set-up.** `Logic/Results.swift:84-88`. Seen.
   It takes the hardest shake of the phone in the whole time until the next prompt. Putting the phone down harder than the tap gave "2.00 s apart". Fix: look for the phone's shake only within 1 second of the head's. That still finds a clock that is off by up to a second. Also show both sizes in g: whether AirPods feel a tap at 0.2 g, and whether 50 and about 25 readings a second catch it, is not known. If only the tap fails, tell Vince to try twice and then send the file, not to knock harder and harder.

D. **A good recording is called useless after a short lock.** `Logic/Results.swift:37-42`. Seen. My first review asked for this and was too strict.
   A lock of 4 seconds in a 13-minute recording, with no gap and 140 of 140 good prompts, says "DOES NOT COUNT ... Record this again". The silent sound is there to save exactly this. Fix: for the two recording pages, name the time away as a warning and let the gaps decide. For the tests, keep it as it is.

## Optional

- T-01 in the pocket: if iOS itself puts the app away in the dark, that is a real FAIL, but the page blames Vince. If it happens twice without a lock, read the gap under "Without that".
- `goOn` in `Microphone.swift:86` can start just after `close()`. It then finds no microphone and ends, so nothing breaks. A cancellation check at the top of `startEngine` makes that plain.

## Checked and fine

- The silent volume works on the kind of node used here (header).
- The check copes with movements held until the next prompt. A clock 0.3 s off, a swapped sign and missing readings all give NOT READY.
- "DOES NOT COUNT" is in the right place in T-01, T-02, T-03, T-05, T-06 and T-13.
