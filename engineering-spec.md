# Blyndfold engineering spec

Version 2, December 23, 2026. Owner: Vince Ong. Screens and their approval status are in `ui-spec.md`.

Blyndfold is an iPhone app that asks study questions out loud and reads the answer from head movement, so the user never has to look at a screen. It is Vince's solo entry for Apple's Swift Student Challenge 2027.

**The problem.** Students lose hours on buses and in lines because studying needs a screen, a free hand and a steady seat. Blyndfold needs only ears and a head.

## 1. How to use this file
This project has two specs, so the engine and the screens can move at the same time.

| File | Holds | Changes when |
| --- | --- | --- |
| `engineering-spec.md` (this file) | What the app does, how it is built, tests, build order, how the coding agents work | A rule, a test result or the process changes |
| `ui-spec.md` with the `ui-kit` folder | How every screen looks, reads, moves, sounds and feels | A drawing or a word on screen changes |

If they disagree about looks or wording, `ui-spec.md` wins. If they disagree about logic, this file wins. If it is unclear, stop and ask Vince.

**What the marks mean, in both files**

| Mark | Meaning | What a coder does |
| --- | --- | --- |
| **[S]** | Settled by Vince | Build it. Never change it without his yes |
| **[P]** | Proposed, not confirmed. `ui-spec.md` writes it as "Proposed" | Build it as written, keep it easy to change, list it in the step report |
| **Open, with a default** | No answer yet, but a default is written | Build the default and list it in the step report |
| **Open, no default** | No answer yet | Do not build it. Ask Vince. Go on with other work |
| **[T-xx]** | Waits for a hardware test in section 5 | Do not build on it until the result is written there |

- A picture is built only when `ui-spec.md` says it is approved. "Changed, waiting for OK" is not approved. Section 6 lists which pictures each step needs.
- **[later]** means the feature is in Part 2 of section 6. Do not build it with the core.
- D-xx numbers are labels only, for commits. The text here is final. Nobody needs the planning log to build the app.

## 2. Goals and limits
1. **A judge's three minutes come first** (D-17). When a judge's first run and a real bus ride conflict, the judge wins.
2. **The main user is a student on a long commute** (D-18), with the phone in a pocket, AirPods in and eyes closed.
3. **One identity drives choices** (D-20): studying without your eyes, using only your head. Test for any feature: it works with eyes closed and empty hands, and it would be worse on a screen.
4. **Everything works offline.** No server, no account, no third-party packages except Phonon, the voice. Its code and its model are inside the project, never downloaded.
5. **Vince must be able to explain every part.** Explain non-obvious code to him as it is written.

**Challenge limits, 2027 rules** (developer.apple.com/swift-student-challenge/eligibility and /policy)

| Rule | What it means here |
| --- | --- |
| Submissions are open February 8 to 28, 2027. They close at 11:59 p.m. Pacific time | Hand in several days early |
| A normal Xcode app or an app playground, in a ZIP | Start with an app playground, see below |
| ZIP up to 500 MB | Asset size is not a problem. Keep it small anyway |
| Judged offline. Every resource is in the ZIP | No network calls at all. The project also builds on a Mac that is offline |
| Open source code is allowed, with credit and an explanation of why it was used | Phonon, the voice. Licences in the app, the reason in the form |
| Can be experienced within three minutes | The first run has a time budget, see 3.7 |
| One person's work, in English (D-81) | |
| AI tools are allowed for specific tasks if all use is disclosed. Significant individual work and technical understanding are expected | See the log rules below |

**Project type: app playground first** (D-177). [S] Build `My App.swiftpm` first. It opens in Xcode and in Swift Playground. Vince may move it to a normal Xcode app later, for example after Apple answers his email about testing. That move is his decision. Until he says so, do not make an Xcode app project for Blyndfold. The test recorder is separate and may be one.

The code must be easy to maintain and easy to move, so that switching changes only the shell around it:
- Everything lives in the seven folders in section 9. `Package.swift` holds only settings, never logic.
- Use only what works in both project types. If something works in just one, such as a capability a playground cannot turn on, stop and ask Vince.
- Load every file through the `AppFiles` helper. Never write a bundle path anywhere else.
- Small files with one job each, clear names, and `Logic/` free of screens and sensors, so it can be tested alone.
- T-07 proves it: the same folders also build in an empty normal Xcode app. Run it in module 1, and again at the end of modules 5, 9, 11 and 15. If it fails, fix that before going on.

**Where judges run it** is not known. Apple's pages do not say. A note on a past form said that app playgrounds made in Xcode are run in the Simulator, and Swift Playground ones on a real device. Assume a judge has no AirPods and maybe no camera.

**AI and Vince's part** (D-156) [S]. Claude Code writes the code. Vince owns the idea, the planning, the architecture and every decision. From the first commit:
- `work/ai-log.md` records what AI did in each step.
- `work/decisions.md` records what Vince decided and why, in his words.
- Each step ends with a short plain walkthrough of the code, until Vince can explain it himself.

**Platforms** [P]: iOS 26 or later, iPhone and iPad. On an Apple silicon Mac it runs as the iPad app (T-12). Built with Xcode 27 or Swift Playground 4.7 or later.

**Vince's test devices:** iPhone 13, AirPods 4, an iPad, a MacBook with an M2 chip.

## 3. What the app does
### 3.1 Ways to answer
| Mode | Input | Notes |
| --- | --- | --- |
| Manual | A 3D head the user drags on screen. It springs back when let go: stiffness 257, mass 1, damping 12.2, and while dragging stiffness 420, damping fraction 0.8 (D-54, D-56) | First-class, and what most judges will touch (D-39) |
| Camera | Front camera, head angles only | At a desk. The picture is never saved |
| AirPods | Head motion from any headphones that report it | The main way to study. Ask the system whether motion is available, never check a model name (D-66) |

All three get built, in this order (D-154). [S]

**Which mode is on**

| Situation | What happens |
| --- | --- |
| Session starts, headphones with head motion are connected | AirPods mode |
| No AirPods | Manual mode. Camera is one tap away [S] |
| Headphones that cannot sense movement | Say so, open in manual and suggest the camera (D-66) [S] |
| User taps Camera for the first time | Show the camera-off state. Only a tap on its button asks for the camera (D-30) [S] |
| Camera denied or missing | Go straight to manual (D-31) [S] |
| Motion permission denied | Manual, with one line that says why [P] |
| User picks AirPods with none connected | The No AirPods screen, with manual and camera as choices [P] |
| "Answer with" is set to one mode in Settings | That mode, when it is available. Otherwise the rows above [P] |
| AirPods connect in the middle of a session | Nothing changes by itself. The user can switch [P] |

- The user can switch modes at any moment, in the middle of a set, without losing the place. [S]
- Tapping an answer on the screen always works too (D-48). [S]
- All inputs feed one gesture detector, so the session never knows which one is in use (D-04). [S] Each source has its own settings, see 4.6.

### 3.2 Movements
| Movement | Multiple choice | True or false | This or that | Flashcard |
| --- | --- | --- | --- | --- |
| Nod | Pick the current option | True | Nothing | Nothing |
| Shake | Nothing | False | Nothing | Nothing |
| Lean left or right | Nothing | Nothing | Pick that side | Nothing |
| Turn right, held | Next option | Nothing | Nothing | Nothing |
| Turn left, held | The option before. At option 1: stays there and reads it again | Nothing | Nothing | Nothing |
| Head down, held | Repeat | Repeat | Repeat | Repeat the card |
| Stem press 1, 2, 3 | Pause, skip, repeat | Pause, skip, repeat | Pause, skip, repeat | Pause, skip, repeat |

The movements are settled (D-05, D-06, D-63) [S], the exact fit per card type is [P]. A lean is ear toward shoulder. Held means about half a second.
- **When movements count** (D-07, D-21) [S]: head movement is ignored while the question itself is read. It counts while an option is read and after it, see 3.4.
- **Touch is always on purpose.** Taps, drags, arrow keys, Skip, Pause, Back and stem presses work at any moment, also while the voice speaks. The voice stops. [P]
- **Unclear movements are confirmed** (D-22). [S] Rules in 4.5.
- **No way back to a question** (Vince, 2026-12-24, replaces the previous question of D-70). [S] An answered or skipped question is done. In multiple choice, turning left at the first option or right at the last one stays there and reads it again.
- **Repeat** reads the question again. In multiple choice it then reads the option the user was on. [P]
- **Movement label** (D-70, D-167) [S]: Yes, No, Lean left, Lean right, Next, Previous, Repeat. It shows above the head in camera and manual mode. It never says if the answer was right. AirPods mode has sound only.

**Manual mode and keys**

The detector gets the angle the finger asks for, never the springing head. The spring is only for drawing. On release the source sends one clean return to the middle, with no overshoot. [P]

| Drag or key | Multiple choice | True or false | This or that | Flashcard |
| --- | --- | --- | --- | --- |
| Drag down, let go | Pick | True | Nothing | Nothing |
| Drag down, hold half a second, or up arrow | Repeat | Repeat | Repeat | Repeat |
| Drag right, or right arrow | Next option | See below | Lean right | Nothing |
| Drag left, or left arrow | Option before. At option 1: reads it again | See below | Lean left | Nothing |
| Drag left and right, or either side arrow | | False | | |
| Down arrow | Pick | True | Nothing | Nothing |
| Space, S | Pause, skip | Pause, skip | Pause, skip | Pause, skip |

- A sideways drag counts when the finger lets go past the limit, or after half a second held there, whichever is first. [P]
- In true or false, a short drag to one side only says "Go left and right to shake". A drag held to the left does nothing. [P]
- In this or that, sideways is always a lean. [P]
- A flashcard shows no head, so it has no drags. In manual mode only the arrow key for Repeat works there. [P]
- Drag to angle [P], from the drawing: `angle = L * tanh(d / L)`, where d is the distance over the head's width, times 2.8 sideways and 2.6 up and down. L is 0.9 for turning, 0.5 for nodding, 0.45 for leaning.

### 3.3 Card types
Four types (D-161, D-172). [S]

