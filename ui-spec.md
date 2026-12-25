# Blyndfold UI spec

Everything you see, touch and hear on each screen. Updated December 23, 2026.

## 1. How to use this file

| File or folder | What it holds |
| --- | --- |
| `ui-spec.md` (this file) | Looks, exact wording, touch, vibration, motion and sound of every screen |
| `engineering-spec.md` | How the engine works, tests, build order and process |
| `ui-kit/screens` | The target picture of every screen |
| `ui-kit/drawings` | The source of the drawings, for sizes not written here. Each one opens in a web browser. They show looks only, they are not app code |
| `ui-kit/design-values.json` | Shared values as numbers |
| `ui-kit` icons, covers, logo, head, scenes, sounds | The finished files. Ship them as they are. Do not redraw them or swap in similar ones |

### 1.1 Settled, Proposed and Open

This means the same in both specs.

| Mark here | Mark in `engineering-spec.md` | Meaning | What a coder does |
| --- | --- | --- | --- |
| No mark | [S] | Settled by Vince | Build it. Never change it without his yes |
| **Proposed** | [P] | Not confirmed | Build it as written, keep it easy to change, list it in the step report |
| **Open**, with a default | Open, with a default | No answer yet, but a default is written | Build the default and list it in the step report |
| **Open**, no default | Open, no default | No answer yet | Do not build it. Ask Vince. Go on with other work |

"Later" means the feature is on the later list. Do not build it with the core. Things that wait for a hardware test are marked only in `engineering-spec.md`.

### 1.2 Rules

- **Later UI changes go only in this file and in the picture they change.** They never go in `engineering-spec.md`. UI work must never block engineering work.
- This file decides looks and wording. `engineering-spec.md` decides logic.
- D-xx numbers are labels only, for commits. The text here is final. Nobody needs to look one up.
- **Pictures:** a picture is built only when section 2 says "Approved". "Changed, waiting for OK" is not approved. Until then the logic can be built on a plain screen.
- Words and sizes for pictures 50 to 90 follow the approved picture.
- If an approved picture and this file disagree, stop and ask Vince. The known differences are in 9.2. There, this file wins.
- Names, numbers and dates in the pictures are sample content. See 8.3.
- **Later features:** the pictures show the finished app. **Proposed:** a row, tile or mode button for a feature that is not built yet stays hidden until it works, so nothing on screen leads nowhere. The parts next to it close the gap.

How to read the numbers: sizes are points on a 390 by 844 screen. "At (24, 102)" means 24 from the left and 102 from the top. "342 by 58" is width by height. "17/650" means 17-point text with weight 650. Numbers past 844 are positions inside a scroll. "See the picture" means measure it there. The numbers are for checking. Build with normal SwiftUI layout.

## 2. Status of every screen

"Core" and "Later" follow the build order in `engineering-spec.md`. The file name is the number and the picture name, such as `07 AirPods multiple choice.png`.

| No. | Picture in `ui-kit/screens` | Status | Part | Section |
| --- | --- | --- | --- | --- |
| 01 | Study flashcards | Approved | Core | 4.1 |
| 02 | Study full cover | Approved | Core | 4.1 |
| 03 | Study recent sets | Approved | Core | 4.1 |
| 04 | Sets, now in `ui-kit/retired` | **Retired. Do not build.** Build 29 | None | None |
| 05 | New set | Approved | Core | 4.4 |
| 06 | Edit set | Approved | Core | 4.4 |
| 07 | AirPods multiple choice | Approved | Core | 4.6 |
| 08 | AirPods true or false | Approved | Core | 4.6 |
| 09 | AirPods this or that | Approved | Core | 4.6 |
| 10 | Camera multiple choice | Approved | Core | 4.7 |
| 11 | Camera true or false | Approved | Core | 4.7 |
| 12 | Camera this or that | Approved | Core | 4.7 |
| 13 | Manual multiple choice | Approved | Core | 4.8 |
| 14 | Manual true or false | Approved | Core | 4.8 |
| 15 | Manual this or that | Approved | Core | 4.8 |
| 16 | Back button pressed | Approved | Core | 4.9 |
| 17 | Set finished | Approved | Core | 4.11 |
| 18 | Stats whole scroll | Approved | Core | 4.12 |
| 19 | One session | Approved | Core | 4.13 |
| 20 | Your recap | Approved | Later | 4.14 |
| 21 | Break whole scroll | Approved | Timer core, game later | 4.15 |
| 22 | Break timer running | Approved | Core | 4.15 |
| 23 | Settings whole scroll | Approved | Core | 4.16 |
| 24 | Settings sounds | Approved | Felt core, other styles later | 4.17 |
| 25 | Background contour lines | Approved | Later | 3.2 |
| 26 | Background slashes | Approved | Later | 3.2 |
| 27 | Background waves | Approved | Later | 3.2 |
| 28 | Pause | Approved | Core | 4.10 |
| 29 | Sets with folders | Approved | Core | 4.2 |
| 30 | Inside a folder | Approved | Core | 4.3 |
| 31 | Welcome | Approved | Core | 4.18 |
| 32 | Warm-up sky | Approved | Core | 4.19 |
| 33 | Warm-up ice | Approved | Core | 4.19 |
| 34 | Warm-up animal | Approved | Core | 4.19 |
| 35 | Warm-up food | Approved | Core | 4.19 |
| 36 | Warm-up fly | Approved | Core | 4.19 |
| 37 | Warm-up cell | Approved | Core | 4.19 |
| 38 | Warm-up results | Approved | Core | 4.20 |
| 39 | Walkthrough step 1 | Approved | Core | 4.21 |
| 40 | Walkthrough step 2 | Approved | Core | 4.21 |
| 41 | Walkthrough step 4 | Approved | Core | 4.21 |
| 42 | Walkthrough step 7 | Approved | Core | 4.21 |
| 43 | Walkthrough step 9 | Approved | Core | 4.21 |
| 44 | Tutorial done banner | Approved | Core | 4.22 |
| 45 | iPad Study | Approved | Later | 4.23 |
| 46 | iPad manual question | Approved | Later | 4.23 |
| 47 | iPad camera question | Approved | Later | 4.23 |
| 48 | Laptop Study | Approved | Later | 4.24 |
| 49 | Laptop question | Approved | Later | 4.24 |

All of these are approved (December 23, 2026).

| No. | Picture | Part | Section |
| --- | --- | --- | --- |
| 50 | Flashcard | Core | 4.25 |
| 51 | Flashcard right | Core | 4.25 |
| 52 | Flashcard from the definition | Core | 4.25 |
| 53 | Flashcard not quite | Core | 4.25 |
| 54 | Warm-up with manual | Core | 4.19 |
| 55 | Warm-up with camera | Core | 4.19 |
| 56 | Warm-up answered | Core | 4.19 |
| 57 | Walkthrough step 3 | Core | 4.21 |
| 58 | Walkthrough step 5 | Core | 4.21 |
| 59 | Walkthrough step 6 | Core | 4.21 |
| 60 | Walkthrough step 8 | Core | 4.21 |
| 61 | Camera off | Core | 4.7 |
| 62 | Camera not allowed | Core | 4.7 |
| 63 | No AirPods | Core | 4.6 |
| 64 | Right answer | Core | 4.6 |
| 65 | Wrong answer | Core | 4.6 |
| 66 | Unclear movement | Core | 4.6 |
| 67 | Whole set or missed | Core | 4.26 |
| 68 | Set finished nothing missed | Core | 4.11 |
| 69 | Study with no sets | Core | 4.1 |
| 70 | Stats with no data | Core | 4.12 |
| 71 | Paste notes | Core | 4.5 |
| 72 | Question type menu | Core | 4.4 |
| 74 | Edit set needs your help | Core | 4.4 |
| 75 | Name a folder | Core | 4.2 |
| 76 | Four answers | Core | 4.6 |
| 78 | One session tape peeled | Core | 4.13 |
| 79 | Break paused | Core | 4.15 |
| 80 | Settings answer with | Core | 4.17 |
| 81 | Settings strictness | Core | 4.17 |
| 82 | Settings multiple choice | Core | 4.17 |
| 83 | Settings voice | Core | 4.17 |
| 84 | Settings about | Core | 4.17 |
| 85 | Take a photo | Later | 4.5 |
| 86 | Say it | Later | 4.5 |
| 87 | Bus mode pop-up | Later | 4.27 |
| 88 | Settings bus mode | Later | 4.17 |
| 89 | Follow the sound playing | Later | 4.15 |
| 90 | Pick a cover | Core | 4.4 |

Numbers 73 and 77 are not used.

## 3. Shared style

Dark, sleek and very minimal, with Obsidian as the reference: mostly black, silver and gray (D-51, D-85). Dark mode only (D-89). No purple and no other cliche AI colours (D-51). English only (D-81). The warm-up scenes are the one bright part (D-134).

### 3.1 Colours

| Name | Value | Used for |
| --- | --- | --- |
| Background | #0A0A0B | Every screen, and the tab bar |
| Card | #131417 | Cards, quiet buttons, list rows, answers |
| Inner tile | #1A1B20 | Score boxes, game arrows, True and False on a card when off |
| Raised | #1C1D22 | Question type button and its menu, Add a question, sheets |
| Small button | #26282E | Round play buttons, the time field, empty folder slot |
| Selected | #2B2D34 | Chosen period, chosen result tile |
| Line | #2B2C30 | Outline of cards and list rows, empty progress bar |
| Strong line | #33353C | Outline of quiet buttons and answers, tab dividers, switch off |
| Cover line | #3A3C43 | Outline of covers and big cards, field underline |
| Row divider | #26272C | Between rows in Settings |
| Missed day | #3F424B | Missed day in the top row, skipped in a past session |
| Muted text | #A4A8B2 | Small labels, tabs that are not chosen |
| Soft text | #C9CCD2 | Body text |
| White | #FFFFFF | Titles, main numbers, progress, the tab pill |
| Silver | #E9EBEF at the top to #C3C7CF at the bottom | Main buttons, the mode in use, the option being read |
| Flat silver | #E3E5EA | Chosen filters and presets, switch on, right in Stats bars |
| Dark blue | #16235A | Icon of the current tab, tick tile on the banner (D-86, D-132) |
| Card back | #0C101E, outline #3A4A86 | Back of a card in the Study stack |
| Break glow | #1B2A6B | Behind the ring while a break runs |
| Wrong, ring | #CF5F66 | Set finished ring and its dot |
| Wrong, bars | #B5545A | Bars in Stats and One session (D-104), outline of a wrong answer |
| Wrong answer fill | #4A2226 | The answer picked, when it is wrong |
| Wrong text | #F0A9AD | Exit and Reset stats |
| Wrong text in Stats | #E79A9E | "7 wrong" and the Wrong tag |
| Skipped, ring | #6D727E | Set finished ring |
| Needs help | Text #F3C987, outline #8A6A35 | A card made from notes that needs the user |

- Main buttons are never blue. They are silver with #0A0A0B text (D-51).
- Colour always comes with an icon or a word (D-51).
- The dark blue stays #16235A (D-132).
- Each red stays as in the table, so the reds differ a little from screen to screen. That is on purpose. The same goes for the two grays for skipped.
- Right is always white or silver, never green.
- The paper colours of the flashcard are in 4.25.

### 3.2 Backgrounds

The user picks one in Settings (D-85). Dots is in the core, the other three come later. All sit on #0A0A0B, behind everything.

| Pattern | How it looks | Fade |
| --- | --- | --- |
| Dots, the default | #54575F, 2 wide, 20 apart. First dot centre at about (15, 16) | Full at the top, 50% at 38% of the height, 12% from 70% down |
| Contour lines | Thin gray contour lines. Match picture 25 | Full at the top, 55% at 36%, 14% from 68% down |
| Slashes | Eight slanted #6B7080 lines, 7 thick, in the top right. Each is 19 left of the last and fainter, from full to 12%. The whole pattern is at 38% | None |
| Waves | Thin gray wavy lines. Match picture 27 | Same as contour lines |

The exact paths for contour lines and waves are in the code of the drawings Contours and Waves.

### 3.3 Type

San Francisco, the system font (D-80). The one other font is Patrick Hand, only on the flashcard in a session (4.25). Letter spacing is a share of the text size.

