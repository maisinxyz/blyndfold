# Task 50b: a stand-in for Apple's frameworks, to type-check the app on Linux

For all sessions. **Branch:** `wip-tabs-standin`, from `next-base`. Not part of the app: everything goes in `work/tools/standin/`.

## Goal
`work/tools/standin/check.sh <worktree>` type-checks every Swift file of `My App.swiftpm` (App, Logic, Store, Inputs, Output, Screens) as one module on Linux with Swift 6.1.3 in Docker, and prints compile errors with their real file and line. It must finish in about a minute.

## How
- Small modules with only declarations: SwiftUI, UIKit, RealityKit, Combine, CoreHaptics, AVFAudio, AVFoundation, Accelerate, PhononTTS, UserNotifications, Speech, NaturalLanguage, os, whatever the files import. Bodies are `fatalError()`. `swiftc -typecheck` only, nothing runs.
- SwiftUI is the one that counts. Real signatures with real availability, labels, defaults, `@ViewBuilder`, `@MainActor`, `some View`, generics. Cover the usual parts widely, not only what is used today, because five tabs, New set, folders and question screens are about to be written: layout, stacks, grids, lists, scroll view and its modifiers, `ViewThatFits`, `GeometryReader`, `Layout`, shapes, paths, gradients, `Canvas`, `TimelineView`, gestures and `GestureState`, animations, transitions, `PhaseAnimator`, buttons and styles, `Toggle` styles, `TextField` with axis, `FocusState`, sheets, alerts, confirmation dialogs, menus, context menus, drag and drop, accessibility modifiers and traits, `sensoryFeedback`, fonts, dynamic type, environment values, `State`, `Binding`, `Bindable`, `Observable` environment, `ScaledMetric`, `scenePhase`, navigation, preference keys, matched geometry, masks, blend modes, `Image(uiImage:)`.
- **A wrong signature here is worse than a missing one.** If you are not sure, leave it out: then the check says "not in the stand-in" and a person looks. Never bend one so that app code passes.
- Deployment target iOS 26, Swift 5 language mode with `BareSlashRegexLiterals`, as in `Package.swift`. `Observation` exists on Linux; say in the README what differs.
- Do not edit any app file. If today's code gives errors that are the stand-in's fault, fix the stand-in. If one looks real, report it.
- A short README: how to run, what it can and cannot prove (never that something builds in Xcode), how to add a missing part.

## Done means
Today's app on `next-base` type-checks with no error, in about a minute, and a deliberate mistake (wrong label, wrong type, missing main actor) in a copy is found.
