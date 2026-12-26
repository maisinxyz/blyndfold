import SwiftUI

/// Every tunable number of Study (ui-spec 4.1, measured on a screen 390 wide). How things move is in `StudyMotionSettings`.
enum StudySizes {
    /// Module 10 builds New set. Then this is true, and `StudyEmpty` gets what its button opens.
    static let canCreateSets = false

    // The page.
    static let top: CGFloat = 20             // under the top row
    static let bottom: CGFloat = 16          // above the tab bar
    static let leastGap: CGFloat = 16        // between the parts. They share what is left of the height
    static let coverGap: CGFloat = 22        // the same in the cover look, where all of it is at the bottom
    static let nameGap: CGFloat = 14         // between the name and the bar
    static let arrow: CGFloat = 58

    // The art gets smaller on a low screen and grows on a wide one (D-57).
    static let cardInset: CGFloat = 14       // more than the margin of the page
    static let cardShape: CGFloat = 340 / 314
    static let leastCard: CGFloat = 230
    static let underCard: CGFloat = 32       // where the cards behind stick out
    static let cardPadding: CGFloat = 22
    static let coverShare: CGFloat = 560 / 390
    static let leastSwipeArea: CGFloat = 150 // above the name in the cover look
    static let besideCover: CGFloat = 50     // left and right of the cover in Recent sets
    static let leastCover: CGFloat = 200
    static let tilePicture: CGFloat = 62
    static let tilePictureCorner: CGFloat = 12

    // Text that must fit.
    static let nameSteps: [CGFloat] = [1, 0.9, 0.8, 0.7, 0.6, 0.5]  // then a second line (ui-spec 3.13)
    static let cardSteps: [CGFloat] = [1, 0.9, 0.8, 0.7]            // then it scrolls

    // Time. The curves are the ones of the drawings.
    static let flip = Animation.timingCurve(0.3, 0.8, 0.3, 1, duration: 0.5)
    static let fly = Animation.timingCurve(0.35, 0.6, 0.3, 1, duration: 0.5)
    static let springBack = Animation.spring(duration: 0.4, bounce: 0.25)  // [P]
    static let coverFade = Animation.easeInOut(duration: 0.5)
    static let snapTime = 0.45
    static let snap = Animation.timingCurve(0.2, 0.9, 0.3, 1, duration: snapTime)
    static let fade = Animation.easeInOut(duration: 0.3)                   // [P] with Reduce Motion
}

/// The colours that only the cards of Study have (ui-spec 4.1). All others are in `LookColors`.
enum StudyColors {
    static let cardTop = Color(.sRGB, red: 0x24 / 255, green: 0x26 / 255, blue: 0x2C / 255)
    static let cardBottom = Color(.sRGB, red: 0x14 / 255, green: 0x15 / 255, blue: 0x19 / 255)
    static let cardLine = Color(.sRGB, red: 0x4A / 255, green: 0x4D / 255, blue: 0x56 / 255)
    static let answerWord = Color(.sRGB, red: 0xB9 / 255, green: 0xC2 / 255, blue: 0xE4 / 255)
    static let dashedCard = Color(.sRGB, red: 0x0F / 255, green: 0x10 / 255, blue: 0x13 / 255)

    static let card = LinearGradient(stops: [.init(color: cardTop, location: 0), .init(color: cardBottom, location: 0.7)],
                                     startPoint: UnitPoint(x: 0.2, y: 0), endPoint: UnitPoint(x: 0.8, y: 1))
}

/// Study: go on at once, or flip through cards. This file picks the look and keeps the stack true when Study is left.
struct StudyTabView: View {
    let model: TabsModel
    @State private var study: StudyModel?
    @Environment(\.scenePhase) private var scenePhase
    // Also a Mac says .pad for an iPad app.
    private let isWide = UIDevice.current.userInterfaceIdiom != .phone