| Style | Size/weight | Spacing | Example |
| --- | --- | --- | --- |
| Hero number | 88/850 | -7% | 74 on the recap card |
| Full cover name | 68/800 | -4.5% | Biology, picture 02 |
| Set name | 44/800 | -4.5% | Biology, picture 01 |
| Screen title | 40/800 | -4.5% | Settings |
| Break clock | 76/750, digits all one width | -6% | 10:00 |
| Answer | 27/720, 40/720 or 26/720, see 4.6 | -4% | Mitochondria |
| Flashcard question | 27/650 | -3% | |
| Question | 24/680, line height 1.16 | -3% | |
| Main button | 19/700 | -2% | Continue |
| Section title | 18/700 | -2% | Your sets |
| Bar title | 17/700 (18/700 in Settings pages) | 0 or -2% | New set |
| Row | 17/400 | -2% | Gesture strictness |
| Row title in a list | 17/650 | -2% | Chemistry |
| Body | 15/400 or 16/400, line height 1.4 | 0 | |
| Label | 13/500 or 13/400 | 0 | 6 of 15 done |
| Tab name | 11/500 | 0 | Stats |

The name Blyndfold is always the logo, or extra heavy italic letters (D-99). The app name may change, so keep it in one place in the code (D-52).

### 3.4 Corners and spacing

| Part | Corner |
| --- | --- |
| Buttons, cards, covers, answers, list rows | 20 (D-85) |
| Break presets, result tiles, Set finished buttons, period switch | 16 |
| One session filters | 14 |
| Period inside the switch | 12 |
| Mode switch, outer and inner | 17 and 14 |
| Pause button | 17 |
| Calendar day | 13 |
| New set | True and False 14, type button 11, type menu 18, Save 14 |
| Skip on questions | 12 |
| Flashcard in a session | 9 |
| Sheets from the bottom | 30 at the top |
| Small covers | 12 at 56, 12 at 48, 15 at 60, 10 at 40 and 36, 8 in folders |
| Recap card and Set finished card | 26 |
| Exit card | 30 |

- Side margins: 24. Question screens, New set and Settings use 20. On other phone sizes keep these margins and let the cover, card or answers grow (D-57).
- Space between stacked buttons: 10. Between rows in a list: 8, but 10 on Sets (picture 29).

### 3.5 Top row

At 50 from the top, right under the status bar, 28 high (D-93).

- Left: the logo with the mask as the o (D-109), 19 high and 100.5 wide, at (24, 54.5).
- Right, ending at 366: seven upright lines, 3 by 14 with gaps of 4, for the last 7 days with today last. White if studied, #3F424B if missed. Then 9 of space and the streak, such as "6 day streak", 14/400 in #C9CCD2.
- Shown on Study, Sets, Stats, Break and Settings. Inner pages have a back arrow and a title in its place.

### 3.6 Tab bar

From 756 to 844, so 88 high (D-49, D-86).

- Order: Settings, Sets, Study, Stats, Break. Each is 78 wide and 66 high, with a 24-point icon, a gap of 5 and the name.
- Chosen: white icon and name, with #16235A filling the icon. Not chosen: #A4A8B2, no fill.
- Dividers: 1 by 30, #33353C, starting 20 below the top of the bar.
- Pill: white, 34 by 4, 5 below the top of the bar, centred over the chosen tab. It glides in 0.5 seconds with a small overshoot. With Reduce Motion on, it jumps.
- No gray line across the top and no colour block.
- Tabs can be tapped or swiped (D-49). See 4.1 for swipes on Study.
- No tab bar on: question screens, pause, exit card, Set finished, New set, the notes screens, Your recap, welcome, warm-up and warm-up results. One session, Inside a folder and the Settings pages keep it.

### 3.7 Controls

| Control | Look |
| --- | --- |
| Main button | Silver, corner 20, 58 high, 19/700 text, a 1-point white line inside the top edge |
| Quiet button | #131417, 1-point #33353C outline, 52 high, 17/600 text in #E3E5E9 |
| Exit | A quiet button with #F0A9AD text, but 56 high |
| Back arrow | A 22 or 24 point chevron in a 44 by 44 touch area |
| Switch | 52 by 32. On: #E3E5EA with a #0A0A0B knob at the right. Off: #33353C with a #A4A8B2 knob at the left. Knob 26, moves in 0.25 seconds |
| Choice | On: #E3E5EA with #0A0A0B text. Off: #131417 with #33353C outline and #C9CCD2 text |
| Period switch | 342 by 48. Week, Month, Year, All time. Each 82 by 40, 14/600. Chosen: #2B2D34 with white text |
| Progress bar | 5 high, white on #2B2C30, changes over 0.4 seconds. In lists: 3 high in #C9CCD2 |
| Bar of pieces | One piece per question, 4 high, gaps of 4. Done #E3E5EA, current #7F8590, rest #2B2C30. Up to 30 questions. Above that it is one plain bar in the same place, like the progress bar |
| Skip | See 4.6 |

### 3.8 Touch and vibration on every screen

- Every button gives a light tap when the finger goes down. **Proposed:** it also shrinks to 97% while held and springs back in about 0.25 seconds.
- Switches, minus, plus and choices give a small tick when the value changes. **Proposed:** a firmer tick at the lowest and highest value.
- Vibration off in Settings turns all of this off.
- iPad and Mac show only the visual part (D-46).
- The phone app is portrait only (D-126).

### 3.9 Icons

- Use the SVG files in `ui-kit/icons`. The mode in use has its own filled icon: `airpods-filled`, `camera-filled`, `manual-filled`. The signpost for Replay the walkthrough is `walkthrough`.
- Simple shapes may use these SF Symbols, at the size and weight in the picture:

| Shape | SF Symbol |
| --- | --- |
| Play, pause | `play.fill`, `pause.fill` |
| Plus, minus | `plus`, `minus` |
| Tick | `checkmark` |
| Back, next, open a row, open a menu | `chevron.left`, `chevron.right`, `chevron.down` |
| Arrows in the game | `arrow.up`, `arrow.right`, `arrow.down`, `arrow.left` |
| Pencil on the cover | `pencil` |

### 3.10 Sheets from the bottom

Used by pictures 63, 66, 67 and 75. The page behind stays and is dimmed.

- #1C1D22, the full width, top corners 30, a #3A3C43 line on top, 24 inside at the sides, 28 above and 42 below.
- Title 28/750 in white. Text 16/400 in #C9CCD2. The parts are 22 apart.
- First button silver, 58 high, 19/700. Second button #131417, about 56 high, 17/650 in white.
- It slides up in 0.35 seconds (**Proposed**). With Reduce Motion on, it fades in.

### 3.11 Status bar

The real iOS status bar shows on every screen except these: Pause (28), Welcome (31), the warm-up (32 to 37, 54 to 56) and the warm-up results (38). There it is hidden.

### 3.12 Order of sets

One order is used on Sets, inside a folder, in Recent sets, on iPad and laptop, and by the arrows on Study: the set studied last comes first. Sets never studied come after, by the date they were made (**Proposed:** newest first). The pictures show sample orders.

### 3.13 Long text

**Proposed.** Nothing is ever cut off.

- Set names in big type shrink to half size at most, then go to a second line. In rows they end with three dots.
- Questions and answers shrink to 70% at most. If they still do not fit, that part scrolls.

## 4. Screens

### 4.1 Study

Pictures 01, 02, 03, 69. D-60, D-72, D-93, D-94, D-132, D-169.

**Purpose:** start studying at once, or flip through cards. The screen has three looks.

**Which look shows:** the app picks one of the three at random each time Study opens, so it feels new. The user does not switch looks, and there is no control for it. **Proposed:** a set made mostly of flashcards (more than half) always opens with the card stack.

**Same in every look:** set name, "Card 7 of 15" at the right (16/400), progress bar, then previous set, the main button and next set. Previous and next are 58 by 58. The main button is 206 by 58 at x 92, with a play triangle, and says **Continue**, or **Start** for a new set. A set whose last round is finished shows "Card 1 of 15" and **Start** (**Proposed**). A new set shows "New, 15 cards" in place of the card number. In the walkthrough it shows "Card 1 of 15", as in pictures 39 and 43.

**The arrows** go through recently used sets, in the order of 3.12, and loop around. They work the same in every look. **Proposed:** the look stays the same while the user goes through sets.

| Part | Flashcards (01) | Full cover (02) | Recent sets (03) |
| --- | --- | --- | --- |
| Top art | Card, 314 by 340 at (38, 98) | Cover, 560 by 560, from the top edge, behind the status bar | Cover, 290 by 290 at (50, 98) |
| Set name | 44/800 at (24, 502) | 68/800 at (24, 499) | 38/800 at (24, 420) |
| Buttons row | y 598 | y 608 | y 510 |
| Below | Choose a new set, 342 by 52 at y 688 | Choose a new set, 342 by 52 at y 688 | "Recent sets" and "See all" at y 600, then three tiles at y 633 |
| Swiping the art | Throws the card, next card | Next or previous set | Next or previous set |

**Open, with a default.** Tabs can be swiped too. Default: a swipe that starts on the card or cover moves it. A swipe anywhere else changes tabs.

**Flashcards look**

This stack is for flipping only. Nobody has to speak here. Studying a flashcard in a session is in 4.25.

- Front: #24262C to #141519, outline #4A4D56, 22 of space inside. Top line: the question type in white 14/600 and "Card 7 of 15" in 14/400. Middle: the question. Bottom: "Tap to flip, swipe for the next card".
- Two more cards show below it, each 15 lower and 5.5% smaller. Their text is hidden.
- Back: #0C101E. "Answer" in #B9C2E4 at the top, the answer at 38/800, "Tap to flip back" at the bottom.
- Tap: flips in 0.5 seconds.
- Drag: the card follows and tilts, up to 30 degrees. The tilt is the distance divided by 9.
- Let go past 70 points: it flies off to that side in 0.5 seconds and the next card rises. Under 70: it springs back.
- Flipping cards counts toward progress and the streak (D-132).

Words on the card, **Proposed**:

| Type | Front | Back |
| --- | --- | --- |
| Multiple choice | The question | The right answer |
| True or false | The statement, then "True or false?" | True, or False |
| This or that | The question with both answers, such as "Which is usually bigger, a bacterium or a virus?" | The right answer |
| Flashcard | The term | The definition |

**Full cover:** the cover fades into the background, from solid at half its height to clear at the bottom. Changing the set cross-fades in 0.5 seconds.

**Recent sets**

- The sets beside it show at the edges, 94% size and half as bright. Swiping more than 50 points changes the set and it snaps into place in 0.45 seconds. **Proposed:** one tick when a new cover lands.
- Tiles: 107.5 by 107, gaps of 10, a picture 89.5 by 62 and the name in 14/600. A tap makes that set the current one. They show the next three sets in the order, without the current one.

**Where buttons go:** Continue or Start opens the question screen. If a new round starts and the user missed some last time, picture 67 comes first (4.26). Choose a new set and See all open Sets.

**With no sets** (69), top to bottom: the top row, a drawing of a blank card with a plus on two dashed cards, then the words. The tab bar stays.

| Part | Look | Words |
| --- | --- | --- |
| Title | 44/750 | **Add your first set** |
| Text | 18/400 in #C9CCD2 | "Make your own, or start with one of ours." |
| Silver button | 58 high | **Create a new set**. It opens New set, and so does a tap on the card (**Proposed**) |
| Quiet button | 52 high, 17/650 | **Look at the starter sets**. It opens the Premade sets folder. **Proposed:** if the starter sets were deleted, it brings them back first |

**Sound:** none. **AirPods, camera and manual:** no difference.

### 4.2 Sets

Pictures 29 and 75. D-96, D-98, D-131.

**Purpose:** make a set, or find one.

| Part | Place and size | Words |
| --- | --- | --- |
| Title | (24, 102), 40/800 | Sets |
| Main button | 342 by 58 at y 162, with a plus | Create a new set |
| Three tiles | 107.5 by 84 at y 230, gaps of 10, icon above 14/600 text | Paste notes, Take a photo, Say it |
| Section title | (24, 335) | Folders |
| Button | 118.5 by 36 at (247, 328), corner 13, 14/650, with a plus | New folder |
| Folder cards | 166 by 108.5 at y 370, two across, gap of 10 | Name 17/700, size 13/400, such as "5 sets, 75 cards" |
| Section title | (24, 498) | Not in a folder |
| Set rows | 342 by 76, first at y 531, gaps of 10 | Name 17/650, "5 of 24 done" or "New" |