| Type | Asked | Answered |
| --- | --- | --- |
| Multiple choice | The question, then one option at a time. The app waits after each (D-23) | Turn right for the next, left to go back, nod to pick |
| True or false | The statement is read aloud | Nod or shake |
| This or that | The question, then each answer in its own ear. Without headphones the voice says "left" and "right" first [P] | Lean toward it |
| Flashcard | One side is read aloud, the term or the definition, picked at random (D-162) | Say the other side aloud |

- Every multiple choice card has four answers: one right and three wrong (D-174). [S] A session shows three by default, or four if set in Settings (D-84). [S] With three, the app picks two of the wrong ones at random each time. Shuffle the order each time. [P]
- Multiple choice gives the result right away (D-145). [S] A pick counts as soon as that option has started. The app stops reading.
- Only the warm-up asks yes or no questions. In code they are true or false cards that show Yes and No.

**Flashcards in a session** (D-161, D-162, D-164) [S]
1. The card shows one side and the voice reads it. The Answer now sound plays and the microphone opens.
2. The user says the other side. Listening ends after 1.5 seconds of quiet, or after 15 seconds. [P]
3. **Right:** the Right sound, the card flips, and the answer is read.
4. **Not quite:** the Wrong sound. The card stays as it is and nothing is revealed. It counts as wrong. A tap flips it. The next card comes after 3 seconds, or 3 seconds after the last tap. [P]
5. **Quiet for 8 seconds:** read the card again once. Still quiet: pause.
6. A tap before speaking flips the card and closes the microphone. The card then counts as skipped, and the next card comes after 3 seconds. [P]

There is no silent way to answer. A user who cannot speak skips the card. [S]

**How speech is matched** [P]
1. Turn speech into text on the device. Lower case, drop filler words, reduce every word to its stem.
2. The key words of a side are its nouns, verbs, adjectives and numbers. If it has none, use all its words.
3. Right when at least 60% of the key words are heard, or a near synonym by Apple's word embedding (distance under 0.8). Numbers and "not" must match exactly.
4. For a term, a spelling distance of 2 or less is also right. For terms of four letters or fewer, 1 or less.

**No speech or no microphone:** the card shows, a tap flips it, and two buttons appear, "Knew it" (right) and "Missed it" (wrong). [P]

If head tracking stops while the AirPods microphone is on (T-02), head down does nothing while listening. Stem presses and taps still work.

### 3.4 A study session
1. If the user missed some last time, the app asks: the whole set, or only the missed ones (D-72, D-149). [S] The voice says "You missed 3 last time. Nod for only those. Shake for the whole set." In manual mode only the first sentence: there the buttons answer. [P] It asks only when a new round starts. Continue in the middle of a round never asks. With nothing missed it starts at once. [P]
2. Other audio is paused and stays paused afterwards (D-90). [S]
3. **Timing** [P]:

| Moment | What the app does | Head movement |
| --- | --- | --- |
| Question | Reads it. True or false and flashcards: 1 second later the Answer now sound plays | Ignored until the sound |
| Option | Multiple choice: reads option 1. This or that: reads both answers | Counts |
| Window | The Answer now sound plays after the option, or after both answers. The app waits | Counts |
| Turn right | The next option is read, and its own window follows | Counts |
| 8 seconds of nothing | Repeats once, the same as Repeat | |
| 8 more seconds of nothing | Pauses. Never marked wrong (D-28) [S] | |

4. **Right:** the Right sound and a light confetti-pop vibration. **Wrong:** the Wrong sound and a soft buzz. The voice never says the answer after a miss (D-41, D-46). [S] The next question comes after 1.1 seconds, but after the finale at five in a row (ui-spec 6) only when that sound has ended. [P]
5. **Got it** plays for next, previous, repeat, and an unclear movement that needs a check. A clear answer goes straight to Right or Wrong. [P]
6. Right answers in a row build up through sound and vibration only. No spoken cheering (D-62). [S]
7. **Skip:** every question of every type, in every mode (D-164). [S] A small button on screen, or two stem presses. The card stays in the set and counts as skipped.
8. The set ends when every card is answered, skipped or flipped past (3.9), or when the user stops. There is no timer (D-40). [S]
9. Set finished shows, with Study missed and See answers. With nothing missed, the silver button says "Study again". In pocket mode the voice also says "12 of 15 right. Nod to go again." After 8 seconds of nothing the voice and the head stop, but Set finished stays, so the user sees it when the phone comes out. [S]

**Missed answers** stay hidden under a strip of tape. The user presses the tape to peel it and see the answer, and presses again to put it back (D-42, D-105). The app never reveals an answer by itself, except a flashcard answered right. [S]

**Score** [P]
- The first try counts.
- **Missed** means wrong or skipped, everywhere: Set finished, Stats, the question at the start, Study missed.
- Percent right is right cards out of all cards in the round, so 12 of 15 is 80%.
- A missed card comes back in the same session as practice, after 3 to 5 other cards, at most twice. If fewer than 3 cards are left, it does not come back. The round ends after the last new card, and practice still waiting is dropped (Vince, 2026-12-24). A practice card that is skipped does not come back.
- Practice adds no piece to the bar, does not change "Question 7 of 15", and does not change the score.
- A card leaves the missed list when its first try is right in a later round. A right practice answer does not remove it, so the numbers on Set finished stay true.
- The bar has one piece per question up to 30 questions. Above that it is one plain bar.

**Card order** (D-12, D-61). [S] Easy cards are spaced between hard ones, and every card still comes up. Practice plays in both ears, like any other card (Vince, 2026-12-24). Starting rule [P]:
- The first time through a set, use the order of the set. After that, start with a shuffled order.
- Each card has a difficulty from 0 to 1, starting at 0.5. A first try that is right lowers it by 0.15, wrong raises it by 0.25, skipped raises it by 0.1.
- Never play more than two hard cards (over 0.6) in a row if an easier one is left. A practice card may be a third one, and a round may end with several hard ones (Vince, 2026-12-24).

### 3.5 Pausing
A pause stops the voice, sounds, camera, microphone, head reading and all timers at once.

| Cause | How the app knows | Status |
| --- | --- | --- |
| Pause button (D-130) | Tap, or the space key | [S] |
| Back arrow | Tap. The exit card shows over the paused session. Keep studying resumes, Exit saves the place and goes to Study | [P] |
| One stem press (D-06) | Remote command | [S, T-03] |
| One AirPod out (D-64) | Whatever T-13 finds | [S, T-13] |
| Both AirPods out, or headphones lost | Audio route change. The voice never jumps to the speaker by itself | [S] |
| Leaving or closing the app (D-65), Control Center, a lock | The scene is no longer active | [S] |
| A call, Siri or an alarm | Audio interruption | [P] |
| No answer twice (D-28) | Session timer | [S] |
| The input is lost, such as camera access taken away | The source reports an error | [P] |
| Someone talking (D-157) | [later], Vince has not decided | Not in the core |

- Only the user resumes: the play button, a stem press, or Keep going. Putting an AirPod back does not resume. There is no countdown (D-65). [S]
- On resume, read the current question again from the start. If the pause came after the answer, go on with the next question. [P]
- An iOS permission box that the app opened itself is not leaving the app. The question starts again after it. [P]
- The Pause sound plays on a pause and Play again on resume. When the app is left, no sound is needed. [P] When headphones are lost or a call comes in, no Pause sound plays: it could come out of the phone speaker. [S]

### 3.6 Pocket mode, bus mode and dozing
**Pocket mode** (D-16, D-126). [S, T-01] The app stays open and the phone is not locked. The screen stays on during a session and turns off only while the top of the phone is covered, as on a phone call.
- Definition [P]: pocket mode is on while a session runs in AirPods mode and the proximity sensor is covered. It ends when the sensor is clear or the session ends. There is no switch.
- While it is on, touches on the screen are ignored. [P]
- Devices without the sensor, such as an iPad, have no pocket mode. The session still works with the screen on. [P]
- **Plan B if T-01 fails** [P]: the user locks the phone and the session goes on as background audio. The app then needs the background audio mode, the audio engine must keep running between questions, and locking stops being a pause cause. Leaving the app still pauses. Ask Vince before using plan B, because it changes D-65.

**Bus mode** (D-25). [later] Three values in Settings: Automatic, On, Off. [S] Automatic turns it on when the phone thinks it is in a vehicle. Changing the value works at any time and wins at once. [P] A small sound plays and a pop-up shows. No voice (D-27). [S]
- It needs a double nod or shake as one continuous movement, with no sound between (D-08, D-67). [S] Leans, turns and head down stay single. [P]
- Jolts felt by the phone and the headphones together are ignored (D-09). [S, T-04] The phone's own turning cancels bus corners, see 4.5.
- Flashcards are left out of the session. They stay in the set (D-165). [S] A set with only flashcards says so and does not start. [P]
- Starting numbers [P, T-09]: on when Core Motion reports automotive with medium confidence or better. If that proves unreliable, add GPS speed over 25 km/h for 10 seconds. Off after about 3 minutes with no vehicle, so it holds through stops.

**Dozing** (D-14). [later] Only in pocket mode with the screen dark. Head down for about 8 seconds: a loud call. Still down 8 seconds later: a louder call that repeats until the head comes up. It beats the no-answer pause. [S]
- The calls are played louder inside the app, at 90% of full scale at most. The app never changes the phone's volume. A stem press also stops them. [P]
- When the head comes up, read the current question again. [P]

### 3.7 First run
Order: welcome (about 3 seconds, every launch, with "Best experienced with AirPods in"), six warm-up questions, warm-up results, walkthrough, five Biology questions, Set finished with a banner that says the tutorial is done. [S] Looks and wording are in `ui-spec.md`.

**Time budget** [P], in seconds: welcome 3, warm-up 55, results 7, walkthrough 40, five questions 55, Set finished and banner 10. Together 170. A test fails above 180.

**Warm-up.** There is no setup step (D-24). The six questions have obvious answers, and each one quietly teaches the app one movement. [S]

| # | Question | Right answer | Teaches |
| --- | --- | --- | --- |
| 1 | Is the sky blue? | Yes | Nod |
| 2 | Is ice hot? | No | Shake |
| 3 | Which one is an animal? Chair left, dog right | Dog | Lean right |
| 4 | Which one can you eat? Apple left, shoe right | Apple | Lean left |
| 5 | Which one can fly? Table, bird, rock | Bird | Turn right, turn left, head down |
| 6 | What is the powerhouse of the cell? Nucleus, mitochondria, ribosome | Mitochondria | Nod to pick, and the turns again |

