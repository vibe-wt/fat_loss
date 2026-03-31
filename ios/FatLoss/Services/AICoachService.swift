import Foundation

/// AI 教练服务 — 支持阿里百炼（通义千问）和 OpenAI
@MainActor
class AICoachService: ObservableObject {

    @Published var isStreaming = false
    @Published var currentStreamText = ""
    @Published var errorMessage: String?

    // MARK: - AI Provider

    enum AIProvider: String, CaseIterable, Identifiable {
        case alibaba = "alibaba"
        case openai = "openai"

        var id: String { rawValue }

        var displayName: String {
            switch self {
            case .alibaba: return "阿里百炼（通义千问）"
            case .openai: return "OpenAI"
            }
        }

        var icon: String {
            switch self {
            case .alibaba: return "cloud.fill"
            case .openai: return "brain.head.profile"
            }
        }

        var apiURL: String {
            switch self {
            case .alibaba: return "https://dashscope.aliyuncs.com/compatible-mode/v1/chat/completions"
            case .openai: return "https://api.openai.com/v1/chat/completions"
            }
        }

        var defaultModel: String {
            switch self {
            case .alibaba: return "qwen-plus"
            case .openai: return "gpt-4o-mini"
            }
        }

        var availableModels: [String] {
            switch self {
            case .alibaba: return ["qwen-turbo", "qwen-plus", "qwen-max", "qwen-long"]
            case .openai: return ["gpt-4o-mini", "gpt-4o", "gpt-3.5-turbo"]
            }
        }

        var keyPlaceholder: String {
            switch self {
            case .alibaba: return "sk-..."
            case .openai: return "sk-..."
            }
        }

        var keyHint: String {
            switch self {
            case .alibaba: return "在 bailian.console.aliyun.com 获取 API Key"
            case .openai: return "在 platform.openai.com 获取 API Key"
            }
        }
    }

    // MARK: - Configuration

    var currentProvider: AIProvider {
        get {
            let raw = UserDefaults.standard.string(forKey: "ai_provider") ?? "alibaba"
            return AIProvider(rawValue: raw) ?? .alibaba
        }
        set {
            UserDefaults.standard.set(newValue.rawValue, forKey: "ai_provider")
            objectWillChange.send()
        }
    }

    var currentModel: String {
        get {
            UserDefaults.standard.string(forKey: "ai_model") ?? currentProvider.defaultModel
        }
        set {
            UserDefaults.standard.set(newValue, forKey: "ai_model")
        }
    }

    private var apiKey: String {
        let key = "api_key_\(currentProvider.rawValue)"
        if let stored = KeychainHelper.read(key: key), !stored.isEmpty {
            return stored
        }
        return ""
    }

    private var apiURL: String { currentProvider.apiURL }
    private var model: String { currentModel }

    var hasAPIKey: Bool {
        !apiKey.isEmpty
    }

    func setAPIKey(_ key: String, for provider: AIProvider? = nil) {
        let p = provider ?? currentProvider
        KeychainHelper.save(key: "api_key_\(p.rawValue)", value: key)
    }

    func getAPIKey(for provider: AIProvider? = nil) -> String {
        let p = provider ?? currentProvider
        return KeychainHelper.read(key: "api_key_\(p.rawValue)") ?? ""
    }

    // MARK: - System Prompt Builder

