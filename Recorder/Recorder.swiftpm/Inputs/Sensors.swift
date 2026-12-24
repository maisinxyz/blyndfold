import CoreLocation
import CoreMotion
import os
import simd

/// AirPods, phone, GPS and vehicle. Head readings come in on a queue of their own, and their arrival is written down there:
/// opening a microphone can hold up the main thread, and that must not look like a gap in the readings. All the rest uses the main thread.
@MainActor
final class Sensors: NSObject {
    var onHead: (HeadSample, _ arrival: Double) -> Void = { _, _ in }   // `time` is on the one clock, `arrival` on the one that counts sleep
    var onLine: (_ time: Double, _ line: (Double) -> String) -> Void = { _, _ in }
    var onShake: (_ time: Double, _ size: Double) -> Void = { _, _ in }   // of the phone, in g
    var onEvent: (String) -> Void = { _ in }
    var onDisconnect: () -> Void = {}

    private let headphones = CMHeadphoneMotionManager()
    private let phone = CMMotionManager()
    private let activity = CMMotionActivityManager()
    private let location = CLLocationManager()
    private var side: CMDeviceMotion.SensorLocation?
    private var lastProblem = ""
    private var hasAskedAgain = false   // until the next reading
    private let headQueue: OperationQueue = {
        let queue = OperationQueue()
        queue.maxConcurrentOperationCount = 1
        return queue
    }()
    private let newest = OSAllocatedUnfairLock(initialState: 0.0)
    /// When the newest head reading arrived, on the one clock. Right even while the main thread is held up.
    var lastArrival: Double { newest.withLock { $0 } }

    override init() {
        super.init()
        headphones.delegate = self
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// The first call shows the iOS motion box.
    func startHead() {
        headphones.stopDeviceMotionUpdates()
        headphones.startDeviceMotionUpdates(to: headQueue) { @Sendable [weak self, newest] motion, error in
            let now = Clock.now, arrival = Clock.withSleep
            guard let m = motion else {
                let words = error?.localizedDescription ?? "no reading"
                DispatchQueue.main.async { self?.headProblem(words) }
                return
            }
            newest.withLock { $0 = now }
            let sample = HeadSample.airPods(time: m.timestamp, pitch: m.attitude.pitch, yaw: m.attitude.yaw, roll: m.attitude.roll,
                                            rate: [m.rotationRate.x, m.rotationRate.y, m.rotationRate.z],
                                            accel: [m.userAcceleration.x, m.userAcceleration.y, m.userAcceleration.z],
                                            gravity: [m.gravity.x, m.gravity.y, m.gravity.z])
            let side = m.sensorLocation
            DispatchQueue.main.async { self?.head(sample, arrival: arrival, side: side) }
        }
    }

    private func head(_ sample: HeadSample, arrival: Double, side: CMDeviceMotion.SensorLocation) {
        if side != self.side {
            self.side = side
            onEvent("head sensor: \(side == .headphoneLeft ? "left" : side == .headphoneRight ? "right" : "unknown side")")
        }
        lastProblem = ""
        hasAskedAgain = false
        onHead(sample, arrival)
    }

    /// iOS can send the same error again and again. Once is enough.
    private func headProblem(_ words: String) {
        guard words != lastProblem else { return }
        lastProblem = words
        onEvent("head motion error: \(words)")
    }

    func startPhone(rate: Double) {
        phone.deviceMotionUpdateInterval = 1 / rate
        phone.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let m = motion else { return }
            MainActor.assumeIsolated {
                let push = m.userAcceleration
                self?.onShake(m.timestamp, simd_length(SIMD3(push.x, push.y, push.z)))
                self?.onLine(m.timestamp) { t in
                    let q = m.attitude.quaternion
                    return Line.phone(t: t, rate: [m.rotationRate.x, m.rotationRate.y, m.rotationRate.z],
                                      accel: [m.userAcceleration.x, m.userAcceleration.y, m.userAcceleration.z],
                                      gravity: [m.gravity.x, m.gravity.y, m.gravity.z],
                                      attitude: simd_quatd(ix: q.x, iy: q.y, iz: q.z, r: q.w))
                }
            }
        }
    }

