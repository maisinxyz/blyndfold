import SwiftUI

/// The one screen every page uses: what to do, Start and Stop, and the result.
struct RunView: View {
    var page: Page
    @Environment(Recorder.self) private var recorder
    @State private var choice = ""
    @State private var hasRun = false   // the result on the recorder may be from another page
    @AppStorage("notes") private var notes = "home, sitting"
    @AppStorage("headphones") private var headphones = "AirPods 4"

    var body: some View {
        List {
            Section {
                Text(page.todo).font(.title3)
                Text(page.time)
            }
            if recorder.isRunning {
                Section {
                    Text(recorder.showing).font(.largeTitle.bold())
                    if recorder.file != nil { Text(recorder.since, style: .timer).font(.title2.monospacedDigit()) }
                    Text("Head lines saved: \(recorder.savedHeads)").monospacedDigit()
                }
            } else {
                Section {
                    if !page.choices.isEmpty {
                        Picker("Which one", selection: $choice) { ForEach(page.choices, id: \.self) { Text($0.replacing(" / ", with: ", ")) } }
                            .pickerStyle(.inline).labelsHidden()
                    }
                    LabeledContent("Headphones") { TextField("Headphones", text: $headphones) }
                    LabeledContent("Notes") { TextField("Notes", text: $notes) }
                }
            }
            Section {
                Button {
                    if recorder.isRunning { recorder.stop() } else {
                        hasRun = true
                        recorder.start(page, choice: choice, headphones: headphones, notes: notes)
                    }
                } label: {
                    Text(recorder.isRunning ? "Stop" : "Start").font(.title.bold()).frame(maxWidth: .infinity, minHeight: 60)
                }
                .buttonStyle(.borderedProminent)
                .tint(recorder.isRunning ? .red : .blue)
                .listRowInsets(EdgeInsets())
            }
            if hasRun, !recorder.isRunning {
                Section("Result") {
                    Text(recorder.result).textSelection(.enabled)
                    if let file = recorder.file {
                        ShareLink("Share the recording", item: file).font(.title3).frame(minHeight: 44)
                    }
                }
            }
            Section("Head now") { LiveAngles() }
        }
        .navigationTitle(page.title)
        .navigationBarTitleDisplayMode(.inline)
        .navigationBarBackButtonHidden(recorder.isRunning)
        .onAppear { if choice.isEmpty { choice = page.choices.first ?? "" } }
    }
}
