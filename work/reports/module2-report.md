# Module 2, reading movements: report for Vince

Status: passed. Every check on the Mac (`module2-round1.md`), two reviews (`module2-review.md`), and Vince on the iPhone 13, all on 2026-12-23.

## What it does
Drag the head, and the words above it say what the app read: Yes, No, Lean left, Lean right, Next, Previous or Repeat. The switch below picks the card type, because the same drag means different things on each. The switch is only for testing and goes away in module 5.

## The code, following one drag
1. **`Inputs/HeadTouch.swift`** follows one finger. iOS tells it whether you lifted the finger or a call took the touch away. If the phone was busy for a moment, it still gets every place your finger went.
2. **`Inputs/ManualSource.swift`** turns the finger's distance into an angle and decides: is this mostly down, or mostly sideways? It sends that to the detector every frame, also when the finger is still, because that is how half a second gets noticed.
3. **`Logic/GestureDetector.swift`** decides which movement it was. It remembers one drag at a time.
   - **Holding still** past a limit for half a second answers right away: down is Repeat, sideways is that side. Then the finger must come back to the middle before anything else counts.
   - **Letting go** asks these questions in order: Were you on both sides? No. Are you down? Yes. Are you far to a side? That side. Did you go down and back within a second, without going to a side? Yes. Otherwise nothing.
   - The wobble of the head can never answer, because without a finger nothing is read.
4. **`Logic/CardKind.swift`** lists which movements count on each card type. **`Logic/MovementLabel.swift`** holds the words. **`Logic/HeadSample.swift`** holds the small types the parts pass to each other.
5. **`Screens/ContentView.swift`** shows the words for one second and has VoiceOver say them. **`Screens/HeadRig.swift`** now only draws the head.

## The hardest part, in plain words
"Still" means the finger may drift a little, and the longer it stays, the more drift is allowed. Too much drift, or a gap because the phone was busy, starts the half second again.

## Numbers you can change [P], all in `DetectorSettings`
| What | Value |
| --- | --- |
| Counts as down while sideways is under | 0.6 of the way down |
| Yes and Repeat, from | 0.17 rad, about 10 degrees |
| Next and Previous, from | 0.44 rad, about 25 degrees |
| Lean, from | 0.26 rad, about 15 degrees |
| Shake, on each side | 0.2 rad, about 11 degrees |
| Back at rest within | 0.1 rad, about 6 degrees |
| Hold time | 0.5 s |
| Still means slower than | 0.3 rad/s, measured over at least 0.1 s |
| A gap that restarts the hold | 0.25 s |
| Quick down and back | within 1 s, more than half way back |

## Decided by the lead [P]
- Slowly down and back is nothing, so you can change your mind.
- A shake answers when you let go.
- The finger has no waiting time after an answer, so quick swipes all count.
- Down and held is Repeat from the same depth as Yes.
- In True or false, a nod that starts to a side is nothing. In Multiple choice, a side drag that ends low is Yes.

## Not built yet, on purpose
Arrow keys and the hint "Go left and right to shake" (3.2), and the live words while dragging (module 8).

## For your yes, after testing
engineering-spec 4.5 says 0.35 rad for head down and 0.4 s of waiting. For the finger we use 0.17 and 0. If you like how it feels, I add that to 4.6, row Manual.