- It uses the same session engine, with these differences [P]: no confirming, no practice cards, no pause after silence (the hint is repeated), options in a fixed order, and nothing goes into Stats.
- In questions 5 and 6 the user may pick at once. A movement that was never seen keeps its default. [P]
- Results show two numbers: right, and average answer time.
- **Skip** (D-146) leads to the walkthrough. [S] No head data is saved then. [P]

**Head data** (D-151). [S] While the user answers, the app measures how that person moves. The user never sees it as a setup.
- AirPods and camera each have their own `HeadProfile`, because they read the head differently. Taps and drags teach nothing.
- For each movement it keeps the median peak and the median length of the movements that counted. No raw motion, no picture. [P]
- Limit used = clamp(0.6 x median peak, 0.7 x default, 1.3 x default). A missing movement uses the default. The defaults must recognize the first try. [P]
- The length only sets the longest time allowed for a nod or shake: clamp(1.5 x median length, 0.7 x default, 1.3 x default). [P]
- It is saved as `head-profile.json` when the warm-up ends. Redo the warm-up replaces it only when the redo is finished. [P]

**Walkthrough** (D-152, D-158). [S] Nine steps through all five tabs, on the real screens. It only shows where to make a set. Only the Create a new set button lights up. It can be skipped at any step, and Skip goes to Study.
- **First round:** step 9 starts Biology with cards 1 to 5, in order. They cover every type except the flashcard. Missed cards do not come back in this round. [P] Then Set finished shows with the banner, once. The other 10 cards wait under Continue. [S]
- If the walkthrough was skipped, Biology starts as a normal set of 15 and the banner never shows. [P]
- Redo the warm-up and Replay the walkthrough are rows in Settings. [S] A replay shows built-in example data, so deleted or renamed sets cannot break it, and step 9 ends on Study without starting a round. [P]
- A judge must never be stuck.

### 3.8 Making sets
**New set** (D-172, D-174) [S]
- One simple screen: the cover, which can be changed, the name, then numbered cards. It starts with three blank ones.
- Each card has a menu for its type: Flashcard, True or false, This or that, Multiple choice. Multiple choice asks for all four answers. Each card can be deleted.
- "Add a question" at the bottom adds one more blank card.
- Save works once there is a name and at least one full card. Empty cards are dropped. A half-filled card is marked and Save waits. [P] After Save the app goes to Sets.
- Editing a set later opens the same screen, filled in.
- What is typed is kept as a draft as it is typed. Back keeps the draft, and opening the screen again brings it back. [P]

**From notes to a set** (D-35 to D-37) [S]. Each step leads to the next:

| Step | Screen | What happens |
| --- | --- | --- |
| 1 | Sets | Tap Paste notes |
| 2 | Paste notes | Paste or type. The button makes the cards and stays off while the field is empty |
| 3 | Paste notes, working | A short wait. Back cancels it and keeps the text |
| 4 | New set, filled in | The cards are there to check. Uncertain ones are under "Needs your help", with the original words. Lines that were skipped are listed |
| 5 | New set | The user picks the name and cover, fixes cards, taps Save |
| 6 | Sets | The set is in the list and can be studied |

- Nothing usable in the notes: stay on Paste notes, say so, and keep the text. [P]
- **Every generated card goes through this screen before studying** (D-36). [S] A card under "Needs your help" is not saved until the user completes it. [P]
- Taking a photo and speaking [later] only put text into step 2. The rest is the same. A photo uses text recognition. Speech is transcribed on the device and split at pauses, with filler words removed (D-38). Save the text only, never the recording.

**Rules method** [P]
1. Split the notes into lines and sentences with the Natural Language framework.
2. Find facts as a term and a meaning. Match "X: Y", "X - Y", "X is Y", "X means Y", "X is called Y".
3. Skip what does not fit, such as very long sentences or ones that start with "it" or "this".
4. Build cards. Flashcard: term and meaning. True or false: the real pair, or another term's meaning swapped in. This or that: the meaning, with the right term and a wrong one. Multiple choice: the meaning, the right term and three wrong ones.
5. Take wrong answers from the same notes, close in meaning and length. Skip pairs that mean almost the same thing, because the wrong one could be right.
6. Fewer than four facts: no multiple choice. One fact: only a flashcard.

**On-device model method** [P, T-10]
- Use Apple's on-device model where it exists, and the rules everywhere else (D-35). [S] Check at launch. If it is missing, off or fails, use the rules. The iPhone 13 does not support it.
- Ask for structured output in the same card format, using only facts in the notes. Reject any card whose answer is not in the notes, and any multiple choice card without four different answers.

### 3.9 Sets, folders and stats
- Five starter sets of 15 questions: biology, chemistry, physics, geography, history (D-83). See the appendix. A new user starts with one folder, Premade sets, that holds them (D-131). [S]
- A set lives in one folder at most, or in none (D-102). Users can make folders. A folder shows its number of sets and cards before it is opened, and its own stats inside. [S]
- **Order of sets,** everywhere, also for the arrows on Study: last studied first, then never studied, newest first. [P]
- **Study tab** (D-169) [S]: the app picks one of the three looks at random each time it opens. The user does not switch. A set where more than half the cards are flashcards opens with the card stack. [P] iPad and laptop show only the cover (D-168). [S]
- Every session is saved: each card, the result, the answer time, and whether the tape was peeled (D-68). The user can filter by wrong, skipped and looked at, and study just those. [S]
- **Study time** counts only active time: from the first question, without pauses. [P]
- **Streak:** a day counts only when a round is finished on that day, whatever the score (D-150, Vince, 2026-12-24). [S] Minutes alone do not count. A round that starts before midnight and ends after it, or that was paused overnight, does not count for the first day. It counts for the day it is finished on. [S] Days follow the phone's local calendar. Study time belongs to the day the session started. The streak is the number of days in a row that ends today or yesterday. [P]
- **Flipping cards** on the Study stack has no speaking and no right or wrong. It counts toward progress and the streak (D-132). [S] It moves the card number, and time counts while cards are flipped or swiped, stopping after 30 seconds without a touch. Cards passed this way count as done, but not as right, wrong or missed, and they are left out of the score. Flipping through the whole set counts as finishing it. [P]
- Stats: daily streak, a calendar of this month, minutes today, top sets by study time, with week, month, year and all time (D-59, D-101, D-104). [S] A week starts on the first day set on the phone (Vince, 2026-12-24). [S]
- **Reset stats** clears sessions, streak, study time, card difficulty, the missed lists and every round that is still open, so no old misses come back. [S] It keeps sets, settings and head data. [P]
- A shareable recap card (D-103). [later]
- One reminder a day at most, only if the user has not studied that day (D-88). [later]

### 3.10 Break
- A break timer from 5 to 30 minutes in steps of 2.5, default 10 (D-118). When it ends, a sound plays and the app goes back to Study without asking (D-125). [S]
- The app saves the time the break ends, not a countdown, so leaving or locking the phone does not matter. It also schedules a notification for that time: "Break is over. Back to Biology." Pausing the break cancels it and saves the time left. If the app is closed at the end, it opens on Study next time. [P]
- Ask for notification permission at the first Start break. If it is refused, the break works without it. [P]

**Follow the sound** (D-77, D-125). [later] A cue plays left, right, above or below, and the user moves their head that way. Above rises in pitch, below falls. The app plays and names each direction before the first round. The score shows during play, and the best score is kept. [S] It works in every mode, with plain stereo and the arrow keys too. [P]

| Number | Start value [P] |
| --- | --- |
| Pattern | Starts at 1 cue, one more each round, at most 8. The user repeats the whole pattern |
| Time from cue to cue | 0.6 s, 0.02 s less each round once the pattern is at 8, not under 0.3 s |
| Time to answer | 3 s for each cue |
| Movement | 0.2 rad toward the side, then back near the middle |
| Mistake or too late | The game ends |
| Score | Rounds finished |
| End | Round 100 |
| Break ends during a game | The round is finished first, then the app goes to Study |

### 3.11 Privacy, permissions and accessibility
- Camera and microphone data is used live and deleted right away (D-73). [S] The words for the user: "Pictures and sound are never saved. A few numbers about how you move stay on this device."
- Sets and stats stay on the device (D-58). [S]
- Ask for each permission only when it is first needed (D-79). If one is refused, the app still works in another way. [S]

| Permission | Asked when | Words in the iOS box [P] | If refused |
| --- | --- | --- | --- |
| Motion (`NSMotionUsageDescription`) | AirPods mode starts for the first time | Blyndfold reads how your head moves in your AirPods, so you can answer without looking. | Manual mode |
| Camera (`NSCameraUsageDescription`) | The button in the camera-off state | Blyndfold uses the front camera to see your head move. Pictures are never saved. | Manual mode |
| Microphone (`NSMicrophoneUsageDescription`) | The first flashcard in a session | Blyndfold listens when you say the answer to a flashcard. Sound is never saved. | Knew it and Missed it buttons |
| Speech (`NSSpeechRecognitionUsageDescription`) | Right after the microphone | Blyndfold turns your spoken answer into text on this device to check it. | Knew it and Missed it buttons |
| Notifications | The first Start break | iOS writes this one | No notification. The break still works |
| Location (`NSLocationWhenInUseUsageDescription`) | [later], only if T-09 shows bus mode needs GPS | Blyndfold uses your speed to notice when you are on a bus. | Bus mode by hand |

- A missing motion text crashes the app when head motion starts, so a test checks that every text is there.
- Studying works for blind students in this version. Full VoiceOver for the rest comes later, but label every button now (D-74). [S] The essay must not claim more.
- Respect Reduce Motion and larger text. Never use colour alone to carry meaning. [S]

### 3.12 Tabs and settings
- Five tabs, tapped or swiped: Settings, Sets, Study in the middle, Stats, Break (D-49). [S]
- Returning users land on Study and can continue at once (D-60). The place in a set is always saved, also when the user leaves in the middle (D-108). [S]
- The phone app is portrait only and dark only (D-89, D-126). It adapts to iPad and Mac (D-57). [S]
- Settings hold (D-115) [S]:

