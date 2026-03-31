import SwiftUI
import Speech
import AVFoundation

struct AIVoiceCallView: View {
    @Environment(\.dismiss) private var dismiss
    
    @Binding var messages: [ChatMessage]
    @ObservedObject var coachService: AICoachService
    
    @StateObject private var audioService = AudioInteractionService()
    
    @State private var callState: CallState = .connecting
    @State private var aiResponseText: String = ""
    @State private var userSpeakingText: String = ""
    
    // Call timer
    @State private var callStartTime: Date? = nil
    @State private var callDurationText: String = "00:00"
    @State private var callTimer: Timer? = nil
    
    // Animations
    @State private var pulsePhase: CGFloat = 0
    @State private var waveAmplitudes: [CGFloat] = Array(repeating: 0.3, count: 5)
    @State private var connectingDots: Int = 0
    @State private var showContent: Bool = false
    
    let context: UserContext
    
    private var voiceStyle: AIVoiceStyle {
        let raw = UserDefaults.standard.string(forKey: "ai_voice_style") ?? AIVoiceStyle.energeticFemale.rawValue
        return AIVoiceStyle(rawValue: raw) ?? .energeticFemale
    }
    
    enum CallState: Equatable {
        case connecting
        case aiSpeaking
        case userListening
        case aiThinking
        case error(String)
    }
    
