import ARKit
import AVFoundation
import Vision

/// The front camera, read by ARKit and by Vision at the same time. Both get the same pictures, so one run compares them fairly.
/// Pictures are used live and never kept.
@MainActor
final class FaceCamera: NSObject {
    var onFace: (_ source: String, HeadSample) -> Void = { _, _ in }   // `time` is on the one clock
    var onEvent: (String) -> Void = { _ in }
    var onFailure: (Error) -> Void = { _ in }

    private let session = ARSession()
    private var visionIsBusy = false

    static func allow() async throws {
        guard await AVCaptureDevice.requestAccess(for: .video) else { throw Problem.refused("Camera") }
        guard ARFaceTrackingConfiguration.isSupported else { throw Problem.other("This device has no face tracking, so T-05 cannot run on it.") }
    }

    func start() {
        session.delegate = self   // without a queue of its own, ARKit calls on the main thread
        session.run(ARFaceTrackingConfiguration(), options: [.resetTracking, .removeExistingAnchors])
    }

    func stop() { session.pause() }

    private func read(_ frame: ARFrame) {
        let time = frame.timestamp
        if let face = frame.anchors.lazy.compactMap({ $0 as? ARFaceAnchor }).first, face.isTracked {
            func axis(_ c: simd_float4) -> SIMD3<Double> { [Double(c.x), Double(c.y), Double(c.z)] }
            let m = face.transform
            onFace("arkit", .arKit(time: time, x: axis(m.columns.0), y: axis(m.columns.1), z: axis(m.columns.2)))
        }
        guard !visionIsBusy else { return }   // a slower phone skips pictures and never falls behind
        visionIsBusy = true
        nonisolated(unsafe) let picture = frame.capturedImage   // only read, by one reader at a time
        Task {
            defer { visionIsBusy = false }
            do {
                // The picture lies on its side: the top of the head is at the left edge when the phone stands upright.
                let faces = try await DetectFaceRectanglesRequest().perform(on: picture, orientation: .right)
                guard let face = faces.max(by: { $0.boundingBox.height < $1.boundingBox.height }) else { return }
                func radians(_ angle: Measurement<UnitAngle>) -> Double { angle.converted(to: .radians).value }
                onFace("vision", .vision(time: time, pitch: radians(face.pitch), yaw: radians(face.yaw), roll: radians(face.roll)))
            } catch {
                onEvent("vision error: \(error.localizedDescription)")
            }
        }
    }
}

extension FaceCamera: ARSessionDelegate {
    nonisolated func session(_ session: ARSession, didUpdate frame: ARFrame) {
        MainActor.assumeIsolated { read(frame) }
    }

    nonisolated func session(_ session: ARSession, didFailWithError error: Error) {
        DispatchQueue.main.async { self.onFailure(error) }
    }
}
