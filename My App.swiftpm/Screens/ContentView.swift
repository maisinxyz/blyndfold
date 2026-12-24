import SwiftUI

/// Every tunable number for the words above the head (ui-spec 4.8).
struct HeadWordsSettings {
    var size: CGFloat = 21
    var spacing: CGFloat = -0.025    // letter spacing, a share of the size
    var gapToHead: CGFloat = 5       // points
    var labelTime = 1.0              // seconds
    var smallest: CGFloat = 0.5      // very large text shrinks this far before anything is cut off
}

struct ContentView: View {
    // shortcut: stands in for the session's card type, remove in module 5.
    @State private var kind = CardKind.multipleChoice
    @State private var source = ManualSource()
    @State private var read: GestureEvent?  // the movement whose label shows now
    @State private var history = ""         // every label so far, for the drag tests
    @State private var showsSounds = false
    @State private var showsQuestions = false
    private let words = HeadWordsSettings()
    @ScaledMetric(relativeTo: .title3) private var size = HeadWordsSettings().size  // grows with the text size

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: words.gapToHead) {
                Text(read?.gesture.label ?? "Drag the head")
                    .font(.system(size: size, weight: .bold))
                    .tracking(size * words.spacing)
                    .foregroundStyle(read == nil ? Color(red: 164 / 255, green: 168 / 255, blue: 178 / 255) : .white)  // Muted text #A4A8B2 (ui-spec 3.1)
                    .lineLimit(1)  // always one line, so the head never jumps when the words change
                    .minimumScaleFactor(words.smallest)
                    .accessibilityIdentifier("Movement" + history)  // never spoken. The drag tests cannot miss a movement in it
                HeadView(source: source)
            }
            Picker("Card type", selection: $kind) {
                Text("Multiple choice").tag(CardKind.multipleChoice)
                Text("True or false").tag(CardKind.trueFalse)
                Text("This or that").tag(CardKind.thisOrThat)
            }
            .pickerStyle(.segmented)
            .frame(maxWidth: 360)
            .accessibilityLabel("Card type")
        }
        .padding(.horizontal, 20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .overlay(alignment: .top) {  // at the top: with very large text there is no room between the switch and the other button
            // shortcut: opens the page to hear and feel module 4, remove in module 5.
            Button { showsSounds = true } label: {
                Text("Sounds and voice")
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(words.smallest)
                    .frame(minHeight: 44)  // the whole height can be tapped
                    .contentShape(Rectangle())
            }
            .padding(.horizontal)
        }
        .overlay(alignment: .bottom) {  // an overlay takes no space, so the head stays where it is
            // shortcut: a stand-in to read the starter cards, remove in module 5.
            Button("Read the questions") { showsQuestions = true }
                .buttonStyle(.bordered)
                .controlSize(.large)
                .tint(.white)
                .lineLimit(1)  // very large text shrinks instead of growing up into the card types
                .minimumScaleFactor(words.smallest)
                .padding()
        }
        .background(Color(red: 10 / 255, green: 10 / 255, blue: 11 / 255))  // Background #0A0A0B (ui-spec 3.1)
        .preferredColorScheme(.dark)  // dark only (D-89)
        .sheet(isPresented: $showsSounds) { SoundCheckView() }
        .sheet(isPresented: $showsQuestions) {
            NavigationStack {
                CardListView()
                    .navigationTitle("Questions")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar {
                        ToolbarItem(placement: .confirmationAction) {
                            Button("Done") { showsQuestions = false }
                        }
                    }
            }
        }
        .onChange(of: kind, initial: true) { source.setUp(for: kind) }
        // The sheet stops new touches, but a finger already on the head keeps its touch. This makes it count for nothing.
        .onChange(of: [showsQuestions, showsSounds]) { source.setUp(for: kind) }
        .onAppear {
            // Holds the two values, not the view: the view holds the source, so they would keep each other in memory.
            source.onMovement = { [read = $read, history = $history] event in
                read.wrappedValue = event
                history.wrappedValue += "," + event.gesture.label
            }
        }
        .task(id: read?.end) {  // a new movement restarts the second, also when it is the same one again
            guard let label = read?.gesture.label else { return }
            var spoken = AttributedString(label)
            spoken.accessibilitySpeechAnnouncementPriority = .high  // or VoiceOver drops it while it is still talking
            AccessibilityNotification.Announcement(spoken).post()
            guard (try? await Task.sleep(for: .seconds(words.labelTime))) != nil else { return }
            read = nil
        }
    }
}