    var body: some View {
        ZStack {
            // Background gradient — dark, immersive
            LinearGradient(
                colors: [
                    Color(hex: "0A0A1A"),
                    Color(hex: "141428"),
                    Color(hex: "1A1A3A")
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()
            
            VStack(spacing: 0) {
                // Top bar: status + timer
                topBar
                    .padding(.top, 8)
                
                Spacer()
                
                // Center: avatar + waveform
                avatarSection
                
                Spacer()
                
                // Subtitle area (what AI/user is saying)
                subtitleArea
                    .frame(height: 100)
                
                Spacer()
                
                // Bottom controls
                callControls
                    .padding(.bottom, 50)
            }
        }
        .onAppear {
            withAnimation(.easeOut(duration: 0.5)) {
                showContent = true
            }
            requestAndStartAudioSession()
            startAnimations()
        }
        .onDisappear {
            callTimer?.invalidate()
            audioService.stopListening()
            audioService.stopSpeaking()
        }
        .onChange(of: audioService.recognizedText) { _, newValue in
            userSpeakingText = newValue
            if callState != .userListening && !userSpeakingText.isEmpty {
                callState = .userListening
            }
        }
        .onChange(of: audioService.errorMessage) { _, newValue in
            if let err = newValue {
                callState = .error(err)
            }
        }
    }
    
    // MARK: - Top Bar
    
    private var topBar: some View {
        VStack(spacing: 6) {
            // Call status indicator
            HStack(spacing: 6) {
                if callState == .connecting {
                    ProgressView()
                        .progressViewStyle(.circular)
                        .scaleEffect(0.6)
                        .tint(.white.opacity(0.6))
                } else {
                    Circle()
                        .fill(Color.green)
                        .frame(width: 8, height: 8)
                        .shadow(color: .green, radius: 4)
                }
                
                Text(statusTitle)
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(.white.opacity(0.6))
            }
            
            // Coach name
            Text(voiceStyle.displayName)
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(.white)
            
            // Timer
            if callStartTime != nil {
                Text(callDurationText)
                    .font(.system(.subheadline, design: .monospaced))
                    .fontWeight(.medium)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .opacity(showContent ? 1 : 0)
    }
    
    private var statusTitle: String {
        switch callState {
        case .connecting: return "正在接通..."
        case .aiSpeaking: return "通话中"
        case .userListening: return "通话中"
        case .aiThinking: return "通话中"
        case .error: return "连接失败"
        }
    }
    
    // MARK: - Avatar Section
    
    private var avatarSection: some View {
        ZStack {
            // Ripple circles — always animate when in call
            ForEach(0..<3, id: \.self) { i in
                Circle()
                    .stroke(
                        voiceStyle.color.opacity(rippleOpacity(ring: i)),
                        lineWidth: 1.5
                    )
                    .frame(
                        width: 180 + CGFloat(i) * 50,
                        height: 180 + CGFloat(i) * 50
                    )
                    .scaleEffect(rippleScale(ring: i))
                    .animation(
                        .easeInOut(duration: 2.0 + Double(i) * 0.5)
                        .repeatForever(autoreverses: true)
                        .delay(Double(i) * 0.3),
                        value: pulsePhase
                    )
            }
            
            // Speaking waveform ring
            if callState == .aiSpeaking || callState == .userListening {
                WaveformRing(
                    amplitudes: waveAmplitudes,
                    color: callState == .aiSpeaking ? voiceStyle.color : AppTheme.accent,
                    radius: 85
                )
                .animation(.easeInOut(duration: 0.15), value: waveAmplitudes)
            }
            
            // Main avatar circle
            Circle()
                .fill(
                    LinearGradient(
                        colors: [
                            voiceStyle.color,
                            voiceStyle.color.opacity(0.6)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
                .frame(width: 140, height: 140)
                .shadow(color: voiceStyle.color.opacity(0.4), radius: 30, y: 5)
                .overlay(
                    // Icon based on style
                    Image(systemName: voiceStyle.icon)
                        .font(.system(size: 50, weight: .medium))
                        .foregroundStyle(.white)
                )
        }
        .opacity(showContent ? 1 : 0)
        .scaleEffect(showContent ? 1 : 0.8)
    }
    
    // MARK: - Subtitle Area
    
    private var subtitleArea: some View {
        VStack(spacing: 8) {
            if callState == .aiThinking {
                // Thinking dots animation
                HStack(spacing: 6) {
                    ForEach(0..<3, id: \.self) { i in
                        Circle()
                            .fill(.white.opacity(i <= connectingDots ? 0.8 : 0.2))
                            .frame(width: 8, height: 8)
                            .animation(.easeInOut(duration: 0.3), value: connectingDots)
                    }
                }
                Text("思考中...")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.4))
            } else {
                ScrollView {
                    Text(currentDisplayedText)
                        .font(.body)
                        .foregroundStyle(.white.opacity(0.85))
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 30)
                        .animation(.easeInOut(duration: 0.2), value: currentDisplayedText)
                }
            }
        }
    }
    
    private var currentDisplayedText: String {
        switch callState {
        case .aiSpeaking:
            return aiResponseText
        case .userListening:
            if !userSpeakingText.isEmpty { return userSpeakingText }
            if !audioService.recognizedText.isEmpty { return audioService.recognizedText }
            return "请说话..."
        case .connecting:
            return "正在连接你的 AI 教练..."
        default:
            return ""
        }
    }
    
    // MARK: - Call Controls
    
    private var callControls: some View {
        HStack(spacing: 50) {
            // Mute / Toggle mic button
            CallControlButton(
                icon: callState == .userListening ? "mic.fill" : "mic.slash.fill",
                label: callState == .userListening ? "静音" : "取消静音",
                color: callState == .userListening ? .white : .white.opacity(0.4),
                bgColor: callState == .userListening
                    ? .white.opacity(0.15)
                    : .white.opacity(0.08),
                action: toggleListening,
                isDisabled: callState == .connecting
            )
            
            // Hang up button
            Button(action: endCall) {
                ZStack {
                    Circle()
                        .fill(Color(hex: "E74C3C"))
                        .frame(width: 72, height: 72)
                        .shadow(color: Color(hex: "E74C3C").opacity(0.5), radius: 15, y: 5)
                    
                    Image(systemName: "phone.down.fill")
                        .font(.title)
                        .foregroundStyle(.white)
                        .rotationEffect(.degrees(135))
                }
            }
            
            // Speaker button (visual only, already default to speaker)
            CallControlButton(
                icon: "speaker.wave.2.fill",
                label: "扬声器",
                color: .white,
                bgColor: .white.opacity(0.15),
                action: {},
                isDisabled: false
            )
        }
        .opacity(showContent ? 1 : 0)
    }
    
    // MARK: - Ripple Helpers
    
    private func rippleOpacity(ring: Int) -> Double {
        let isActive = callState == .aiSpeaking || callState == .userListening
        return isActive ? 0.3 - Double(ring) * 0.08 : 0.1
    }
    
    private func rippleScale(ring: Int) -> CGFloat {
        let isActive = callState == .aiSpeaking || callState == .userListening
        if isActive {
            return 1.0 + pulsePhase * 0.08 * CGFloat(ring + 1)
        }
        return 1.0
    }
    
    // MARK: - Timer
    
    private func startCallTimer() {
        callStartTime = Date()
        callTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { _ in
            guard let start = callStartTime else { return }
            let elapsed = Int(Date().timeIntervalSince(start))
            let minutes = elapsed / 60
            let seconds = elapsed % 60
            DispatchQueue.main.async {
                callDurationText = String(format: "%02d:%02d", minutes, seconds)
            }
        }
    }
    
    // MARK: - Animations
    
    private func startAnimations() {
        // Pulse animation
        withAnimation(.easeInOut(duration: 2.0).repeatForever(autoreverses: true)) {
            pulsePhase = 1.0
        }
        
        // Connecting dots animation
        Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in
            DispatchQueue.main.async {
                connectingDots = (connectingDots + 1) % 4
            }
        }
        
        // Waveform animation (simulated)
        Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { _ in
            DispatchQueue.main.async {
                if callState == .aiSpeaking || callState == .userListening {
                    waveAmplitudes = (0..<5).map { _ in
                        CGFloat.random(in: 0.2...1.0)
                    }
                } else {
                    waveAmplitudes = Array(repeating: 0.3, count: 5)
                }
            }
        }
    }
    
    // MARK: - Logic
    
    private func requestAndStartAudioSession() {
        callState = .connecting
        audioService.requestPermissions { granted in
            if granted {
                startCallTimer()
                startAILoop()
            } else {
                callState = .error("未获得麦克风 / 语音识别权限")
            }
        }
    }
    
    private func toggleListening() {
        if callState == .userListening {
            audioService.stopListening()
        } else if callState == .aiSpeaking {
            audioService.stopSpeaking()
            userSpeakingText = ""
            aiResponseText = ""
            startUserListening()
        } else {
            userSpeakingText = ""
            startUserListening()
        }
    }
    
    private func startAILoop() {
        if messages.isEmpty {
            speakAIResponse(text: "你好\(context.name)，我是你的专属减脂教练\(voiceStyle.displayName.components(separatedBy: "(").last?.replacingOccurrences(of: ")", with: "") ?? "小脂")，有什么我可以帮你的？")
        } else {
            startUserListening()
        }
        
        audioService.onSpeechEnd = { finalText in
            guard !finalText.trimmingCharacters(in: .whitespaces).isEmpty else {
                self.startUserListening()
                return
            }
            self.userSpeakingText = finalText
            self.processUserMessage(finalText)
        }
        
        audioService.onSpeakEnd = {
            self.aiResponseText = ""
            self.startUserListening()
        }
    }
    
    private func startUserListening() {
        callState = .userListening
        audioService.startListening()
    }
    
    private func speakAIResponse(text: String) {
        callState = .aiSpeaking
        aiResponseText = text
        audioService.speak(text: text)
    }
    
    private func processUserMessage(_ text: String) {
        callState = .aiThinking
        
        Task {
            if let response = await coachService.sendMessage(
                userMessage: text,
                conversationHistory: messages,
                context: context
            ) {
                await MainActor.run {
                    self.speakAIResponse(text: response)
                }
            } else {
                await MainActor.run {
                    self.callState = .error(self.coachService.errorMessage ?? "未知错误")
                }
            }
        }
    }
    
    private func endCall() {
        callTimer?.invalidate()
        audioService.stopSpeaking()
        audioService.stopListening()
        dismiss()
    }
}

// MARK: - Call Control Button

private struct CallControlButton: View {
    let icon: String
    let label: String
    let color: Color
    let bgColor: Color
    let action: () -> Void
    let isDisabled: Bool
    
    var body: some View {
        Button(action: action) {
            VStack(spacing: 8) {
                ZStack {
                    Circle()
                        .fill(bgColor)
                        .frame(width: 56, height: 56)
                    
                    Image(systemName: icon)
                        .font(.title3)
                        .foregroundStyle(color)
                }
                
                Text(label)
                    .font(.caption2)
                    .foregroundStyle(.white.opacity(0.5))
            }
        }
        .disabled(isDisabled)
        .opacity(isDisabled ? 0.4 : 1.0)
    }
}

// MARK: - Waveform Ring

private struct WaveformRing: View {
    let amplitudes: [CGFloat]
    let color: Color
    let radius: CGFloat
    
    var body: some View {
        ZStack {
            ForEach(0..<amplitudes.count, id: \.self) { i in
                WaveformBar(amplitude: amplitudes[i], color: color)
                    .frame(width: 4, height: 20 + amplitudes[i] * 25)
                    .offset(y: -radius)
                    .rotationEffect(.degrees(Double(i) * (360.0 / Double(amplitudes.count))))
            }
            
            // Mirror to make it full circle
            ForEach(0..<amplitudes.count, id: \.self) { i in
                WaveformBar(amplitude: amplitudes[amplitudes.count - 1 - i], color: color)
                    .frame(width: 4, height: 20 + amplitudes[amplitudes.count - 1 - i] * 25)
                    .offset(y: -radius)
                    .rotationEffect(.degrees(Double(i + amplitudes.count) * (360.0 / Double(amplitudes.count * 2))))
            }
        }
    }
}

private struct WaveformBar: View {
    let amplitude: CGFloat
    let color: Color
    
    var body: some View {
        Capsule()
            .fill(
                LinearGradient(
                    colors: [color, color.opacity(0.3)],
                    startPoint: .bottom,
                    endPoint: .top
                )
            )
    }
}