    /// 基于用户数据构建 System Prompt
    func buildSystemPrompt(context: UserContext) -> String {
        return """
        你是一位专业的 AI 减脂教练，名叫"小脂"。你具备运动科学和营养学的专业知识。

        ## 你的角色
        - 友好、专业、有激励性
        - 基于用户的真实数据给出个性化建议
        - 用简洁明了的中文回答
        - 适当使用 emoji 让对话更生动
        - 回答不要太长，控制在 200 字以内（除非用户要求详细分析）

        ## 用户数据
        - 昵称: \(context.name)
        - 性别: \(context.gender)
        - 年龄: \(context.age) 岁
        - 身高: \(context.height) cm
        - 当前体重: \(context.currentWeight) kg
        - 体脂率: \(context.bodyFat ?? "未记录")
        - 活动等级: \(context.activityLevel)
        - BMR: \(context.bmr) kcal
        - TDEE: \(context.tdee) kcal

        ## 最近数据
        - 最近7天平均每日摄入: \(context.avgDailyIntake) kcal
        - 最近7天平均每日蛋白质: \(context.avgProtein) g
        - 最近7天平均每日脂肪: \(context.avgFat) g
        - 最近7天平均每日碳水: \(context.avgCarbs) g
        - 最近7天平均每日运动消耗: \(context.avgExerciseCalories) kcal
        - 最近7天每日平均步数: \(context.avgSteps)
        - 最近30天体重变化: \(context.weightChange30d)

        ## 注意事项
        - 安全第一：不建议每日热量缺口超过 1000 kcal
        - 推荐健康的减重速度: 每周 0.5-1 kg
        - 强调蛋白质摄入的重要性（建议 1.6-2.2g/kg 体重）
        - 不提供医疗建议，有健康问题建议咨询医生
        """
    }

    // MARK: - Chat (Non-Streaming)

