import SwiftUI
import SwiftData

struct AICoachView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ChatMessage.timestamp) private var messages: [ChatMessage]
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]
    @Query private var diets: [DietRecord]
    @Query private var exercises: [ExerciseRecord]
    @Query private var profiles: [UserProfile]

    @StateObject private var coachService = AICoachService()
    @StateObject private var healthKit = HealthKitManager.shared

    @State private var inputText = ""
    @State private var showSettings = false
    @State private var showVoiceCall = false
    @State private var scrollToBottom = false
    @FocusState private var isInputFocused: Bool

    private var profile: UserProfile? { profiles.first }

    private var userContext: UserContext {
        guard let p = profile else { return .empty }

        let currentWeight = weights.first?.weight ?? 70
        let bodyFat = weights.first?.bodyFat

        let bmr = MetabolicEngine.calculateBMR(
            weightKg: currentWeight,
            bodyFatPct: bodyFat,
            heightCm: p.height,
            age: p.age,
            gender: p.gender
        )
        let tdee = MetabolicEngine.calculateTDEE(bmr: bmr, activityLevel: p.activityLevel)

        // 7-day averages
        let weekAgo = Date().daysAgo(7)
        let recentDiets = diets.filter { $0.date >= weekAgo }
        let recentExercises = exercises.filter { $0.date >= weekAgo }
        let dietDays = max(Set(recentDiets.map { Calendar.current.startOfDay(for: $0.date) }).count, 1)
        let exerciseDays = max(Set(recentExercises.map { Calendar.current.startOfDay(for: $0.date) }).count, 1)

        let avgIntake = recentDiets.reduce(0) { $0 + $1.calories } / Double(dietDays)
        let avgProtein = recentDiets.reduce(0) { $0 + $1.protein } / Double(dietDays)
        let avgFat = recentDiets.reduce(0) { $0 + $1.fat } / Double(dietDays)
        let avgCarbs = recentDiets.reduce(0) { $0 + $1.carbs } / Double(dietDays)
        let avgExercise = recentExercises.reduce(0) { $0 + $1.calories } / Double(exerciseDays)

        // Weight change
        let monthAgo = Date().daysAgo(30)
        let oldWeight = weights.last(where: { $0.date >= monthAgo && $0.date <= Date().daysAgo(25) })?.weight
        let weightChange: String
        if let old = oldWeight {
            let change = currentWeight - old
            weightChange = "\(change >= 0 ? "+" : "")\(String(format: "%.1f", change)) kg"
        } else {
            weightChange = "数据不足"
        }

        return UserContext(
            name: p.name.isEmpty ? "用户" : p.name,
            gender: p.gender.displayName,
            age: p.age,
            height: p.height,
            currentWeight: currentWeight,
            bodyFat: bodyFat.map { String(format: "%.1f%%", $0) },
            activityLevel: p.activityLevel.displayName,
            bmr: round(bmr),
            tdee: round(tdee),
            avgDailyIntake: round(avgIntake),
            avgProtein: round(avgProtein),
            avgFat: round(avgFat),
            avgCarbs: round(avgCarbs),
            avgExerciseCalories: round(avgExercise),
            avgSteps: round(healthKit.todaySteps),
            weightChange30d: weightChange
        )
    }

    var body: some View {
        Group {
            NavigationStack {
                VStack(spacing: 0) {
                    // Messages
                    messagesScrollView

                    // Input area
                    inputArea
                }
                .background(AppTheme.bgPrimary)
                .navigationTitle("AI 教练")
                .navigationBarTitleDisplayMode(.inline)
                
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button(action: clearChat) {
                            Image(systemName: "trash")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                    }
                ToolbarItem(placement: .topBarTrailing) {
                    HStack {
                        Button(action: { showVoiceCall = true }) {
                            Image(systemName: "phone.fill")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.accent)
                        }
                        
                        Button(action: { showSettings = true }) {
                            Image(systemName: "gearshape.fill")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
            }
        }
        .sheet(isPresented: $showSettings) {
            APIKeySettingsView(coachService: coachService)
        }
        .fullScreenCover(isPresented: $showVoiceCall) {
                AIVoiceCallView(
                    messages: .constant([ChatMessage]()),
                    coachService: coachService,
                    context: userContext
                )
            }
        }
    }

    // MARK: - Messages List

    private var messagesScrollView: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: AppTheme.spacingMD) {
                    if messages.isEmpty && !coachService.isStreaming {
                        welcomeSection
                    }

                    ForEach(messages) { message in
                        MessageBubble(message: message)
                            .id(message.id)
                    }

                    // Streaming message
                    if coachService.isStreaming {
                        StreamingBubble(text: coachService.currentStreamText)
                            .id("streaming")
                    }

                    // Error
                    if let error = coachService.errorMessage {
                        errorBubble(error)
                    }

                    Color.clear.frame(height: 1).id("bottom")
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.vertical, AppTheme.spacingSM)
            }
            .onChange(of: messages.count) {
                withAnimation(.spring(response: 0.3)) {
                    proxy.scrollTo("bottom", anchor: .bottom)
                }
            }
            .onChange(of: coachService.currentStreamText) {
                proxy.scrollTo("streaming", anchor: .bottom)
            }
        }
    }

    // MARK: - Welcome Section

    private var welcomeSection: some View {
        VStack(spacing: AppTheme.spacingLG) {
            Spacer(minLength: 20)

            // Coach Avatar
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primary, AppTheme.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                Text("🤖")
                    .font(.system(size: 40))
            }

            VStack(spacing: AppTheme.spacingSM) {
                Text("Hi，我是小脂 👋")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.textPrimary)

                Text("你的 AI 减脂教练\n有什么减脂问题都可以问我")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            if !coachService.hasAPIKey {
                Button(action: { showSettings = true }) {
                    HStack {
                        Image(systemName: "key.fill")
                        Text("设置 API Key")
                    }
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 10)
                    .background(
                        Capsule()
                            .fill(AppTheme.warning)
                    )
                }
            }

            // Quick Actions
            VStack(spacing: AppTheme.spacingSM) {
                Text("快速提问")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)

                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible()),
                ], spacing: AppTheme.spacingSM) {
                    ForEach(AICoachService.QuickAction.allCases, id: \.title) { action in
                        quickActionButton(action)
                    }
                }
            }
            .padding(.top, AppTheme.spacingSM)
        }
    }

    private func quickActionButton(_ action: AICoachService.QuickAction) -> some View {
        Button(action: { sendQuickAction(action) }) {
            HStack(spacing: 6) {
                Image(systemName: action.icon)
                    .font(.caption)
                Text(action.title)
                    .font(.caption)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .padding(.horizontal, 8)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                    .fill(Color(hex: action.color).opacity(0.12))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .stroke(Color(hex: action.color).opacity(0.3), lineWidth: 1)
                    )
            )
            .foregroundStyle(Color(hex: action.color))
        }
    }

    // MARK: - Input Area

    private var inputArea: some View {
        VStack(spacing: 0) {
            Divider().overlay(Color.white.opacity(0.08))

            // Quick action chips (when chat is active)
            if !messages.isEmpty && !coachService.isStreaming {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AppTheme.spacingSM) {
                        ForEach(AICoachService.QuickAction.allCases, id: \.title) { action in
                            Button(action.title) {
                                sendQuickAction(action)
                            }
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(
                                Capsule()
                                    .fill(AppTheme.bgElevated)
                            )
                        }
                    }
                    .padding(.horizontal, AppTheme.spacingMD)
                    .padding(.vertical, AppTheme.spacingSM)
                }
            }

            HStack(spacing: AppTheme.spacingSM) {
                // Text Field
                TextField("问教练一个问题...", text: $inputText, axis: .vertical)
                    .textFieldStyle(.plain)
                    .foregroundStyle(AppTheme.textPrimary)
                    .lineLimit(1...5)
                    .focused($isInputFocused)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                            .fill(AppTheme.bgElevated)
                    )

                // Send button
                Button(action: sendCurrentMessage) {
                    Image(systemName: "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(
                            inputText.isEmpty || coachService.isStreaming
                                ? AppTheme.textMuted
                                : AppTheme.primary
                        )
                }
                .disabled(inputText.isEmpty || coachService.isStreaming)
            }
            .padding(.horizontal, AppTheme.spacingMD)
            .padding(.vertical, AppTheme.spacingSM)
            .padding(.bottom, AppTheme.spacingXS)
            .toolbar {
                ToolbarItemGroup(placement: .keyboard) {
                    Spacer()
                    Button("完成") { isInputFocused = false }
                        .foregroundStyle(AppTheme.primary)
                }
            }
        }
        .background(AppTheme.bgSecondary)
    }

    // MARK: - Error Bubble

    private func errorBubble(_ error: String) -> some View {
        HStack {
            Image(systemName: "exclamationmark.triangle.fill")
                .foregroundStyle(AppTheme.warning)
            Text(error)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .padding(AppTheme.spacingSM)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                .fill(AppTheme.warning.opacity(0.1))
        )
    }

    // MARK: - Actions

    private func sendCurrentMessage() {
        let text = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return }
        inputText = ""
        isInputFocused = false
        sendMessage(text)
    }

    private func sendQuickAction(_ action: AICoachService.QuickAction) {
        sendMessage(action.prompt)
    }

    private func sendMessage(_ text: String) {
        coachService.errorMessage = nil

        // Save user message
        let userMsg = ChatMessage(role: .user, content: text)
        modelContext.insert(userMsg)

        // Get AI response
        let history = Array(messages)
        let ctx = userContext

        Task {
            if let response = await coachService.sendMessageStreaming(
                userMessage: text,
                conversationHistory: history,
                context: ctx
            ) {
                let assistantMsg = ChatMessage(role: .assistant, content: response)
                modelContext.insert(assistantMsg)
            }
        }
    }

    private func clearChat() {
        for message in messages {
            modelContext.delete(message)
        }
        coachService.errorMessage = nil
    }
}

