# Blyndfold behaviour notes

These notes cover every picture in the kit. The README says which pictures Vince has approved and which wait for his OK. ui-spec.md has the exact sizes and wording. Where the two differ, ui-spec.md wins.

The drawings show how each screen looks. These notes hold what a drawing cannot show: touch, vibration, sound, motion and rules. Use them together with the pictures in the UI kit. Lines marked Proposed are suggestions Vince has not confirmed.

### Every screen

- **Buttons feel like they click.** A light tap vibration when the finger goes down. Proposed: the button also shrinks to 97% while held and springs back on release in about 0.25 seconds.
- **Switches, minus and plus, and choices** give a small tick when the value changes. Proposed: a firmer tick at the lowest and highest value.
- **Vibration off in Settings** turns off all of these. iPad and Mac have no vibration motor in the device, so they show the visual part only.
- **Tabs** can be tapped or swiped. The white pill glides to the new tab in 0.5 seconds with a small overshoot.
- **Reduce Motion on:** springs, slides and glows become simple fades.
- **Portrait only.** The app never turns to landscape on the phone. iPad stays upright too. The laptop has its own wide layout.
- **The screen stays on during a session.** It turns off only when the top of the phone is covered, such as in a pocket, the same way it does on a phone call. It comes back when uncovered.
- **Permissions** for motion, camera and microphone are asked for only when first needed.

### Welcome

Screen 31.

- The logo, and one line at the bottom: Best experienced with AirPods in. It shows for about 3 seconds at every launch, then fades out. No sound and no buttons.
- A new user goes on to the warm-up. A returning user goes to Study.

### Warm-up

Screens 32 to 38.

- Six easy questions teach every head movement: nod, shake, lean right, lean left, and turn. The scenes are bright and full screen, and get darker toward the last one.
- One small movement per scene: clouds and birds, light snow, dust in the light, a falling leaf, a gull flapping, and slow drifting inside the cell.
- Each scene has a quiet background sound made in code, far below the voice and chimes. It fades from scene to scene.
- Between scenes there is a cross-fade of 0.9 seconds. In the last two scenes the view slides sideways from option to option.
- The circle with the head plays the movement again and again. In camera mode it copies the user. In manual mode the user drags it.
- When answered, the picked word grows and the other fades. The hint line says Right or Not that one. The next scene comes after 1.25 seconds.
- After question 6 the view flies into the black gap inside the mitochondria until the screen is black. Warm-up done comes out of that black.
- Warm-up done counts the real answers. Show me around starts the walkthrough. Do it again goes back to question 1.
- Every answer can also be tapped.
- The six questions quietly collect head data: how far, how fast and how long this person moves. Only the numbers are saved, on the device.
- Skip sits at the right end of the progress line. It ends the whole warm-up and leads to the walkthrough.
- The walkthrough follows straight away. There is no separate checklist.

### Walkthrough and tutorial done

Screens 39 to 44.

- Nine short steps through all five tabs. Text and a spotlight, no arrow and no voice. The spotlight glows gently and glides to the next button.
- The user taps the real button each time. There is no Next button. Only that button stays sharp and bright. The rest is slightly blurred and dimmed.
- All nine steps are drawn: 39, 40, 57, 41, 58, 59, 42, 60 and 43.
- Step 3 only shows where a set is made. The user does not make one there.
- Skip is on every step and goes to Study. Anyone can replay the walkthrough from Settings.
- Step 9 starts a first round of 5 Biology questions.
- After that first set, a silver banner slides down over Set finished: Tutorial done. It leaves by itself after about 4 seconds, or when swiped up. It shows once, and not if the walkthrough was skipped.

### Study

Screens 01, 02, 03 and 69.

- **The look is picked at random each time the app opens**: card stack, full cover or recent sets. There are no dots and no way to switch. Proposed: a set that is mostly flashcards always opens with the card stack.
- The two arrows go through the sets used most recently.
- A set with missed questions asks first: only the ones missed, or the whole set (picture 67).
- With no sets at all, Study shows picture 69.
- On iPad and laptop there is no card stack.

