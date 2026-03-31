import Foundation
import SwiftData

@Model
final class UserProfile {
    var name: String
    var gender: Gender
    var birthDate: Date
    var height: Double // cm
    var activityLevelRaw: String
    var createdAt: Date

    var activityLevel: ActivityLevel {
        get { ActivityLevel(rawValue: activityLevelRaw) ?? .moderate }
        set { activityLevelRaw = newValue.rawValue }
    }

    var age: Int {
        Calendar.current.dateComponents([.year], from: birthDate, to: Date()).year ?? 25
    }

    init(
        name: String = "",
        gender: Gender = .male,
        birthDate: Date = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date(),
        height: Double = 175.0,
        activityLevel: ActivityLevel = .moderate
    ) {
        self.name = name
        self.gender = gender
        self.birthDate = birthDate
        self.height = height
        self.activityLevelRaw = activityLevel.rawValue
        self.createdAt = Date()
    }
}

// MARK: - Enums

enum Gender: String, Codable, CaseIterable {
    case male = "male"
    case female = "female"

    var displayName: String {
        switch self {
        case .male: return "男"
        case .female: return "女"
        }
    }

    var icon: String {
        switch self {
        case .male: return "figure.stand"
        case .female: return "figure.stand.dress"
        }
    }
}

enum ActivityLevel: String, Codable, CaseIterable {
    case sedentary = "sedentary"
    case light = "light"
    case moderate = "moderate"
    case active = "active"
    case veryActive = "very_active"

    var displayName: String {
        switch self {
        case .sedentary: return "久坐"
        case .light: return "轻度活动"
        case .moderate: return "中度活动"
        case .active: return "高度活动"
        case .veryActive: return "极高活动"
        }
    }

    var description: String {
        switch self {
        case .sedentary: return "办公室工作，几乎不运动"
        case .light: return "每周运动 1-3 次"
        case .moderate: return "每周运动 3-5 次"
        case .active: return "每周运动 6-7 次"
        case .veryActive: return "高强度训练 + 体力劳动"
        }
    }

    var factor: Double {
        switch self {
        case .sedentary: return 1.2
        case .light: return 1.375
        case .moderate: return 1.55
        case .active: return 1.725
        case .veryActive: return 1.9
        }
    }
}
