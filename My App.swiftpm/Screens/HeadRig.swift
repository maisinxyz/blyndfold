import RealityKit
import SwiftUI
import os

/// Holds the loaded bust and steps the spring once per rendered frame.
/// `target` is what the finger asks for (module 2 moves it into `Inputs/`);
/// `drawn` is the springing head, only for drawing.
@MainActor
final class HeadRig {
    static let log = Logger(subsystem: "Blyndfold", category: "Head")

    var target: (pitch: Double, yaw: Double, roll: Double) = (0, 0, 0)
    var spring = Spring()  // replaced on the first drag; the head is at rest until then
    private var frameUpdates: EventSubscription?
    private var drawn = [0.0, 0.0, 0.0]      // pitch, yaw, roll
    private var velocity = [0.0, 0.0, 0.0]
    private var model: ModelEntity?
    private var neck: Int?
    private var rest = simd_quatf()
    private var bust: Entity?

    func attach(_ bust: Entity, settings: HeadSettings) {
        self.bust = bust
        model = Self.findSkinned(bust)
        setUpLook(of: bust, settings: settings)
        neck = model?.jointNames.firstIndex { $0 == "neck" || $0.hasSuffix("/neck") }
        if let model, let neck {
            rest = model.jointTransforms[neck].rotation
        } else {
            rest = bust.orientation
            Self.log.error("No neck joint in the head; turning the whole bust")  // [P] fallback, 4.7
        }
    }

    private func setUpLook(of bust: Entity, settings: HeadSettings) {
        // RealityKit adds its own flat gray room light. Take the light from "none" instead, so only our lamps count.
        bust.components.set(ImageBasedLightComponent(source: .none))
        model?.components.set(ImageBasedLightReceiverComponent(imageBasedLight: bust))
        // The file's clear coat has strength 0, so it cannot be seen, but at its mirror smoothness (0.03)
        // RealityKit draws single black dots on the bright spots. Rough, it does not.
        if var material = model?.model?.materials.first as? PhysicallyBasedMaterial {
            material.clearcoatRoughness = .init(scale: settings.clearcoatRoughness)
            model?.model?.materials = [material]
        }
    }

    func stepEveryFrame(of content: RealityViewCameraContent, settings: HeadSettings) {
        // weak: the rig owns this subscription, so if it also held the rig, neither would ever be freed.
        frameUpdates = content.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            self?.step(event.deltaTime, settings: settings)
        }
    }

    private func step(_ dt: TimeInterval, settings: HeadSettings) {
        let goal = [target.pitch, target.yaw, target.roll]
        guard drawn != goal || velocity != [0, 0, 0] else { return }  // at rest: nothing to move
        for i in 0..<3 {
            spring.update(value: &drawn[i], velocity: &velocity[i], target: goal[i], deltaTime: dt)
        }
        // A spring only gets closer and closer, so end it by hand once nobody can see the difference.
        if (0..<3).allSatisfy({ abs(drawn[$0] - goal[$0]) < settings.restAngle && abs(velocity[$0]) < settings.restSpeed }) {
            drawn = goal
            velocity = [0, 0, 0]
        }
        apply(pitch: Float(drawn[0]), yaw: Float(drawn[1]), roll: Float(drawn[2]))
    }

    /// Signs of engineering-spec 4.3, drawn as a mirror: the bust faces the user (+z),
    /// so turning right moves the nose to screen right, leaning right tips the top to screen right.
    private func apply(pitch: Float, yaw: Float, roll: Float) {
        let turn = simd_quatf(angle: yaw, axis: [0, 1, 0])
            * simd_quatf(angle: pitch, axis: [1, 0, 0])   // chin toward the viewer = down
            * simd_quatf(angle: -roll, axis: [0, 0, 1])
        if let model, let neck {
            var joints = model.jointTransforms
            joints[neck].rotation = rest * turn
            model.jointTransforms = joints
        } else {
            bust?.orientation = turn * rest
        }
    }

    private static func findSkinned(_ entity: Entity) -> ModelEntity? {
        if let model = entity as? ModelEntity, !model.jointNames.isEmpty { return model }
        for child in entity.children {
            if let found = findSkinned(child) { return found }
        }
        return nil
    }
}
