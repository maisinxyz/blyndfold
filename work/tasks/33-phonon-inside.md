# Task 33: Phonon inside the project, and the normal voice

**Why.** Apple judges offline and wants every resource in the ZIP. Today `Package.swift` fetches Phonon from GitHub, so a judge's Mac could not build the app. Vince approved Phonon as the normal voice with Zoey as default (`work/decisions.md`, 2026-12-24; engineering-spec 2, 3.9, 4.1).

## 1. Inside the project
- Phonon 0.10.1: its 4 Swift files unchanged, its two licence files, and `PhononCore.xcframework` with only `ios-arm64` and `ios-arm64-simulator` (fix `Info.plist`). About 110 MB unpacked, 30 MB zipped. No URL is left in `Package.swift`.
- Choose the smallest form that also opens in Swift Playground: a local package folder inside `My App.swiftpm`, or a binary target in the app's own `Package.swift`. The app's target has `path: "."`, so mind double compiling. Say in the report which one and why. This one extra folder is part of the exception, everything else stays in the seven folders.
- The binary stays out of git, like the model: one script puts both in place, with checksums. A missing file gives a clear message.
- **Proof:** a clean copy of the project as it would be handed in, with empty package caches and empty derived data, builds with `-disableAutomaticPackageResolution` and no way to reach GitHub (a sandbox without network, or a proxy that refuses; never switch off the Mac's network). Measure the ZIP.

## 2. The normal voice
- The model loads by itself when the app opens, without slowing the start of the app. Until it is ready, and when it fails, Apple's voice reads. A change from Apple to Phonon happens between two texts, never inside one. [P]
- The switch "Use this voice when I study" goes. The voice test page stays for now, with the voices and the load time. It goes after the Swift Playground check.
- `AppSettings.voice`: empty means Zoey. Toby and Easton by name. Module 9 builds the choice in Settings, so no new screen.
- Memory: say what the app uses with the model loaded, in the Simulator.

## 3. Credits
- The licence texts of the package, the model and the voices are in the project. Check each one at its source file, not from memory, and also what the compiled core contains (`Cargo.toml`, `Cargo.lock` of 0.10.1): list the licences of its parts and any that ask for a notice.

**Done:** failing tests first where logic changes; all tests pass; iPhone and Simulator builds without warnings from our code. Nothing is heard on this Mac: a Simulator run only in a temporary copy with all three outputs at volume 0, checked before the run.
