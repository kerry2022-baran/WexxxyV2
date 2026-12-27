import UIKit
import Speech
import AVFoundation

/// Streams microphone audio into SFSpeechRecognizer.
final class SpeechInput {
    private let engine = AVAudioEngine()
    private let recognizer = SFSpeechRecognizer() ?? SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?
    private var generation = 0
    private var onStop: (() -> Void)?

    var isRunning: Bool { return onStop != nil }

    func toggle(from host: UIViewController, button: UIButton, field: UITextField, changed: @escaping () -> Void) {
        Theme.bounce(button)
        if isRunning { return stop() }
        let session = AVAudioSession.sharedInstance()
        let speech = SFSpeechRecognizer.authorizationStatus()
        let mic = session.recordPermission

        if speech == .notDetermined || mic == .undetermined {
            host.showCard("messages would like to access the microphone", icon: "mic", actions: [
                CardAction("ok") { [weak self, weak host] _ in
                    SFSpeechRecognizer.requestAuthorization { _ in
                        session.requestRecordPermission { _ in
                            DispatchQueue.main.async {
                                guard let self = self, let host = host, host.view.window != nil else { return }
                                self.toggle(from: host, button: button, field: field, changed: changed)
                            }
                        }
                    }
                },
                CardAction("don't allow")
            ])
            return
        }
        guard speech == .authorized, mic == .granted else {
            host.showCard("microphone or speech access is off. turn both on in iphone settings.", icon: "mic", actions: [
                CardAction("open settings") { _ in
                    if let url = URL(string: UIApplication.openSettingsURLString) { UIApplication.shared.open(url) }
                },
                CardAction("not now")
            ])
            return
        }
        do {
            try start(field: field, changed: changed)
            button.backgroundColor = Theme.silver
            button.tintColor = .black
            onStop = { [weak button] in
                button?.backgroundColor = Theme.fill
                button?.tintColor = .white
            }
        } catch {
            stop()
            host.showCard("voice input is unavailable right now. check your connection and try again.", icon: "mic")
        }
    }

    private func start(field: UITextField, changed: @escaping () -> Void) throws {
        guard let recognizer = recognizer, recognizer.isAvailable else { throw APIError("unavailable") }
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)

        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        self.request = request

        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw APIError("no input") }
        input.removeTap(onBus: 0)
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in request.append(buffer) }
        engine.prepare()
        try engine.start()

        let prefix = field.text?.isEmpty == false ? field.text! + " " : ""
        generation += 1
        let current = generation
        task = recognizer.recognitionTask(with: request) { [weak self, weak field] result, error in
            DispatchQueue.main.async {
                guard let self = self, current == self.generation else { return }
                if let result = result {
                    field?.text = prefix + result.bestTranscription.formattedString
                    changed()
                }
                if error != nil || result?.isFinal == true { self.stop() }
            }
        }
    }

    func stop() {
        guard request != nil || onStop != nil else { return }
        generation += 1
        engine.stop()
        engine.inputNode.removeTap(onBus: 0)
        request?.endAudio()
        task?.cancel()
        request = nil
        task = nil
        onStop?()
        onStop = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
}
