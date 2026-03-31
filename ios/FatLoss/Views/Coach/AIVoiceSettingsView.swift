import SwiftUI
import AVFoundation

struct AIVoiceSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @AppStorage("ai_voice_style") private var selectedVoiceStyleRaw: String = AIVoiceStyle.energeticFemale.rawValue
    
    @StateObject private var previewService = AudioInteractionService()
    
    private var selectedStyle: AIVoiceStyle {
        AIVoiceStyle(rawValue: selectedVoiceStyleRaw) ?? .energeticFemale
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    VStack(spacing: AppTheme.spacingMD) {
                        Image(systemName: "waveform")
                            .font(.system(size: 40))
                            .foregroundStyle(AppTheme.accent)

                        Text("选择教练音色")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.textPrimary)
                        
                        Text("试听并选择最适合你的减脂教练声音。")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                    }
                    .padding(.top, AppTheme.spacingMD)

                    VStack(spacing: AppTheme.spacingSM) {
                        ForEach(AIVoiceStyle.allCases) { style in
                            VoiceStyleRow(
                                style: style,
                                isSelected: selectedStyle == style,
                                isPlaying: previewService.isSpeaking,
                                onSelect: {
                                    selectedVoiceStyleRaw = style.rawValue
                                    previewService.previewVoiceStyle(style)
                                },
                                onPreview: {
                                    previewService.previewVoiceStyle(style)
                                }
                            )
                        }
                    }
                    .padding(.horizontal, AppTheme.spacingLG)
                    
                    Spacer(minLength: 40)
                }
            }
            .background(AppTheme.bgPrimary)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(action: {
                        previewService.stopSpeaking()
                        dismiss()
                    }) {
                        Image(systemName: "xmark.circle.fill")
                            .foregroundStyle(AppTheme.textSecondary)
                    }
                }
            }
        }
        .onDisappear {
            previewService.stopSpeaking()
        }
    }
}

struct VoiceStyleRow: View {
    let style: AIVoiceStyle
    let isSelected: Bool
    let isPlaying: Bool
    let onSelect: () -> Void
    let onPreview: () -> Void
    
    var body: some View {
        Button(action: onSelect) {
            HStack(spacing: AppTheme.spacingMD) {
                ZStack {
                    Circle()
                        .fill(style.color.opacity(0.15))
                        .frame(width: 44, height: 44)
                    
                    Image(systemName: style.icon)
                        .font(.title3)
                        .foregroundStyle(style.color)
                }
                
                VStack(alignment: .leading, spacing: 4) {
                    Text(style.displayName)
                        .font(.headline)
                        .foregroundStyle(AppTheme.textPrimary)
                    
                    if isSelected {
                        Text("当前选择")
                            .font(.caption)
                            .foregroundStyle(AppTheme.primary)
                    }
                }
                
                Spacer()
                
                if isSelected && isPlaying {
                    HStack(spacing: 3) {
                        ForEach(0..<3) { i in
                            let heights: [CGFloat] = [12.0, 8.0, 14.0]
                            let h = heights[i]
                            let d: Double = Double(i) * 0.1
                            let baseAnimation = Animation.easeInOut(duration: 0.3).repeatForever().delay(d)
                            
                            Capsule()
                                .fill(AppTheme.accent)
                                .frame(width: 3, height: h)
                                .animation(baseAnimation, value: isPlaying)
                        }
                    }
                } else if isSelected {
                    Image(systemName: "checkmark.circle.fill")
                        .font(.title3)
                        .foregroundStyle(AppTheme.primary)
                } else {
                    Button(action: onPreview) {
                        Image(systemName: "play.circle.fill")
                            .font(.title2)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding()
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                    .fill(isSelected ? style.color.opacity(0.05) : AppTheme.bgCard)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .stroke(isSelected ? style.color.opacity(0.5) : Color.clear, lineWidth: 1.5)
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
