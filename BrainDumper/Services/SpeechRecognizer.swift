import Foundation
import Speech
import AVFoundation

@MainActor
final class SpeechRecognizer: ObservableObject {
    enum RecognizerError: LocalizedError {
        case notAuthorized
        case unavailable
        case audioSession(Error)

        var errorDescription: String? {
            switch self {
            case .notAuthorized:
                return "Microphone or speech permission denied. Enable in iOS Settings → Brain Dumper."
            case .unavailable:
                return "Speech recognizer is unavailable on this device."
            case .audioSession(let error):
                return "Audio session error: \(error.localizedDescription)"
            }
        }
    }

    @Published var transcript: String = ""
    @Published var isRecording: Bool = false
    @Published var lastError: String?

    private let recognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private let audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    func requestAuthorization() async -> Bool {
        let speechStatus: SFSpeechRecognizerAuthorizationStatus = await withCheckedContinuation { cont in
            SFSpeechRecognizer.requestAuthorization { status in
                cont.resume(returning: status)
            }
        }
        let micGranted: Bool = await withCheckedContinuation { cont in
            AVAudioApplication.requestRecordPermission { granted in
                cont.resume(returning: granted)
            }
        }
        return speechStatus == .authorized && micGranted
    }

    func start() async {
        lastError = nil
        transcript = ""

        let authorized = await requestAuthorization()
        guard authorized else {
            lastError = RecognizerError.notAuthorized.errorDescription
            return
        }

        guard let recognizer, recognizer.isAvailable else {
            lastError = RecognizerError.unavailable.errorDescription
            return
        }

        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            lastError = RecognizerError.audioSession(error).errorDescription
            return
        }

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        // Allow Apple's server-side recognizer; on-device is faster but less accurate.
        request.requiresOnDeviceRecognition = false
        self.recognitionRequest = request

        let inputNode = audioEngine.inputNode
        let format = inputNode.outputFormat(forBus: 0)

        inputNode.removeTap(onBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in
            request.append(buffer)
        }

        audioEngine.prepare()
        do {
            try audioEngine.start()
        } catch {
            lastError = "Failed to start audio engine: \(error.localizedDescription)"
            return
        }

        isRecording = true

        recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
            guard let self else { return }
            Task { @MainActor in
                if let result {
                    self.transcript = result.bestTranscription.formattedString
                }
                if let error {
                    // SFSpeechRecognitionTask emits an error when audio ends; suppress it
                    // once we've already stopped recording so it doesn't clobber the UI.
                    if self.isRecording {
                        self.lastError = error.localizedDescription
                    }
                }
            }
        }
    }

    func stop() {
        guard isRecording else { return }
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionTask?.finish()
        recognitionRequest = nil
        recognitionTask = nil
        isRecording = false
    }
}
