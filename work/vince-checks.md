# Checks for Vince

Things the Simulator cannot test. Vince checks them by hand.

- [ ] Rotate the iPhone (Simulator: Device > Rotate, or your iPhone 13): the app stays portrait. iPad still rotates.
- [ ] Open `My App.swiftpm` in Swift Playground and press Run: it still runs, and Package.swift is not rewritten (check `git status` afterwards).
