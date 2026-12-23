import SwiftUI
import RealityKit

/// The 3D bust. Drag anywhere on it; it follows the finger and springs back when let go.
struct HeadView: View {
    var sideways: Sideways
    var settings = HeadSettings()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rig = HeadRig()
    @State private var loaded = false
    // Resets on its own when the gesture ends or the system cancels it (a call, Control Centre), where onEnded may not run.
    @GestureState private var dragging = false

    var body: some View {
        RealityView { content in
            content.camera = .virtual
            let camera = PerspectiveCamera()
            camera.camera.fieldOfViewInDegrees = settings.cameraFieldOfView
            camera.position = [0, settings.cameraHeight, settings.cameraDistance]
            content.add(camera)
            // The lamps belong to the scene, not to the bust, so they stay still when the head turns.
            for lamp in settings.lamps {
                let light = DirectionalLight()
                light.light.color = lamp.color
                light.light.intensity = lamp.brightness
                light.look(at: .zero, from: lamp.from, relativeTo: nil)
                content.add(light)
            }
            // Until the file loads, the head's space stays empty (ui-spec 5.4 [P]).
            guard let url = AppFiles.url("blyndfold-head", ext: "usdz") else {
                HeadRig.log.error("blyndfold-head.usdz is missing")
                return
            }
            do {
                let bust = try await Entity(contentsOf: url)
                content.add(bust)
                rig.attach(bust)
                rig.stepEveryFrame(of: content, settings: settings)  // only now: a drag before this waits for the head
                loaded = true
            } catch {
                HeadRig.log.error("Could not load the head: \(error.localizedDescription)")
            }
        } placeholder: {
            Color.clear  // without this RealityView shows a spinner
        }
        .frame(width: settings.drawnWidth, height: settings.size)
        .mask(LinearGradient(stops: [.init(color: .black, location: settings.fadeStart),
                                     .init(color: .clear, location: settings.fadeEnd)],
                             startPoint: .top, endPoint: .bottom))
        .opacity(loaded ? 1 : 0)
        .animation(.easeOut(duration: settings.fadeInTime), value: loaded)  // a fade is fine with Reduce Motion
        .frame(width: settings.size, height: settings.size)  // layout and touch keep the head area
        .contentShape(Rectangle())
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { drag in
                    rig.target = DragAngle.angles(dx: drag.translation.width, dy: drag.translation.height,
                                                  headWidth: settings.size, sideways: sideways)
                    rig.spring = Spring(mass: settings.dragMass, stiffness: settings.dragStiffness,
                                        damping: 2 * settings.dragDampingFraction
                                            * (settings.dragStiffness * settings.dragMass).squareRoot())
                }
                .updating($dragging) { _, isDragging, _ in isDragging = true }
        )
        .onChange(of: dragging) { _, isDragging in
            guard !isDragging else { return }
            rig.target = (0, 0, 0)
            rig.spring = reduceMotion
                // Reduce Motion: same speed, critically damped, so no wobble (ui-spec 7).
                ? Spring(mass: settings.releaseMass, stiffness: settings.releaseStiffness,
                         damping: 2 * (settings.releaseStiffness * settings.releaseMass).squareRoot())
                : Spring(mass: settings.releaseMass, stiffness: settings.releaseStiffness,
                         damping: settings.releaseDamping)
        }
        .accessibilityElement()
        .accessibilityLabel("Head")
        .accessibilityHint("Drag to turn, nod or lean the head.")
    }
}
