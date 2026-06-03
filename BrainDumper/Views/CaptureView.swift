import SwiftUI
import SwiftData

struct CaptureView: View {
    @Environment(\.modelContext) private var context
    @StateObject private var recognizer = SpeechRecognizer()
    @State private var typedText: String = ""
    @State private var showSettings = false
    @State private var lastReassurance: String?
    @State private var lastTaskCount: Int = 0
    @State private var isProcessing = false
    @State private var errorMessage: String?
    @State private var showError = false

    /// Called once a dump has been processed (so the parent tab view can
    /// nudge the user toward the Today tab if it wants to).
    var onCaptured: (() -> Void)? = nil

    var body: some View {
        NavigationStack {
            VStack(spacing: 24) {
                Spacer()

                if let reassurance = lastReassurance, !recognizer.isRecording, !isProcessing {
                    VStack(spacing: 6) {
                        Text(reassurance)
                            .font(.title3)
                            .multilineTextAlignment(.center)
                            .foregroundStyle(.secondary)
                        if lastTaskCount > 0 {
                            Text("\(lastTaskCount) task\(lastTaskCount == 1 ? "" : "s") captured.")
                                .font(.caption)
                                .foregroundStyle(.tertiary)
                        }
                    }
                    .padding(.horizontal)
                    .transition(.opacity)
                }

                recordButton

                statusLine

                if let error = recognizer.lastError {
                    Text(error)
                        .font(.caption)
                        .foregroundStyle(.red)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal)
                }

                Spacer()

                DisclosureGroup("Or type it out") {
                    VStack(spacing: 10) {
                        TextEditor(text: $typedText)
                            .frame(minHeight: 100)
                            .padding(6)
                            .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.secondary.opacity(0.3)))
                        Button {
                            Task { await submitTyped() }
                        } label: {
                            Label("Send", systemImage: "paperplane.fill")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.borderedProminent)
                        .disabled(typedText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || isProcessing)
                    }
                    .padding(.top, 8)
                }
                .padding(.horizontal)
            }
            .padding(.vertical)
            .navigationTitle("Brain Dump")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        showSettings = true
                    } label: {
                        Image(systemName: "gearshape")
                    }
                }
            }
            .sheet(isPresented: $showSettings) { SettingsView() }
            .alert("Couldn't process that dump", isPresented: $showError, presenting: errorMessage) { _ in
                Button("Open Settings") { showSettings = true }
                Button("OK", role: .cancel) { }
            } message: { msg in
                Text(msg)
            }
        }
    }

    private var recordButton: some View {
        ZStack {
            Circle()
                .fill(recognizer.isRecording ? Color.red.opacity(0.85) : Color.accentColor)
                .frame(width: 200, height: 200)
                .shadow(color: .black.opacity(0.15), radius: recognizer.isRecording ? 20 : 8, y: 4)
                .scaleEffect(recognizer.isRecording ? 1.06 : 1.0)
                .animation(
                    recognizer.isRecording
                        ? .easeInOut(duration: 0.7).repeatForever(autoreverses: true)
                        : .default,
                    value: recognizer.isRecording
                )

            Image(systemName: recognizer.isRecording ? "stop.fill" : "mic.fill")
                .font(.system(size: 72, weight: .semibold))
                .foregroundStyle(.white)
        }
        .contentShape(Circle())
        .onTapGesture {
            Task { await toggleRecording() }
        }
        .disabled(isProcessing)
        .opacity(isProcessing ? 0.5 : 1.0)
    }

    @ViewBuilder
    private var statusLine: some View {
        if recognizer.isRecording {
            Text(recognizer.transcript.isEmpty ? "Listening…" : recognizer.transcript)
                .font(.body)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
                .frame(maxHeight: 160)
        } else if isProcessing {
            ProgressView("Organizing…")
                .font(.body)
        } else {
            Text("Tap and dump it all out.")
                .font(.headline)
                .foregroundStyle(.secondary)
        }
    }

    private func toggleRecording() async {
        if recognizer.isRecording {
            let captured = recognizer.transcript
            recognizer.stop()
            await submit(captured)
        } else {
            lastReassurance = nil
            lastTaskCount = 0
            await recognizer.start()
        }
    }

    private func submitTyped() async {
        let text = typedText.trimmingCharacters(in: .whitespacesAndNewlines)
        typedText = ""
        await submit(text)
    }

    private func submit(_ transcript: String) async {
        let trimmed = transcript.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }

        let dump = Dump(transcript: trimmed)
        context.insert(dump)
        try? context.save()

        isProcessing = true
        await DumpProcessor.shared.process(dump, in: context)
        isProcessing = false

        if dump.processingState == "failed" {
            errorMessage = dump.summary ?? "Unknown error."
            showError = true
            return
        }

        withAnimation {
            lastReassurance = dump.reassurance
            lastTaskCount = dump.tasks.count
        }
        // Only nudge to the Today tab after a successful dump.
        onCaptured?()
    }
}

#Preview {
    CaptureView()
}
