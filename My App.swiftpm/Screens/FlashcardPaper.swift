import CoreText
import SwiftUI

/// The paper flashcard of ui-spec 4.25: two cards behind, and one in front that turns around when `showsTerm` changes.
/// Give it the id of the question. Then a new card is a new view, and never shows its answer while the old one turns back.
struct FlashcardPaper: View {
    let term: String
    let meaning: String
    let showsTerm: Bool
    let width: CGFloat
    let tap: () -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        ZStack {
            ForEach(FlashcardLook.behind, id: \.turn) { card in
                shape.fill(card.color).offset(y: card.lower).rotationEffect(.degrees(card.turn))
            }
            Button(action: tap) { front }
                .buttonStyle(LookPress())
                .rotationEffect(.degrees(FlashcardLook.tilt))
        }
        .frame(width: width, height: FlashcardLook.height)
        // Only the side that shows is ever spoken.
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(showsTerm ? "Term, \(term)" : "Definition, \(meaning)")
        .accessibilityHint("Tap to flip")
        .accessibilityAddTraits(.isButton)
        .accessibilityAction { tap() }
    }

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: LookCorner.flashcard) }

    /// 0 shows the term, 1 the meaning.
    private var turn: Double { showsTerm ? 0 : 1 }

    private var front: some View {
        ZStack {
            paper
            side(.term(term, width: width), isBack: false)
            side(.meaning(meaning, width: width), isBack: true)
            FlashcardLook.redLine
                .frame(height: FlashcardLook.redLineHeight)
                .padding(.top, FlashcardLook.redLineTop)
                .frame(maxHeight: .infinity, alignment: .top)
        }
        .frame(width: width, height: FlashcardLook.height)
        .rotation3DEffect(.degrees(reduceMotion ? 0 : turn * 180), axis: (x: 0, y: 1, z: 0),
                          perspective: width / FlashcardLook.eyeDistance)
        .animation(FlashcardLook.flip, value: showsTerm)  // with Reduce Motion only the fade of the two sides
    }

    /// The white line inside the top edge: white, with the paper one point lower on top of it.
    private var paper: some View {
        shape.fill(LookColors.white)
            .overlay { shape.fill(FlashcardLook.paper).offset(y: 1) }
            .clipShape(shape)
            .shadow(color: .black.opacity(FlashcardLook.shadow), radius: FlashcardLook.shadowRadius, y: FlashcardLook.shadowLower)
    }

    /// The back is drawn mirrored, so that it reads the right way when the card has turned.
    private func side(_ writing: FlashcardWriting, isBack: Bool) -> some View {
        let shows = showsTerm != isBack
        return FlashcardSide(writing: writing, width: width, tap: tap)
            .clipShape(shape)
            .scaleEffect(x: isBack && !reduceMotion ? -1 : 1)
            .clipShape(FacingSide(isBack: isBack, turn: reduceMotion ? (isBack ? 1 : 0) : turn))
            .opacity(reduceMotion && !shows ? 0 : 1)
            .allowsHitTesting(shows)
    }
}

/// Shows a side of the card only while it faces the user: the front up to half the turn, the back after it.
private struct FacingSide: Shape {
    let isBack: Bool
    var turn: Double

    var animatableData: Double {
        get { turn }
        set { turn = newValue }
    }

    func path(in rect: CGRect) -> Path { (turn >= 0.5) == isBack ? Path(rect) : Path() }
}

/// The words of one side, cut into lines, and the size at which they fit.
private struct FlashcardWriting {
    let lines: [String]
    let size: CGFloat
    let spacing: CGFloat
    let isBigTerm: Bool

    /// One line, smaller when it is long. [P] Not under the smallest size: a whole sentence as a term is written like a meaning.
    static func term(_ text: String, width: CGFloat) -> FlashcardWriting {
        let look = FlashcardLook.self
        let line = text.components(separatedBy: .newlines).joined(separator: " ")
        let natural = LookHandwriting.width(of: line, size: look.termSize, spacing: look.termSpacing)
        let size = min(look.termSize, look.termSize * (width - 2 * look.inside) / max(natural, 1))
        guard size >= look.smallestSize else { return meaning(line, width: width) }
        return FlashcardWriting(lines: [line], size: size, spacing: look.termSpacing, isBigTerm: true)
    }

    /// As big as fits on the lines of the card. At the smallest size it may need more lines, and the card scrolls.
    static func meaning(_ text: String, width: CGFloat) -> FlashcardWriting {
        let look = FlashcardLook.self
        let room = width - look.inside - look.insideRight
        var size = look.meaningSize
        var lines = LookHandwriting.lines(of: text, size: size, spacing: look.meaningSpacing, width: room)
        while lines.count > look.lineCount, size > look.smallestSize {
            size -= 1
            lines = LookHandwriting.lines(of: text, size: size, spacing: look.meaningSpacing, width: room)
        }
        return FlashcardWriting(lines: lines, size: size, spacing: look.meaningSpacing, isBigTerm: false)
    }
}

/// The blue lines, and the words that stand on them.
private struct FlashcardSide: View {
    let writing: FlashcardWriting
    let width: CGFloat
    let tap: () -> Void

    var body: some View {
        if writing.lines.count > FlashcardLook.lineCount {
            ScrollView { rows(writing.lines).onTapGesture(perform: tap) }  // a scrolling part can keep a tap from the button around it
                .scrollBounceBehavior(.basedOnSize)
                .scrollIndicatorsFlash(onAppear: true)
                .environment(\.colorScheme, .light)  // a dark scroll bar, on the light paper
                .frame(width: width, height: FlashcardLook.height - FlashcardLook.redLineTop)
                .padding(.top, FlashcardLook.redLineTop)
        } else {
            rows(writing.isBigTerm ? [] : writing.lines)
                .padding(.top, FlashcardLook.redLineTop)
                .overlay(alignment: .top) {
                    if writing.isBigTerm {
                        words(writing.lines[0]).frame(width: width, height: FlashcardLook.termLine, alignment: .bottom)
                    }
                }
        }
    }

    private func rows(_ lines: [String]) -> some View {
        VStack(spacing: 0) {
            ForEach(0..<max(lines.count, FlashcardLook.lineCount), id: \.self) { row in
                words(row < lines.count ? lines[row] : "")
                    .offset(x: FlashcardLook.inside)
                    .frame(width: width, height: FlashcardLook.lineGap, alignment: .bottomLeading)
                    .background(alignment: .bottom) {
                        FlashcardLook.blueLine.frame(height: 1).offset(y: 1)  // right under the feet of the letters
                    }
            }
        }
        .padding(.bottom, FlashcardLook.height - FlashcardLook.redLineTop - CGFloat(FlashcardLook.lineCount) * FlashcardLook.lineGap)
        .contentShape(Rectangle())
    }

    /// Its bottom is where the letters stand, so a frame puts the letters and not the box on a line.
    private func words(_ line: String) -> some View {
        Text(verbatim: line)
            .font(Font(LookHandwriting.font(writing.size) as CTFont))
            .tracking(writing.size * writing.spacing)
            .foregroundStyle(FlashcardLook.ink)
            .lineLimit(1)
            .fixedSize()
            .alignmentGuide(.bottom) { $0[.firstTextBaseline] }
    }
}
