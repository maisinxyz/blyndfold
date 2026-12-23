# Checks for Vince

Things the Simulator cannot test. Vince checks them by hand.

- [ ] Rotate the iPhone (Simulator: Device > Rotate, or your iPhone 13): the app stays portrait. iPad still rotates.
- [ ] T-07, Swift Playground: make a copy of `My App.swiftpm` on the Desktop, open the copy in Swift Playground and press Run. The head shows. Then change the app name in its settings, and check that the copy's `Package.swift` still has the lines `additionalInfoPlistContentFilePath` and `resources`.