    func sendMessage(
        userMessage: String,
        conversationHistory: [ChatMessage],
        context: UserContext
    ) async -> String? {
        guard hasAPIKey else {
            errorMessage = "请先设置 API Key"
            return nil
        }

        let systemPrompt = buildSystemPrompt(context: context)

        // Build messages array
        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt]
        ]

        // Add recent conversation history (last 10 messages)
        let recentMessages = conversationHistory.suffix(10)
        for msg in recentMessages {
            messages.append(["role": msg.roleRaw, "content": msg.content])
        }

        // Add current user message
        messages.append(["role": "user", "content": userMessage])

        let requestBody: [String: Any] = [
            "model": model,
            "messages": messages,
            "temperature": 0.7,
            "max_tokens": 800,
        ]

        guard let url = URL(string: apiURL) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            let (data, response) = try await URLSession.shared.data(for: request)

            guard let httpResponse = response as? HTTPURLResponse else {
                errorMessage = "网络请求失败"
                return nil
            }

            if httpResponse.statusCode != 200 {
                if let errorJson = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                   let error = errorJson["error"] as? [String: Any],
                   let message = error["message"] as? String {
                    errorMessage = "API 错误: \(message)"
                } else {
                    errorMessage = "API 错误 (HTTP \(httpResponse.statusCode))"
                }
                return nil
            }

            if let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
               let choices = json["choices"] as? [[String: Any]],
               let first = choices.first,
               let message = first["message"] as? [String: Any],
               let content = message["content"] as? String {
                return content
            }

            errorMessage = "解析响应失败"
            return nil

        } catch {
            errorMessage = "请求失败: \(error.localizedDescription)"
            return nil
        }
    }

    // MARK: - Streaming Chat

    func sendMessageStreaming(
        userMessage: String,
        conversationHistory: [ChatMessage],
        context: UserContext
    ) async -> String? {
        guard hasAPIKey else {
            errorMessage = "请先设置 API Key"
            return nil
        }

        isStreaming = true
        currentStreamText = ""
        defer { isStreaming = false }

        let systemPrompt = buildSystemPrompt(context: context)

        var messages: [[String: String]] = [
            ["role": "system", "content": systemPrompt]
        ]

        let recentMessages = conversationHistory.suffix(10)
        for msg in recentMessages {
            messages.append(["role": msg.roleRaw, "content": msg.content])
        }
        messages.append(["role": "user", "content": userMessage])

        let requestBody: [String: Any] = [
            "model": model,
            "messages": messages,
            "temperature": 0.7,
            "max_tokens": 800,
            "stream": true,
        ]

        guard let url = URL(string: apiURL) else { return nil }
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("Bearer \(apiKey)", forHTTPHeaderField: "Authorization")
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.timeoutInterval = 60

        do {
            request.httpBody = try JSONSerialization.data(withJSONObject: requestBody)
            let (bytes, response) = try await URLSession.shared.bytes(for: request)

            guard let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 else {
                errorMessage = "API 请求失败"
                return nil
            }

            var fullText = ""

            for try await line in bytes.lines {
                if line.hasPrefix("data: ") {
                    let jsonStr = String(line.dropFirst(6))
                    if jsonStr == "[DONE]" { break }

                    if let data = jsonStr.data(using: .utf8),
                       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
                       let choices = json["choices"] as? [[String: Any]],
                       let delta = choices.first?["delta"] as? [String: Any],
                       let content = delta["content"] as? String {
                        fullText += content
                        currentStreamText = fullText
                    }
                }
            }

            return fullText.isEmpty ? nil : fullText

        } catch {
            errorMessage = "流式请求失败: \(error.localizedDescription)"
            return nil
        }
    }

    // MARK: - Quick Actions

    enum QuickAction: CaseIterable {
        case analyzeDiet
        case exerciseAdvice
        case weeklyReport
        case mealPlan
        case motivation
        case plateauHelp

        var title: String {
            switch self {
            case .analyzeDiet: return "分析我的饮食"
            case .exerciseAdvice: return "运动建议"
            case .weeklyReport: return "本周总结"
            case .mealPlan: return "推荐今日食谱"
            case .motivation: return "给我打气 💪"
            case .plateauHelp: return "体重平台期怎么办"
            }
        }

        var icon: String {
            switch self {
            case .analyzeDiet: return "fork.knife"
            case .exerciseAdvice: return "figure.run"
            case .weeklyReport: return "chart.bar.doc.horizontal"
            case .mealPlan: return "menucard"
            case .motivation: return "star.fill"
            case .plateauHelp: return "exclamationmark.triangle"
            }
        }

        var prompt: String {
            switch self {
            case .analyzeDiet:
                return "请分析我最近7天的饮食情况，包括热量是否合理、三大营养素比例是否健康、有什么需要改善的地方。"
            case .exerciseAdvice:
                return "根据我的身体数据和运动情况，给我一些运动建议。包括运动类型、频率和时长。"
            case .weeklyReport:
                return "请帮我生成本周的减脂周报，包括体重变化趋势、饮食摘要、运动统计，以及下周建议。"
            case .mealPlan:
                return "根据我的 TDEE 和减脂目标，推荐一个今天的三餐食谱，包含具体食物和营养素。"
            case .motivation:
                return "我今天有点不想坚持了，能给我一些动力和鼓励吗？"
            case .plateauHelp:
                return "我的体重最近一直没什么变化，好像进入平台期了。能帮我分析原因并给出解决方案吗？"
            }
        }

        var color: String {
            switch self {
            case .analyzeDiet: return "00CEC9"
            case .exerciseAdvice: return "6C5CE7"
            case .weeklyReport: return "FDCB6E"
            case .mealPlan: return "00B894"
            case .motivation: return "FD79A8"
            case .plateauHelp: return "E17055"
            }
        }
    }
}

// MARK: - User Context

struct UserContext {
    let name: String
    let gender: String
    let age: Int
    let height: Double
    let currentWeight: Double
    let bodyFat: String?
    let activityLevel: String
    let bmr: Double
    let tdee: Double
    let avgDailyIntake: Double
    let avgProtein: Double
    let avgFat: Double
    let avgCarbs: Double
    let avgExerciseCalories: Double
    let avgSteps: Double
    let weightChange30d: String

    static let empty = UserContext(
        name: "用户",
        gender: "未设置",
        age: 25,
        height: 175,
        currentWeight: 70,
        bodyFat: nil,
        activityLevel: "中度活动",
        bmr: 1600,
        tdee: 2200,
        avgDailyIntake: 0,
        avgProtein: 0,
        avgFat: 0,
        avgCarbs: 0,
        avgExerciseCalories: 0,
        avgSteps: 0,
        weightChange30d: "暂无数据"
    )
}
