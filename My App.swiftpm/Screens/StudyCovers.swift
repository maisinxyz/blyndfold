import SwiftUI

/// The big cover behind the page and the status bar, in the look Full cover.
struct StudyFullCover: View {
    let study: StudyModel
    /// iPad and Mac: the page is narrower than the screen there, so the sides of the cover would show as hard edges. [P]
    let fadesSides: Bool

    var body: some View {
        GeometryReader { space in
            let side = space.size.width * StudySizes.coverShare
            ZStack {
                ForEach(study.covers.filter { $0.place == 0 }) { cover in
                    CoverPicture(cover.item.cover, size: side, corner: 0, hasLine: false).transition(.opacity)
                }
            }
            .animation(StudySizes.coverFade, value: study.middleCover)
            .frame(width: side, height: side)
            .mask {
                LinearGradient(stops: [.init(color: .black.opacity(0.35), location: 0), .init(color: .black, location: 0.24),
                                       .init(color: .black, location: 0.5), .init(color: .clear, location: 0.98)],
                               startPoint: .top, endPoint: .bottom)
            }
            .mask {
                let edge = fadesSides ? Color.clear : Color.black
                LinearGradient(stops: [.init(color: edge, location: 0), .init(color: .black, location: 0.2),
                                       .init(color: .black, location: 0.8), .init(color: edge, location: 1)],
                               startPoint: .leading, endPoint: .trailing)
            }
            .frame(width: space.size.width, alignment: .center)
        }
        .ignoresSafeArea(edges: .top)
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }
}

/// The part of the big cover above the name. A swipe on it changes the set.
struct StudyCoverSwipe: View {
    let study: StudyModel

    var body: some View {
        Color.clear
            .contentShape(Rectangle())
            .gesture(StudyDrag(moved: { _ in }, ended: { study.go(by: CoverMotion.change(by: $0)) }))
            .keepsSidewaysSwipes()
            .accessibilityHidden(true)  // the arrows do the same
    }
}

/// The cover between its neighbours, in the look Recent sets.
struct StudyCoverRow: View {
    let study: StudyModel
    @State private var drag = 0.0
    @State private var landed: Int?  // nil until the first cover is there, which is no landing
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.lookVibration) private var vibrates

    var body: some View {
        GeometryReader { space in
            let side = min(space.size.height, space.size.width)
            ZStack {
                ForEach(study.covers) { cover in
                    let spot = CoverMotion.spot(step: cover.place, drag: drag, side: Double(side))
                    CoverPicture(cover.item.cover, size: side)
                        .shadow(color: .black.opacity(0.6), radius: 17, y: 18)
                        .opacity(spot.brightness)
                        .scaleEffect(spot.scale)
                        .offset(x: spot.x)
                }
            }
            .id(reduceMotion ? study.middleCover : 0)  // a new row fades in over the old one, and nothing slides
            .transition(.opacity)
            .frame(width: space.size.width, height: space.size.height)
            .animation(reduceMotion ? StudySizes.fade : StudySizes.snap, value: study.middleCover)
        }
        .contentShape(Rectangle())
        .gesture(StudyDrag(moved: { if !reduceMotion { drag = $0 } }, ended: letGo))
        .keepsSidewaysSwipes()
        .accessibilityHidden(true)  // the arrows do the same
        .task(id: study.middleCover) {
            // A set that is passed quickly does not land: the next change stops this wait.
            if landed != nil, (try? await Task.sleep(for: .seconds(StudySizes.snapTime))) == nil { return }
            landed = study.middleCover
        }
        .sensoryFeedback(.selection, trigger: landed) { old, _ in old != nil && vibrates }
    }

    private func letGo(at drag: Double) {
        withAnimation(reduceMotion ? nil : StudySizes.snap) { self.drag = 0 }
        study.go(by: CoverMotion.change(by: drag))
    }
}
