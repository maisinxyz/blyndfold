# Module 2 review (reviewer agent, 2026-12-23, read and played through the real logic, no Simulator)

| # | Finding | Lead's decision |
| --- | --- | --- |
| 1 | A slanted drag down reads as Next, Previous or a lean | Fix, task 11.1 |
| 2 | A short drag down, held, answers Yes instead of Repeat | Fix, 11.2 |
| 3 | A quick down and back is remembered until the finger lifts | Fix, 11.3 |
| 4 | Changing the card type during a drag answers for the new type | Fix, 11.4 |
| 5 | Drag tests cannot see a movement that fires twice | Fix, 11.5 |
| 6 | Quick swipes are lost in the 0.4 s ignore time | Fix, 11.6: 0 s for the finger [P] |
| 7 | A stalled app turns a quick drag into a hold | Fix, 11.7 |
| 8 | A drag before the head has loaded can answer | Fix, 11.8 |
| 9 | `ContentView` and `ManualSource` hold each other | Fix, 11.9 |
| 10 | A long slow drag down can count as still | Logged, rare |
| 11 | No iPhone checks for module 2 | Added when it is ready for Vince |

Left for later on purpose: arrow keys, and the hint "Go left and right to shake" (modules 5 and 8).

## Second look at the fixes (reviewer agent, 2026-12-23)

Must fix, sent to the coder: a drag to one side that comes back low answered Yes. Now a finger that went to a side is never a down-and-back nod.

Also fixed: after a stall of about 0.3 s, a quick down and back was lost, because only the newest finger place was read. The app now reads every place and time iOS kept.

Left as they are, for Vince to feel on the iPhone [P]:
- A hold or a let-go at a slant of about 30 degrees can flip between down and sideways.
- A quick nod that ends more than about 26 points to the side is nothing, or Next if it ends far out.
- Two slow nods in one drag are nothing. A slow shake with a pause on the left reads Previous.
- A slow drag down can read Repeat: 220 points in 1 s, 150 in 1.2 s, 80 in 1.5 s. This corrects "300 points in one second" in task 11.

For Vince's yes later: engineering-spec 4.5 still says 0.35 rad for head down and 0.4 s ignore time. For the finger they are 0.17 and 0 (4.6, row Manual).
