import SwiftUI

/// Recent sets: the next three sets, and the way to all of them.
struct StudyRecentSets: View {
    let study: StudyModel
    let seeAll: () -> Void

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Recent sets")
                    .look(.sectionTitle)
                    .foregroundStyle(LookColors.white)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button(action: seeAll) {
                    Text("See all")
                        .look(LookFont(15, .medium))
                        .foregroundStyle(LookColors.softText)
                        .frame(minWidth: LookSpacing.touch, minHeight: LookSpacing.touch, alignment: .trailing)
                }
                .buttonStyle(LookPress())
            }
            .padding(.top, -11)  // the button is higher than its words, the space around it stays as in the picture
            HStack(alignment: .top, spacing: 10) {
                ForEach(study.tab.tiles) { set in tile(set) }
                // Two sets keep the size of three.
                ForEach(study.tab.tiles.count..<max(study.tab.tiles.count, StudySettings().tiles), id: \.self) { _ in
                    Color.clear.frame(height: 1)
                }
            }
        }
    }

    private func tile(_ set: StudySet) -> some View {
        Button { study.choose(set.id) } label: {
            VStack(alignment: .leading, spacing: 8) {
                Color.clear
                    .frame(height: StudySizes.tilePicture)
                    .overlay { CoverPicture(set.cover, corner: 0, hasLine: false).aspectRatio(1, contentMode: .fill) }
                    .clipShape(RoundedRectangle(cornerRadius: StudySizes.tilePictureCorner))
                Text(set.name)
                    .look(LookFont(14, .semibold, spacing: -0.01))
                    .foregroundStyle(LookColors.white)
                    .lineLimit(1)
                    .padding(.horizontal, 3)
            }
            .padding(8)
            .padding(.bottom, 2)
            .frame(maxWidth: .infinity, alignment: .leading)
            .lookCard(line: LookColors.strongLine)
        }
        .buttonStyle(LookPress())
        .accessibilityLabel(set.name)
    }
}