// MARK: - Message Bubble

struct MessageBubble: View {
    let message: ChatMessage

    var body: some View {
        HStack(alignment: .top, spacing: AppTheme.spacingSM) {
            if !message.isUser {
                // AI avatar
                ZStack {
                    Circle()
                        .fill(
                            LinearGradient(
                                colors: [AppTheme.primary.opacity(0.6), AppTheme.secondary.opacity(0.6)],
                                startPoint: .topLeading,
                                endPoint: .bottomTrailing
                            )
                        )
                        .frame(width: 30, height: 30)

                    Text("🤖")
                        .font(.caption)
                }
            }

            if message.isUser { Spacer(minLength: 60) }

            VStack(alignment: message.isUser ? .trailing : .leading, spacing: 4) {
                Text(message.content)
                    .font(.subheadline)
                    .foregroundStyle(message.isUser ? .white : AppTheme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(
                                message.isUser
                                    ? AnyShapeStyle(
                                        LinearGradient(
                                            colors: [AppTheme.primary, AppTheme.primary.opacity(0.8)],
                                            startPoint: .topLeading,
                                            endPoint: .bottomTrailing
                                        )
                                    )
                                    : AnyShapeStyle(AppTheme.bgCard)
                            )
                    )

                Text(message.timestamp.timeString)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }

            if !message.isUser { Spacer(minLength: 60) }
        }
    }
}

