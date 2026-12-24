# Blyndfold UI kit

Updated December 23, 2026. There are 87 pictures. Use this kit with ui-spec.md and engineering-spec.md, and keep it in a folder named ui-kit next to them.

**What is approved:** section 2 of ui-spec.md lists every picture. Vince approved every picture in the screens folder on December 23, 2026.

Coding starts when Vince pastes the start prompt from engineering-spec.md.

| Folder or file | What is in it |
| --- | --- |
| screens | A PNG of every screen at twice its size. Phone screens are 390 points wide. The iPad boards are 1060 by 1360 and the laptop boards are 1620 by 1020. Some long screens show the whole scroll. |
| scenes | The warm-up pictures: cloud, ice, room, orchard, hill, gull, cell and bio. gull.webp is a 6 by 4 grid of 24 wingbeat frames. Read it left to right, then down. One loop takes 1.4 seconds. |
| scenes/originals | Higher quality copies of ice, room, orchard, cell, bio and hill. Ice, room and orchard are 1170 by 2532 pixels, the full size of an iPhone 13 screen. The hill has no sky. |
| scenes/source | The scripts that made the 3D scenes. The shoe, chair and dog models are not included. |
| behaviour-notes.md | What the pictures cannot show: touch, vibration, sound, motion and rules, screen by screen. |
| building-blocks.png | Colors, type, controls, icons and covers on one sheet. |
| design-values.json | The same values as numbers, ready to use in code. |
| icons | Every icon as an SVG. |
| covers | The nine preset set covers, square. |
| logo | The logo with the mask as the o (used across the app), the closed-eyes logo, and the app icon. |
| head | The 3D head for manual and camera mode: USDZ for RealityKit, GLB, and the Blender file. 36,144 triangles, about 3 units tall. It has two joints: `shoulders` stays still and `neck` turns. Tested in Blender, not on a phone yet. |
| fonts | Patrick Hand, the writing on the flashcards, with its licence. |
| retired | The old Sets page without folders. Do not build it. |
| sounds | All 11 sounds in three styles, as WAV files. In Felt, Right has five files that build up to a finale, made by make-right-sounds.py. Ship these files. Felt is the default. sound-recipes.js shows how they were made. The app only makes the game sounds in code. |
| drawings | Every drawing as a web page. Open one in a browser to see it and to read exact sizes and spacing. They show looks only. They are not app code. |

## All 87 screens

The numbers 04, 73 and 77 are not used. Later features (85 to 89, 20, 25 to 27) are drawn, but are built last.

| Area | Pictures, in the order people meet them |
| --- | --- |
| First run | 31 Welcome, 32 Warm-up sky, 56 Warm-up answered, 54 Warm-up with manual, 55 Warm-up with camera, 33 Warm-up ice, 34 Warm-up animal, 35 Warm-up food, 36 Warm-up fly, 37 Warm-up cell, 38 Warm-up results, 39 Walkthrough step 1, 40 Walkthrough step 2, 57 Walkthrough step 3, 41 Walkthrough step 4, 58 Walkthrough step 5, 59 Walkthrough step 6, 42 Walkthrough step 7, 60 Walkthrough step 8, 43 Walkthrough step 9, 44 Tutorial done banner |
| Study | 01 Study flashcards, 02 Study full cover, 03 Study recent sets, 67 Whole set or missed, 69 Study with no sets, 25 Background contour lines, 26 Background slashes, 27 Background waves |
| Questions | 07 AirPods multiple choice, 08 AirPods true or false, 09 AirPods this or that, 76 Four answers, 64 Right answer, 65 Wrong answer, 66 Unclear movement, 63 No AirPods, 10 Camera multiple choice, 11 Camera true or false, 12 Camera this or that, 61 Camera off, 62 Camera not allowed, 13 Manual multiple choice, 14 Manual true or false, 15 Manual this or that, 16 Back button pressed, 28 Pause, 17 Set finished, 68 Set finished nothing missed |
| Flashcards | 50 Flashcard, 51 Flashcard right, 52 Flashcard from the definition, 53 Flashcard not quite |
| Sets | 29 Sets with folders, 30 Inside a folder, 75 Name a folder, 05 New set, 72 Question type menu, 90 Pick a cover, 06 Edit set, 71 Paste notes, 74 Edit set needs your help, 85 Take a photo, 86 Say it |
| Stats | 18 Stats whole scroll, 19 One session, 78 One session tape peeled, 70 Stats with no data, 20 Your recap |
| Break | 21 Break whole scroll, 22 Break timer running, 79 Break paused, 89 Follow the sound playing |
| Settings | 23 Settings whole scroll, 24 Settings sounds, 80 Settings answer with, 81 Settings strictness, 82 Settings multiple choice, 83 Settings voice, 84 Settings about, 88 Settings bus mode, 87 Bus mode pop-up |
| iPad and laptop | 45 iPad Study, 46 iPad manual question, 47 iPad camera question, 48 Laptop Study, 49 Laptop question |

## Extra pictures

Extra pictures from Vince go in a folder named extra-images.

## Good to know

- The drawings use the Inter font where San Francisco is not available. The app uses San Francisco.
- The head was built from the free MakeHuman base model, which has a CC0 licence. It is a blend of average faces, not a real person. Mention MakeHuman and the AI tools used in the submission.
- The neck bend is already in the head files: the `neck` joint is at (0, -0.75, 0.25) with y up, with weight = smoothstep((y + 1.58) / 1.05).

## Credits

- Handwriting font: Patrick Hand by Patrick Wagesreiter, SIL Open Font License 1.1.
- Shoe: "Materials Variants Shoe" from the Khronos glTF sample assets, CC BY 4.0. Credit is required.
- Chair: "Sheen Chair" from the Khronos glTF sample assets, CC0.
- Dog: from DeepMind dm_control, Apache 2.0.
- The gull, apple, ice, hill and cell were built in Blender with Claude's help.
- The logo, app icon, covers, icons and drawings were made with Claude's help. Say so in the submission.
- Apple's 2027 rules allow AI tools for specific tasks when all use is disclosed. Check the wording again before submitting.