| Setting | Values | Default | Built |
| --- | --- | --- | --- |
| Answer with | AirPods, camera, manual | Best available | Core |
| Gesture strictness | Relaxed, normal, strict | Normal | Core |
| Multiple choice | 3 or 4 answers | 3 | Core |
| Redo the warm-up, Replay the walkthrough | Actions | | Core |
| Voice | Zoey, Toby and Easton come with the app (Phonon). Apple's voices on the device can be chosen too (D-43) | Zoey (D-44) | Core |
| Voice speed | Slow, normal, fast. Changed here only (D-75) | Normal | Core |
| Vibration | On, off | On | Core |
| Reset stats | Asks first, cannot be undone | | Core |
| About | Credits and the privacy words | | Core |
| Bus mode | Automatic, on, off | Automatic | Later |
| Sounds | Felt, Glass, Drop | Felt | Core with Felt and Tap to listen. Glass and Drop later |
| Daily reminder and time | On, off | On after permission | Later |
| Background | Dots, contour lines, slashes, waves | Dots | Later, dots only until then |

**Nothing on screen may lead nowhere.** A row, tile or mode button for a feature that is not built yet stays hidden until it works. Until then this is the only allowed difference from the pictures. [P]

## 4. How it is built
### 4.1 Tools
Apple frameworks only, except Phonon for the voice. [S]

| Job | Tool |
| --- | --- |
| Screens | SwiftUI |
| Head motion | Core Motion, `CMHeadphoneMotionManager` |
| Phone motion and vehicle | Core Motion, `CMMotionManager`, `CMMotionActivityManager` |
| Camera head angles | Vision or ARKit face tracking, chosen after T-05. Vision unless ARKit is clearly better [P] |
| 3D head | RealityKit, `blyndfold-head.usdz` with a neck joint, see 4.7 |
| Voice | Phonon 31M on the device (D-43). `AVSpeechSynthesizer`, best installed voice, reads while Phonon loads and whenever it fails |
| Sounds and spatial audio | `AVAudioEngine`. The finished sound files ship with the app. Code makes only sounds that change: the cues in Follow the sound (D-171). The quiet warm-up backgrounds are also made in code, because there are no files for them [P] |
| Covers | The finished picture files ship with the app (D-171) |
| Vibration | Core Haptics, iPhone only |
| Stem presses | `MPRemoteCommandCenter`, as the active Now Playing app |
| Pocket screen-off | `UIDevice` proximity monitoring, and the idle timer turned off |
| Speech to text | Speech, on the device only. Never allow server recognition |
| Matching spoken answers, making questions | Natural Language, Foundation Models where available |
| Break notification | User Notifications |
| Photo text [later] | Vision text recognition |
| Saving | JSON files with `Codable` |

### 4.2 Parts [P]
Logic knows nothing about screens or hardware. Each arrow is a small protocol, so a fake can stand in during tests.

```text
Sources (AirPods, camera, manual, recording)
        -> HeadSample stream -> GestureDetector -> Gesture events
Phone motion, vehicle  ------------^                    |
                                                        v
Screens  <- SessionState <- SessionEngine -> Speaker, SoundPlayer, Haptics
                               |      ^
                               v      |
                         CardPicker, Store, SpeechMatcher
```

| Part | Job | Must not |
| --- | --- | --- |
| `MotionSource` | Turns one input into `HeadSample` values, in the signs of 4.3 | Decide what a movement means |
| `GestureDetector` | Turns samples into gestures. Pure code, no clock of its own. The engine tells it which gestures count now | Know about questions |
| `SessionEngine` | The states in 4.4. Hands every change to `Store` | Touch SwiftUI, Core Motion or files |
| `CardPicker` | Card order | Save anything |
| `SpeechMatcher` | Heard text and card in, right or not quite out | Record or save sound |
| `Speaker`, `SoundPlayer`, `Haptics` | Output | Decide when to play |
| `QuestionMaker` | Notes to cards, rules or model | Skip the New set screen |
| `Store` | Reads and writes files, after each answer and each edit | Hold screen state |
| `AppName` | The app name in one place, since it may change (D-52) | |

`ManualSource` gets one hint from the engine: sideways means turn or sideways means lean. Touch events carry `fromTouch`, so they may interrupt the voice and skip the check for unclear movements. Every event carries the question it was meant for. If the question has changed, drop it.

### 4.3 Data [P]
```swift
struct HeadSample { var time: TimeInterval; var pitch, yaw, roll: Double; var rate, accel, gravity: SIMD3<Double> }
struct PhoneSample { var time: TimeInterval; var rate, accel, gravity: SIMD3<Double>; var attitude: simd_quatd }
enum Gesture: String, Codable { case nod, shake, leanLeft, leanRight, turnRight, turnLeft, headDown }
struct GestureEvent { var gesture: Gesture; var confidence: Double; var start, end: TimeInterval; var fromTouch: Bool; var question: UUID }

enum CardKind: String, Codable { case multipleChoice, trueFalse, thisOrThat, flashcard }
struct Card: Codable, Identifiable { var id: UUID; var kind: CardKind; var prompt, answer: String; var wrong: [String] }
struct StudySet: Codable, Identifiable { var id: UUID; var name, cover: String; var folder: UUID?; var cards: [Card]; var isStarter: Bool; var made: Date; var lastStudied: Date? }
struct Folder: Codable, Identifiable { var id: UUID; var name: String; var made: Date }
struct DraftCard: Codable, Identifiable { var id: UUID; var card: Card; var originalWords: String? }   // set = needs your help
struct Draft: Codable { var editing: UUID?; var name, cover: String; var cards: [DraftCard]; var notes: String }

enum Result: String, Codable { case right, wrong, skipped }
enum AnswerMode: String, Codable { case airPods, camera, manual }
struct AnswerRecord: Codable { var card: UUID; var result: Result; var seconds: Double; var peeled: Bool; var mode: AnswerMode }
enum RoundKind: String, Codable { case wholeSet, missedOnly, picked, flipping }
struct SessionRecord: Codable, Identifiable { var id: UUID; var set: UUID?; var kind: RoundKind; var start, end: Date; var day: String; var activeSeconds: Double; var answers: [AnswerRecord]; var finished: Bool; var finishedDay: String? }  // finished: a round ended in it, for the streak. finishedDay: the local day it ended, only when that is not `day`

struct QueuedCard: Codable { var card: UUID; var isPractice: Bool; var shownAnswers: [String]; var termFirst: Bool }
struct Place: Codable { var set: UUID; var kind: RoundKind; var queue: [QueuedCard]; var position: Int; var answers: [AnswerRecord]; var activeSeconds: Double; var saved: Date }
struct CardProgress: Codable { var difficulty: Double; var missed: Bool }
struct Progress: Codable { var places: [Place]; var cards: [UUID: CardProgress] }

struct Move: Codable { var medianPeak, medianLength: Double; var count: Int }
struct HeadProfile: Codable { var airPods: [Gesture: Move]; var camera: [Gesture: Move] }

struct AppSettings: Codable { var answerWith: AnswerMode?; var strictness: Strictness; var optionCount: Int; var voice: String?; var voiceSpeed: VoiceSpeed; var vibration: Bool }
struct AppState: Codable { var warmUpDone, walkthroughDone, bannerShown: Bool; var currentSet: UUID?; var breakEnds: Date?; var breakLeft: TimeInterval?; var bestGameScore: Int }
```

- **Signs and units:** angles in radians, rates in rad/s, acceleration in g. Pitch is nodding, down is plus. Yaw is turning, right is plus. Roll is leaning, right is plus. Every source converts to this. Right means the user's own right.
- `seconds` in an answer runs from the first moment a movement could count to the end of the movement.
- `day` is the local date the session started, such as "2026-12-23".
- A set can have one place for the whole set and one for the missed cards. Continue opens the newer one. The first five Biology cards end a round but keep the place, with `position` at card 6. The next round goes on at question 6 of 15, and its score counts the 10 that are left.
- `picked` is a round started from Stats, or from a filter in One session. `set` is empty when the cards come from several sets. The screen then says "Missed cards", and each answer counts for the set its card is in. No place is kept for a picked round: leaving ends it and keeps the answers. [P]
- `answerWith` and `voice` are empty for "best available" and Zoey. Settings for later features are added when they are built.

| File in Application Support | Holds |
| --- | --- |
| `sets.json`, `folders.json` | Sets with their cards, folders |
| `draft.json` | An unfinished New set, or pasted notes |
| `progress.json` | Places, difficulty, missed cards |
| `sessions.json` | Past sessions |
| `head-profile.json` | Head data |
| `settings.json`, `app-state.json` | Settings, first-run flags, last set, break end, best score |

- Each file has a version number inside. Write to a temporary file, then swap it in, so a crash cannot leave half a file.
- If a file cannot be read, keep a copy, start fresh and tell the user. Never crash on bad data.

**One card of each type**

```json
{ "id": "B1000000-0000-0000-0000-000000000003", "kind": "multipleChoice", "prompt": "Which part of a cell releases most of the energy from food?", "answer": "Mitochondria", "wrong": ["Nucleus", "Ribosome", "Cell wall"] }
{ "id": "B1000000-0000-0000-0000-000000000004", "kind": "trueFalse", "prompt": "Arteries carry blood toward the heart.", "answer": "false", "wrong": [] }
{ "id": "B1000000-0000-0000-0000-000000000001", "kind": "thisOrThat", "prompt": "Which is usually bigger?", "answer": "A bacterium", "wrong": ["A virus"] }
{ "id": "B1000000-0000-0000-0000-000000000016", "kind": "flashcard", "prompt": "Osmosis", "answer": "Water moving through a membrane", "wrong": [] }
```

- True or false stores "true" or "false". A flashcard stores the term in `prompt` and the meaning in `answer`. Multiple choice always has three wrong answers.

### 4.4 Session states [P]
```text
idle -> askingScope -> question -> option -> window -> feedback -> next card ... -> finished
                          ^          ^         |  ^
                          |          +-- next, option before
                          |                    |  +-- shake, in confirming
                          +-- repeat           +-> confirming -> feedback
flashcard:   question -> listening -> feedback
any state except idle and finished -> paused -> question, same card
```