- The page scrolls between the top row and the tab bar.
- A folder card has four small squares, 32.5 each: the first three covers, then "+2" for the rest. An empty slot is #26282E.
- A set row has a 56-point cover, the name, how much is done, a 3-high bar and a chevron in #8B909C.
- "1 set" is singular. An empty folder says "0 sets, 0 cards".
- A new user has one folder, Premade sets, with the five starter sets.
- With no loose sets, "Not in a folder" is hidden, as in pictures 40 and 41.

| Control | What it does |
| --- | --- |
| Create a new set | Opens New set (4.4) with three blank cards |
| Paste notes, Take a photo (later), Say it (later) | Open their own screens (4.5), which end in New set |
| A folder | Opens 4.3 |
| A set row | Opens that set on the Study tab |
| New folder | Opens the sheet in picture 75 |

**Name a folder** (75): a sheet from the bottom (3.10) with the keyboard up. Top to bottom: the title **New folder**, a field like the name on New set (25/720, with the label **Name** below the line), the silver button **Make the folder** and the button **Cancel**. Make the folder works once there is a name. Cancel, or a swipe down, closes it and makes nothing.

**Holding down, Proposed.** These use the normal iOS menu and alert, so they need no picture.

| Hold | Menu |
| --- | --- |
| A set | Edit, Move to a folder, Delete. Edit opens picture 06. The set can also be dragged into a folder (D-131) |
| A folder | Rename, Delete. Deleting a folder keeps its sets. They move to "Not in a folder" |

Delete asks first: "Delete Biology?", "You cannot undo this.", **Delete** and **Cancel**.

**Modes and sound:** no difference, no sound.

### 4.3 Inside a folder

Picture 30. D-102, D-131. Tab bar stays, on Sets.

- Back arrow at (12, 47). No title next to it. It goes back to Sets.
- Folder name at (24, 103), 40/800. Under it the size, 16/400 in #A4A8B2, such as "5 sets, 75 cards".
- Stats card, 342 by 80 at y 193, three equal parts. Numbers 24/750, labels 13/400: **Studied** ("74 min"), **Right** ("82%"), **Questions** ("142").
- Set rows from y 293, the same as on Sets, but with gaps of 8.
- Empty folder: a box with a dashed #3A3C43 outline and "Nothing in here yet. Hold a set and drag it in." Its stats are "0 min", "0%" and "0".
- The page slides in from the right, 36 points, in 0.3 seconds.
- Tapping a set opens it on the Study tab.

### 4.4 New set and Edit set

Pictures 05, 06, 72, 74, 90. D-36, D-120, D-172, D-174. No tab bar.

**Purpose:** make a set on one simple screen: a cover, a name, then the questions. Changing a set later opens the same screen, filled in.

**Top to bottom**

| Part | Look | Words |
| --- | --- | --- |
| Bar | At y 47, 52 high. Back arrow with a 44-high touch area. Title centred, 17/700. Silver button 72 by 40, corner 14, 16/700 | **New set**, or **Edit set**. Button: **Save** |
| Cover | 104 by 104 at (20, 109), corner 20. In its bottom right corner a 32 by 32 #E3E5EA square, corner 11, with a pencil | None |
| Name | 230 by 46 at (140, 127.5). 25/720 with a 2-point #3A3C43 line. Label 12/600 below | Hint: "Name your set". Label: **Name** |
| Cards | 350 wide at x 20, the first right under the cover, gaps of 12, corner 20, 18 of space at the sides | See below |
| Add button | 350 by 56 at y 754, stays at the bottom over a fade. #1C1D22, #33353C outline, 18/650, with a plus | **Add a question** |

**A new set starts with three blank cards**, all of the type Flashcard. Everything between the bar and the add button scrolls.

**A card**

- Top line: its number (17/750), the type button (34 high, corner 11, 14/600, with a small arrow, in a 44-high touch area), and a bin at the right in a 44 by 44 area.
- Fields: 17/500 text, 38 high, with a 2-point #3A3C43 line under it. The label is 12/600 below the line. The parts are 14 apart.

| Type | Fields, by label | Hints in empty fields |
| --- | --- | --- |
| Flashcard | **Term**, **Definition** | "Type a term", "Type what it means" |
| True or false | **Statement**, then two buttons **True** and **False** | "Type something true or false" |
| This or that | **Question**, **Right answer**, **Other answer** | "Type a question", "Type the right answer", "Type the other answer" |
| Multiple choice | **Question**, **Right answer**, **Wrong answer 1**, **Wrong answer 2**, **Wrong answer 3** | "Type a question", "Type the right answer", "Type a wrong answer" |

- True and False are 46 high, 8 apart, corner 14, 16/650. The chosen one is #E3E5EA with #0A0A0B text. The other is #1A1B20 with a #33353C outline. A card changed to this type starts on True.
- **Multiple choice always asks for four answers:** one right and three wrong. When a session shows three, the app picks two of the wrong ones at random each time (**Proposed**). Nothing on the card marks this.

**Type menu** (72): a tap on the type button opens a small menu under it, 216 wide, corner 18, #1C1D22, over the page. The rows are 46 high, 16/600: **Flashcard**, **True or false**, **This or that**, **Multiple choice**. The current one is #2B2D34 with a tick. Picking one closes the menu and changes the fields. The question already typed stays.

**Cover sheet** (90): a tap on the cover opens a sheet from the bottom, #1C1D22, top corners 30, over a dimmed page. It has **Pick a cover** (24/750), a silver **Done** button (44 high) and the nine covers, three across, 14 apart: Contours, Rings, Waves, Dots, Slashes, Orbits, Horizon, Cubes, Rays. A tap puts a white ring around a cover and changes the big one at once. Done, or a swipe down, closes the sheet.

**What the controls do**

| Control | Result |
| --- | --- |
| Save | Saves the set and goes to Sets. It works once there is a name and at least one full card. Empty cards are dropped. **Proposed:** the button is dimmed until then |
| Save, with a card half filled | **Proposed:** the page scrolls to it, the line under the empty field turns #B5545A, and the save waits |
| Back | Goes to Sets. **Proposed:** what was typed is kept as a draft, and opening the screen again brings it back |
| Add a question | Adds a blank Flashcard card at the end and scrolls to it |
| Bin | Deletes the card. **Proposed:** "Card deleted" and **Undo** show at the bottom for 5 seconds |
| Holding a card | **Proposed:** drag it to a new place |

**Proposed:** the draft is kept while typing, so closing the app loses nothing.

**Cards made from notes** (74): the same screen. A line above the cards says how many there are, such as "We made 12 cards from your notes. One needs your help." A card the app is not sure about comes first. It has a #8A6A35 outline and a line at the top in #F3C987, 15 points, such as "We could not find the answer in your notes. Can you fill it in?" **Proposed:** the original words from the notes show under that line in soft text. The line and the outline go away when the card is full. A guess is never shown as certain.

**Modes and sound:** no difference, no sound. Buttons feel as in 3.8.

### 4.5 From notes to a set

Pictures 71, 85, 86. D-36, D-37, D-38. Paste notes is in the core. The photo and speaking come later.

**The whole path:** a tile on Sets, then the notes screen, then a short wait, then New set filled with the cards (74). There the user checks every card, picks a cover and a name, and taps Save. That goes to Sets. Nothing can be studied before it was checked.

**Paste notes** (71), top to bottom:

| Part | Look | Words |
| --- | --- | --- |
| Bar | The same as New set, without the button at the right | Back arrow, title **Paste notes** |
| Large text field | #131417, corner 20, 20 inside, 18-point text, line height 1.5. It fills the space | **Proposed** hint when empty: "Paste or type your notes here." |
| Small line | 15 points, centred | "You check every card before it is saved." |
| Silver button | 58 high | **Make cards**. It is off while the field is empty |

**After that, Proposed.** These states use the same screen, so they need no picture.

| State | What shows |
| --- | --- |
| Working | The button says **Making your cards**. The field is dimmed. Back stops it and keeps the text |
| Done | The New set screen opens, filled in. If lines were skipped, the line above the cards adds "2 lines were skipped." A tap on it lists them |
| Nothing found | "No cards found. Try short lines, like a word and what it means." The text stays |

**Take a photo** (85, later): the camera picture with four white corner marks, a round shutter button, and **Photos** at the left for a picture or screenshot that is already there. The words that were read then show in the Paste notes screen, where the user can fix them.

**Say it** (86, later): the words as they are heard, in large type, see the picture. The newest words are #8B909C until the app is sure. Below them moving white bars and the time, such as "0:14", 34/740. **Done, make cards** stops the microphone and makes the cards the same way as Paste notes. Only the text is kept, never the sound. If speech to text is missing on the device, the Say it tile is hidden.

iOS asks for the camera or the microphone only when the user opens that screen. If the answer is no, the screen says so and offers **Paste notes**.

### 4.6 Question screen, AirPods mode

Pictures 07, 08, 09, 63, 64, 65, 66, 76. D-48, D-106, D-110, D-111, D-113, D-116, D-130, D-164, D-167. No tab bar.

**Purpose:** show the question and its answers while the voice reads. Nothing else on screen.

**Shared layout, all three modes**

| Part | Place and size |
| --- | --- |
| Back arrow | 44 by 44 at (8, 51) |
| Logo | 19 high at (54, 63.5) |
| Mode switch | About 190 by 50, right edge at 370, y 48. #101114, 1-point #2B2C30 outline |
| Set name | (20, 113), 14/600 in #A4A8B2 |
| Question | (20, 137), 286 wide, 24/680, two lines fit |
| Pause button | 48 by 48 at (322, 115), #131417, #33353C outline, two white bars |
| Bottom row | 64 high, from y 780. Bar of pieces at the left, Skip at the right |

**Bottom row:** the bar is at y 804, from x 20 to 293. **Skip** is 14 to the right of it and ends 20 from the edge. It is 34 high, corner 12, 15/600 in white, 15 of space at the sides, #131417 with a #33353C outline. Its touch area is 44 high.

**Skip is on every question, of every type, in every mode.** It works at any time, also while the voice speaks. Two presses on the AirPods stem do the same. The next question comes at once. A skipped card stays in the set and counts as skipped. **Proposed:** no sound, only the light tap.

**Mode switch:** AirPods, Camera, Manual. The mode in use is silver, 44 high, with its icon filled black and its name next to it (13/700). The other two are 44 by 44 with a gray icon. Manual is a pointing hand with two small arrows (D-113). Switching keeps the place in the set. **Proposed:** the silver part slides to the new mode.

**Which mode opens:** AirPods if they are connected and can sense movement. Without them the app opens in Manual, and Camera is one tap away.

**Answers in AirPods mode**, from y 215 to 780, 350 wide:

| Type | Layout | Text |
| --- | --- | --- |
| Multiple choice, three answers | Three rows, 180.3 high, gaps of 12 | 27/720, 24 from the left |
| Multiple choice, four answers (76) | Four rows, 132.3 high, gaps of 12 | 27/720, 24 from the left |
| True or false | Two panels, top and bottom, 276.5 high, gap of 12 | 40/720, 24 from the left |
| This or that | Two panels, side by side, 169 by 565, gap of 12 | 26/720, 18 from the left |

Flashcards look different, see 4.25.

**States of an answer** (64 and 65)

| State | Fill | Text | Outline |
| --- | --- | --- | --- |
| Normal | #131417 | White | #33353C |
| Being read or read last (multiple choice only) | Silver | #0A0A0B | #E9EBEF |
| Picked and right | Silver | #0A0A0B | #E9EBEF |
| Picked and wrong | #4A2226 | White | #B5545A |
| Not picked, after answering | #131417 | #8B909C | #33353C |

A wrong answer never shows which one was right. The user finds it later under the tape (4.13). Right and wrong also have their own sound and vibration, so colour never works alone.

No gesture words appear on the answers (D-110). In AirPods mode there is no label for the movement either, only sound.

**The movements**

