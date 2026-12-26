# Checks for Vince

Things the Simulator cannot test. Vince checks them by hand.

- [ ] Rotate the iPhone (Simulator: Device > Rotate, or your iPhone 13): the app stays portrait. iPad still rotates.
- [ ] T-07, Swift Playground: make a copy of `My App.swiftpm` on the Desktop, open the copy in Swift Playground and press Run. The head shows. Then change the app name in its settings, and check that the copy's `Package.swift` still has the lines `additionalInfoPlistContentFilePath` and `resources`.
- [x] Module 1, on the iPhone 13: the head opens on a dark screen and fades in, with no white flash and no spinner (put the iPhone in light mode first). (Vince, 2026-12-23)
- [x] Drag slowly and fast in every direction, in Turn and in Lean: smooth, no stutter, and it follows your finger (D-55). (Vince, 2026-12-23)
- [x] The neck bends and the shoulders stay still, with nothing torn or stretched. (Vince, 2026-12-23)
- [x] Let go: the spring feels right, one small wobble and then still (D-56). Too bouncy or too stiff? (Vince, 2026-12-23)
- [x] The look: light, darkness and size match picture 15. (Vince, 2026-12-23)
- [x] Hold the head turned and pull down Control Centre, then close it: the head is back in the middle. (Vince, 2026-12-23)
- [x] Settings > Accessibility > Motion > Reduce Motion on: the head goes back without a wobble. (Vince, 2026-12-23)

## Module 2, on the iPhone 13: passed as a whole by Vince, 2026-12-23
Vince did not report the points one by one, so the boxes stay open. VoiceOver is worth a try once.
The words above the head say what the app read. Drag the way you naturally would, also a bit slanted.

- [ ] **Multiple choice:** down and let go = Yes. Quick down and up = Yes. Down and hold = Repeat. Right = Next. Left = Previous.
- [ ] **True or false:** down = Yes. Left and right in one drag = No. One side = nothing, also when you hold it. Down and hold = Repeat.
- [ ] **This or that:** left = Lean left. Right = Lean right. Down and let go = nothing. Down and hold = Repeat.
- [ ] Letting go never gives a second answer, and the wobble never answers.
- [ ] Nods with a slanted or curved thumb: do they ever say Next or nothing?
- [ ] A slow, careful nod: does it turn into Repeat too easily? (half a second)
- [ ] Several quick swipes in a row: each one counts.
- [ ] Open Control Centre, or get a call, in the middle of a drag: no answer.
- [ ] VoiceOver on: double tap and hold the head, then drag. It speaks the label.
- [ ] The head still feels as smooth as in module 1.

## Module 3, on the iPhone 13: passed as a whole by Vince, 2026-12-24
Vince did not report the points one by one, so the boxes stay open.
- [ ] The Home Screen shows Blyndfold with the sleep mask icon.
- [ ] "Read the questions" opens the list. Done closes it, and so does swiping down.
- [ ] Read the 75 questions: right, clear, and at the right level.
- [ ] With the list open, nothing you do changes the words above the head.
- [ ] In airplane mode, closed and opened again: the questions are still there.
- [ ] The head still answers as in module 2, also a held nod: Repeat.

## Module 5, on the iPhone 13: a whole session
First delete the old app from the iPhone, then press Run. The app keeps its own copy of the starter questions, so do this again whenever we change a question. It also clears your numbers.

- [ ] Start Biology and do all 15 cards by dragging the head only. It reads, waits, and goes on by itself.
- [ ] Close the app in the middle and open it again: the set says "Continue" with the right question.
- [ ] **No way back:** at the first answer of a multiple choice question drag left, at the last one drag right. It stays there and reads that answer again. No drag ever brings an older question back.
- [ ] **True or false:** drag left and hold. No label shows and nothing is answered.
- [ ] **With AirPods:** miss a question. When it comes back a few questions later, you hear it in both ears. The two answers of This or that still each have their own ear.
- [ ] **Skip in the finale:** get five right in a row and press Skip at once. Sound and vibration both stop right there, and the next question starts on a calm phone.
- [ ] Five right without Skip: the finale plays to its end before the next question.
- [ ] **Skip many times, fast:** each tap goes on one card. Skipped cards come back as practice and do not count twice, so a set of 15 takes 26 to 29 taps.
- [ ] Answer the last card and press Back at once: the card says "Your answers are saved."
- [ ] Finish with a few wrong and start the set again: the voice says only "You missed 3 last time." Leave that page open for a few minutes: the screen stays on.
- [ ] Drag down and let go while a multiple choice question is still being read: no "Yes" shows. Once the first answer is read, it does.
- [ ] Press Pause, Keep going and Skip a few times, with the speaker and with AirPods: no sound comes late or misses its start.
- [ ] After Exit or Done nothing plays on, and music from another app does not start by itself.
- [ ] Airplane mode: everything still works.

**Suspected: things that may go wrong and only the iPhone can show**
- [ ] Keep going: does the Play again sound cover the first words of the question?
- [ ] VoiceOver on: do VoiceOver and the app's voice talk at the same time? Try "You missed 3 last time", Keep going and Study again.
- [ ] Does a question ever wait for ever after the voice has stopped? If so, write down what you did just before.
- [ ] Leave the pause page open for a few minutes: does the phone get warm?
- [ ] After many sessions: does the Right sound still come at once when you answer?

## Module 7, on the iPhone 13: the numbers
"Numbers" on the first screen opens them. The page is plain on purpose, the real Stats screen comes in module 9.