**What counts in each state**

| State | Head movement | Taps, drags, keys, Skip, stem |
| --- | --- | --- |
| askingScope | Nod: only the missed. Shake: whole set | The two buttons |
| question | Ignored | Count. The voice stops |
| option, window | Counts | Count |
| confirming | Only nod and shake | The two buttons on the sheet. Stem presses still pause and skip |
| listening | Only head down, while the source still reports movement | Count. A tap flips the card |
| feedback | Ignored | Pause and Back. A tap flips a flashcard. Skip goes to the next card at once |
| paused | Ignored | Keep going, Exit, one stem press |
| finished | Only in pocket mode: a nod starts again, for 8 s. It asks "whole set or missed" first if some were missed | The buttons |

**Events for each card type.** "Ignored" also means no sound.

| Event | Multiple choice | True or false | This or that | Flashcard |
| --- | --- | --- | --- | --- |
| Card starts | Read the question | Read the statement | Read the question | Read the side that shows |
| Question read | Option 1 | 1 s, Answer now, window | Both answers, left then right | 1 s, Answer now, listening |
| Option read | Answer now, window for that option | Does not happen | After the second: Answer now, window | Does not happen |
| Nod | Picks the option being read, or the last one read | Answers true | Ignored | Ignored |
| Shake | Ignored | Answers false | Ignored | Ignored |
| Lean left or right | Ignored | Ignored | Picks that side | Ignored |
| Turn right | Got it, next option. At the last option: reads it again | Ignored | Ignored | Ignored |
| Turn left | Got it, option before. At option 1: reads it again | Ignored | Ignored | Ignored |
| Head down held, or 3 presses | Got it, question, then the same option | Got it, question | Got it, question and both answers | Got it, the card again |
| Unclear answer | Confirming | Confirming | Confirming | Does not happen |
| Tap on an answer | Picks it | Picks it | Picks it | Flips the card |
| Speech ends | Does not happen | Does not happen | Does not happen | Match: right or not quite |
| Skip, or 2 presses | Skipped, next card | Skipped, next card | Skipped, next card | Skipped, next card |
| 8 s of nothing, first time | Same as Repeat, without Got it | Same | Same | Same |
| 8 s of nothing, second time | Paused | Paused | Paused | Paused |

**Events that are the same for every card type**

| Event | What happens |
| --- | --- |
| Answer is right or wrong | feedback. Save the answer. Then the next card, or finished after the last new card |
| Mode switch | The same card goes on. A half-done movement or a check is dropped, and the window opens again with a new 8 s |
| Chosen input is not live yet, such as camera off | The 8 s do not run. Taps and Skip work |
| Pause cause from 3.5 | paused. The place is saved |
| Back arrow | paused, with the exit card on top |
| Resume | question, same card from the start. After feedback: the next card |
| Exit | Save the place, close the session, go to Study |
| Nothing for 8 s twice in askingScope | The voice stops and the sheet stays |

The 8 s start at the Answer now sound, and start again after every movement that counts. The engine takes time from a clock that tests can control. No test may wait for real seconds.

### 4.5 Reading movements
Hand-written rules first. Add a trained model only if the rules miss their targets (D-53). [S] Every number below is [P], lives in one `DetectorSettings` struct, and is tuned on recordings.

| Movement | Starting rule |
| --- | --- |
| Nod | Pitch rate passes 1.2 rad/s down. Travel of at least 0.17 rad. Starts coming back within 0.5 s and is half way back within 0.7 s. Yaw and roll stay under 60% of it |
| Shake | Yaw rate changes sign at least twice within 0.9 s, each swing at least 0.2 rad |
| Lean | Roll passes 0.26 rad for 0.25 s, with yaw under 60% of roll |
| Turn, held | Yaw is 0.44 rad from rest and still for 0.5 s |
| Head down, held | Pitch is 0.35 rad from rest and still for 0.5 s |

"Still" means under 0.3 rad/s on that axis.

**Order of priority.** For each new sample, stop at the first rule that fits:
1. Bus mode only: drop a jolt.
2. Bus mode only: look for a double.
3. Inside the ignore time after a movement: do nothing.
4. Shake.
5. Nod. If the head comes back before the hold time is over, it is a nod.
6. Lean.
7. Holds. A hold waits until the head is still, so it never fires in the middle of a nod or shake. Once a hold fires, the nod that began it is dropped.

- **A hold fires once.** The head must come back within 0.1 rad of rest before any new movement counts. A sinking head repeats the question one time, not again and again.
- **After a movement,** ignore input for 0.4 s, so the return swing is not read as a second one.
- **Only gestures that mean something for this card are looked for.** Others are ignored.
- **Rest position:** when movements start to count for a question, rest is the middle of the last second, if the head was still. In the window it follows slowly (4 s average) while every axis is within 0.1 rad of it. It is frozen the rest of the time, and outside the window. Setting it again for each question also covers jumps of left and right when spatial audio starts (T-06).

**Confidence and the check for unclear answers** (D-22)
- Confidence = clamp((peak / limit - 1) / 0.5, 0, 1). Exactly at the limit is 0. One and a half times the limit is 1.
- Under the cut-off, an answer goes to confirming. Turns and head down are never checked: they count or they do not. Touch is never checked.
- The app plays Got it and says the answer back: "True?" or "Mitochondria?" Nod keeps it. Shake cancels it and opens the window again. Any nod or shake counts here, however weak, so there is never a check of a check.
- 8 seconds of nothing keeps nothing and counts as the first silence of that question. If the question already had one, the session pauses.

| Strictness | Limits times | Cut-off |
| --- | --- | --- |
| Relaxed | 0.8 | 0.1 |
| Normal | 1 | 0.2 |
| Strict | 1.25 | 0.3 |

Order: the source's default limit, then the head profile, then strictness.

**Bus mode** [later]
- **Double:** its own pattern, found before the ignore time starts. Double nod: two down and up cycles within 2.0 s from the first start to the last end. Double shake: at least four changes of direction within 2.0 s. A pause of more than 0.4 s in the middle breaks it. A single one is dropped as a bump.
- In confirming, a double is needed too.
- **Jolt:** if the phone's own acceleration spikes over 0.5 g within 80 ms of the head's, drop that moment.
- **Corners:** a turning bus turns the head and the phone together. Subtract the phone's turning around the direction of gravity from the head's turning before the angles are added up. Do this only while the phone lies steady against the body. If it does not, ignore held turns while the phone reports a turn over 0.15 rad/s for a second.

**Dozing** [later] is a separate watcher, not a gesture. It measures the head against gravity, not against the rest position, so a slowly sinking head cannot hide it. Upright is the middle gravity direction of the first three questions. Down means 0.35 rad or more forward for 8 s. It ends under 0.2 rad. It runs in every state except paused and finished.

### 4.6 Settings for each source
| Source | Rules | Head profile |
| --- | --- | --- |
| AirPods | As in 4.5 | Yes, its own |
| Camera | As in 4.5, with its own limits after T-05 | Yes, its own |
| Manual | As in 4.5, but a sideways or lean drag also counts on release (3.2). No speed limits. No confidence check | No |
| Recording | The settings of the source it was recorded from | No |

Tests for manual [P]: a drag to one side, let go at 20, 35 and 52 degrees, slow and fast, must never answer false.

### 4.7 The 3D head, speed and size
- **Neck joint, before module 1 passes.** `blyndfold-head.usdz` has two joints, `shoulders` and `neck`, with the weights from `ui-spec.md` 5.4. Turn `neck` in RealityKit and leave `shoulders` still. It was tested in Blender only, not on a phone. Try it in the Simulator and on the iPhone 13. If it does not work or is too slow, turn the whole bust. [P]
- The 3D head runs at the display's full frame rate with no visible lag (D-55). [S]
- From the end of a movement to the sound: under 0.15 s. [P]
- Launch to the first warm-up question: under 5 s, including the welcome. [P]
- Motion work stays off the main thread. Stop every sensor when a session is paused or over.

### 4.8 Other ways that were looked at
| Choice | Other way | Why not |
| --- | --- | --- |
| Answer with the head | Answer by voice only | Awkward on a bus. Flashcards use it, because they need words |
| Hand-written movement rules | A trained model | Needs far more recordings, and is harder for Vince to explain |
| Phone open, screen dark | Locked phone with background audio | More can go wrong with head motion. Kept as plan B |
| Vision for the camera | ARKit face tracking | Not on every device. T-05 decides |
| Rules, plus Apple's model where it exists | A model shipped with the app | Large, slow and one more thing to explain |
| Finished sound and cover files | All made in code | Costs time and looks the same |

### 4.9 Risks
| Risk | First sign | Plan |
| --- | --- | --- |
| Too much for one person | Module 11 is not done by the end of January [P] | Hand in what modules 1 to 11 give. Later modules are extras |
| The first run is too long | The timed test passes 180 s | Shorten the wait times first, then ask Vince |
| Head motion stops with the screen dark | T-01 | Plan B in 3.6 |
| Head motion stops with the microphone on | T-02 | The microphone is only on for flashcards |
| Speech is missing on a clean device | T-15 | Knew it and Missed it buttons |
| Judges cannot run the project | T-07, T-12 | Ask Vince about moving to a normal Xcode app. The code stays the same |
| The entry looks like AI made it alone | Vince cannot explain a part | Stop and explain before the next step. Keep both logs |

## 5. Tests to run on real hardware
None of these can be assumed. Do not build on one until it has a result written here.