- Flashcards follow the finger and tilt as they move, up to 30 degrees. Past 70 points the card flies off and the next one rises. Under 70 it springs back.
- A tap flips the card in 0.5 seconds.
- Covers snap into place when swiped. Proposed: one tick each time a new cover lands in the middle.

### Question screen, all modes

- The question is read aloud. Then the Answer now sound plays, and only then do movements count.
- **Right:** a quick tone and a light vibration like confetti popping. **Wrong:** the wrong sound and a soft buzz, not too strong. The voice does not say the answer.
- **Multiple choice gives the result right away.** Three answers show, or four if set in Settings (picture 76). Nodding on the first option counts at once. The app stops reading and plays the right or wrong sound.
- The chosen answer lights up as it is picked. The next piece of the bar at the bottom fills in.
- Answers can also be tapped as a last backup.
- **Skip** is at the right end of the progress line on every question, in every mode. With AirPods, two presses on the stem do the same. A skipped card stays in the set.
- An unclear movement asks once (picture 66).
- With no AirPods connected, a set opens in manual mode. Picking AirPods without any shows picture 63.
- The back button blurs the screen and shows the exit card. The place in the set is saved.
- The three mode buttons switch modes in the middle of a set without losing the place. Proposed: the filled part slides to the new mode.

### Flashcards

Pictures 50 to 53.

- One side of the card is read aloud, the term or the definition, picked at random. The user says the other side out loud.
- The answer does not need the exact words. It counts when the meaning is close. The words that matched turn white and bold.
- A tap flips the card. The user never has to touch it.
- **Right** flips the card by itself to show the answer. **Not quite** does not flip it. The card waits 3 seconds, and a tap turns it over. It counts as wrong.
- Flashcards can be mixed with the other card types in one set.
- The writing on the card uses the Patrick Hand font, which is in the fonts folder.
- Later: in bus mode, flashcards are left out by themselves, because they need talking.

### Question screen, camera mode

- The camera stays off until the user presses Turn on the camera (picture 61). If it is not allowed, picture 62 shows.
- The large window is the real front camera, mirrored. The small window is the 3D head copying the user's head live.
- The word under the head changes with the movement: Looking ahead, Turning left, Turning right, Looking up, Nodding, Leaning.
- Video is used live on the device only. Nothing is saved or sent.
- The cartoon person in the drawing only stands in for the camera picture.

### Question screen, manual mode

- The head is a real 3D model that the user drags, not a set of pictures.
- **When let go, it springs back to the middle and wobbles a little.** Spring: stiffness 257, mass 1, damping 12.2 (damping fraction 0.38, response 0.39 seconds). These are the Snap 257 and Bounce 62 settings Vince chose.
- **While dragging:** stiffness 420, damping fraction 0.8, so it follows the thumb closely.
- The neck bends with the head and the shoulders stay still. It must run at the full frame rate of the phone with no lag.
- Limits in the drawing: turning about 52 degrees each way, nodding about 29, leaning about 26.
- The words above the head follow the drag: Holding right, Nodding, Shaking, Leaning left. The small arrows fade while dragging.
- Proposed: a soft tick when the head passes the point where a movement counts.

### Set finished

- The ring draws itself in from the top. Proposed: in 0.8 seconds, with the percentage counting up alongside it.
- Tapping Right, Wrong or Skipped highlights that part of the ring and dims the others. Tapping again shows everything.
- The Set finished sound plays once.
- The three buttons sit in one line: Study 3 missed, See answers, Done.
- With nothing missed, the first button is Study again (picture 68).
- Study missed starts a new round with only the wrong and skipped questions.

### Pause

Screen 28.

- Opens from the pause button, one press on the AirPods stem, taking out an AirPod, someone talking, or leaving the app.
- It fades in over 0.25 seconds. The voice, camera and microphone all stop, and the Pause sound plays.
- Keep going plays the Play again sound and has no countdown. Proposed: the question is read again from the start.
- Exit goes straight to Study, with no second question. The place is saved.

