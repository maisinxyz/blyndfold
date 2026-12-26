# Task 48: the shared look (first step of module 8)

**Goal.** One place for colours, type, spacing, buttons, cards, bars, sheets and pictures, so that every screen of modules 8, 9 and 10 uses the same parts. No screens. "tabs" waits for this, so: small, plain, quick.

**Read.** ui-spec 1.2, 3 (all), 5.1 to 5.3, 7, 8.1. `ui-kit/design-values.json`, `ui-kit/building-blocks.png`. D-51, D-80, D-85, D-89, D-99, D-132. The exact CSS of each part is in `ui-kit/drawings/*.html`.

**Files.** New `My App.swiftpm/Screens/Look*.swift`, one job each. New picture sets in `Assets.xcassets`. `ui-kit/covers/*.webp` copied to `Resources/`. `AppFiles.swift` only if a picture needs a helper there. Do not change `PlainLook`, the old screens or any other file.

| File | Holds |
| --- | --- |
| `LookColors` | Every colour of 3.1, by its name there. The silver gradient |
| `LookType` | Every style of 3.3 as one enum, and a modifier `.look(.question)`: size, weight between the named ones (680, 720, 650: a variable width/weight font through `UIFont` with the wght axis, or the nearest named weight. Choose the one that is sure to compile, and mark it [P]), letter spacing as a share, line height. Everything grows with larger text (`ScaledMetric` or `UIFontMetrics`), big titles less |
| `LookSpacing` | Corners, margins, gaps of 3.4 |
| `LookBackground` | The dots of 3.2, drawn with Canvas |
| `LookButtons` | Main, quiet, Exit, small (Skip, pause), choice on and off, as button styles, with the press of 3.8 (97%, back in 0.25 s, none with Reduce Motion) and a light tap when the finger goes down, that is off when Vibration is off |
| `LookCard` | Card with fill, outline and corner |
| `LookBars` | Progress bar, and the bar of pieces: done, current, rest, one plain bar above 30 |
| `LookSheet` | The sheet from the bottom of 3.10 as a frame for content: dimmed page, slide, fade with Reduce Motion |
| `LookPictures` | Cover by name (rounded, outline, any size), logo with the height given, icon by name (template, any size), mode icons |

- Logo and icons: imagesets in `Assets.xcassets` with the untouched SVG from `ui-kit`, "preserves-vector-representation": true, icons "template", the logo "original". Only what the core needs: leave out `bus-mode`, `take-a-photo`, `say-it`, `reminder`.
- The Vibration setting: `EnvironmentValues` with a default of on. The screens set it later.
- One short usage example in a comment at the top of each file.
- VoiceOver: logo label from one `AppName` constant (D-52), covers and backgrounds hidden, bars with a label.
- Lowest iOS is 26.0, Swift 5 language mode. No Xcode here: use only API you are sure of, and prefer simple code.

**Done means.** Each value equals ui-spec. `swiftc -parse` is clean on every file. Read line by line for compile errors. Every [P] is listed.