| ID | Question | Passes when [P] | If it fails |
| --- | --- | --- | --- |
| T-01 | Does head motion keep arriving for 10 minutes with the screen off by proximity? Also upside down, and with the screen facing out. And with the phone locked while audio plays? Can the app tell a lock from leaving? | No gap over 1 s | Plan B in 3.6, then ask Vince |
| T-02 | Does head motion continue with the iPhone mic on? With the AirPods mic on? Which one hears a spoken answer best, also from a pocket? Does it lower the sound quality? | Motion goes on, or comes back within 1 s after the mic closes | Use the mic that disturbs least, only while listening |
| T-03 | Do one, two and three stem presses reach the app, also with the mic on? | 10 of 10 each | Keep only the ones that work |
| T-04 | Bus recording with deliberate movements | The numbers in A3 | More filtering |
| T-05 | Does the camera read nods and shakes with the phone on a desk? Vision or ARKit? | 18 of 20 each | Camera mode shrinks to simple movements |
| T-06 | Do readings stay clean while spatial audio plays? | No jump over 0.1 rad inside a window | Plain stereo for this or that |
| T-07 | Does the project build and run as an app playground, in Xcode and in Swift Playground? As a normal Xcode app? Do the permission texts, background audio and the neck joint work in both? | All of it runs in both | Fix what stops it from running in both. If that is not possible, ask Vince |
| T-08 | Can look-alike movements be told apart on the recordings? | No nod read as head down and no turn read as a shake, or the other way round | Longer holds |
| T-09 | How fast and how surely does the phone notice a bus, and does it hold through stops? Log GPS too | Within 2 minutes on every ride | Switching by hand as the main way |
| T-10 | Does Foundation Models run from the project on the M2 Mac, and fall back cleanly on the iPhone 13? | Cards come out of both | Rules only |
| T-12 | Does the whole first run work in the Simulator, and on an iPad and a Mac? | Done in under 180 s on each | Fix before handing in |
| T-13 | Can the app tell that one AirPod was taken out? | 10 of 10 | Pause only when both are out |
| T-14 | Can the project build, launch and take Simulator screenshots from the command line? Can its logic be tested with `swift test`? | Both work | Run the tests through Xcode instead |
| T-15 | On a freshly erased device or Simulator that never went online after setup: does speech to text work, is there a voice, is the model there? | A flashcard can be answered by speaking | Knew it and Missed it buttons, and hide Say it |

T-07, T-10, T-14 and T-15 run in the project from module 1.

## 6. Build order
Vince's order (December 23, 2026, changed the same day): one module at a time, in a straight line. [S] No module needs something from a later one to be built or tested. Nothing is cut (D-153). Judge's path first, and manual, then camera, then AirPods (D-154).

**How a module ends.** The agents build it, test it and fix what they find. Then Vince tests it on his iPhone. He is always the last tester, and the next module starts only after his OK. [S] "Step" elsewhere in section 8 means one module.

**Links to later screens.** A button stays hidden until the screen it opens exists (3.12). The module that builds that screen also turns the button on and tests it.

**Drawings needed** gives picture numbers from `ui-spec.md`. A screen is built only when its own picture is approved. The module is done when all its pictures are approved and matched.

### Part 1: The core
Without these there is no app.

| Module | Build | Done when | Drawings needed |
| --- | --- | --- | --- |
| 1. The head | An empty project, and the 3D head on a plain screen, with its neck joint (4.7). Drag it, let go, it springs back. A Turn / Lean switch stands in for the session's hint | It turns, nods and leans smoothly | None |
| 2. Reading movements | Turns a drag into yes, no, lean left, lean right, next, back and repeat. Reads the finger, never the wobble of the head. The plain screen shows the name of the movement | Tests pass, every drag shows the right name, and letting go never answers by itself | None |
| 3. Cards and starter sets | The card and set types (4.3), and the five starter sets as a file. A plain list shows every question and answer | All 75 cards load, and Vince has read them | None |
| 4. Voice, sounds and vibration | `Speaker`, `SoundPlayer` and `Haptics`, on a plain page with a button for each. T-15 | Each one plays, and T-15 has a result | None |
| 5. A study session | The session engine with multiple choice, true or false and this or that, plus repeat, skip, back and pause, on a plain screen. Removes the Turn / Lean switch | A whole starter set can be done by dragging the head only | None |
| 6. Spoken flashcards | Listening, `SpeechMatcher` and the flashcard states, with a small set of test flashcards | Flashcards can be answered by speaking, and without a microphone | None |
| 7. Saving and score | `Store`, your place in a set, card order, practice cards, score, missed cards, sessions, study time and streak. Plain screens show the numbers | Closing the app loses nothing, and the numbers are right | None |
| 8. The question screens | The approved question screens in manual mode, flashcards, exit card, pause, Set finished, and whole set or missed. A plain start page opens them. See answers stays hidden | Every screen matches its picture | 13 to 17, 28, 50 to 53, 64, 65, 67, 68, 76 |
| 9. The five tabs | One tab at a time: Study, Sets and the inside of a folder, Stats and One session, Break timer, Settings. Turns on See answers. Making sets and the two first-run rows stay hidden | Every tab works and matches its picture | 01, 02, 03, 18, 19, 21 to 24, 29, 30, 69, 70, 78 to 84 |
| 10. New set and Edit set | Making and editing a set, the type menu, the cover picker, the saved draft. Turns on Create a new set and Edit | A set made by hand can be saved, edited and studied | 05, 06, 72, 90 |
| 11. The first run | Welcome, six warm-up questions, walkthrough, a first Biology round of 5 questions. Turns on the two first-run rows in Settings. Also fits an iPad and a Mac window, as the phone layout in the middle | A new person finishes in three minutes | 31 to 44, 54, 56 to 60. Parts for modes and add-ons that are not built yet stay hidden |

**After module 11 there is a version Vince could hand in.**

| Module | Build | Done when | Drawings needed |
| --- | --- | --- | --- |
| 12. Folders and pasted notes | Making, renaming and deleting folders, moving sets, and Paste notes to cards. T-10 first | Notes become a set that can be studied | 71, 74, 75 |
| 13. The recorder and sensor tests | The separate test recorder (A1), then T-05 and the tests at home (A2) | Every result is in section 5 | None |
| 14. Camera mode | The front camera reads the head. The check for unclear movements. The warm-up saves camera head data | The same session works with the camera | 10, 11, 12, 55, 61, 62, 66 |
| 15. AirPods mode | AirPods read the head, with eyes closed and the phone in a pocket. Pausing by stem press or by taking an AirPod out. The warm-up saves AirPods head data | The same session works without looking | 07, 08, 09, 63 |

### Track A: AirPods and bus tests
A1 and A2 are module 13. Vince may do them earlier, but modules 1 to 12 never wait for them. A3 is only for bus mode.

**A1. The test recorder.** A small separate app, not part of Blyndfold.
- [ ] Shows live head angles from the AirPods.
- [ ] Says a movement in the ear at random times, such as "nod" or "turn right", and saves the exact moment, so recordings label themselves.
- [ ] Saves head motion, phone motion, GPS speed and whether iOS thinks it is in a vehicle. Phone motion includes how fast the phone turns, gravity and attitude, or the bus rides would have to be done again.
- [ ] Has a mode with no prompts that only records.
- [ ] Has one simple page each for T-01, T-02, T-03, T-05, T-06 and T-13.
- [ ] Saves one file per recording, which Vince can AirDrop to his Mac. JSON Lines, one sample per line, with a header line for device, date, mode and notes. [P]

Details, so nothing has to be recorded twice [P]:
- **Prompts:** "nod", "shake", "lean left", "lean right", "turn left and hold", "turn right and hold", "head down and hold". Random order, 20 of each, 3 to 6 seconds apart. "Nod twice" and "shake twice" are added on bus rides, 20 of each.
- **Signs and units** are the ones in 4.3. `t` is seconds since the start, on one clock for every line type. Check in the first recording that head and phone times line up, by tapping the phone against the head once.
- If the headphones drop out, write a `lost` line and a `back` line, and go on. If a permission is refused, say which one and do not start.

```json
{ "type": "header", "version": 1, "device": "iPhone 13", "headphones": "AirPods 4", "date": "2027-01-05T15:20:00-08:00", "mode": "prompts", "notes": "home, sitting" }
{ "type": "prompt", "t": 4.210, "say": "nod", "spokenUntil": 4.655 }
{ "type": "head", "t": 4.702, "pitch": 0.031, "yaw": -0.004, "roll": 0.010, "rate": [0.42, 0.01, 0.00], "accel": [0.01, 0.02, 0.00], "gravity": [0.02, -0.99, 0.05] }
{ "type": "phone", "t": 4.705, "rate": [0.01, 0.00, 0.02], "accel": [0.00, 0.01, 0.00], "gravity": [0.10, -0.95, 0.28], "attitude": [0.99, 0.02, 0.01, 0.10] }
{ "type": "gps", "t": 5.000, "speed": 8.3, "accuracy": 5.0 }
{ "type": "activity", "t": 5.100, "automotive": true, "stationary": false, "confidence": "medium" }
{ "type": "lost", "t": 61.300 }
```

`rate` is in the order pitch, yaw, roll for the head, and x, y, z for the phone. `accel` and `gravity` are x, y, z in g. `attitude` is a quaternion in the order w, x, y, z.

**Check:** a one-minute recording opens on the Mac and every prompt is in it.

**A2. Tests at home.** Needed before module 15.
- [ ] T-01, T-02 and T-03 first, because they can change the design. Then T-06 and T-13.
- [ ] Record 20 of each movement while sitting.
- [ ] Record 10 minutes of normal behaviour with no prompts: looking around, talking, eating, laughing.

**Check** [P]: every result is in section 5. The movement reader gets at least 95% right on the home recordings.

**A3. Tests on the bus.** Only while seated. Needed only for bus mode.
- [ ] Ride 1, prompts on (T-04).
- [ ] Ride 2, no prompts. Anything detected here is a false reading. Include corners.
- [ ] Ride 3, prompts on. Keep it aside and use it only for the final check.
- [ ] Note the seat, rough road and stops on each ride (T-09).

**Check** [P]: 90% right on ride 3, with at most one false answer in 10 minutes of ride 2.

Other tests: T-07 and T-14 in module 1, T-07 again at the end of modules 5, 9, 11 and 15, T-15 in module 4, T-10 at the start of module 12, T-05 in module 13, T-08 with A2, T-12 at the end of module 11 and again in part 3.

### Part 2: The to-do list for later
Add-ons that make the app nicer. The app works without them. Start only when modules 1 to 15 are done, in this order unless Vince changes it. [P]

