import AVFoundation

class FredyVoice {
    static let synthesizer = AVSpeechSynthesizer()
    
    static func say(_ text: String) {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-GB")
        utterance.pitchMultiplier = 1.0
        utterance.rate = 0.52
        utterance.volume = 1.0
        synthesizer.speak(utterance)
    }
}
