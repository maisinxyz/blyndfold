/// Remembers which text is being read and who wants to hear when it ends, so that every text reports exactly once.
@MainActor
final class NowReading<Text: AnyObject> {
    private var now: (text: Text, whenDone: (Bool) -> Void)?

    func start(_ text: Text, whenDone: @escaping (_ wasStopped: Bool) -> Void) {
        end(wasStopped: true)
        now = (text, whenDone)
    }

    var isIdle: Bool { now == nil }
    func isReading(_ text: Text) -> Bool { now?.text === text }

    /// Reports a moment later, never inside this call: the listener may start the next text, and that must not
    /// happen halfway through another start. False if nothing was being read.
    @discardableResult
    func end(wasStopped: Bool) -> Bool {
        guard let old = now else { return false }
        now = nil
        Task { old.whenDone(wasStopped) }
        return true
    }
}
