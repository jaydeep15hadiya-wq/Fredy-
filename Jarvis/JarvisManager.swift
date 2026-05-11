import Foundation
import Speech
import AVFoundation
import GoogleGenerativeAI
import Combine

@MainActor
class FredyManager: NSObject, ObservableObject, SFSpeechRecognizerDelegate, AVSpeechSynthesizerDelegate {
    
    @Published var FredyResponse = "Systems online. How can I help you today, Sir?"
    @Published var isListening = false
    @Published var transcript = ""
    @Published var status = "Initializing..."
    // ... the rest of your Apple Native Speech & Audio code ...
    
    private let synthesizer = AVSpeechSynthesizer()
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var audioEngine = AVAudioEngine()
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?

    // Gemini Setup
    private let model = GenerativeModel(name: "gemini-1.5-flash", apiKey: "AIzaSyCFBxym3yQ9h0hJlh3S335cHirc0Cf4DC4")

    func talk(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(identifier: "com.apple.voice.compact.en-GB.Daniel")
        utterance.rate = 0.52
        synthesizer.speak(utterance)
        status = text
    }

    func startFredy() {
        guard !isListening else { return }
        try? startRecording()
    }

    private func startRecording() throws {
        isListening = true
        recognitionTask?.cancel()
        recognitionTask = nil

        let audioSession = AVAudioSession.sharedInstance()
        try audioSession.setCategory(.record, mode: .measurement, options: .duckOthers)
        try audioSession.setActive(true, options: .notifyOthersOnDeactivation)

        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        let inputNode = audioEngine.inputNode
        recognitionRequest?.shouldReportPartialResults = true

        recognitionTask = speechRecognizer?.recognitionTask(with: recognitionRequest!) { result, error in
            if let result = result {
                let transcribed = result.bestTranscription.formattedString.lowercased()
                if transcribed.contains("Fredy") {
                    let command = transcribed.components(separatedBy: "Fredy").last ?? ""
                    if !command.isEmpty {
                        self.stopRecording()
                        self.processCommand(command.trimmingCharacters(in: .whitespaces))
                    }
                }
            }
        }

        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
    }

    func stopRecording() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        isListening = false
    }

    func processCommand(_ command: String) {
        if command.contains("time") {
            let time = Date().formatted(date: .omitted, time: .shortened)
            talk("Sir, it is currently \(time)")
        } else {
            Task {
                await askGemini(command)
            }
        }
    }

    func askGemini(_ prompt: String) async {
        status = "Thinking..."
        do {
            let response = try await model.generateContent("You are Fredy. Answer concisely in 2 sentences. User: \(prompt)")
            if let text = response.text {
                talk(text)
            }
        } catch {
            talk("I'm having trouble connecting to my neural network, Sir.")
        }
    }
}
