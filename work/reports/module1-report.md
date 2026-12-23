# Module 1, the head: report for Vince

Status: passed. Checker round 3 (`module1-round3.md`), look check (`module1-look.md`), review (`module1-review.md`), and Vince on the iPhone 13, all on 2026-12-23.

## What it does
A dark screen with the 3D head. Drag it and it turns, nods or leans. Let go and it springs back with a small wobble. The Turn / Lean switch is only for testing and goes away in module 5.

## The code, one file at a time
Follow one drag from your finger to the screen:

1. **`App/MyApp.swift`** starts the app and shows `ContentView`.
2. **`Screens/ContentView.swift`** is the plain screen: the head, the switch and the dark background.
3. **`Logic/DragAngle.swift`** turns finger distance into an angle. It works like a soft wall: a small drag follows your finger, a long drag gives less and less, and it never passes the limit (52 degrees turning, 29 nodding, 26 leaning). It knows nothing about screens, so 8 fast tests cover it.
4. **`Screens/HeadView.swift`** draws the head and listens for the drag. While you drag, it stores the angle your finger asks for. When you let go, it asks for the middle again.
   - `@GestureState` is a value iOS resets by itself when a drag ends, even if Control Centre or a call interrupts it. That is why the head never gets stuck.
   - The 3D view is drawn wider than its area so a turned head is not cut off, and a mask fades the shoulders.
5. **`Screens/HeadRig.swift`** moves the 3D model. Every frame it asks a spring to bring the head a little closer to where your finger wants it, then turns the neck joint.
   - `target` is what your finger asks for. `drawn` is where the head is now. Keeping them apart means the wobble can never answer a question later.
   - `apply` makes three turns, one for each direction, and puts them on the neck joint only, so the shoulders stay still. Lean has a minus because the head faces you like a mirror.
   - `[weak self]`: the rig keeps the frame updates alive. If the updates also kept the rig alive, neither would ever be freed. `weak` breaks that loop.
6. **`Screens/HeadSettings.swift`** holds every number: three springs, the camera, the fade and four lamps, set up like a photo studio.
7. **`App/AppFiles.swift`** is the only place that knows where the app's files are. **`App/Info.plist`** keeps the app dark from the first frame and allows 120 Hz.

## Built as proposed [P], change any of them
- Drag to angle: the formula and its five numbers (3.2).
- The neck bends. If the joint were missing, the whole bust would turn (4.7). The file always has it, so this backup could be removed after your test.
- The head's space stays empty while it loads (ui-spec 5.4).

## Decided by the lead
- Camera, light and shoulder fade follow picture 15 and the head pictures in `ui-kit/drawings`.
- The head fades in over 0.2 seconds.
- An invisible shiny layer in the head file is made rough in code, because it drew black dots. The file is unchanged.
- One Simulator at a time on this Mac.

## Still open
- engineering-spec 9 says the two project types keep files in different places. In Xcode they do not. Decide after your Swift Playground test.
- 120 frames a second is allowed but not proven. That needs a Pro iPhone.
