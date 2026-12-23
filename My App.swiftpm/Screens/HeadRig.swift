import RealityKit
import SwiftUI
import os

/// Holds the loaded bust and draws it: a spring follows the manual source, one step per rendered frame.
@MainActor
final class HeadRig {
    static let log = Logger(subsystem: "Blyndfold", category: "Head")

    var reduceMotion = false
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

    func stepEveryFrame(of content: RealityViewCameraContent, following source: ManualSource, settings: HeadSettings) {
        // weak: the rig owns this subscription, so if it also held the rig, neither would ever be freed.
        frameUpdates = content.subscribe(to: SceneEvents.Update.self) { [weak self] event in
            source.frame()  // before step, which stops early when the head is at rest: a still finger must keep counting
            self?.step(event.deltaTime, following: source, settings: settings)
        }
    }

    private func step(_ dt: TimeInterval, following source: ManualSource, settings: HeadSettings) {
        let goal = [source.angles.pitch, source.angles.yaw, source.angles.roll]
        guard drawn != goal || velocity != [0, 0, 0] else { return }  // at rest: nothing to move
        let spring = source.touching ? settings.dragSpring
            : reduceMotion ? settings.calmReleaseSpring : settings.releaseSpring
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