| Done | Add-on | Drawings needed |
| --- | --- | --- |
| [ ] | Bus mode, with double nods and shakes. Needs A3 | 87, 88 |
| [ ] | Bus mode leaves out cards that need speaking, such as flashcards. They stay in the set (D-165) | |
| [ ] | Dozing off, with the wake-up calls | |
| [ ] | The Follow the sound game | 21, 89 |
| [ ] | The recap card to share | 20 |
| [ ] | The other two sound styles | 24 |
| [ ] | The other backgrounds | 25, 26, 27 |
| [ ] | Making sets from a photo, and by speaking | 85, 86 |
| [ ] | The daily reminder | 23 |
| [ ] | "See it with AirPods", a replay of Vince's own head movements for people without AirPods. Vince still has to decide (D-163) | Not drawn |
| [ ] | Eyes-off time. Leave the number out until then, and ask Vince how to count it (D-160) | Not drawn |
| [ ] | Pausing when someone talks. Vince still has to decide (D-157). It needs T-02 first, because the AirPods microphone may stop head tracking | Not drawn |
| [ ] | The full iPad and laptop layouts | 45 to 49, the rest not drawn |
| [ ] | Last polish: small animations, larger text sizes | |

### Part 3: Test and hand in
- [ ] T-12 on every setup, and everything in airplane mode.
- [ ] Two or three people who have never seen it use it while Vince says nothing.
- [ ] A week of real bus rides.
- [ ] Read the 2027 rules again, above all on AI tools and AI-made art. List every AI tool and every asset credit in `ui-spec.md`.
- [ ] Vince writes the essay answers himself.
- [ ] The ZIP is under the limit and opens on a clean Mac.
- [ ] Hand in several days before February 28, 2027.

## 7. Tests in code
| Kind | What it covers |
| --- | --- |
| Detector replay | Every recording in `recordings/`, with a score per movement and a count of false readings. Fails if a score drops from the last commit |
| Detector rules | Made-up samples for every rule and priority in 4.5: a hold fires once, a nod is not a hold, limits per strictness, confidence at the cut-off |
| Manual source | Letting go never answers, a one-sided drag gives the hint, every row of the drag and key table |
| Session engine | Every cell of the tables in 4.4, with a fake clock, a fake voice, fake speech and fake gestures |
| Head data | The formula and both limits, a missing movement, an unfinished redo, AirPods and camera kept apart |
| Card order and score | Every card comes up, no more than two hard cards in a row, practice never changes the score |
| Speech matching | 40 spoken answers with the result they should give, right and not quite |
| Question maker | 30 sample notes with the cards they should make. No card has an answer that is not in the notes |
| Store | Save and load, an old version, a broken file, leaving in the middle of a card |
| Study time and streak | Pauses, midnight, a changed time zone, days missed |
| Permissions | Every text in 3.11 is in the project |
| Screens | Simulator screenshots against `ui-kit/screens` at 390 by 844 and normal text size, by the rules in `ui-spec.md` (D-170). On other sizes: the same look, nothing cut off |
| First run | Goes through the whole first run in manual mode and times it. Over 180 seconds is a fail |

**The Simulator has no AirPods motion, camera, vibration or stem presses.** For those, tests replay recordings, and Vince checks by hand from a short list in `work/vince-checks.md`. The checker must say "not testable here" and never mark one of these as passed.

## 8. How the coding agents work
Vince's choice (D-138 to D-141, D-156): coding agents and checking agents in a loop, using subagents fully, with a quick check after every task and a full check at the end of every module. Whoever wrote the code does not grade it.

