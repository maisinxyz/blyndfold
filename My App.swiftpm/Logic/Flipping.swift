import Foundation

// Flipping through the cards on Study: no answers, but the place moves and time counts (engineering-spec 3.9, D-132).

struct FlipSettings {
    var idleAfter = 30.0  // seconds without a touch until the time stops
}

/// Active time while flipping. Every time comes from the same clock.
struct FlipTime {
    var settings = FlipSettings()
    private var counted = 0.0
    private var lastTouch: TimeInterval?

    init(settings: FlipSettings = FlipSettings()) { self.settings = settings }

    /// A card was flipped or swiped. The first one starts the time.
    mutating func touched(at now: TimeInterval) {
        counted = seconds(at: now)
        lastTouch = now
    }
    /// The user left the cards or the app. The next touch starts the time again.
    mutating func stopped(at now: TimeInterval) {
        counted = seconds(at: now)
        lastTouch = nil
    }
    func seconds(at now: TimeInterval) -> Double {
        guard let lastTouch else { return counted }
        return counted + min(settings.idleAfter, max(0, now - lastTouch))
    }
}

extension Place {
    /// The place after a swipe. Practice is passed over, and no answer is added or removed.
    /// Forward from the last card gives the end of the queue. Back from the first card stays there.
    func flipped(forward: Bool) -> Place {
        let new = queue.indices.filter { !queue[$0].isPractice }
        var place = self
        if forward {
            // The card on top is the first new one from the position on. The next one comes after it.
            place.position = new.filter { $0 >= position }.dropFirst().first ?? queue.count
        } else {
            place.position = new.last { $0 < position } ?? new.first ?? 0
        }
        return place
    }

    /// No new card is left, so the whole set is through.
    var isThrough: Bool { !queue.indices.contains { $0 >= position && !queue[$0].isPractice } }
}