    var body: some View {
        VStack(spacing: 0) {
            TopRow(facts: model.topRow)
            if let study { page(study) }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background {
            if let study, study.tab.look == .cover, study.current != nil { StudyFullCover(study: study, fadesSides: isWide) }
        }
        .onAppear {
            var random = SystemRandomNumberGenerator()
            study = StudyModel(store: model.store, keeper: model.keeper, clock: LiveClock(), isWide: isWide, random: &random)
        }
        .onDisappear { study?.left() }
        .onChange(of: scenePhase) {
            if scenePhase == .background { study?.left() }
        }
    }

    @ViewBuilder private func page(_ study: StudyModel) -> some View {
        StudyPage(problems: model.problems) { size in
            if study.current == nil {
                StudyEmpty(lookAtStarterSets: { lookAtStarterSets(study) })
            } else {
                switch study.tab.look {
                case .cards: cards(study, width: size.width)
                case .cover: cover(study)
                case .recent: recent(study, width: size.width)
                }
            }
        }
    }

    // MARK: The three looks

    @ViewBuilder private func cards(_ study: StudyModel, width: CGFloat) -> some View {
        StudyCards(study: study, screenWidth: width)
            .frame(minHeight: StudySizes.leastCard + StudySizes.underCard,
                   maxHeight: max(StudySizes.leastCard, (width - 2 * (LookSpacing.margin + StudySizes.cardInset)) * StudySizes.cardShape)
                       + StudySizes.underCard)
            .layoutPriority(1)  // it takes the height first, the gaps share the rest
        gap
        StudySetName(study: study, font: LookType.setName.font)
        gap
        StudyButtons(study: study, start: { start(study) })
        gap
        chooseASet
    }

    @ViewBuilder private func cover(_ study: StudyModel) -> some View {
        StudyCoverSwipe(study: study)
            .frame(minHeight: StudySizes.leastSwipeArea, maxHeight: .infinity)
        VStack(spacing: StudySizes.coverGap) {
            StudySetName(study: study, font: LookType.coverName.font)
            StudyButtons(study: study, start: { start(study) })
            chooseASet
        }
        .padding(.top, StudySizes.coverGap)
    }

    @ViewBuilder private func recent(_ study: StudyModel, width: CGFloat) -> some View {
        StudyCoverRow(study: study)
            .padding(.horizontal, -LookSpacing.margin)  // the covers beside it reach the edges
            .frame(minHeight: StudySizes.leastCover, maxHeight: max(StudySizes.leastCover, width - 2 * StudySizes.besideCover))
            .layoutPriority(1)
        gap
        StudySetName(study: study, font: LookFont(38, .heavy, spacing: -0.045))
        gap
        StudyButtons(study: study, start: { start(study) })
        gap
        // [P] With one set there is nothing to show as recent.
        if study.canChange { StudyRecentSets(study: study, seeAll: openSets) } else { chooseASet }
    }

    private var gap: some View { Spacer(minLength: StudySizes.leastGap) }

    private var chooseASet: some View {
        Button("Choose a new set", action: openSets).buttonStyle(LookButton(.quiet))
    }

    // MARK: Where the buttons go

    private func start(_ study: StudyModel) {
        if let round = study.roundToStart() { model.start(round) }
    }

    private func openSets() {
        model.folder = nil
        model.open(.sets)
    }

    private func lookAtStarterSets(_ study: StudyModel) {
        // The file is there: without it the app shows only an error (`SessionModel.init`).
        guard let sets = try? StarterSets.load(from: AppFiles.url("starter-sets", ext: "json")),
              let folder = study.starterFolder(bringingBack: sets) else { return }  // not saved: the page says so at its top
        model.folder = folder
        model.open(.sets)
    }
}

/// The part under the top row. It fills the height, and scrolls when that is not enough. Problems with the files come first.
private struct StudyPage<Content: View>: View {
    let problems: [String]
    @ViewBuilder let content: (CGSize) -> Content
    @State private var fits = true

    var body: some View {
        GeometryReader { space in
            ScrollView {
                VStack(spacing: 0) {
                    ForEach(problems, id: \.self) { problem in
                        Label(problem, systemImage: "exclamationmark.triangle")
                            .look(.body)
                            .foregroundStyle(LookColors.softText)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .padding(.bottom, StudySizes.leastGap)
                    }
                    content(space.size)
                }
                .padding(.horizontal, LookSpacing.margin)
                .padding(.top, StudySizes.top)
                .padding(.bottom, StudySizes.bottom)
                .frame(minHeight: space.size.height)
            }
            .scrollBounceBehavior(.basedOnSize)
            .scrollClipDisabled(fits)  // or the corner of a card that flies off is cut. A page that scrolls must not go over the top row
            .onScrollGeometryChange(for: Bool.self) { $0.contentSize.height <= $0.containerSize.height + 1 } action: { _, new in fits = new }
        }
    }
}
