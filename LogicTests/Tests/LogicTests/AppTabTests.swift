import Foundation
import Testing
@testable import Logic

struct AppTabTests {
    private static let root = URL(filePath: #filePath).deletingLastPathComponent().appending(path: "../../..").standardized

    @Test func fiveTabsWithStudyInTheMiddleAndFirst() {
        #expect(AppTab.allCases.map(\.name) == ["Settings", "Sets", "Study", "Stats", "Break"])
        #expect(AppTab.first == .study)
    }

    // MARK: Swiping

    @Test func toTheLeftBringsTheNextTabAndToTheRightTheOneBefore() {
        #expect(AppTab.study.afterSwipe(moved: -50) == .stats)
        #expect(AppTab.study.afterSwipe(moved: 50) == .sets)
    }

    @Test func aShortSwipeChangesNothing() {
        for moved in [-49.0, 0, 49] { #expect(AppTab.study.afterSwipe(moved: moved) == .study) }
    }

    @Test func thereIsNothingPastTheEnds() {
        #expect(AppTab.settings.afterSwipe(moved: 300) == .settings)
        #expect(AppTab.break.afterSwipe(moved: -300) == .break)
    }

    @Test func swipingGoesThroughAllTabsOneByOne() {
        var tab = AppTab.settings, seen = [tab]
        while tab.afterSwipe(moved: -300) != tab {
            tab = tab.afterSwipe(moved: -300)
            seen.append(tab)
        }
        #expect(seen == AppTab.allCases)
    }

    @Test func scrollingUpOrDownIsNoSwipe() {
        #expect(AppTab.isSwipe(x: 200, y: 20))
        #expect(AppTab.isSwipe(x: -200, y: 100))
        #expect(!AppTab.isSwipe(x: 20, y: 200))
        #expect(!AppTab.isSwipe(x: -100, y: 100))
        #expect(!AppTab.isSwipe(x: 0, y: 0))
    }

    // MARK: Pictures

    /// The filled icon is the one of the kit, and nothing but the colours inside its shapes may differ.
    @Test(arguments: AppTab.allCases)
    func theChosenTabHasTheKitsIconFilledWithDarkBlue(tab: AppTab) throws {
        let name = tab.name.lowercased()
        let kit = try String(contentsOf: Self.root.appending(path: "ui-kit/icons/\(name).svg"), encoding: .utf8)
        let app = try String(contentsOf: Self.root.appending(path: "My App.swiftpm/Assets.xcassets/Tabs/tab-\(name).imageset/tab-\(name).svg"), encoding: .utf8)
        let end = try #require(kit.firstIndex(of: ">"))
        let filled = kit[end...].replacingOccurrences(of: "\"none\"", with: "\"#16235A\"").replacingOccurrences(of: "currentColor", with: "#ffffff")
        #expect(app == kit[..<end] + filled)
        #expect(app.contains("#16235A"))
    }

    @Test(arguments: Covers.all)
    func everyCoverHasItsFileUnchanged(cover: String) throws {
        let app = try Data(contentsOf: Self.root.appending(path: "My App.swiftpm/Resources/\(cover).webp"))
        #expect(try app == Data(contentsOf: Self.root.appending(path: "ui-kit/covers/\(cover).webp")))
    }
}
