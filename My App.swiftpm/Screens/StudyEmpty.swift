import SwiftUI

/// Study without any set (picture 69).
struct StudyEmpty: View {
    let lookAtStarterSets: () -> Void
    var createSet: () -> Void = {}  // only used with `StudySizes.canCreateSets`

    var body: some View {
        Spacer(minLength: StudySizes.leastGap)
        drawing
        Spacer(minLength: StudySizes.leastGap)
        VStack(alignment: .leading, spacing: 26) {
            VStack(alignment: .leading, spacing: 12) {
                StudyText("Add your first set", font: LookFont(44, .bold, spacing: -0.045))
                    .foregroundStyle(LookColors.white)
                    .minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                Text("Make your own, or start with one of ours.")
                    .look(LookFont(18, .regular, lineHeight: 1.42))
                    .foregroundStyle(LookColors.softText)
            }
            .fixedSize(horizontal: false, vertical: true)
            VStack(spacing: LookSpacing.buttons) {
                if StudySizes.canCreateSets {
                    Button("Create a new set", action: createSet).buttonStyle(LookButton(.main))
                }
                Button(action: lookAtStarterSets) {
                    Text("Look at the starter sets").foregroundStyle(LookColors.white)
                }
                .buttonStyle(LookButton(.quiet))
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 10)
    }

    /// A blank card with a plus on two dashed cards. [P] A tap on it is the same as the first button.
    private var drawing: some View {
        let shape = RoundedRectangle(cornerRadius: LookCorner.standard)
        return ZStack {
            ForEach([-7.0, 4.0], id: \.self) { angle in
                shape
                    .fill(StudyColors.dashedCard)
                    .strokeBorder(StudyColors.cardLine, style: StrokeStyle(lineWidth: 1.5, dash: [4, 3]))
                    .rotationEffect(.degrees(angle))
            }
            shape
                .fill(StudyColors.card)
                .strokeBorder(LookColors.missedDay, lineWidth: 1)
                .overlay {
                    Image(systemName: "plus")
                        .font(.system(size: 36, weight: .medium))
                        .foregroundStyle(LookColors.white)
                }
        }
        .frame(width: 232, height: 150)
        .onTapGesture { if StudySizes.canCreateSets { createSet() } }
        .accessibilityHidden(true)  // the button has the words
    }
}