- [ ] Study for a few minutes: "Today" shows about the time you really studied. Pauses do not count.
- [ ] After one finished round, "Daily streak" says 1 day or more.
- [ ] Today has a box around it in the month, and the minutes below it are right.
- [ ] Top sets: the set you studied longest is first, and right, wrong and skipped are what you did.
- [ ] Settings > General > Language & Region > First Day of Week: change it, and open Numbers again. The month starts on that day.
- [ ] Reset stats, then Cancel: nothing changes.
- [ ] Reset stats, then Reset stats: everything is 0 at once. After Done every set says "Start", and no set says you missed some.
- [ ] VoiceOver on: a day is read like "Tuesday, December 22, 14 minutes".
- [ ] Largest text: everything can be read. The month grows less than the rest: hold a day to see it large.
- [ ] Close the app, open it again: the numbers are the same.

## The voice (task 33)
1. Start a set straight after opening the app. The first text or two may be Apple's voice, then Zoey. Never a change in the middle of a sentence.
2. Close the app fully, turn on airplane mode, open it, wait 5 seconds, start a set. Zoey reads from the first question.
3. Skip and Pause stop the voice at once. **Both** AirPods out: it pauses, nothing from the speaker. One AirPod out does nothing yet (module 15).
4. Pause for more than 30 seconds and go on. The voice comes back whole.
5. Open the project in Swift Playground on the Mac: it opens, runs and speaks.
6. Start a long question on the speaker and connect your AirPods halfway. Zoey begins that question again. If Apple's voice does it, tell us.
7. Delete the app, install it, open it and close it at once. Open it again, wait a minute and start a set: Zoey reads.
8. Pause, wait 40 seconds, then Keep going: the Play again sound still comes. Do the same on Set finished with Study again.
9. VoiceOver on, start Biology, wait for the head, then Pause. Swipe right to the end and back: you hear only "Paused", the question number, Keep going and Exit. Do the same after Back.

## Tricky words (task 41)
Voice test > scroll to the bottom > Tricky words. 45 buttons, about 5 minutes. Choose Zoey and normal speed, and wait until the voice is loaded.

1. Tap each text once and listen. If you are not sure, tap it again: the voice can say it a little differently each time.
2. Write down only what is wrong: the text on the button, and what you heard. "TT: said 'tut'" is enough.
3. **All 26 letters:** every letter must be clear. For a wrong one, write the letter and try other spellings in "Any text" (such as "gee" for G). Write down the one that sounds right.
4. **From the starter sets:** is each word said right? Look out for Kyoto, Seoul, Brasília and São Paulo.
5. **Also said as letters:** "16 GB" and "5 MW" are read as letters. Would you rather hear "gigabytes" and "megawatts"?
6. **Left as written:** the app changes nothing here, so this shows what Zoey does by herself. Note each one that sounds wrong, above all TT, H2O, NaCl, Na+, 5 mL and U.S.
7. Type these in "Any text": `DNA's shape`, `DNA-based`, `DNA/RNA`, `LEDCs`, `IT`, `IV drip`. Note what sounds wrong.
8. Tap "Same text, Apple voice" after DNA: Apple's voice still says it in its own way.
9. In a real session, Biology 12: DNA is said as letters, as loud as the answer "fat", and starts about as quickly.

## Shorter waits (task 42)
Choose Zoey and normal speed, and wait until the voice is loaded. Do 1 to 4 on the phone speaker and again with AirPods.

1. **Biology, Multiple choice:** does the first option start after about half of the wait before? Too quick is also a mistake.
2. **This or that:** are the two answers about 0.3 seconds apart, clearly two answers and not one sentence?
3. **Voice test > One card > "Read it as in a session"**, once for Multiple choice and once for This or that. Write down "Waits between the texts" under Numbers. Aim: about 0.50, and for This or that 0.50 and 0.30. AirPods may add a little.
4. **Trust your ear over the number.** If the wait sounds clearly longer than the page says, tell us: then the quiet around the words is not cut.
5. **First and last sounds:** listen to words that begin or end softly, such as "fat", "half", "helium", "the nucleus". Is a sound missing or cut short?
6. While the question is read: Skip, Pause, Repeat, and turn to the next option. It is silent at once, and you never hear an option you did not ask for. After Pause and Keep going the question begins again.
7. Change the speed to Slow and to Fast: the waits feel the same.
8. The Answer now sound can come a little sooner after the last word than before. Is that all right?

## One word (task 44)
Voice test > One word. About 10 minutes, with the headphones or speaker you study with. Zoey, normal speed. Wait until the voice is loaded, then tap "Load the calm voice for B, C and E" and wait for "The calm copy is ready." at the top.

The letters: A is today. B is calmer. C is as calm as it can be. D is cut out of a sentence. E is D and B together.

1. For Iron, tap A to E, each three times: the voice varies, so one good take says little. Then do the same for Sulfur, Fat and Mitochondria.
2. Write down for each word: the letter that sounds smoothest, and every letter that sounded wrong in any take. "Iron: D best, B once dull" is enough.
3. **D and E:** listen to the start and the end. Is a bit of "is" before the word? Is the first sound missing, above all the S of Sulfur and the F of Fat? Write down the word and the letter.
4. **Cell wall and DNA** in D and E, five times each: is "cell" or the "D" ever gone? One time is enough to write it down.
5. The line above the words says "No safe cut" when D or E did not work. Count how often you see it, and copy one or two of those lines with their numbers. If it is almost always there, stop and tell us: then the numbers are wrong and D and E cannot be judged yet.
6. The same line shows the seconds from tap to sound. Write down a usual one for A, B and D.
7. Take your best two letters and try Osmosis, Paris, True and two answers of your own.
8. Numbers on the same page: write down "Memory in use" before and after you load the calm voice.
9. Close the app fully before you study again. That frees the memory of the calm voice.

**Tell us:** the letter you choose, and a second one in case the first is too slow. Until then a session sounds as before.
