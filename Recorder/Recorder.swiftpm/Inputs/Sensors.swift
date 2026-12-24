import CoreLocation
import CoreMotion
import simd

/// AirPods, phone, GPS and vehicle. Everything arrives on the main thread: about 80 small readings a second need no other one.
@MainActor
final class Sensors: NSObject {
    var onHead: (HeadSample) -> Void = { _ in }          // `time` is on the one clock
    var onLine: (_ time: Double, _ line: (Double) -> String) -> Void = { _, _ in }
    var onEvent: (String) -> Void = { _ in }
    var onDisconnect: () -> Void = {}

    private let headphones = CMHeadphoneMotionManager()
    private let phone = CMMotionManager()
    private let activity = CMMotionActivityManager()
    private let location = CLLocationManager()
    private var side: CMDeviceMotion.SensorLocation?

    override init() {
        super.init()
        headphones.delegate = self
        location.delegate = self
        location.desiredAccuracy = kCLLocationAccuracyBest
    }

    /// The first call shows the iOS motion box.
    func startHead() {
        headphones.stopDeviceMotionUpdates()
        headphones.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let motion else { return }
            MainActor.assumeIsolated { self?.head(motion) }
        }
    }

    private func head(_ m: CMDeviceMotion) {
        if m.sensorLocation != side {
            side = m.sensorLocation
            onEvent("head sensor: \(m.sensorLocation == .headphoneLeft ? "left" : m.sensorLocation == .headphoneRight ? "right" : "unknown side")")
        }
        onHead(.airPods(time: m.timestamp, pitch: m.attitude.pitch, yaw: m.attitude.yaw, roll: m.attitude.roll,
                        rate: [m.rotationRate.x, m.rotationRate.y, m.rotationRate.z],
                        accel: [m.userAcceleration.x, m.userAcceleration.y, m.userAcceleration.z],
                        gravity: [m.gravity.x, m.gravity.y, m.gravity.z]))
    }

    func startPhone(rate: Double) {
        phone.deviceMotionUpdateInterval = 1 / rate
        phone.startDeviceMotionUpdates(to: .main) { [weak self] motion, _ in
            guard let m = motion else { return }
            MainActor.assumeIsolated {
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
    // iOS uses the queue of the readings for these, which is the main one.
    nonisolated func headphoneMotionManagerDidConnect(_ manager: CMHeadphoneMotionManager) {
        DispatchQueue.main.async { self.onEvent("head motion connected") }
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