// MARK: - Streaming Bubble

struct StreamingBubble: View {
    let text: String

    var body: some View {
        HStack(alignment: .top, spacing: AppTheme.spacingSM) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primary.opacity(0.6), AppTheme.secondary.opacity(0.6)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 30, height: 30)

                Text("🤖")
                    .font(.caption)
            }

            VStack(alignment: .leading) {
                if text.isEmpty {
                    HStack(spacing: 4) {
                        ForEach(0..<3, id: \.self) { i in
                            Circle()
                                .fill(AppTheme.textMuted)
                                .frame(width: 6, height: 6)
                                .opacity(0.6)
                                .animation(
                                    .easeInOut(duration: 0.6)
                                    .repeatForever()
                                    .delay(Double(i) * 0.2),
                                    value: text.isEmpty
                                )
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.vertical, 14)
                    .background(
                        RoundedRectangle(cornerRadius: 18)
                            .fill(AppTheme.bgCard)
                    )
                } else {
                    SmoothText(fullText: text)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textPrimary)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(
                            RoundedRectangle(cornerRadius: 18)
                                .fill(AppTheme.bgCard)
                        )
                }
            }

            Spacer(minLength: 60)
        }
    }
}

// MARK: - Smooth Text

struct SmoothText: View {
    let fullText: String
    @State private var displayedText: String = ""
    @State private var targetText: String = ""
    @State private var timer: Timer?
    
    var body: some View {
        Text(displayedText)
            .onChange(of: fullText) { _, newText in
                targetText = newText
                scheduleTimer()
            }
            .onAppear {
                targetText = fullText
                scheduleTimer()
            }
            .onDisappear {
                timer?.invalidate()
            }
    }
    
    private func scheduleTimer() {
        if !targetText.hasPrefix(displayedText) {
            displayedText = ""
        }
        
        if timer == nil || !(timer?.isValid == true) {
            timer = Timer.scheduledTimer(withTimeInterval: 0.02, repeats: true) { t in
                if displayedText.count < targetText.count {
                    let backlog = targetText.count - displayedText.count
                    let step = max(1, backlog / 5)
                    let start = targetText.index(targetText.startIndex, offsetBy: displayedText.count)
                    let end = targetText.index(start, offsetBy: step, limitedBy: targetText.endIndex) ?? targetText.endIndex
                    displayedText.append(contentsOf: targetText[start..<end])
                } else {
                    t.invalidate()
                }
            }
        }
    }
}