### 8.1 The two outside repos
| Repo | Use | Install |
| --- | --- | --- |
| [Ponytail](https://github.com/DietrichGebert/ponytail), MIT | Keeps the code short, clean and organized. On for every coding task | In Claude Code: `/plugin marketplace add DietrichGebert/ponytail` then `/plugin install ponytail@ponytail` |
| [Elephant-Goldfish Model](https://github.com/google/elephant-goldfish-model), Apache 2.0 | Fresh readers who never saw the planning look for gaps in this file. Run it again after a big change | In the terminal: `claude plugin marketplace add google/elephant-goldfish-model` then `claude plugin install egm@egm`. Then in Claude Code: `/egm:egm-review engineering-spec.md` |

Ponytail must never remove error handling, accessibility labels, tests or the comments that explain a decision.

### 8.2 The team
| Role | Does | May write | Never |
| --- | --- | --- | --- |
| Lead | The main session. Splits the step into small tasks, hands them out, passes reports between agents, talks to Vince | `work/`, and either spec, but only after Vince says yes to the change | Writes features, or marks its own work as passed |
| Coder | One task at a time, with its tests. Two coders at once only if they touch different files | App code and tests | Changes a test just to make it pass, or edits either spec |
| Checker | Builds, runs all tests, uses the feature in the Simulator, compares screens, tries to break it | Only `work/reports/` | Edits app code or specs |
| Reviewer | A fresh agent at the end of each step. Reads the code against the specs. Looks for missed rules, dead code and anything Vince could not explain | Only `work/reports/` | Sees the coder's reasoning first |
| Runner | Runs fixed commands: builds, test suites, screenshots. Reports raw results | Only `work/reports/` | Judges, fixes or guesses |

**Models** (Vince, December 23, 2026) [S]. The model follows the difficulty of the task:

| Work | Model |
| --- | --- |
| Code, design, motion, review, hard bugs | Opus: coder, reviewer |
| Testing a feature against the specs | Sonnet: checker. The lead uses Opus for a check that needs a careful eye, such as design polish |
| Repeated commands with a clear pass or fail | Haiku: runner |

If a smaller model gets something wrong or is unsure, the lead gives that task to a bigger one.

**At most 3 subagents run at the same time on the Mac** (Vince) [S]. A task that runs in the cloud may use up to 10 of its own, and work that needs no Xcode goes to the cloud (Vince, 2026-12-24) [S]. The lead does not count. When one agent holds up the rest, the lead uses a free place for work that shortens the wait.

**Who decides.** The lead is the one point of contact. It answers the agents' questions from the specs, and decides small details and [P] items itself. It writes those decisions in `work/ai-log.md` and the module report. It asks Vince before changing anything marked [S] or an approved picture, adding or dropping a feature, and about anything marked "Open, no default".

Subagents cannot talk to each other directly. The lead carries every report, and each report is a file, so nothing gets lost.

### 8.3 The loop
From module 2 on, checks have two sizes (Vince, December 23, 2026) [S]. After each task, the runner builds and runs the automated tests, and the lead reads the change. At the end of the module there is one full check by the checker and one review, before Vince tests. This replaces a full check after every task.

1. The lead writes `work/tasks/NN-name.md`: the goal, the sections and D numbers it covers, files it may touch, pictures to match, and what done means.
2. The coder builds it, runs the tests and lists what changed and what it is unsure about.
3. The checker writes `work/reports/NN-round.md`: pass or fail, each check, the exact steps, what was expected, what happened, screenshots, and what could not be tested here.
4. Fail: the report goes back to the same coder, who fixes the cause. The checker then tests that and everything that worked before.
5. Three fails on the same problem: stop and ask Vince, with what was tried.
6. Pass: the lead commits with the D numbers and adds a line to `work/ai-log.md`.
7. End of a step: the reviewer reads it, its list goes through the same loop, and Vince tries it on his iPhone. The lead writes the step report: every [P] and default that was built, and the plain walkthrough of the code.
8. Vince's decisions and test results go into `work/decisions.md`. The lead then puts them in the right spec, after his yes.

While a coder works on one task, the checker can test the last one, so work does not wait in line.

### 8.4 Agent files
The lead creates these in `.claude/agents/`.

```markdown
---
name: coder
description: Writes one Blyndfold task and its tests from a task file.
model: opus
tools: Read, Edit, Write, Bash, Grep, Glob
---
Read the task file, then the sections it names. Build only that. Follow Ponytail.
Logic goes in code with no SwiftUI or sensors. Put every tunable number in one settings struct.
Write tests first for logic. Run all tests before you finish.
If the spec is unclear or wrong, stop and say so. Do not guess and do not edit the specs.
Finish with: files changed, how to try it, every [P] you built, what you are unsure about, and two or three plain sentences explaining anything tricky for Vince.
```

```markdown
---
name: checker
description: Tests finished Blyndfold work against the specs and reports every mistake. Never edits app code.
model: sonnet
tools: Read, Write, Bash, Grep, Glob
---
Write only in work/reports/. Never change app code, tests or specs, also not through Bash.
Assume it is broken until you have seen it work. Build it, run all tests, then use the feature in the Simulator.
Check every line of what done means, plus: wrong input, going back, pausing in the middle, no permission, no network, Reduce Motion, large text.
For screens, follow the matching rules in ui-spec.md and list every difference.
Report pass or fail with exact steps, expected, actual and a screenshot. Say "not testable here" for AirPods motion, camera, vibration and stem presses.
Do not fix anything and do not soften a fail.
```

```markdown
---
name: runner
description: Runs fixed, repeatable checks for Blyndfold, such as builds, test suites and screenshots, and reports the raw results. Makes no judgements and edits nothing.
model: haiku
tools: Read, Write, Bash, Grep, Glob
---
Write only in work/reports/. Never change app code, tests or specs, also not through Bash.
Run exactly the commands you were given, in order. Report each command, whether it passed, and the exact error lines or counts.
If a command fails or something is unclear, report it as it is. Do not fix it, work around it or guess the cause.
```

```markdown
---
name: reviewer
description: Reads a finished Blyndfold step with fresh eyes against both specs.
model: opus
tools: Read, Write, Bash, Grep, Glob
---
Write only in work/reports/. Never change app code, tests or specs, also not through Bash.
Read engineering-spec.md, ui-spec.md and the code. Do not read the coder's notes until you have your own list.
Report: rules missed or built wrong, code nobody needs, numbers outside the settings struct, missing tests, and any part Vince could not explain in one minute. Rank by how much it matters.
```

### 8.5 Rules for every agent
- If the code and a spec disagree, stop and ask. Do not quietly change either one.
- Follow the marks in section 1. Build nothing marked [later] with the core, and nothing from section 11.
- Build the app playground first, and keep the code easy to maintain and to move to a normal Xcode app (section 2). The checker looks for anything that works in only one of the two.
- No third-party packages except Phonon for the voice, no network calls, no analytics.
- Small commits. Never commit a failing test.
- For small details that no spec covers, do what other good iPhone apps do and note it (D-91). A whole screen or a rule is not a small detail: ask.

### 8.6 Done means
- [ ] Builds with no warnings, and every test passes.
- [ ] Works in every mode that is built so far, and in airplane mode. Hardware parts are checked by Vince.
- [ ] Screens match their pictures.
- [ ] Reduce Motion, larger text and VoiceOver labels work.
- [ ] Each file has one job, and Vince has had the tricky parts explained.

## 9. Folder layout and start prompt
All code is plain Swift files in the folders below. The project around them is only a shell, so changing the type later moves files and changes no code. [S]

```text
blyndfold/
  engineering-spec.md
  ui-spec.md
  CLAUDE.md
  .claude/agents/        coder.md, checker.md, runner.md, reviewer.md
  My App.swiftpm/        the app, as a playground project
    Package.swift        the shell: name, icon, permission texts, iOS version
    App/                 the start of the app, AppName
    Logic/               detector, session engine, card picker, matcher, question maker, data. No SwiftUI, no sensors
    Inputs/              AirPods, camera, manual, recording
    Output/              voice, sounds, vibration
    Store/               reading and writing files
    Screens/             SwiftUI screens and shared parts
    Resources/           head, scenes, covers, sounds, icons, fonts, starter sets
  LogicTests/            a small test package that points at Logic/ (T-14)
  Recorder/              the test recorder, its own project
  ui-kit/                pictures, drawings, icons, head, sounds, scenes
  extra-images/          anything Vince adds, with a line each in extra-images/README.md
  recordings/            home and bus recordings
  work/                  progress.md, ai-log.md, decisions.md, tasks/, reports/, vince-checks.md
```

**If Vince decides to move to a normal Xcode app:** make `Blyndfold.xcodeproj`, add the same seven folders, and move the permission texts, icon and iOS version into the app's settings. Code must not use anything that exists in only one of the two types. Load files through one small helper, `AppFiles`, because the two types find their resources in different places.

**Before pasting the prompt:** Xcode is installed and both plugins are installed.

**Start prompt:**

> Read engineering-spec.md in full, then sections 1, 2 and 5.4 of ui-spec.md. You are the lead described in section 8. Set up the folder layout in section 9, the three agent files in 8.4, and a short CLAUDE.md with the marks in section 1, the rules in 8.5, the loop in 8.3 and what done means in 8.6. Create work/progress.md, work/ai-log.md and work/decisions.md. We build this as an app playground first (My App.swiftpm) and may move it to a normal Xcode app later, so keep the code easy to maintain and easy to move, as section 2 says. Then show me your plan for step 1 of the build order in section 6, the 3D head, as a list of tasks, and wait for my OK before any code. Do not build anything from the later list until I say so.

## 10. Open questions for Vince
| # | Question | Until then |
| --- | --- | --- |
| 1 | Move to a normal Xcode app later? He decides after Apple answers his email | Stay with the app playground (D-177) |
| 2 | Are the 75 starter questions in the appendix good? He has not read them yet | Default: use them |
| 3 | Pausing when someone talks (D-157) | No default. Not built |
| 4 | "See it with AirPods" (D-163) | No default. Not built |
| 5 | How to count eyes-off time (D-160) | No default. The number shows nowhere |

## 11. Not in this version
Do not build these: a gentle-movement setting for sore necks, iCloud sync, sharing sets, a social side, reminders timed to the bus, lowering music instead of pausing it, saying the answer aloud after a miss, spacing cards over several days, number or calculation questions, heart rate, two voices debating, hearing physics as sound, a memory palace, a tap-through recap story, landscape on the phone, languages other than English.

## Appendix: starter sets
First draft by Claude. Vince has not read them yet. The right answer comes first here. The app mixes the order. Every multiple choice question has four answers, and the app uses three or all four (3.3). The starter sets have no flashcards. Biology 1 to 5 are the first round of the walkthrough, so keep them in this order.

### Biology
1. **This or that:** Which is usually bigger? *A bacterium*, a virus
2. **True or false:** An adult human usually has 206 bones. *True*
3. **Multiple choice:** Which part of a cell releases most of the energy from food? *Mitochondria*, nucleus, ribosome, cell wall
4. **True or false:** Arteries carry blood toward the heart. *False*
5. **Multiple choice:** Which gas do plants take in for photosynthesis? *Carbon dioxide*, oxygen, nitrogen, hydrogen
6. **This or that:** Which blood cells fight infection? *White*, red
7. **True or false:** Spiders are insects. *False*
8. **Multiple choice:** What is the largest organ of the human body? *Skin*, liver, brain, lungs
9. **This or that:** Which uses sunlight to make its food? *A plant*, a mushroom
10. **True or false:** Red blood cells carry oxygen. *True*
11. **Multiple choice:** How many chromosomes are in a typical human body cell? *46*, 23, 44, 48
12. **This or that:** Which carries your genetic information? *DNA*, fat
13. **Multiple choice:** Which group of animals is warm-blooded? *Birds*, fish, frogs, snakes
14. **True or false:** Plants release energy from their food only at night. *False*
15. **Multiple choice:** Which organ pumps blood? *Heart*, kidney, stomach, lung

### Chemistry
1. **True or false:** Water is made of hydrogen and oxygen. *True*
2. **Multiple choice:** What is the lightest element? *Hydrogen*, helium, lithium, oxygen
3. **This or that:** Which is acidic? *Lemon juice*, soap
4. **True or false:** Electrons have a positive charge. *False*
5. **Multiple choice:** Which gas makes up most of the air? *Nitrogen*, oxygen, carbon dioxide, argon
6. **This or that:** Which is a metal? *Iron*, sulfur
7. **True or false:** At room temperature, a pH below 7 is acidic. *True*
8. **Multiple choice:** Which metal is liquid at room temperature? *Mercury*, copper, tin, zinc
9. **This or that:** What is table salt? *Sodium chloride*, calcium carbonate
10. **True or false:** The symbol for gold is spelled G, O. *False*
11. **Multiple choice:** What is the number of protons in an atom called? *Atomic number*, mass number, neutron number, isotope number
12. **This or that:** What charge does a proton have? *Positive*, negative
13. **Multiple choice:** What forms when water boils? *Steam*, ice, snow, frost
14. **True or false:** Helium is a noble gas. *True*
15. **Multiple choice:** Which element has a symbol spelled N, A? *Sodium*, nitrogen, nickel, neon

### Physics
1. **True or false:** Light travels faster than sound. *True*
2. **This or that:** What is the unit of force? *Newton*, joule
3. **Multiple choice:** What is the energy of movement called? *Kinetic*, potential, chemical, nuclear
4. **True or false:** Sound can travel through empty space. *False*
5. **Multiple choice:** What is the unit of electrical resistance? *Ohm*, volt, ampere, watt
6. **This or that:** Which one has a direction? *Velocity*, speed
7. **True or false:** In a vacuum, heavy objects fall faster than light ones. *False*
8. **Multiple choice:** Who wrote the three laws of motion? *Isaac Newton*, Albert Einstein, Galileo, Nikola Tesla
9. **This or that:** What do opposite magnetic poles do? *Attract*, repel
10. **True or false:** The net force on an object equals its mass times its acceleration. *True*
11. **Multiple choice:** What splits white light into colours? *A prism*, a magnet, a battery, a wire
12. **This or that:** Which bends light as it passes through? *A lens*, a mirror
13. **Multiple choice:** What do two positive charges do to each other? *Repel*, attract, cancel out, nothing
14. **True or false:** Energy can be created from nothing. *False*
15. **Multiple choice:** What is the unit of power? *The watt*, the volt, the newton, the ohm

### Geography
1. **True or false:** The Pacific is the largest ocean. *True*
2. **This or that:** What is the capital of Canada? *Ottawa*, Toronto
3. **Multiple choice:** What is the capital of Japan? *Tokyo*, Kyoto, Osaka, Seoul
4. **True or false:** Sydney is the capital of Australia. *False*
5. **Multiple choice:** What is the highest mountain above sea level? *Everest*, K2, Denali, Kilimanjaro
6. **This or that:** Which country has more land? *Russia*, China
7. **True or false:** Africa is a country. *False*
8. **Multiple choice:** What is the smallest country in the world? *Vatican City*, Monaco, San Marino, Malta
9. **This or that:** Where is the Amazon River? *South America*, Africa
10. **True or false:** Canada has the longest coastline of any country. *True*
11. **Multiple choice:** Which continent is Kenya in? *Africa*, Asia, South America, Europe
12. **This or that:** Which is farther north? *Norway*, Italy
13. **Multiple choice:** Which continent is India in? *Asia*, Africa, Europe, South America
14. **True or false:** The equator passes through Brazil. *True*
15. **Multiple choice:** What is the capital of Brazil? *Brasília*, Rio de Janeiro, São Paulo, Salvador

### History
1. **True or false:** The First World War began in 1914. *True*
2. **This or that:** Who walked on the Moon first? *Neil Armstrong*, Buzz Aldrin
3. **Multiple choice:** When did Canada become a country? *1867*, 1776, 1812, 1901
4. **True or false:** The Titanic sank in 1950. *False*
5. **Multiple choice:** Who was the first president of the United States? *George Washington*, Abraham Lincoln, Thomas Jefferson, John Adams
6. **This or that:** Which was invented first? *The printing press*, the telephone
7. **True or false:** The Berlin Wall fell in 1989. *True*
8. **Multiple choice:** When did the French Revolution begin? *1789*, 1689, 1815, 1914
9. **This or that:** Who built the pyramids at Giza? *The ancient Egyptians*, the ancient Romans
10. **True or false:** Napoleon was born in England. *False*
11. **Multiple choice:** Which ship carried the Pilgrims to America in 1620? *Mayflower*, Titanic, Santa Maria, Victoria
12. **This or that:** Which city did Julius Caesar rule from? *Rome*, Athens
13. **Multiple choice:** Where did the Vikings come from? *Scandinavia*, China, Egypt, Mexico
14. **True or false:** The Second World War ended in 1945. *True*
15. **Multiple choice:** Which country was the Magna Carta written in? *England*, France, Spain, Germany
