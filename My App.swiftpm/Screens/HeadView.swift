import SwiftUI
import RealityKit

/// The 3D bust. Drag anywhere on it; it follows the finger and springs back when let go.
struct HeadView: View {
    var source: ManualSource
    var settings = HeadSettings()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var rig = HeadRig()
    @State private var loaded = false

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
                rig.attach(bust, settings: settings)
                rig.stepEveryFrame(of: content, following: source, settings: settings)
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
        .gesture(HeadTouch(source: source, headWidth: settings.size))
        .allowsHitTesting(loaded)  // no answers from a head nobody can see
        .onChange(of: reduceMotion, initial: true) { rig.reduceMotion = reduceMotion }
        .accessibilityElement()
        .accessibilityLabel("Head")
        .accessibilityHint("Double tap and hold, then drag to turn, nod or lean the head.")
        .accessibilityHidden(!loaded)  // no head on screen: VoiceOver must not announce one
    }
}
