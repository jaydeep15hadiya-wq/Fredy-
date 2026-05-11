import AVFoundation
import Speech
import SwiftUI
import Combine

class AIAssistantManager: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    
    // MARK: - App State
    @Published var isListening = false
    @Published var isThinking = false
    @Published var isSpeaking = false
    @Published var statusText = "Initializing..."
    @Published var audioLevel: CGFloat = 0.0
    // MARK: - Command Bridge
        // This closure passes parsed commands back to the main UI to save in SwiftData
        var onCommandParsed: ((String, [String]) -> Void)?
    // MARK: - Engines
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US"))
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    private let speechSynthesizer = AVSpeechSynthesizer()
    
    private var silenceTimer: Timer?
    private var isProcessingResponse = false // The "Gatekeeper" flag
    
    // MARK: - CONFIGURATION
    private let apiKey = "AIzaSyBzhSNM0BZtT3okU5kpMpwfjZTxEAOUYXI"
    private let modelName = "gemini-2.5-flash"
    
    override init() {
        super.init()
        speechSynthesizer.delegate = self
        requestPermissions()
        
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.0) {
            self.startListeningContinuous()
        }
    }
    
    private func requestPermissions() {
        SFSpeechRecognizer.requestAuthorization { _ in }
        AVAudioSession.sharedInstance().requestRecordPermission { _ in }
    }
    
    // MARK: - 1. Continuous Listening
    private func startListeningContinuous() {
        // Reset the gatekeeper
        isProcessingResponse = false
        
        guard !audioEngine.isRunning else { return }
        
        isListening = true
        statusText = "Listening..."
        
        // Clean up previous tasks
        recognitionTask?.cancel()
        recognitionTask = nil
        
        let audioSession = AVAudioSession.sharedInstance()
        try? audioSession.setCategory(.playAndRecord, mode: .measurement, options: [.duckOthers, .defaultToSpeaker])
        try? audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let req = recognitionRequest else { return }
        req.shouldReportPartialResults = true
        
        let inputNode = audioEngine.inputNode
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        inputNode.removeTap(onBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak self] (buffer, _) in
            self?.recognitionRequest?.append(buffer)
            self?.updateAudioLevel(buffer: buffer)
        }
        
        audioEngine.prepare()
        try? audioEngine.start()
        
        recognitionTask = speechRecognizer?.recognitionTask(with: req) { [weak self] result, error in
            guard let self = self else { return }
            
            if let result = result {
                let userText = result.bestTranscription.formattedString
                
                // 1. Reset silence timer whenever the user speaks
                self.silenceTimer?.invalidate()
                
                // 2. If it's been 1.5 seconds since the last word, OR it's a final result:
                self.silenceTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { _ in
                    self.triggerAIProcessing(with: userText)
                }
                
                if result.isFinal {
                    self.triggerAIProcessing(with: userText)
                }
            }
            
            if error != nil {
                self.stopListeningForProcessing()
            }
        }
    }
    
    // Helper to prevent double-firing
    private func triggerAIProcessing(with text: String) {
        guard !isProcessingResponse && !text.isEmpty else { return }
        isProcessingResponse = true // Lock the gate
        
        silenceTimer?.invalidate()
        stopListeningForProcessing()
        
        Task {
            await askAI(question: text)
        }
    }
    
    private func stopListeningForProcessing() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        isListening = false
        DispatchQueue.main.async { self.audioLevel = 0.0 }
    }
    
    // MARK: - SYSTEM CONTEXT MEMORY
        // The main view will continuously feed your Life Admin and Pipeline data into this variable
        var currentSystemContext: String = ""
        
    // MARK: - 2. Thinking (Gemini API)
        private func askAI(question: String) async {
            DispatchQueue.main.async {
                self.statusText = "Thinking..."
                self.isThinking = true
            }
            
            // CONTEXT & COMMAND INJECTION
            let fullPrompt = """
            System: You are Fredy, a highly advanced AI assistant. 
            Current System Data: \(self.currentSystemContext)
            Rule 1: Answer the user's query in one or two short sentences.
            Rule 2: If the user asks you to log an expense, add a task, or create a project, you MUST append a command block to the very end of your response formatted exactly like this: <CMD>action_name|param1|param2</CMD>
            
            Valid Actions:
            - log_finance|Amount|Merchant (Example: <CMD>log_finance|500|Harikrushna Village</CMD>)
            - add_task|Task Name|Category (Example: <CMD>add_task|Calculus Homework|University</CMD>)
            - add_project|Project Name|Status (Example: <CMD>add_project|GTR Edit|Concept</CMD>)
            
            User: \(question)
            """
            
            let urlString = "https://generativelanguage.googleapis.com/v1beta/models/\(modelName):generateContent?key=\(apiKey)"
            guard let url = URL(string: urlString) else { return }
            
            let jsonPayload: [String: Any] = [
                "contents": [["parts": [["text": fullPrompt]]]],
                "generationConfig": ["temperature": 0.7, "maxOutputTokens": 100]
            ]
            
            var request = URLRequest(url: url)
            request.httpMethod = "POST"
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.httpBody = try? JSONSerialization.data(withJSONObject: jsonPayload)
            
            do {
                let (data, _) = try await URLSession.shared.data(for: request)
                if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let candidates = json["candidates"] as? [[String: Any]],
                   let firstCandidate = candidates.first,
                   let content = firstCandidate["content"] as? [String: Any],
                   let parts = content["parts"] as? [[String: Any]],
                   let textResponse = parts.first?["text"] as? String {
                    
                    var finalSpokenText = textResponse.trimmingCharacters(in: .whitespacesAndNewlines)
                    
                    // THE SILENT PARSER: Extract the <CMD> block
                    if let startRange = finalSpokenText.range(of: "<CMD>"),
                       let endRange = finalSpokenText.range(of: "</CMD>") {
                        
                        let rawCmd = String(finalSpokenText[startRange.upperBound..<endRange.lowerBound])
                        let components = rawCmd.components(separatedBy: "|")
                        
                        if components.count >= 2 {
                            let action = components[0]
                            let params = Array(components.dropFirst())
                            
                            // Send the command back to ContentView
                            DispatchQueue.main.async {
                                self.onCommandParsed?(action, params)
                            }
                        }
                        
                        // Remove the <CMD> tag so Fredy doesn't read it out loud!
                        finalSpokenText.removeSubrange(startRange.lowerBound..<endRange.upperBound)
                    }
                    
                    speakResponse(finalSpokenText.trimmingCharacters(in: .whitespacesAndNewlines))
                    
                } else {
                    restartListeningFlow()
                }
            } catch {
                restartListeningFlow()
            }
        }
    
    // MARK: - 3. Speaking
    private func speakResponse(_ text: String) {
        DispatchQueue.main.async {
            self.isThinking = false
            self.isSpeaking = true
            self.statusText = "Speaking..."
            
            let utterance = AVSpeechUtterance(string: text)
            utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
            utterance.rate = 0.5
            
            self.speechSynthesizer.speak(utterance)
        }
    }
    
    func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        restartListeningFlow()
    }
    
    private func restartListeningFlow() {
        DispatchQueue.main.async {
            self.isSpeaking = false
            self.isThinking = false
            self.startListeningContinuous()
        }
    }
    
    // MARK: - Utility
    private func updateAudioLevel(buffer: AVAudioPCMBuffer) {
        guard let channelData = buffer.floatChannelData?[0] else { return }
        let frameLength = Int(buffer.frameLength)
        var rms: Float = 0.0
        for i in 0..<frameLength {
            rms += channelData[i] * channelData[i]
        }
        rms = sqrt(rms / Float(frameLength))
        let normalized = min(max(CGFloat(rms) * 10.0, 0.0), 1.0)
        DispatchQueue.main.async { self.audioLevel = normalized }
    }
}