    /// The time written is when the phone told us, because T-09 asks how fast that is.
    func startActivity() {
        activity.startActivityUpdates(to: .main) { [weak self] reading in
            guard let a = reading else { return }
            MainActor.assumeIsolated {
                self?.onLine(Clock.now) { t in
                    Line.activity(t: t, automotive: a.automotive, stationary: a.stationary,
                                  confidence: a.confidence == .high ? "high" : a.confidence == .medium ? "medium" : "low")
                }
            }
        }
    }

    /// Open, decide before the bus rides: GPS stops while the phone is locked, because there is no location background mode.
    /// With the screen dark in the pocket it goes on.
    func startLocation() { location.startUpdatingLocation() }

    /// Everything but the head, which stays live on the screen.
    func stopRecording() {
        phone.stopDeviceMotionUpdates()
        activity.stopActivityUpdates()
        location.stopUpdatingLocation()
    }

    // MARK: Permissions. Each one asks if iOS has not asked yet, and throws with its name if it is refused.

    func allowMotion() async throws {
        while CMHeadphoneMotionManager.authorizationStatus() == .notDetermined { try await Task.sleep(for: .seconds(0.2)) }
        guard CMHeadphoneMotionManager.authorizationStatus() == .authorized else { throw Problem.refused("Motion & Fitness") }
    }

    func allowLocation() async throws {
        if location.authorizationStatus == .notDetermined { location.requestWhenInUseAuthorization() }
        while location.authorizationStatus == .notDetermined { try await Task.sleep(for: .seconds(0.2)) }
        guard [.authorizedWhenInUse, .authorizedAlways].contains(location.authorizationStatus) else { throw Problem.refused("Location") }
        guard location.accuracyAuthorization == .fullAccuracy else { throw Problem.refused("Precise Location") }
    }
}

extension Sensors: CMHeadphoneMotionManagerDelegate {
    // iOS uses the queue of the readings for these.
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        DispatchQueue.main.async {
            self.onEvent("head motion connected")
            let connected = Clock.now
            // No header promises that the readings go on by themselves. Asked only once until one comes,
            // because iOS may answer with another "connected", and that would go round for ever.
            Task {
                try? await Task.sleep(for: .seconds(RecorderSettings().askAgainAfter))
                guard self.lastArrival < connected, !self.hasAskedAgain else { return }
                self.hasAskedAgain = true
                self.onEvent("asked for head readings again")
                self.startHead()
            }
        }
    }

    nonisolated func headphoneMotionManagerDidDisconnect(_ manager: CMHeadphoneMotionManager) {
        DispatchQueue.main.async {
            self.onEvent("head motion disconnected")
            self.onDisconnect()
        }
    }
}

extension Sensors: CLLocationManagerDelegate {
    nonisolated func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        let readings = locations.map { (Clock.time(of: $0.timestamp), $0.speed, $0.horizontalAccuracy) }
        DispatchQueue.main.async {
            for (time, speed, accuracy) in readings { self.onLine(time) { Line.gps(t: $0, speed: speed, accuracy: accuracy) } }
        }
    }

    nonisolated func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        let words = error.localizedDescription
        DispatchQueue.main.async { self.onEvent("gps error: \(words)") }
    }
}

/// Why a recording did not start, or stopped, in words for the screen.
nonisolated enum Problem: LocalizedError {
    case refused(String), other(String)

    var errorDescription: String? {
        switch self {
        case .refused(let name): "\(name) is not allowed, so the recording did not start. Turn it on in the Settings app, under Apps, Recorder."
        case .other(let words): words
        }
    }
}