| Movement | Multiple choice | True or false | This or that | Flashcard |
| --- | --- | --- | --- | --- |
| Nod | Pick the current answer | True | Nothing | Nothing |
| Shake | Nothing | False | Nothing | Nothing |
| Lean left or right | Nothing | Nothing | Pick that side | Nothing |
| Turn right | Next answer | Nothing | Nothing | Nothing |
| Turn left | The answer before. At the first answer it stays there and reads it again | Nothing | Nothing | Nothing |
| Head down, held | Repeat | Repeat | Repeat | Repeat the card |
| Stem: one, two, three presses | Pause, skip, repeat | The same | The same | The same |

There is no way back to a question that was answered or skipped (Vince, 2026-12-24). At the first answer turn left, and at the last answer turn right, stay there and read it again.

**How it runs, Proposed timing**

1. The question is read aloud. Movements do not count yet. Taps, drags, Skip, pause and back always work.
2. **Multiple choice:** the first answer lights up and is read. Then Answer now plays. A turn right moves the light to the next answer, which is read, and Answer now plays again.
3. **True or false:** Answer now plays 1 second after the statement. **This or that:** both answers are read first, one in each ear, then Answer now plays.
4. While an answer is read, and after it, movements count. A nod picks the answer being read, or the one read last. The result comes at once and the voice stops (D-145).
5. **Right:** the Right sound and a light vibration like confetti popping. **Wrong:** the Wrong sound and a soft buzz, not too strong. The voice does not say the answer (D-41, D-46).
6. The picked answer lights up, the next piece of the bar fills in over 0.3 seconds, and the next question comes after 1.1 seconds, or when the finale at five in a row has ended (section 6).
7. Nothing for 8 seconds after Answer now: the question is read once more. Nothing again: the app pauses.

- **Got it** plays for next, previous, repeat, and an unclear movement. A clear answer goes straight to Right or Wrong.
- Any answer can be tapped at any time, also while the voice speaks (D-48). The voice stops.
- Volume is on the phone's own buttons.
- The screen stays on. It turns off only while the top of the phone is covered, as on a phone call (D-126).
- The back arrow opens the exit card (4.9). The pause button opens the pause screen (4.10).
- A missed card can come back later in the session as practice. It looks the same. It adds no piece to the bar and does not change the score.

**Unclear movement** (66): when the app is not sure what it read, Got it plays, the voice says only the answer, such as "True?", and a sheet comes up (3.10).

| Part | Words |
| --- | --- |
| Title | **Did you mean true?**, with the answer it read |
| Text | "That one was hard to read. Nod for yes, shake for no." |
| Silver button | **Yes, true**, with the same answer |
| Second button | **No, try again** |

A nod or the silver button keeps the answer. A shake or the second button cancels it, and the user can answer again. Taps and drags are never checked like this, so it does not happen in manual mode.

**No AirPods** (63): a sheet (3.10) that shows when the user picks AirPods and none are connected, or when the headphones cannot sense movement. A white AirPods icon is above the title.

| Part | Words |
| --- | --- |
| Title | **Put your AirPods in** |
| Text | "Blyndfold starts as soon as they connect. They need to sense your head, like AirPods 3 or later, AirPods Pro or AirPods Max." |
| Silver button | **Drag the head instead**. It goes to manual mode |
| Second button | **Use the camera**. It goes to camera mode |

When AirPods connect while this shows, it closes and the session goes on in AirPods mode. **Proposed:** if they connect at another moment, nothing changes by itself. If the user refuses motion access, the app goes to manual with one line: "Blyndfold cannot feel your head without motion access." (**Proposed**).

### 4.7 Question screen, camera mode

Pictures 10, 11, 12, 61, 62. D-30, D-31, D-73, D-117.

The same as 4.6, with two windows between the question and the answers, at y 211, 132 high, corner 20:

| Window | Size | What it shows |
| --- | --- | --- |
| You | 218 wide at x 20 | The real front camera, mirrored. A small dark tag says **You** at the bottom left, 12/650 |
| Head | 122 wide at x 248 | The 3D head copying the user live, like a mirror. A 28-high dark band at the bottom holds the live word, 12/650 |

**Two kinds of words.** The live word says what the head is doing now. The movement label says what the app read, and never if the answer was right.

| Movement | Live word, camera | Live word, manual | Movement label |
| --- | --- | --- | --- |
| Nothing | Looking ahead | Drag the head | None |
| Nod | Nodding | Nodding | **Yes** |
| Shake | Shaking | Shaking | **No** |
| Lean left | Leaning left | Leaning left | **Lean left** |
| Lean right | Leaning right | Leaning right | **Lean right** |
| Turn right | Turning right | Holding right | **Next** |
| Turn left | Turning left | Holding left | **Previous** |
| Head down, held | Looking down | Looking down | **Repeat** |
| Head up | Looking up | Looking up | None |

- The label shows above the head in camera and manual mode only. **Proposed:** in camera mode it sits at the top of the head window, 12/650 in white, and stays for 1 second.
- The head follows the real angles. It never plays a set movement. In the drawing it plays a loop, and a cartoon person stands in for the camera.
- Answers run from y 361 to 780: multiple choice 131.7 high each, true or false 203.5 high each, this or that 169 by 419. Same text sizes as AirPods mode.
- Video is used live on the device only. Pictures are never saved or sent.

**Camera off** (61): the camera stays off until the user taps the button here, and only then does iOS ask (D-30, D-79). It shows the first time the user picks Camera, and whenever the camera is not running yet. One card takes the place of the two windows: #131417, corner 20, "Your camera is off. Nothing is saved or sent." (16/400) and the silver button **Turn on the camera** (46 high, 16/700). The answers move down a little, see the picture. They can still be tapped, and Skip works. The 8 seconds do not run.

**Camera not allowed** (62): when the user says no, the app goes straight to manual mode. If the user then picks Camera again, the same kind of card says "Blyndfold cannot use the camera. You can allow it in Settings, or drag the head instead." with the silver button **Open Settings**. With no camera on the device, the Camera button in the switch is hidden (**Proposed**).

### 4.8 Question screen, manual mode

Pictures 13, 14, 15. D-39, D-54, D-111, D-114, D-116.

- Answers take 160 in total, from y 215, with 19/720 text, 18 from the left and gaps of 8. Three answers: 48 high each. True or false: 76 high each. This or that: 171 by 160 each. Four answers: **Proposed,** 34 high each with gaps of 8, in the same space.
- Words above the head at y 397, 21/700, centred. At rest: **Drag the head** in #A4A8B2. While dragging they turn white and show the live word from 4.7. After letting go they show the movement label for 1 second (**Proposed**).
- The head is 360 by 360 at (15, 427) and fades out at the shoulders. See 5.4.
- Small arrows with labels, 13/600, 82 wide, at y 531 on both sides of the head. They fade out in 0.2 seconds while dragging.

| Type | Left | Right | Bottom, y 756 |
| --- | --- | --- | --- |
| Multiple choice | Previous | Next | Nod to pick |
| True or false | Shake | Shake | Nod for true |
| This or that | Lean left | Lean right | None |

**Touch:** drag anywhere on the head area, from y 393 down to the bottom row.

| Drag | Result |
| --- | --- |
| Down and back, quick | Nod |
| Down and hold for half a second | Repeat, in every type except flashcards, which show no head (**Proposed**) |
| Sideways in multiple choice | Turn: next or previous |
| Sideways in true or false | Left and right makes a shake. A short drag to one side only shows the hint below. Left and held does nothing |
| Sideways in this or that | Lean to that side. |

- In true or false, a short drag to one side only shows "Go left and right to shake" for 1.6 seconds. It is not an answer.
- The app reads where the finger is, never the wobble of the head. Letting go never answers by itself.
- When let go, the head springs back to the middle and wobbles a little.
- **Proposed:** a soft tick when the finger passes the point where a movement counts.
- Vibration and sound for right and wrong are the same as 4.6.

### 4.9 Exit card

Picture 16. D-108.

- The session is paused behind the card: voice, camera and microphone stop.
- The question blurs (14 points) and darkens. The card fades in over 0.2 seconds, rises 14 points and grows from 97% in 0.35 seconds.
- Card: 342 by 394.5 at (24, 225), corner 30, #1C1D22 to #121316, outline #3A3C43.
- Set cover, 60 by 60, with the set name (18/700) and "Question 7 of 15" (15/400).
- **Are you sure you want to exit?** 28/750.
- **Your place is saved, so you can continue later.** 16/400. In a round made of picked cards it says **Your answers are saved.** (**Proposed**)
- **Keep studying**, silver, 58 high. It closes the card, and the question is read again (**Proposed**).
- **Exit**, 56 high, 17/600 in #F0A9AD. It goes to Study.

Same in all three modes.

### 4.10 Pause

Picture 28. D-65, D-130. Fades in over 0.25 seconds and covers everything. Status bar hidden.

- Background #08090C. The set's cover fills the top 557 points at 80% and fades out.
- **Paused** at (24, 512), 72/800.
- "Biology, question 7 of 15" at (24, 595), 18/400 in #C9CCD2.
- The bar of pieces, 342 wide, at y 642.
- **Keep going**, silver with a play triangle, 342 by 62 at y 672, 20/700.
- **Exit**, 56 high, 17/600 in #F0A9AD, at y 744. It goes straight to Study, with no second question.
- Everything stops: voice, camera and microphone.
- Ways to pause: the pause button, one press on the AirPods stem, taking out an AirPod, leaving the app, a phone call, or no answer twice. See `engineering-spec.md` for the rules.
- Keep going has no countdown (D-65). **Proposed:** it reads the question again from the start.
- Sounds: Pause when it stops, Play again when it goes on. No sound when the app is left.
- Same in all three modes.

### 4.11 Set finished

Pictures 17 and 68. D-121. This is the results page for a normal set. No tab bar.

- Bar: back arrow at (16, 49), title **Set finished**, 17/700. Back goes to Study.
- Card: 342 by 589 at (24, 109), corner 26, #101116, outline #3A3C43. The set's cover fades out behind the top 410 points.
- Set name at (45, 134), 32/800. Logo, 17 high, at the top right.
- Ring: 272 across on the outside, in a 290 by 290 box at (50, 196). The line is about 27.5 thick with small gaps. Right white, wrong #CF5F66, skipped #6D727E, clockwise from the top in that order.
- In the ring: **80%**, 78/800, and "12 of 15 right", 17/550.
- Three tiles, 94.5 by 68 at y 516, corner 16: **Right**, **Wrong**, **Skipped**, with the number above and a small colour square.
- Two facts at y 631, side by side: **Best run** "7 in a row" and **Streak** "6 days" ("1 day" for one).
- One line of buttons at y 756, 48 high, corner 16: **Study 3 missed** (silver, 136.5 wide), **See answers** (105), **Done** (84).

**The numbers:** only the first try of each card counts. Missed means wrong and skipped together. The percentage is right out of all.

**Nothing missed** (68): the ring is all white, "100%" and "15 of 15 right", Wrong and Skipped are 0. The silver button says **Study again** and starts the whole set again. The rest is the same.

**Touch:** tapping a tile makes its part of the ring thicker and the others 28% bright, in 0.25 seconds. The middle then shows its number and "wrong out of 15". Tapping again shows everything. A tile with 0 does nothing (**Proposed**).

**Motion:** the ring draws itself from the top. **Proposed:** in 0.8 seconds, with the percentage counting up.

**Sound:** Set finished, once.

**Where buttons go:** Study missed starts a round with only the wrong and skipped questions. See answers opens One session. Done goes to Study.

**In pocket mode** the voice also says "12 of 15 right. Nod to go again." and waits 8 seconds for a nod (**Proposed**). Set finished stays after that.

### 4.12 Stats

Pictures 18 and 70. D-59, D-101, D-104. One long scroll. 64 between the parts, 32 between sets, 14 between sessions. Content fades out in the last 18 points under the top row.

