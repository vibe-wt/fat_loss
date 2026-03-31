import Foundation
import AVFoundation
import Speech

/// 语音交互服务：封装了语音识别 (STT) 和 语音合成 (TTS)
@MainActor
class AudioInteractionService: NSObject, ObservableObject, SFSpeechRecognizerDelegate, AVSpeechSynthesizerDelegate {
    
    // MARK: - Published States
    @Published var isListening: Bool = false
    @Published var isSpeaking: Bool = false
    @Published var recognizedText: String = ""
    @Published var errorMessage: String? = nil
    
    // Voice Configuration
    var currentVoiceStyle: AIVoiceStyle {
        let raw = UserDefaults.standard.string(forKey: "ai_voice_style") ?? AIVoiceStyle.energeticFemale.rawValue
        return AIVoiceStyle(rawValue: raw) ?? .energeticFemale
    }
    
    // MARK: - Core Components
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "zh-CN"))!
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    private let audioEngine = AVAudioEngine()
    
    private let synthesizer = AVSpeechSynthesizer()
    
    // Callbacks
    var onSpeechEnd: ((String) -> Void)?
    var onSpeakEnd: (() -> Void)?
    
    override init() {
        super.init()
        speechRecognizer.delegate = self
        synthesizer.delegate = self
        setupAudioSession()
        
        // Debug: 启动时打印可用的中文语音
        #if DEBUG
        AIVoiceStyle.listAvailableChineseVoices()
        #endif
    }
    
    // MARK: - Setup
    
    private func setupAudioSession() {
        do {
            let session = AVAudioSession.sharedInstance()
            // 使用 playAndRecord + voiceChat 模式，模拟真实通话体验
            // defaultToSpeaker 确保默认用扬声器出声
            // allowBluetooth / allowBluetoothA2DP 支持蓝牙音频设备
            try session.setCategory(
                .playAndRecord,
                mode: .voiceChat,
                options: [.defaultToSpeaker, .allowBluetooth, .allowBluetoothA2DP]
            )
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            print("Audio session setup error: \(error.localizedDescription)")
            errorMessage = "音频设置失败：" + error.localizedDescription
        }
    }
    
    // MARK: - Permissions
    
    func requestPermissions(completion: @escaping (Bool) -> Void) {
        SFSpeechRecognizer.requestAuthorization { authStatus in
            DispatchQueue.main.async {
                switch authStatus {
                case .authorized:
                    AVAudioSession.sharedInstance().requestRecordPermission { granted in
                        DispatchQueue.main.async {
                            completion(granted)
                        }
                    }
                default:
                    completion(false)
                }
            }
        }
    }
    
    // MARK: - Speech to Text (Listening)
    
    func startListening() {
        guard !audioEngine.isRunning else { return }
        
        // 如果正在说话，停止它
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        // 确保音频会话活跃
        setupAudioSession()
        
        recognizedText = ""
        errorMessage = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        
        let audioSession = AVAudioSession.sharedInstance()
        do {
            try audioSession.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            errorMessage = "激活音频会话失败。"
        }
        
        recognitionRequest = SFSpeechAudioBufferRecognitionRequest()
        guard let recognitionRequest = recognitionRequest else {
            errorMessage = "无法创建语音识别请求。"
            return
        }
        
        recognitionRequest.shouldReportPartialResults = true
        // 允许使用设备端离线识别以提升响应速度（如果模型支持）
        if #available(iOS 13, *) {
            recognitionRequest.requiresOnDeviceRecognition = true
        }
        
        let inputNode = audioEngine.inputNode
        
        // Enable Voice Processing for hardware echo cancellation (crucial for full duplex)
        if #available(iOS 13.0, *) {
            try? inputNode.setVoiceProcessingEnabled(true)
        }
        
        let recordingFormat = inputNode.outputFormat(forBus: 0)
        
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { buffer, _ in
            self.recognitionRequest?.append(buffer)
        }
        
        audioEngine.prepare()
        do {
            try audioEngine.start()
            isListening = true
        } catch {
            errorMessage = "音频引擎启动失败。"
        }
        
        recognitionTask = speechRecognizer.recognitionTask(with: recognitionRequest) { [weak self] result, error in
            guard let self = self else { return }
            
            if let result = result {
                let newText = result.bestTranscription.formattedString
                
                // Detection: Interruption
                // If AI is speaking and user starts talking (significant text change), stop AI
                if self.isSpeaking && newText.count > self.recognizedText.count + 2 {
                    DispatchQueue.main.async {
                        self.stopSpeaking()
                    }
                }
                
                self.recognizedText = newText
                
                // Detection: Silence (Auto-turn taking)
                // Reset timer whenever new speech is recognized
                DispatchQueue.main.async {
                    self.silenceTimer?.invalidate()
                    self.silenceTimer = Timer.scheduledTimer(withTimeInterval: 1.5, repeats: false) { [weak self] _ in
                        Task { @MainActor [weak self] in
                            guard let self = self else { return }
                            if self.isListening && !self.recognizedText.isEmpty {
                                // Full Duplex: submit text but keep listening
                                let final = self.recognizedText
                                self.recognizedText = ""
                                self.restartListening()
                                self.onSpeechEnd?(final)
                            }
                        }
                    }
                }
            }
            
            if error != nil || (result?.isFinal ?? false) {
                DispatchQueue.main.async {
                    self.silenceTimer?.invalidate()
                    self.stopAudioEngine()
                }
            }
        }
    }
    
    private var silenceTimer: Timer?
    
    private func restartListening() {
        stopAudioEngine()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
            self.startListening()
        }
    }
    
    func stopListening() {
        guard isListening else { return }
        
        stopAudioEngine()
        
        // Call the block with final text
        if !recognizedText.isEmpty {
            let final = recognizedText
            recognizedText = ""
            onSpeechEnd?(final)
        }
    }
    
    private func stopAudioEngine() {
        audioEngine.stop()
        audioEngine.inputNode.removeTap(onBus: 0)
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        isListening = false
    }
    
    // MARK: - Text to Speech (Speaking)
    
    func speak(text: String, style: AIVoiceStyle? = nil) {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        
        guard !text.isEmpty else { return }
        
        // 确保音频会话正确配置
        setupAudioSession()
        
        let activeStyle = style ?? currentVoiceStyle
        
        // 将长文本分段，在标点处自然停顿，提高自然度
        let segments = splitTextIntoSegments(text)
        
        for (index, segment) in segments.enumerated() {
            let utterance = AVSpeechUtterance(string: segment)
            utterance.voice = activeStyle.synthesisVoice
            utterance.rate = activeStyle.rate
            utterance.pitchMultiplier = activeStyle.pitchMultiplier
            utterance.volume = 1.0
            
            // 第一段加 preUtteranceDelay 模拟自然思考停顿
            if index == 0 {
                utterance.preUtteranceDelay = activeStyle.preUtteranceDelay
            }
            
            // 段落之间的自然停顿
            if index < segments.count - 1 {
                utterance.postUtteranceDelay = 0.15
            }
            
            if index == 0 {
                isSpeaking = true
            }
            synthesizer.speak(utterance)
        }
    }
    
    /// 将文本按句号/感叹号/问号/逗号分段，控制每段长度以提升 TTS 自然度
    private func splitTextIntoSegments(_ text: String) -> [String] {
        // 按中文句子分隔符分割
        let separators = CharacterSet(charactersIn: "。！？；\n")
        let rawParts = text.components(separatedBy: separators)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
        
        // 如果分段太少（整段话没有句号），就当作整体
        if rawParts.isEmpty { return [text] }
        
        // 将短句和对应的标点还原回去
        var segments: [String] = []
        var searchStart = text.startIndex
        for part in rawParts {
            if let range = text.range(of: part, range: searchStart..<text.endIndex) {
                var end = range.upperBound
                // 把后面的标点也带上
                if end < text.endIndex {
                    let nextChar = text[end]
                    if "。！？；".contains(nextChar) {
                        end = text.index(after: end)
                    }
                }
                segments.append(String(text[range.lowerBound..<end]))
                searchStart = end
            }
        }
        
        return segments.isEmpty ? [text] : segments
    }
    
    /// 专供设置页面预览声音使用
    func previewVoiceStyle(_ style: AIVoiceStyle) {
        // 激活一下 AudioSession 确保能出声
        setupAudioSession()
        speak(text: style.previewText, style: style)
    }
    
    func stopSpeaking() {
        if synthesizer.isSpeaking {
            synthesizer.stopSpeaking(at: .immediate)
        }
        isSpeaking = false
    }
    
    // MARK: - AVSpeechSynthesizerDelegate
    
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        Task { @MainActor in
            // 只有在队列中没有更多 utterance 时才标记结束
            if !synthesizer.isSpeaking {
                self.isSpeaking = false
                self.onSpeakEnd?()
            }
        }
    }
    
    nonisolated func speechSynthesizer(_ synthesizer: AVSpeechSynthesizer, didCancel utterance: AVSpeechUtterance) {
        Task { @MainActor in
            self.isSpeaking = false
        }
    }
}