### Folders

Screens 29 and 30. These replace screen 04, which has no folders.

- Folders sit above the sets on the Sets tab. The five starter sets are in Premade sets.
- Proposed: hold a set and drag it onto a folder to move it in.
- A folder slides in from the right in 0.3 seconds. At the top it shows time studied, share right and number of questions for all its sets.
- Tapping a set opens it on Study.
- New folder opens a small sheet to name it (picture 75).

### New set and Edit set

Pictures 05, 06, 72, 74 and 90.

- Making a set and changing a set use the same page: the cover, the name, then the cards in a list.
- A new set starts with three blank cards. The small pencil on the cover opens the nine covers (picture 90).
- Each card has a type menu with four choices: Flashcard, True or false, This or that, Multiple choice (picture 72).
- Multiple choice always has four answers: the right one and three wrong ones. Proposed: when a question shows three, the app picks two of the wrong ones at random.
- **Add a question** is the bar at the bottom.
- When the app could not read something from notes, that card gets a yellow outline and comes first (picture 74).

- Changing the type changes the fields under it.
- Everything typed is saved as it is typed. Proposed: deleting a card shows Undo for a few seconds.
- Cards can be reordered. Proposed: hold a card and drag it.
- Paste notes, Take a photo and Say it all lead to this editor, where the user checks every card before studying.

### Paste notes, Take a photo and Say it

Pictures 71, 85 and 86.

- All three turn what the user gives into cards and open Edit set, so the user checks every card before saving.
- Say it writes the words down as they are spoken. Newest words are gray until they are sure.
- Everything happens on the device.

### Stats

Pictures 18, 19, 20, 70 and 78.

- With no sessions yet, Stats shows picture 70.

- Tapping a day in the calendar shows its minutes. The period switch changes the numbers of the top sets.
- In a past session, tapping the tape peels it off to show the answer, and tapping again puts it back. Picture 78 shows one peeled. Proposed: a light crackling vibration while it peels.
- Share on the recap card opens the iPhone share sheet with a picture of the card only.

### Break

- The ring burns away smoothly like a fuse, not in steps, with a small glowing spark at the burning end. It takes the real length of the break. The drawing takes 40 seconds.
- While paused, the ring stays where it is and the button says Keep going (picture 79).
- Minus and plus change the time by 2.5 minutes, from 5 to 30. It starts at 10.
- **When the time is up, a sound plays and the app slides back to Study by itself.** It does not ask first.
- The background glows dark blue during a break. Open: any other colours for the break look.
- **The game is called Follow the sound.** The cue comes from the left, right, above or below in the headphones. Above rises in pitch and below falls. Before the first round the app plays and names each direction. The arrow for each cue lights up, and the score is on screen during the game (picture 89).
- At the end it shows the current score and the best score.

### Settings

- Pictures 24, 80 to 84 and 88 show the pages behind the rows.
- A row slides to its own page and back, like the iPhone Settings app.
- Choosing a sound style plays a sample. Every sound on the list plays when tapped.
- Voice and Voice speed have a Hear it button that reads a sample question. The list shows only voices already on the device.
- Reset stats asks first and cannot be undone.

### iPad and laptop

Screens 45 to 49.

- **iPad** is always upright, with the tabs at the bottom. Study shows a large cover and all sets in two columns.
- iPad questions: in manual mode the head sits under the answers. In camera mode the two windows sit above the answers. In AirPods mode there are only the question and the answers.
- **Laptop** has the tabs in a strip on the left. The white pill glides up and down.
- Laptop Study: the current set on the left, all sets on the right.
- Laptop questions: question and answers on the left, the head or the camera on the right. In AirPods mode the question uses the full width. The tab strip is hidden.
- There is no vibration on either.
- Only Study and the question screens are drawn for iPad and laptop. The other tabs follow the phone design with more room.