| Part | Details |
| --- | --- |
| Title | **Stats** at (24, 102) |
| Today card | 166 by 156 at (24, 168). "14", 56/800, and **min today**, 15/600. Seven thin bars, 5 wide and up to 34 high, with day letters. Today is white, other days #6D727E, missed days #33353C and 3 high |
| Streak card | 166 by 156 at (200, 168). "6" and **day streak**. At the bottom **Best streak** and "7 days" |
| Calendar | Month name at y 388, and "19 days studied". Day letters S M T W T F S, starting on the first day of the week set on the phone. Squares 43.5, gaps of 6, corner 13, 14/650. This month only. There is no way to other months |
| Calendar legend | **Less**, four small squares, **More**. At the right the chosen day, such as "Tue, Dec 22" and "14 min" |
| Top sets | Title at y 810, with a key: Right and Wrong. Then the period switch, Week by default |
| Each top set | Cover 60 by 60. Name 17/700. "46 questions, 24 min". A 7-high bar split into right (#E3E5EA) and wrong (#B5545A) with a gap of 3. "39 right" and "7 wrong" below |
| Last sessions | Title at y 1450 and **See all**. Rows 342 by 66 with a 48 cover, name, "Today, 8:12 AM", "5 of 6" and "4 min" |
| Buttons | **Study the 26 I missed**, silver with a play triangle, 58 high at y 1783. **See your recap**, quiet, 52 high at y 1855 (later) |

Calendar colours: none #131417, then #6D727E, #A9AEB9 and #E3E5EA, from 1, 9 and 13 minutes up (**Proposed** steps). Days to come have gray numbers and cannot be tapped.

**Touch:** a tap on a day puts a white ring around it and shows its minutes. A day with none says "No studying". The period switch changes the numbers, and bars change over 0.4 seconds. Sets are ranked by time.

**Where buttons go**

- A session opens One session.
- Study the ones I missed starts those cards. Missed means wrong and skipped, in the chosen period. With nothing missed, the button is hidden (**Proposed**).
- See all opens a plain page with a back arrow, the title **All sessions**, and the same rows for every session, newest first (**Proposed**, no picture needed).

**No data yet** (70): this replaces the whole page below the top row until the first set is finished. Top to bottom: a drawing of seven bars with dashed outlines, then the words. The tab bar stays.

| Part | Look | Words |
| --- | --- | --- |
| Title | 44/750 | **Nothing here yet** |
| Text | 18/400 in #C9CCD2 | "Finish one set and your time, streak and best subjects show up here." |
| Silver button | 58 high | **Start studying**. It goes to Study |

### 4.13 One session

Pictures 19 and 78. D-42, D-68, D-105. Tab bar stays, on Stats.

- Bar: back arrow to Stats, and the time as the title, such as "Today, 8:00 AM".
- Cover 84 by 84 at (24, 105). Set name 34/800. "6 of 8 right, 4 min", 15/400.
- Bar, 7 high: right #E3E5EA, wrong #B5545A, skipped #3F424B.
- Filters at y 232, 44 high: **All 8**, **Wrong 1**, **Skipped 1**, **Looked at 1**.
- Question cards from y 294, gaps of 8: the question 16/600, a tag at the right (**Right**, **Wrong**, **Skipped**, or **Right, looked at**), and the answer 16/700 under tape.
- Tape: 128 by 24 silver duct tape with a woven texture, a shine and torn ends.
- The list scrolls. The silver button stays at y 682.

| Filter | Button for one card | Button for more, **Proposed** |
| --- | --- | --- |
| All | Study all 8 again | Study all 8 again |
| Wrong | Study the wrong one | Study the 2 wrong ones |
| Skipped | Study the skipped one | Study the 2 skipped ones |
| Looked at | Study the one I looked at | Study the 2 I looked at |

A filter with no cards says "Nothing here." and the silver button is hidden (**Proposed**).

**Touch:** a tap peels the tape off in 0.4 seconds, from right to left, and the answer shows (78). Another tap puts it back. Peeling marks the card as looked at. **Proposed:** a light crackling vibration while it peels. The screen reader says "Peel to see the answer" or "Cover the answer".

### 4.14 Your recap

Picture 20. D-103. Later. Full screen, no tab bar. There is no tap-through story. Do not build one.

- Bar: back arrow to Stats, title **Your recap**.
- Period switch at y 105.
- Card: 342 by 472 at (24, 178), corner 26, 22 inside at the sides, #101116. The chosen cover fills the top and fades out.
- "74", 88/850, and under it **minutes of studying**, 16/600.
- Left: **Top sets**, five names with numbers 1 to 5, 16/700. Right: **Top set**, the name 27/800, "24 min" and "46 questions".
- Under a thin line: **Streak** "6 days", **Right** "82%", and the logo, 21 high.
- Six covers to pick the card's picture, 46 by 46 at y 676: Contours, Rings, Waves, Dots, Slashes, Orbits. The chosen one has a white ring.
- **Share**, silver, 58 high at y 748. It opens the iPhone share sheet with a picture of the card only.

### 4.15 Break

Pictures 21, 22, 79, 89. D-50, D-77, D-118, D-125. The timer is in the core. The game comes later.

**Timer, before it starts**

- Title **Break**. Ring 274 across on the outside, in a 292 by 292 box centred at (195, 312). The line is 10 thick, white on #1D1E22.
- In the ring: "10:00", 76/750, and **minutes**, 16/500.
- One row at y 482, 50 high: minus, **5**, **10**, **15**, **20**, plus. Starts at 10. Minus and plus change it by 2:30, from 5 to 30.
- **Start break**, silver, 58 high at y 556.
- There is no blue glow yet.

**While it runs** (22)

- A dark blue glow, #1B2A6B, fades in behind the ring in 1 second.
- The ring burns away clockwise from the top, smoothly, like a fuse. A small glowing spark sits at the burning end. It takes the real length of the break.
- Under the clock: "left of 10 min".
- **Pause** (silver, 240 by 58) and **+ 2:30** (quiet, 92 by 58). **End break** (quiet, 50 high at y 564) goes back to the first state. The total cannot pass 30 minutes.

**Paused** (79): the clock stops, the words under it say **Paused**, the spark goes out, and Pause becomes **Keep going**. The rest stays.

**When it ends:** the text under the clock says "Break is over" and "Back to Biology" takes the place of the buttons. A sound plays (**Open**, default: Set finished). After 1.5 seconds the app slides back to Study without asking. If the app is closed or the phone is locked, a notification says "Break is over. Back to Biology.", and the app opens on Study (**Proposed**). iOS asks for notifications at the first Start break.

**Open, with a default:** other colours for the break look. Default: only the dark blue.

**Follow the sound**, reached by scrolling down, 342 by 517 at y 638:

- **Follow the sound**, 26/750. "Hear where the sound comes from, then move your head that way. Each round adds one more."
- Four arrow tiles, 54 by 54, for above, right, below and left. The round number shows in the middle while playing.
- Boxes **Score** and **Best**, 145 by 70, numbers 24/750.
- **Play**, silver, 54 high.

While playing (89): the arrow for each cue lights up #E3E5EA, the round number is in the middle, the score counts up, and Play says **Stop**. Before the first round the app plays and names each direction: left, right, above, below. Above rises in pitch and below falls. At the end the current and best score show, and the button says **Play** again. Speeds and the end rule are in `engineering-spec.md`.

**Proposed:** the game works the same in every mode, with a drag in manual mode and with the arrow keys.

### 4.16 Settings

Picture 23. D-115, D-119, D-127. Grouped rows like the iPhone Settings app.

Groups are 350 wide at x 20, 26 apart. Group names are 14/600 in #A4A8B2. Rows are 54 high with a 32-point gray icon tile (corner 9), the name 17/400, the value 16/400 in #A4A8B2 and a chevron.

| Group | Row | Value in the picture | Part |
| --- | --- | --- | --- |
| Studying | Answer with | AirPods | Core |
| | Bus mode | Automatic | Later |
| | Gesture strictness | Normal | Core |
| | Multiple choice | 3 answers | Core |
| | Redo the warm-up | | Core |
| | Replay the walkthrough | | Core |
| Sound and feel | Sounds | Felt | Core |
| | Voice | Zoey | Core |
| | Voice speed | Normal | Core |
| | Vibration | Switch, on | Core |
| Reminder | Daily reminder | Switch, on | Later |
| | Time | 5:00 PM | Later |
| Look | Background | Dots | Later |
| Blyndfold | About | | Core |
| | Reset stats, in #F0A9AD | | Core |

Under Reminder: "Only on days you have not studied yet."

The time field may be the normal iOS time picker, with its own look and "5:00 PM".

A row slides to its own page and back, 36 points in 0.3 seconds.

### 4.17 Settings pages

Pictures 24, 80, 81, 82, 83, 84, 88. All pages use the style of picture 24. The tab bar stays.

Bar: back arrow at (16, 49), the title 18/700, centred. Choices are 58 high with a name, a small line under it (14/400) and a white check mark on the chosen one.

| Page | Choices and the line under each | Note below |
| --- | --- | --- |
| Answer with (80) | AirPods: Move your head. Camera: Your phone watches your head. Manual: Drag the head on the screen | You can also switch while you study. |
| Bus mode (88, later) | Automatic: Turns on when you are in a vehicle. On. Off | Bus mode ignores bumps and turns of the road. Nod or shake twice to answer. Cards you say out loud are left out. |
| Gesture strictness (81) | Relaxed: Small movements count. Normal. Strict: Only big, clear movements count | |
| Multiple choice (82) | 3 answers. 4 answers | |
| Sounds (24) | Felt: Warm and soft. Glass: Clear and bright. Drop: Round and playful | |
| Voice (83) | Zoey, Toby, Easton. Then the Apple voices on the device, such as Samantha: American, Daniel: British, Karen: Australian | Zoey, Toby and Easton come with Blyndfold. The others are already on this iPhone. |
| Voice speed | Slow. Normal. Fast | |
| Background (later) | Dots, Contour lines, Slashes, Waves, each with a 40-point picture | |

Until Glass and Drop are built, the Sounds page shows only Tap to listen.

- **Sounds** also has **Tap to listen**: Answer now (Your turn to move), Got it (Your movement was read), Right, Wrong, Pause, Play again, Bus mode on, Bus mode off, Wake up (When your head stays down), Set finished. Each has a round play button, 34 wide. Choosing a style plays Right in that style. The two bus sounds and Wake up show only when those features are built.
- **Voice** and **Voice speed** have a silver **Hear it** button, 56 high. It reads "What is the powerhouse of the cell?"

| Page | Title | Text | Button |
| --- | --- | --- | --- |
| Replay the walkthrough | See how it all works | A spotlight shows you how to make a set, study it and use the starter sets. You can skip it at any time. | Start the walkthrough |
| Redo the warm-up | Six easy questions | Blyndfold learns how you nod, shake, turn and lean your head. It takes about a minute. | Start the warm-up |
| Reset stats | Start over? | This clears your streak, study time, past sessions and your place in each set. Your sets stay. You cannot undo it. | Reset stats, in #F0A9AD on #2A1517 with a #6B3338 outline |
| About (84) | Blyndfold | Close your eyes. Use your head. Made by Vince Ong. Pictures and sound are never saved. A few numbers about how you move stay on this device. | None |

Reset stats also ends every open round (Vince, 2026-12-24). **Proposed:** it keeps the sets, the settings and the head data.

These titles are 28/750 and the text 16/400, in one card. The words "Pictures and sound are never saved. A few numbers about how you move stay on this device." are the app's privacy words. Use them exactly like this wherever privacy comes up.

### 4.18 Welcome

Picture 31. D-123, D-127. Shows at every launch. Status bar hidden.

- The logo, 275 by 52, in the middle, on the user's background. No tagline.
- Near the bottom, centred at y 770: **Best experienced with AirPods in**, 17/500 in #C9CCD2.
- It shows for about 3 seconds in total. **Proposed:** both fade in and grow from 94% over 0.6 seconds, hold, then fade out in the last 0.4 seconds.
- New users go to the warm-up. Returning users go to Study.
- No buttons, no sound, no difference between modes.

### 4.19 Warm-up, six scenes

Pictures 32 to 37, 54, 55, 56. D-24, D-82, D-133, D-134, D-135, D-142, D-146, D-151. Status bar hidden.

**Purpose:** teach every head movement with questions anyone can answer. Bright, full screen, like a film. The scenes get later in the day until the last one is dark.

**Same in every scene**

| Part | Place and size |
| --- | --- |
| Logo | 20 high at (20, 66) |
| Mode switch | Right edge at 374, y 52, 48 high, corner 18, dark glass with blur |
| Question | (24, 124), 342 wide, 44/800, line height 1.02, soft shadow |
| Answer words | 129 by 104 on each side at y 636. Word 36/780, movement below it 15/600 |
| Head circle | 112 across at (139, 632), dark glass with a thin white line |
| Hint line | y 764, 16/650, centred |
| Bar | Six pieces at y 806, from x 24 to 293, 4 high, gaps of 5. Done white, current 62% white, rest 28% white |
| Skip | Right of the bar, ending 20 from the edge. The same size as on a question (4.6), but in dark glass with a thin white line |
| Option buttons (scenes 5 and 6) | y 554, 54 high, gaps of 8, corner 18, 17/720. The one in view is white with black text. The rest are dark glass |

**Skip** is always there. It leaves the whole warm-up and goes to the walkthrough.

| No. | Question | Left word | Right word | Hint | Right answer | Scene |
| --- | --- | --- | --- | --- | --- | --- |
| 1 | Is the sky blue? | Yes, Nod | No, Shake | Nod for yes, shake for no | Yes | Blue sky, clouds drifting very slowly, three birds far away |
| 2 | Is ice hot? | Yes, Nod | No, Shake | Nod for yes, shake for no | No | Three ice blocks on snow, a little snow falling |
| 3 | Which one is an animal? | Chair, Lean left | Dog, Lean right | Lean toward your answer | Dog | Sunny room, dust floating in the light |
| 4 | Which one can you eat? | Apple, Lean left | Shoe, Lean right | Lean toward your answer | Apple | Wooden table, a leaf falling now and then |
| 5 | Which one can fly? | Back, Turn left | Next, Turn right | See below | Bird | A hill at sunset. Options: Table, Bird, Rock |
| 6 | What is the powerhouse of the cell? | Back, Turn left | Next, Turn right | See below | Mitochondria | Inside a cell. Options: Nucleus, Mitochondria, Ribosome |

In scenes 5 and 6 the hint changes in turn: "Turn right for the next one", "Turn left to go back", "Look down to hear it again", "Nod to pick it". Each lasts 2.3 seconds. They start on the first option. Back is 40% bright at the first option, and Next at the last. The user may pick at any time (**Proposed**).

**Pictures:** `ui-kit/scenes`: cloud, ice, room, orchard, hill, gull, cell. Each fills the screen except gull, which is the bird. The hill and cell pictures are three screens side by side. A phone picture needs at least 1170 by 2532 pixels per screen to look sharp. Ice, room and orchard have less than that now, see 9.3. On iPad and laptop the picture fills the screen and the sides or the top are cropped. Never stretch a picture out of shape.

**Motion**

- One small movement per scene, never busy.
- Scenes 5 and 6: the view slides 390 per option in 0.9 seconds.
- The bird: `gull.webp`, 24 frames in a 6 by 4 grid, one loop in 1.4 seconds. 420 by 336 at (360, 190) of the wide picture. It also hovers gently over 6 seconds.
- Between scenes: a cross-fade in 0.9 seconds. The old scene grows to 116% in 1.1 seconds. The old question slides up 14 and fades, the new one comes up from below, in 0.55 seconds.
- The head circle shows the movement again and again, until a finger is on it.
- After scene 6 the words fade in 0.4 seconds, and the view flies into the black gap inside the mitochondria in 1.7 seconds until the screen is black. A wrong answer first slides to the mitochondria.

**When answered** (56): the picked word grows to 114% and the other fades to 35%. A picked wrong option turns #B5545A. The hint line says **Right** or **Not that one**. The next scene comes after 1.25 seconds.

**Touch:** tapping the words or the option buttons always works. In scenes 3 and 4 the left and right half of the picture, from y 300 to 630, can be tapped too. In scenes 5 and 6 the words Back and Next move the view, and an option button picks it.

**Modes**

| Mode | What changes |
| --- | --- |
| AirPods (32 to 37) | The circle shows the movement to make |
| Camera (55) | The head copies the user. A small picture of the user, 84 by 84, corner 28, at (290, 196) |
| Manual (54) | The circle is 134 across and is the head you drag. Hints: "Drag the head to nod or shake", "Drag the head to lean", "Drag sideways to look, down to pick" |

Without AirPods the warm-up opens in manual mode. Camera is one tap away. The first time, the card from picture 61 shows over the scene with its button (**Proposed**).

**Different from a normal question, Proposed:** unclear movements are not checked, no card comes back, and after 8 seconds of nothing the hint is spoken again. It never pauses for that.

**Sound:** a quiet background for each scene, far below the voice and chimes, fading from scene to scene: birds, wind, a still room, leaves, crickets, a low hum. **Proposed:** they are made in code, because there are no files for them. The code of the drawings Warm1 to Warm6 is the reference. Right and wrong use the app's own Right and Wrong sounds (**Proposed**). The hints are also spoken (**Proposed**, D-24).

**Head data:** while the user answers, the app quietly learns how they move. Nothing on screen says so.

### 4.20 Warm-up results

Picture 38. D-135, D-142. Status bar hidden.

- It comes out of the black in 1.5 seconds, fading in and settling from 114% size. Normal dark look on #050506.
- The biology picture (`scenes/bio`), 390 by 550, at the top, fading out downward. Logo, 20 high, at (24, 62).
- **Warm-up done** on two lines, 62/800.
- Two rows with thin lines: **Right** "6 of 6" and **Average answer** "1.8 sec". Labels 17/400, numbers 26/750. They count the real answers.
- **Show me around**, silver, 60 high. It starts the walkthrough.
- **Do it again**, quiet, 52 high. It starts the warm-up again.

### 4.21 Walkthrough

Pictures 39 to 43 and 57 to 60. D-124, D-136, D-158. Nine short steps over the real screens, through all five tabs.

- It only shows where to make a set. The user does not make one here.
- The user taps the real button each time. There is no Next button. **Skip** is on every step and goes to Study.
- Text and a spotlight on the one thing to press (D-175). No arrow and no voice.
- Everything else is slightly blurred, by 2.2 points, and dimmed with #06070C at 42%. The screen behind must still be easy to recognise.
- **Spotlight:** the button to press stays sharp and is 5% brighter, with a 1.5-point white line around it (80% white) and a soft white glow: 26 blur and 5 spread at 26%, and 80 blur and 22 spread at 12%. The glow breathes gently, to about two thirds and back, every 2.2 seconds. Nothing else can be tapped, except Skip.
- Card: 350 wide at x 20, corner 24, #17181C, outline #34363E. Title 21/720, text 16/400, "1 of 9" 14/400 at the bottom left, **Skip** 15/600 at the bottom right in a 44-high area.
- The card is 26 from the button, above or below it. With Reduce Motion on, the glow stays still.
- From step to step the spotlight glides in 0.5 seconds, and the screen behind cross-fades in 0.35 seconds.

| Step | Picture | Screen | Title | Text | Tap |
| --- | --- | --- | --- | --- | --- |
| 1 | 39 | Study | This is Study | Your set waits here, ready to play. Now tap Sets. | Sets tab |
| 2 | 40 | Sets | Make your own | Tap here to start a new set. | Create a new set, and only that |
| 3 | 57 | New set | This is where you make one | Pick a cover, name it and add questions. Tap back when you are ready. | Back arrow |
| 4 | 41 | Sets | Or use a ready-made one | Tap the folder to see five starter sets. | Premade sets |
| 5 | 58 | Inside the folder | Pick any of them to study | Now tap Stats. | Stats tab |
| 6 | 59 | Stats | See how you are doing | Your streak, your time and your top sets. Now tap Break. | Break tab |
| 7 | 42 | Break | Rest, or play a quick game | When the time is up it takes you back to Study. Now tap Settings. | Settings tab |
| 8 | 60 | Settings | Change how it feels | Sounds, voice and how you answer. Now tap Study. | Study tab |
| 9 | 43 | Study | Try your first set | See below | Start |

The text of step 9 fits the mode. The first one is in picture 43. The other is **Proposed**.

| Mode | Text of step 9 |
| --- | --- |
| AirPods or camera | Biology, 5 quick questions. Press Start to begin. |
| Manual | Biology, 5 quick questions. Press Start, then drag the head to answer. |

- **Step 3** sits over New set with its three blank cards. Back goes to Sets at once.
- **Step 7:** until the game is built, the title is **Take a rest** (**Proposed**).
- **Proposed:** in steps 1 and 9 Study always shows the card stack, as in the pictures.
- The screens behind show a new user: "0 day streak", no days studied, card 1 of 15, all sets new, and only the Premade sets folder. **Proposed:** step 6 shows Stats with example numbers, as in picture 59, so there is something to see. They are gone after the walkthrough.
- Step 9 opens the Biology starter set with its first five questions. The bar has five pieces and the exit card says "Question 1 of 5" (**Proposed**). Then Set finished comes with the banner. After that Study shows card 6 of 15, and the other ten wait under **Continue**.
- Settings can replay the walkthrough (4.17). **Proposed:** the replay uses the same built-in example, so changed or deleted sets cannot break it. Step 9 then ends on Study without starting a round.

### 4.22 Tutorial done banner

Picture 44. D-137. Shown once, over Set finished, after the first five Biology questions of the walkthrough. If the walkthrough was skipped, it does not show.

- Silver, 366 by 67 at (12, 52), corner 24. A #16235A tile, 40 by 40, corner 14, with a white tick.
- **Tutorial done**, 17/750 in #0A0A0B. **You are on your own now. Have fun.** 15/400 in #2B2D34.
- It slides down in 0.7 seconds, after half a second. It leaves by itself after about 4 seconds, or when swiped up.
- Behind it is the real result of the first round, out of 5, such as "4 of 5 right" and **Study 1 missed**.

### 4.23 iPad

Pictures 45, 46, 47. D-126, D-129, D-168. The full layout comes later. Always upright, never landscape. Tabs stay at the bottom. Drawn on an 820 by 1180 screen.

**Until then, Proposed:** the iPad shows the phone layout in the middle, no wider than 520, on the same background. Nothing is cut off. Study then uses only the full cover look (02), except in walkthrough steps 1 and 9, which show the card stack.

**Study** (45)

- There is only this one look. No card stack, and no random looks.
- Side margins 40. Logo 26 high at the top left, streak at the top right in 16-point text.
- A large cover, corner 32, fills the space. On it: the set name 84/800, the card number 19/400, and a 6-high progress bar.
- Previous and next set, 68 by 66. **Continue**, 66 high, 22/700.
- All sets in two columns, also the ones in folders, 96 high, corner 22, gaps of 12: cover 70 by 70, name 20/680, "6 of 15 done" 15/400, a 4-high bar. The current set has a #C9CCD2 outline. The last place is **Create a new set**. With more sets the list scrolls (**Proposed**).
- Tab bar 98 high, icons 28, names 13/500, pill 38 by 4, no dividers.

**Questions** (46 and 47)

- Side margins 40. Set name 18/600. Question 40/720. Pause button 56 by 56.
- Answers: 30/720 for multiple choice, 42/720 for the others, 30 from the left, gaps of 14.
- Manual: the head sits in a card under the answers, 540 high, corner 30, with the head 470 wide, the words above it 28/700 and the arrows 16/600.
- Camera: two windows above the answers, 380 high, gap of 14, corner 28. The user's is wider (1.35 to 1). Tags are 32 high, 15/650. The head's tag sits at the bottom left.
- AirPods: only the question and the answers.
- Bottom row: bar of pieces 5 high, gaps of 6, then Skip 18 to the right of it, the same size as on the phone.
- The exit card is 400 wide in the middle and has no cover or question number. Pause keeps its content no wider than 520.

No vibration on iPad (D-46). The other screens follow the phone design with more room (**Proposed**).

### 4.24 Laptop

Pictures 48 and 49. D-128, D-168. The full layout comes later. Drawn in a 1280 by 800 window, with a 38-high title bar that says Blyndfold.

**Until then, Proposed:** the same as iPad, the phone layout in the middle, no wider than 520.

**Tabs:** a strip on the left, 96 wide, with a #222328 line on its right. Each tab is 76 high, icon 27, name 12/500. A white pill, 4 by 34, stands on the line next to the current tab and glides up and down in 0.5 seconds.

**Study** (48)

- There is only this one look. No card stack, and no random looks.
- Left: the current set on a large cover, corner 30, with the name 72/800 and the card number 18/400. Under it previous, **Continue** and next, 62 high.
- Right: **Your sets**, 26/750, with "5 sets". One row per set, up to 104 high, cover 68. Then **Create a new set**, 56 high. With more sets the list scrolls (**Proposed**).
- 40 between the two sides.

**Questions** (49)

- No tab strip. Side margins 32. Logo 25 high.
- Left: set name 17/600, pause button, question 38/720, answers with the same text sizes as iPad.
- Right, 500 wide, 28 from the left side. Manual: the head, 450 wide, in a card with the words 26/700 above it. Camera: the user's window above the head's window, 14 apart.
- AirPods: the right side is gone, and the question uses the full width.
- Bottom row over the full width, with Skip 18 to the right of the bar.

**Keys** (D-03). They work in manual mode, also on an iPad with a keyboard.

| Key | Multiple choice | True or false | This or that | Flashcard |
| --- | --- | --- | --- | --- |
| Right arrow | Next answer | False | Right side | Nothing |
| Left arrow | The answer before | False | Left side | Nothing |
| Down arrow | Pick | True | Nothing | Nothing |
| Up arrow | Repeat | Repeat | Repeat | Repeat |
| Space | Pause | Pause | Pause | Pause |
| S | Skip | Skip | Skip | Skip |

One press of an arrow is the whole movement, so in true or false one press of left or right is a full shake.

### 4.25 Flashcard in a session

Pictures 50, 51, 52, 53. D-161, D-162, D-164, D-166. This is a question type. It can be mixed with the others in one set. The flipping stack on Study is in 4.1.

**Purpose:** the app shows and reads one side of a card, and the user says the other side out loud, in their own words.

The top, the mode switch, the pause button and the bottom row are the same as in 4.6. The rest is the same in all three modes: no head and no camera window.

**Which side first:** picked at random, the term or the definition.

**Top to bottom**

| Part | Place and look | Words |
| --- | --- | --- |
| Question | (20, 137), 24/680 | "Say what it means, in your own words." With the definition first (52): "Say the term out loud." |
| Card | 350 by 216 at about (20, 277.5), corner 9, tilted 1.2 degrees to the left | The term, or the definition |
| Listening | Eight white bars, 5 wide, gaps of 5, up to 44 high, moving up and down, centred at about y 598 | None |
| Heard words | 22 points, centred, no wider than 330, from y 642 | "Listening" in #A4A8B2, 500, until the user speaks. Then the words as they are heard |

**The card**

| Part | Value |
| --- | --- |
| Paper | #F7F6F1, with a soft shadow below |
| Red line | #E0888C, 1.5 thick, 44 from the top |
| Blue lines | #C3D0E6, 1 thick, at 78, 112, 146 and 180 from the top, so every 34 |
| Two cards behind | #D9D8D2, turned 1.3 degrees to the right and 3 lower. #B5B4AE, turned 3.2 degrees to the right and 4 lower |
| Font | Patrick Hand, #17181C. The file is `ui-kit/fonts/PatrickHand-Regular.ttf`, bundled with the app |
| Term | 54 points, centred, standing on the second blue line (112 from the top) |
| Definition | 27 points, line height 34, from the left, 20 inside. It starts under the red line and sits on the blue lines |

A long term shrinks to fit one line. A long definition shrinks to 20 points at most, then scrolls (**Proposed**).

**The states**

| State | What shows | Sound and motion |
| --- | --- | --- |
| Reading | The card. The listening bars are still | The voice reads the side that shows. 1 second later Answer now plays |
| Listening (50, 52) | Moving bars and "Listening". Heard words appear one by one. Words that match the card turn white and bold (720). The others are #A4A8B2 | The microphone is on |
| Right (51) | A tick and **Right**, 26/740 in white. The heard words stay. The card flips to the other side | The Right sound and its vibration. The card flips in 0.55 seconds and the voice reads the answer. Then the next question comes |
| Not quite (53) | **Not quite**, 26/740 in #F0A9AD. The heard words stay. The card does not flip | The Wrong sound and its soft buzz. The voice does not say the answer |

- The match is loose. Key words or similar words are enough. The rule is in `engineering-spec.md`.
- **A tap flips the card**, in 0.55 seconds. **Proposed:** a tap before speaking also closes the microphone. The card then counts as skipped, and the next one comes after 3 seconds.
- **After Not quite** the card stays for 3 seconds, then the next question comes. A tap flips it, and the 3 seconds start again (**Proposed**). It counts as wrong.
- Listening ends after 1.5 seconds of quiet, once the user has spoken (**Proposed**).
- Silence for 8 seconds: the card is read once more. Silence again: the app pauses.
- Skip, the pause button, the back arrow and the stem presses work as in 4.6. Head down repeats the card. No other movement does anything here.
- Bus mode leaves flashcards out by itself. They stay in the set (later).

**No microphone or no speech to text:** iOS asks for the microphone and speech the first time a flashcard comes up. If the answer is no, or the device cannot do it, the question says "Think of the answer, then tap the card." The bars and heard words are gone. In their place are two buttons side by side: **Knew it** (silver, counts as right) and **Missed it** (quiet, counts as wrong). This is **Proposed**. There is no other silent way to answer. A user who cannot speak skips the card.

### 4.26 Whole set or only missed

Picture 67. D-72, D-149. It shows only when a new round starts and the user missed some in that set last time. Continue in the middle of a round never shows it. With nothing missed the session starts at once (**Proposed**).

A sheet comes up from the bottom (3.10) over the dimmed Study screen.

| Part | Words |
| --- | --- |
| Title | **You missed 3 last time** |
| Text | "Biology, 15 cards" |
| Silver button | **Only the 3 I missed** |
| Second button | **The whole set** |

**Proposed:** the voice says "You missed 3 last time. Nod for only those. Shake for the whole set." In manual mode only the first sentence, because there the buttons answer. After two times 8 seconds of nothing the voice stops and the sheet stays. A swipe down closes it and nothing starts. For one card the button says **Only the 1 I missed**.

### 4.27 Bus mode pop-up

Picture 87. D-25, D-27. Later.

- It slides down over the top of the question screen when bus mode turns on or off. The same silver shape as the banner in 4.22, with a #16235A tile and the bus icon.
- On: **Bus mode is on**, 18/750, "Nod or shake twice", 15/400 in #33353C, and at the right the button **Turn off**, 44 high, corner 14, 15/650.
- Off: **Bus mode is off**, with no button and no second line (**Proposed**).
- The Bus mode on or Bus mode off sound plays. Nothing is spoken.
- Turn off works at once. **Proposed:** it stays off until the session ends. A swipe up closes the pop-up. It leaves by itself after 4 seconds (**Proposed**).
- To turn it on by hand, use On in Settings (4.17).

## 5. Covers, icon, logo and head

### 5.1 Covers

Every set has a square cover from nine patterns. Ship the finished pictures in `ui-kit/covers`. Do not draw them in code (D-171).

| Cover | File | Colour | What it shows | Starter set |
| --- | --- | --- | --- | --- |
| Contours | `contours.webp` | Blue | Contour lines of soft hills | Biology |
| Rings | `rings.webp` | Gray | Circles that drift to one side | None |
| Waves | `waves.webp` | Blue | Stacked wavy lines | Geography |
| Dots | `halftone.webp` | Gray | Dots that shrink with distance | Chemistry |
| Slashes | `slashes.webp` | Blue | Slanted lines, one of them silver | None |
| Orbits | `orbits.webp` | Gray | Turned ellipses around a silver dot | Physics |
| Horizon | `horizon.webp` | Blue | A silver sun behind a grid floor | None |
| Cubes | `cubes.webp` | Gray | Stacked cubes | History |
| Rays | `rays.webp` | Blue | Rays from a silver circle | None |

### 5.2 App icon

`ui-kit/logo/app-icon.svg` and `.png`. D-97. A dark blue sleep mask with closed eyes, tilted 10 degrees, on dark gray. Flat, with a soft shadow, a thin light edge at the top and a black strap that runs off both sides. 1024 by 1024. Keep the corners square, because iOS rounds them.

| Part | Value |
| --- | --- |
| Background | #383B43 at the top to #121316 at the bottom |
| Mask | #202F6C at the top right to #0A0F28 at the bottom left |
| Strap | #0A0B0E |
| Closed eyes | #DFE2E8, two downward curves, 20 thick, round ends |

### 5.3 Logo

- Used everywhere now: logo 3, `logo-mask-o.svg`, where the mask is the letter o (D-109). Its width is 5.29 times its height. At small sizes the mask is a brighter blue so the name stays readable.
- Also kept: logo 7, `logo-closed-eyes.svg`, where the o and the last d are closed eyes. It is not used yet.
- Heights: 19 in the top row and on questions, 17 on Set finished, 21 on the recap card, 20 in the warm-up, 52 on Welcome, 26 on iPad, 25 and 26 on the laptop.

### 5.4 The 3D head

`ui-kit/head`: USDZ for RealityKit, GLB, and the Blender file. A bald, smooth, dark gray bust with closed eyes and a defined but generic face. It is not a real person (D-112, D-114).

| Value | Number |
| --- | --- |
| Triangles | 36,144 (D-114) |
| Height | About 3 units |
| Colour | #43454B, roughness 0.58 |
| Spring when let go | Stiffness 257, mass 1, damping 12.2 (damping fraction 0.38, response 0.39 s) |
| Spring while dragging | Stiffness 420, damping fraction 0.8 |
| Most it can turn | About 52 degrees each way |
| Most it can nod | About 29 degrees |
| Most it can lean | About 26 degrees |

**Neck bend:** the neck bends with the head and the shoulders stay still. The model needs one neck joint for this, at (0, -0.75, 0.25) with y up. Each point follows the joint by its weight:

`weight = smoothstep((y + 1.58) / 1.05)`

That is the full angle at the top, fading to nothing at the shoulders. The files in the kit have this joint. It is called `neck`, and `shoulders` stays still. It was tested in Blender, not on a phone yet. If the joint does not work or is too slow, turn the whole bust (**Proposed**).

- It must run at the phone's full frame rate with no lag. A short wait is fine (D-55). **Proposed:** while it loads, the space of the head stays empty and the answers can already be tapped.
- In camera mode it follows the real angles, like a mirror.
- Check the spring again on a real iPhone (D-56).

## 6. Sounds

One calm family. Vince approved the set on December 21, 2026. Felt is the default. Glass and Drop come later (D-119).

**Ship the finished WAV files** in `ui-kit/sounds`. The app makes in code only the sounds that change while it runs: the cues of Follow the sound (D-171). **Proposed:** the quiet background of the warm-up is also made in code, because there is no file for it (4.19).

Each note below is: pitch, start in seconds, length in seconds, loudness. The key is the name in `ui-kit/sounds/sound-recipes.js`. That file also holds versions that were not chosen. Only the keys in this table are final.

| Sound | File in `sounds/felt` | Key | When | Notes in Felt |
| --- | --- | --- | --- | --- |
| Answer now | `answer-now.wav` | `open` | It is the user's turn, see 4.6 | D5 0, 0.13, 0.42. A5 0.075, 0.22, 0.50 |
| Got it | `got-it.wav` | `got` | Next, previous, repeat, or an unclear movement. Not for clear answers | A5 0, 0.09, 0.44 |
| Right | `right-1.wav` to `right-5.wav` | None, see `ui-kit/sounds/make-right-sounds.py` | Right answer, one file for each in a row | Five steps of one tune in D major, in stereo. Each adds a layer. The fifth is the finale, 2.5 seconds long |
| Wrong | `wrong.wav` | `wrongG` | Wrong answer | E4 0, 0.30, 0.42. C4 0.012, 0.34, 0.46 |
| Pause | `pause.wav` | `pause` | Session stops | A5 0, 0.16, 0.42. D5 0.11, 0.32, 0.46 |
| Play again | `play-again.wav` | `play2` | Session goes on | A4 0, 0.10, 0.42. A4 0.12, 0.10, 0.42. Chord at 0.25 for 0.40: D5 0.32, F♯5 0.27, A5 0.26 |
| Bus mode on | `bus-mode-on.wav` | `busonB` | Bus mode turns on (later) | D6 0, 0.20, 0.48. D6 0.14, 0.35, 0.44. A5 0.40, 0.25, 0.38. B5 0.52, 0.25, 0.38. Chord at 0.64 for 0.80: D6 0.44, F♯5 0.32 |
| Bus mode off | `bus-mode-off.wav` | `busoff2` | Bus mode turns off (later) | D6 0, 0.20, 0.48. D6 0.14, 0.35, 0.44. F♯5 0.42, 0.26, 0.42. E5 0.58, 0.28, 0.42. Chord at 0.80 for 0.85: D5 0.42, D4 0.33 |
| Dozing, first call | `wake-up-first.wav` | `dzB1` | Head down about 8 seconds, in pocket mode with a dark screen (later) | D6 0, 0.30, 0.80. A5 0.32, 0.20, 0.70. A5 0.48, 0.20, 0.70. B5 0.64, 0.30, 0.80. A5 0.96, 0.40, 0.78. Bass D4 at 0 and 0.64, 0.30, 0.50. It stops before its ending on purpose |
| Dozing, second call | `wake-up-second.wav` | `dzB2` | Still down 8 seconds later. Repeats every 2.1 s until the head lifts (later) | D6 0, 0.30, 1. A5 0.26, 0.20, 0.85. A5 0.39, 0.20, 0.85. B5 0.52, 0.30, 1. A5 0.78, 0.35, 0.95. C♯6 1.30, 0.25, 1. D6 1.56, 0.45, 1. Bass D5 at 0 and 0.52, 0.30, 0.60. A4 at 1.30, 0.25, 0.70. D5 at 1.56, 0.45, 0.70 |
| Set finished | `set-finished.wav` | `done` | A set ends | D5 0, 0.30, 0.40. F♯5 0.10, 0.30, 0.42. A5 0.20, 0.35, 0.45. D6 0.32, 1.10, 0.55 |

**The recipe for one Felt sound.** The app needs it for the game cues, so they fit the files. Work at 44,100 samples a second.

1. Each note is three sine waves added together, at 1, 2 and 3.93 times the pitch, with loudness 1, 0.16 and 0.20. Leave out any wave above 16,000 Hz.
2. Their ring times are 1, 0.6 and 0.14 of T, where T is the note length times 0.75.
3. Each wave fades in over 4 ms and falls as e^(-4.2t / its ring time). It runs for 1.6 times its ring time, and its last 600 samples fade to nothing.
4. Multiply by the note's loudness and by 0.61. Add all the notes.
5. Only the first Right sound, no longer used, had a confetti pop: six ticks, about 21 ms apart, starting at 50 ms with a small random shift. Each is a sine between 2,600 and 5,800 Hz, 420 samples long, that falls as e^(-i/70), where i counts samples. The first has loudness 0.10, and each next one is lower by 12% of that.
6. Add two quiet echoes of the dry sound: at 83 ms (5%) and 137 ms (3%).
7. Last step, for every sample: `tanh(v * 1.15) * 0.9`.

- **Right answers in a row:** they build up from `right-1.wav` to a finale at five in a row, `right-5.wav`. A wrong answer starts again at the first. **Proposed:** a skipped one does too. After the finale it also starts again, so every five in a row get one, and the next question comes when the finale has ended. This is the only cheering. The app never speaks encouragement (D-62).
- In this or that, one answer plays in each ear.
- Missed cards come back in both ears, like any other card (Vince, 2026-12-24).
- Bus mode plays its sound and shows a pop-up. It does not speak (D-27).
- Follow the sound uses cues from the left, right, above and below (4.15).
- The voice is Zoey, at normal speed (D-43, D-75).
- Starting a session pauses other audio, and it stays paused (D-90).

## 7. Accessibility and Reduce Motion

- **Reduce Motion on:** springs, slides and glows become simple fades. The tab pill jumps. Warm-up scenes stay still and cross-fade. The head goes back without wobbling. Cards change sides with a fade.
- Studying works for blind students in this version. VoiceOver for the rest of the app comes later (D-74). Do not claim more.
- Every button in the drawings has a spoken name, such as "Previous set" or "Delete card 1". Keep those names.
- Colour never carries meaning alone (D-51).
- **Proposed** (D-42): VoiceOver support for the tape.
- After a miss the app never says or shows the answer by itself. There is no setting for that.
- Larger text must not break the app. **Proposed:** text in lists, cards and buttons grows with the system size, and the page scrolls when it needs more room. The question, the answers and the big titles follow 3.13.
- Dark mode only (D-89).

## 8. Matching rules

### 8.1 How to check

The app must look basically exactly like the pictures, on every screen (D-141, D-170). It is checked at 390 by 844 with normal text size. On other sizes and with larger text it keeps the same look, and nothing is cut off.

For every screen, the checker:

1. Runs the app in the Simulator at 390 by 844, normal text size, with the sample content of that picture (8.3).
2. Takes a screenshot and lays it over the PNG. The pictures are twice that size, so 780 pixels wide.
3. Lists every difference in position, size, colour, weight, corner and wording.

| What | Rule at 390 by 844 |
| --- | --- |
| Positions and sizes | Within 2 points |
| Colours | The same values |
| Wording | The same words, capitals and punctuation |
| Font | San Francisco replaces Inter. Letter shapes and small width changes are fine |
| Status bar | The real one is fine. Hidden where 3.11 says so |
| Time field in Settings | The normal iOS time picker is fine |
| Simple shapes | The SF Symbols in 3.9 are fine |
| Camera window | The real camera replaces the cartoon person |
| Features that are not built yet | Their buttons, tiles and rows may be missing (1.2) |

| Everywhere else | Rule |
| --- | --- |
| Other phones, larger text | The same look, order, words and colours. Nothing cut off or on top of something else. Safe areas may differ |
| iPad and laptop, until their layouts are built | The phone layout in the middle, see 4.23 |

### 8.2 About the pictures

- Pictures 05, 06, 18, 19, 21, 23 and 24 show the whole scroll and are taller than 844. Compare them in parts. On a real phone the parts that stay at the bottom, such as the tab bar at 756, sit where the text says.
- Pictures 45 to 47 are 1060 by 1360 boards with an iPad frame. The app is the 820 by 1180 part at (120, 90). Pictures 48 and 49 are 1620 by 1020 boards. The app is the 1280 by 800 part at (170, 95). Do not build the frames.
- Moving parts were caught at one moment: the camera head and its word, clouds, birds, snow, the warm-up head and the listening bars. Match their place and size, not the moment.
- Check motion with a screen recording against section 4.

### 8.3 Sample content for the checks

This is test-only data. It lives with the tests, loads only when a check asks for it, and never ships in the app. The app itself uses the five starter sets in `engineering-spec.md`. Read any word that is not listed here from the picture.

| Pictures | Sample content |
| --- | --- |
| All tabs, unless listed | 6 day streak, best 7. Six of the last 7 days studied, the first one missed. Today is Tue, Dec 22 |
| 01, 02, 03, 25, 26, 27, 45, 48 | Biology, card 7 of 15. Card 7: This or that, "Which is usually bigger, a bacterium or a virus?" History 3 of 15 done, Biology 6, Chemistry 11, Physics 8, Geography new |
| 05 | An empty new set with the Contours cover |
| 06 | Biology with four cards. Multiple choice: "What is the powerhouse of the cell?", Mitochondria, wrong: Nucleus, Ribosome, Cell wall. Flashcard: Osmosis, "Water moving through a thin membrane". True or false: "Most of your DNA is in the nucleus.", True. This or that: "Which is usually bigger?", Bacterium, other: Virus |
| 72, 90 | An empty new set named Biology |
| 74 | Immune system, Orbits cover, 12 cards. Card 1: Multiple choice, "What do vaccines train?", no answers. Card 2: Flashcard, Antibody, "A protein that sticks to germs" |
| 07, 10, 13, 46, 64, 65, 76, 87 | Biology, question 7 of 15: "What is the powerhouse of the cell?" Nucleus, Mitochondria, Ribosome, and Cell wall as the fourth in 76. Nucleus is being read. In 64 Mitochondria was picked, in 65 Nucleus |
| 08, 11, 14, 47, 49, 61, 62, 63, 66 | Biology, question 7 of 15: "Most of your DNA is in the nucleus." Right answer: True |
| 09, 12, 15 | Biology, question 7 of 15: "Which is usually bigger?" Bacterium, Virus. Right answer: Bacterium |
| 16, 28 | Biology, question 7 of 15 |
| 50 to 53 | Biology, question 7 of 15. Osmosis, "Water moving through a thin membrane, to the side with more dissolved in it." Heard in 51: "water going through a membrane", with water and membrane matching. Heard in 53: "when cells split in two" |
| 17 | Biology, 15 cards: 12 right, 2 wrong, 1 skipped. Best run 7. Streak 6 days |
| 44 | Biology, 5 cards: 4 right, 1 wrong. Best run 3. Streak 1 day |
| 67 | Biology, 15 cards, 3 missed last time, over the content of 01 |
| 68 | Biology, 15 of 15 right. Best run 15. Streak 6 days |
| 18 | 14 min today. Week: Biology 46 questions, 24 min, 39 right. Chemistry 38, 19 min, 33. Physics 27, 14 min, 21. History 19, 10 min, 14. Geography 12, 7 min, 9. The rest from the picture |
| 19, 78 | Physics, today at 8:00 AM, 8 questions: 6 right, 1 wrong, 1 skipped, 1 looked at. The questions are in the picture. In 78 the first answer, Light, is peeled |
| 20 | 74 minutes, 82% right, the same sets as 18 |
| 21, 22, 42, 79, 89 | A 10 minute break, best game score 14. 6:53 left in 22, 8:30 left in 79. Round 2, score 1 in 89 |
| 29, 75 | Premade sets: 5 sets, 75 cards. Midterms: 3 sets, 46 cards. Spanish verbs: 5 of 24 done. Bus notes: new, no cards studied. Typed in 75: Midterms |
| 30 | Premade sets, with 74 min, 82% and 142 questions. Biology 6 of 15 done, Chemistry 11, Physics 8, History 3, Geography new |
| 23, 24, 80 to 84, 88 | The settings in 4.16 |
| 38 | 6 of 6 right, 1.8 seconds on average |
| 39 to 43, 57 to 60 | The walkthrough's built-in example, see 4.21 |
| 69, 70 | 0 day streak, nothing studied. In 69 there are no sets at all |
| 71, 85, 86 | The notes in the picture |

## 9. Credits and what is still open

### 9.1 Credits to list in the submission

| Asset | Source | Licence |
| --- | --- | --- |
| Head | MakeHuman base model, changed in Blender | CC0. Mention MakeHuman and the AI tools used |
| Shoe | Materials Variants Shoe, Khronos sample models | CC BY 4.0. Credit is required |
| Chair | Sheen Chair, Khronos sample models | CC0 |
| Dog | DeepMind dm_control | Apache 2.0 |
| Font on the flashcards | Patrick Hand, by Patrick Wagesreiter | SIL Open Font License. The font file is bundled with the app, with its licence text next to it |
| The voice | Phonon 31M and its voices Zoey, Toby and Easton, by Gradium. It builds on Pocket TTS and Mimi by Kyutai | Apache 2.0, the code MIT or Apache 2.0. The licence texts are in the app's project. An AI voice: say so, and why it was used |
| Other scene objects | Built in Blender with Claude's help | Say that AI helped |

Check the 2027 rules on AI-made art before using any of it. The logo, icon, covers, icons and drawings were made with Claude's help. Say so too.

### 9.2 Pictures that still show something else

Build what this file says.

| Picture | What it shows | Build this |
| --- | --- | --- |
| 03, 45, 48 | Sets in a different order from 3.12 | The order in 3.12. The checks may set the order of the picture |

### 9.3 Still open

**With a default. Build the default.**

| No. | Question | Default |
| --- | --- | --- |
| 1 | A swipe on Study can move the card or change tabs | On the card or cover it moves that. Anywhere else it changes tabs |
| 2 | The sound when a break ends | Set finished |
| 3 | Other colours for the break look | None, only the dark blue |
| 4 | An amber light, #E0A34A, that shows only while listening (D-51). No picture has it | Leave it out. Answer now and the listening bars do that job |
| 5 | Where the closed-eyes logo goes | Nowhere yet |

**No default. Do not build until Vince has decided.** All three are on the later list.

| No. | Question |
| --- | --- |
| 6 | Eyes-off time (D-160): how to count it and where to show it. Until then no screen shows it |
| 7 | Pausing when someone talks (D-157) |
| 8 | "See it with AirPods", a replay for people without AirPods (D-163) |

**For Vince to look at**

- Every line marked Proposed.
- Warm-up scenes 5 and 6 on a real phone, at low brightness.
