# Module 1: does the head look like its picture?

**Result: PASS, from still pictures only.** It reads as the same head at rest and in every pose looked at. All differences below are small. No Simulator was used and nothing was built.

## What was compared
- Picture 15, and the drawing's own pose sheet `ui-kit/drawings/assets/head-turns.webp` (with its shoulder fade, 74% to 97%, put on).
- 10 held poses from the drag tests: iPhone Pro Max size, 440 by 956 points, taken before the last small code change. An 11th, the quick flick, was only looked at on the overview.
- `module1-round3-launch.png`: current version, but small (about 200 pixels wide per phone) and only at rest.
- `05-look.png`: made by the coder, used as extra evidence. My own side-by-sides came from the held screenshots.

Steps: cut out the 360 by 360 head area, lay it beside the drawing at the same scale, measure outline and colours, then zoom in and brighten.

## Checks

| Check | Expected | Actual | Result |
|---|---|---|---|
| Size and place inside the 360 area | Within 2 points | At rest, outline differences: median 0, 90% within 1 point, largest 3 at a single spot. Top of the head at the same height | Pass |
| Place on the screen | (15, 427) at 390 by 844 | The module 1 test screen puts the head elsewhere, and these pictures are from a bigger phone | Not testable here |
| Background | Same as picture | 10, 10, 11 in both | Pass |
| Left edge light | 146, 149, 151 | 146, 148, 152 | Pass |
| Right pale blue edge | 87, 95, 131 | 89, 98, 135 | Pass |
| Forehead | 85, 86, 93 | 88, 90, 96 | Pass |
| Dark side of the jaw | 18, 19, 26 | 14, 17, 26 | Pass, see 3 |
| Shoulder fade | Soft, gone at the bottom | Same colours on the way down, no line, even when brightened 5 times | Pass |
| Clipping, hard edges | None | None in any held pose. In the largest turn and nod together the head just reaches the 360 edge and is whole | Pass |
| Dots or artefacts | None | No black dots. See 1 and 2 | Pass |
| Direction | Follows the drag | Left, right, up, down, lean left, lean right and down-right are all correct | Pass |
| Amount | Turn 52, nod 29, lean 26 degrees at most | Nearest drawing pose is the largest one for up, down, both leans and down-right. Single left and right turns were dragged only 120 points, about 40 degrees, and match the drawing at about 39 | Pass |

## Differences

| # | Difference | How much it matters |
|---|---|---|
| 1 | Thin bright line where the lips meet, clearest at the right corner of the mouth. Also seen in lean right. The picture has a softer edge | Small. Visible when zoomed in, hard to see at normal size. The first thing to polish, if anything |
| 2 | A little light inside the right nostril and faint patches under the lower lip and chin, where the picture is plain dark | Small. Seen only zoomed in |
| 3 | Slightly more contrast: the dark cheek and jaw are a bit darker, and the blue on the nose and right ear a bit stronger (nose 72, 79, 110, picture 66, 73, 98) | Small. The largest colour difference among the points measured |
| 4 | Sharper: eyelid lines, ears and lips are crisp, and soft in the picture | None. The picture is a small image scaled up |
| 5 | The shoulders run about 10 points past the 360 area on each side, the picture cuts them there | None. They are almost faded out at that point |
| 6 | Outline in the leans is typically 2 points off, 90% within 3. In down-right 90% is within 4 | Small. The leans were held at about 25 degrees, the drawing is at 26. Single rows gave much larger numbers (up to 69 points). I take these as measuring errors on dark edges, because side by side no such shift is visible |

## What these pictures cannot show
- Movement: the spring, the wobble, smoothness, 120 Hz, flicker or shimmer while turning.
- Held poses in the current version. Only the rest pose has a picture from after the last change.
- From my own held pictures: the full 52 degree turn alone, and the diagonals up-left, up-right and down-left. They look right in `05-look.png`, which the coder made.
- The head at 390 by 844 with the dots, words and arrows of picture 15 around it. Check again in module 8.
- Colours and brightness on a real iPhone screen. Vince checks that.
