import AVFoundation

let voices = AVSpeechSynthesisVoice.speechVoices()
for v in voices {
    if v.language.hasPrefix("zh") {
        print("ID: \(v.identifier), Name: \(v.name), Quality: \(v.quality.rawValue), Gender: \(v.gender.rawValue), Lang: \(v.language)")
    }
}
