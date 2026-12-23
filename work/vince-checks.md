# Checks for Vince

Things the Simulator cannot test. Vince checks them by hand.

- [ ] Rotate the iPhone (Simulator: Device > Rotate, or your iPhone 13): the app stays portrait. iPad still rotates.
- [ ] T-07, Swift Playground: make a copy of `My App.swiftpm` on the Desktop, open the copy in Swift Playground and press Run. The head shows. Then change the app name in its settings, and check that the copy's `Package.swift` still has the lines `additionalInfoPlistContentFilePath` and `resources`.
- [ ] Module 1, on the iPhone 13: the head opens on a dark screen and fades in, with no white flash and no spinner (put the iPhone in light mode first).
- [ ] Drag slowly and fast in every direction, in Turn and in Lean: smooth, no stutter, and it follows your finger (D-55).
- [ ] The neck bends and the shoulders stay still, with nothing torn or stretched.
- [ ] Let go: the spring feels right, one small wobble and then still (D-56). Too bouncy or too stiff?
- [ ] The look: light, darkness and size match picture 15.
- [ ] Hold the head turned and pull down Control Centre, then close it: the head is back in the middle.
- [ ] Settings > Accessibility > Motion > Reduce Motion on: the head goes back without a wobble.
