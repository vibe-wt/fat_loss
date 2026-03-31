import SwiftUI
import AVFoundation

enum AIVoiceStyle: String, CaseIterable, Identifiable {
    case energeticFemale = "energetic_female"
    case gentleFemale = "gentle_female"
    case sunshineMale = "sunshine_male"
    case matureMale = "mature_male"
    
    var id: String { self.rawValue }
    
    var displayName: String {
        switch self {
        case .energeticFemale: return "活力女声 (小脂)"
        case .gentleFemale: return "温柔女声 (小雅)"
        case .sunshineMale: return "阳光男声 (小亮)"
        case .matureMale: return "成熟男声 (大健)"
        }
    }
    
    var icon: String {
        switch self {
        case .energeticFemale: return "figure.run"
        case .gentleFemale: return "heart.fill"
        case .sunshineMale: return "sun.max.fill"
        case .matureMale: return "shield.fill"
        }
    }
    
    var color: Color {
        switch self {
        case .energeticFemale: return .orange
        case .gentleFemale: return .pink
        case .sunshineMale: return .blue
        case .matureMale: return .indigo
        }
    }
    
    var languageCode: String {
        return "zh-CN"
    }
    
    // MARK: - Voice Identifier Priority List
    // Each style maps to a unique set of Apple voice identifiers.
    // The system will try them in order until it finds one available on this device.
    
    private var preferredVoiceIdentifiers: [String] {
        switch self {
        case .energeticFemale:
            // Lili: Premium Chinese female, bright tone
            return [
                "com.apple.voice.premium.zh-CN.Lili",
                "com.apple.voice.enhanced.zh-CN.Lili",
                "com.apple.voice.compact.zh-CN.Ting-Ting",
                "com.apple.ttsbundle.Ting-Ting-compact",
                "com.apple.voice.premium.zh-TW.Meijia",
                "com.apple.voice.enhanced.zh-TW.Meijia"
            ]
        case .gentleFemale:
            // Shanshan / Tian-Tian: Softer female voice
            return [
                "com.apple.voice.premium.zh-CN.Shanshan",
                "com.apple.voice.enhanced.zh-CN.Shanshan",
                "com.apple.voice.premium.zh-CN.Tian-Tian",
                "com.apple.voice.enhanced.zh-CN.Tian-Tian",
                "com.apple.voice.premium.zh-HK.Sinji",
                "com.apple.voice.enhanced.zh-HK.Sinji"
            ]
        case .sunshineMale:
            // Yu-xiang / Binbin: Younger male voice
            return [
                "com.apple.voice.premium.zh-CN.Binbin",
                "com.apple.voice.enhanced.zh-CN.Binbin",
                "com.apple.voice.premium.zh-CN.Yu-xiang",
                "com.apple.voice.enhanced.zh-CN.Yu-xiang",
                "com.apple.voice.compact.zh-CN.Binbin"
            ]
        case .matureMale:
            // Bowen: Deeper male voice
            return [
                "com.apple.voice.premium.zh-CN.Bowen",
                "com.apple.voice.enhanced.zh-CN.Bowen",
                "com.apple.voice.premium.zh-CN.Li-mu",
                "com.apple.voice.enhanced.zh-CN.Li-mu",
                "com.apple.voice.compact.zh-CN.Li-mu"
            ]
        }
    }
    
    private var isFemale: Bool {
        self == .energeticFemale || self == .gentleFemale
    }
    
    var synthesisVoice: AVSpeechSynthesisVoice? {
        let allVoices = AVSpeechSynthesisVoice.speechVoices()
        
        // 1. Try exact identifier match (highest priority)
        for identifier in preferredVoiceIdentifiers {
            if let voice = AVSpeechSynthesisVoice(identifier: identifier) {
                return voice
            }
        }
        
        // 2. Try matching by name keywords + quality, for zh-CN voices
        let chineseVoices = allVoices.filter {
            $0.language.hasPrefix("zh")
        }
        
        // Sort by quality: premium > enhanced > default
        let sortedVoices = chineseVoices.sorted { a, b in
            qualityRank(a.quality) > qualityRank(b.quality)
        }
        
        // Find gendered voice with best quality
        if let genderedVoice = sortedVoices.first(where: {
            $0.gender == (isFemale ? .female : .male)
        }) {
            return genderedVoice
        }
        
        // 3. Any zh-CN voice with best quality
        if let anyChineseVoice = sortedVoices.first {
            return anyChineseVoice
        }
        
        // 4. Last resort
        return AVSpeechSynthesisVoice(language: "zh-CN")
    }
    
    private func qualityRank(_ quality: AVSpeechSynthesisVoiceQuality) -> Int {
        switch quality {
        case .premium: return 3
        case .enhanced: return 2
        case .default: return 1
        @unknown default: return 0
        }
    }
    
    var rate: Float {
        switch self {
        case .energeticFemale: return AVSpeechUtteranceDefaultSpeechRate * 1.08
        case .gentleFemale: return AVSpeechUtteranceDefaultSpeechRate * 0.95
        case .sunshineMale: return AVSpeechUtteranceDefaultSpeechRate * 1.02
        case .matureMale: return AVSpeechUtteranceDefaultSpeechRate * 0.9
        }
    }
    
    var pitchMultiplier: Float {
        switch self {
        case .energeticFemale: return 1.15   // Slightly brighter
        case .gentleFemale: return 1.0       // Natural
        case .sunshineMale: return 1.05      // Slightly upbeat
        case .matureMale: return 0.9         // Slightly deeper
        }
    }
    
    var preUtteranceDelay: TimeInterval {
        switch self {
        case .energeticFemale: return 0.05
        case .gentleFemale: return 0.15
        case .sunshineMale: return 0.08
        case .matureMale: return 0.2
        }
    }
    
    var previewText: String {
        switch self {
        case .energeticFemale: return "嘿！今天也要加油运动哦，我看好你！"
        case .gentleFemale: return "没关系的，偶尔一次犒劳自己也很重要，我们明天继续努力。"
        case .sunshineMale: return "早安！今天的核心训练准备好了吗？让我们开始吧！"
        case .matureMale: return "自律是解决问题的唯一途径。坚持下去，你会感谢现在的自己。"
        }
    }
    
    // MARK: - Debug Helper
    
    /// 打印设备上所有可用的中文语音（仅供调试使用）
    static func listAvailableChineseVoices() {
        let voices = AVSpeechSynthesisVoice.speechVoices()
            .filter { $0.language.hasPrefix("zh") }
            .sorted { $0.language < $1.language }
        
        print("══════ 设备可用中文语音 (\(voices.count)) ══════")
        for v in voices {
            let genderStr: String
            switch v.gender {
            case .female: genderStr = "♀"
            case .male: genderStr = "♂"
            default: genderStr = "?"
            }
            let qualityStr: String
            switch v.quality {
            case .premium: qualityStr = "★★★"
            case .enhanced: qualityStr = "★★"
            case .default: qualityStr = "★"
            @unknown default: qualityStr = "-"
            }
            print("  \(genderStr) [\(qualityStr)] \(v.name) | \(v.language) | \(v.identifier)")
        }
        print("══════════════════════════════════════")
    }
}
