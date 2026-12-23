# 01 Shell: resources, portrait, AppFiles

**Goal:** the playground can ship and find the head file, and the phone is portrait only.
**Covers:** engineering-spec 2 (AppFiles, Package.swift holds only settings), 3.12 (portrait only, D-89), 4.7, 9. ui-spec 5.4. Decision 2026-12-23 "portrait only".
**May touch:** `My App.swiftpm/Package.swift`, `My App.swiftpm/Resources/`, new `My App.swiftpm/App/AppFiles.swift`.

1. Package.swift: add `resources: [.process("Resources")]` to the target. Phone orientation: portrait only. Keep iPad's orientations and every other setting as they are. Change nothing else.
2. Copy `ui-kit/head/blyndfold-head.usdz` into `Resources/` byte for byte. Remove `Resources/.gitkeep`.
3. `App/AppFiles.swift`: the only place a bundle is named. One function that returns the URL of a resource by name and extension, or nil. It must work in the playground and in a later normal Xcode app. (Corrected after round 1: Xcode puts this playground's resources in `Bundle.main` and makes no `Bundle.module`, so both use `Bundle.main`.) Comment that why in one line.

**Done when:** it builds for the iOS Simulator with no warnings; `AppFiles` finds `blyndfold-head.usdz` at run time (a temporary print or a check in the checker's run is fine, do not leave it in); the app is portrait only on iPhone. Package.swift is still readable by Swift Playground (it says it is generated: keep its style).
