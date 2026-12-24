import SwiftUI

struct HomeView: View {
    @Environment(Recorder.self) private var recorder
    @State private var files: [URL] = []
    @State private var deleting: URL?
    @State private var problem = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    LiveAngles()
                } footer: {
                    Text("Look down: pitch goes up. Turn right: yaw goes up. Lean right: roll goes up.")
                }
                Section("Do this before every recording") { links([.check]) }
                Section("Recordings for the movement reader") { links(Page.recordings) }
                Section("Tests") { links(Page.tests) }
                Section("Saved on this phone") {
                    if files.isEmpty { Text("Nothing yet") }
                    ForEach(files, id: \.self) { file in
                        HStack {
                            Text(file.deletingPathExtension().lastPathComponent)
                            Spacer()
                            ShareLink(item: file) { Image(systemName: "square.and.arrow.up") }
                                .accessibilityLabel("Share \(file.deletingPathExtension().lastPathComponent)")
                                .buttonStyle(.borderless)
                        }
                        .swipeActions { Button("Delete") { deleting = file }.tint(.red) }
                    }
                    if !problem.isEmpty { Text(problem) }
                }
            }
            .navigationTitle("Recorder")
            .onAppear { files = Recording.all() }
            .confirmationDialog("Delete this recording? It cannot be brought back.", isPresented: .init(get: { deleting != nil }, set: { if !$0 { deleting = nil } }),
                                titleVisibility: .visible, presenting: deleting) { file in
                Button("Delete", role: .destructive) {
                    do {
                        try FileManager.default.removeItem(at: file)
                        problem = ""
                    } catch { problem = error.localizedDescription }
                    files = Recording.all()
                }
            }
        }
        .task { await recorder.watchHead() }
    }

    private func links(_ pages: [Page]) -> some View {
        ForEach(pages) { page in
            NavigationLink { RunView(page: page) } label: {
                VStack(alignment: .leading) {
                    Text(page.title).font(.headline)
                    Text(page.time).font(.subheadline)
                }
                .padding(.vertical, 6)
            }
        }
    }
}

/// The angles of the head, in radians.
struct LiveAngles: View {
    @Environment(Recorder.self) private var recorder

    var body: some View {
        if let head = recorder.head {
            AngleRow(name: "AirPods", sample: head)
        } else {
            Text("No readings from the AirPods. Put both in.")
        }
        ForEach(recorder.faces.keys.sorted(), id: \.self) { AngleRow(name: $0 == "arkit" ? "ARKit" : "Vision", sample: recorder.faces[$0]!) }
    }
}

private struct AngleRow: View {
    var name: String
    var sample: HeadSample

    var body: some View {
        VStack(alignment: .leading) {
            Text(name).font(.subheadline)
            Text("pitch \(sample.pitch.short)   yaw \(sample.yaw.short)   roll \(sample.roll.short)").font(.title3.monospacedDigit())
        }
        .accessibilityElement(children: .combine)
    }
}