// MARK: - API Key Settings

struct APIKeySettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var coachService: AICoachService
    @State private var apiKey = ""
    @State private var selectedProvider: AICoachService.AIProvider = .alibaba
    @State private var selectedModel = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    headerView
                    providerSelectionView
                    voiceSettingsView
                    modelSelectionView
                    apiKeyInputView
                    saveButtonView
                }
                .padding(AppTheme.spacingLG)
            }
            .background(AppTheme.bgPrimary)
            .navigationBarTitleDisplayMode(.inline)
            
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
        .onAppear {
            selectedProvider = coachService.currentProvider
            selectedModel = coachService.currentModel
            apiKey = coachService.getAPIKey(for: selectedProvider)
        }
    }
    
    // MARK: - Subviews
    
    private var headerView: some View {
        VStack(spacing: AppTheme.spacingMD) {
            Image(systemName: "sparkles")
                .font(.system(size: 40))
                .foregroundStyle(AppTheme.primary)

            Text("AI 教练设置")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
    
    private var providerSelectionView: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text("AI 服务商")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            ForEach(AICoachService.AIProvider.allCases) { provider in
                Button(action: {
                    selectedProvider = provider
                    selectedModel = provider.defaultModel
                    apiKey = coachService.getAPIKey(for: provider)
                }) {
                    HStack(spacing: AppTheme.spacingSM) {
                        Image(systemName: provider.icon)
                            .font(.title3)
                            .foregroundStyle(
                                selectedProvider == provider
                                    ? AppTheme.primary
                                    : AppTheme.textMuted
                            )
                            .frame(width: 36)

                        VStack(alignment: .leading, spacing: 2) {
                            Text(provider.displayName)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(AppTheme.textPrimary)

                            Text(provider.keyHint)
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textMuted)
                        }

                        Spacer()

                        Image(systemName: selectedProvider == provider
                            ? "checkmark.circle.fill"
                            : "circle")
                            .foregroundStyle(
                                selectedProvider == provider
                                    ? AppTheme.primary
                                    : AppTheme.textMuted
                            )
                    }
                    .padding(AppTheme.spacingSM)
                    .background(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .fill(selectedProvider == provider
                                ? AppTheme.primary.opacity(0.1)
                                : AppTheme.bgElevated)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                    .stroke(
                                        selectedProvider == provider
                                            ? AppTheme.primary.opacity(0.5)
                                            : Color.clear,
                                        lineWidth: 1
                                    )
                            )
                    )
                }
            }
        }
    }
    
    private var voiceSettingsView: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text("个性化")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            
            NavigationLink(destination: AIVoiceSettingsView()) {
                HStack {
                    Image(systemName: "waveform")
                        .font(.title3)
                        .foregroundStyle(AppTheme.accent)
                        .frame(width: 36)
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("教练音色设置")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(AppTheme.textPrimary)
                        
                        Text("选择适合你的男声/女声等语音风格")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
                .padding(AppTheme.spacingSM)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                        .fill(AppTheme.bgElevated)
                )
            }
        }
    }
    
    private var modelSelectionView: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text("模型")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: AppTheme.spacingSM) {
                    ForEach(selectedProvider.availableModels, id: \.self) { model in
                        Button(model) {
                            selectedModel = model
                        }
                        .font(.caption)
                        .fontWeight(selectedModel == model ? .bold : .regular)
                        .foregroundStyle(
                            selectedModel == model ? .white : AppTheme.textSecondary
                        )
                        .padding(.horizontal, 14)
                        .padding(.vertical, 8)
                        .background(
                            Capsule()
                                .fill(
                                    selectedModel == model
                                        ? AppTheme.primary
                                        : AppTheme.bgElevated
                                )
                        )
                    }
                }
            }
        }
    }
    
    private var apiKeyInputView: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text("API Key")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            SecureField(selectedProvider.keyPlaceholder, text: $apiKey)
                .textFieldStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(AppTheme.spacingSM)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                        .fill(AppTheme.bgElevated)
                )

            Text(selectedProvider.keyHint)
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)
        }
    }
    
    private var saveButtonView: some View {
        Button(action: {
            coachService.currentProvider = selectedProvider
            coachService.currentModel = selectedModel
            coachService.setAPIKey(apiKey, for: selectedProvider)
            dismiss()
        }) {
            Text("保存")
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                        .fill(apiKey.isEmpty
                            ? AppTheme.textMuted
                            : AppTheme.primary)
                )
        }
        .disabled(apiKey.isEmpty)
    }
}
