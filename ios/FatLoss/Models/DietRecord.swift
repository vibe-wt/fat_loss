import Foundation
import SwiftData

@Model
final class DietRecord {
    var mealTypeRaw: String
    var calories: Double   // kcal
    var protein: Double    // g
    var fat: Double        // g
    var carbs: Double      // g
    var foodName: String
    var date: Date

    var mealType: MealType {
        get { MealType(rawValue: mealTypeRaw) ?? .lunch }
        set { mealTypeRaw = newValue.rawValue }
    }

    init(
        mealType: MealType = .lunch,
        calories: Double = 0,
        protein: Double = 0,
        fat: Double = 0,
        carbs: Double = 0,
        foodName: String = "",
        date: Date = Date()
    ) {
        self.mealTypeRaw = mealType.rawValue
        self.calories = calories
        self.protein = protein
        self.fat = fat
        self.carbs = carbs
        self.foodName = foodName
        self.date = date
    }
}

enum MealType: String, Codable, CaseIterable {
    case breakfast = "breakfast"
    case lunch = "lunch"
    case dinner = "dinner"
    case snack = "snack"

    var displayName: String {
        switch self {
        case .breakfast: return "早餐"
        case .lunch: return "午餐"
        case .dinner: return "晚餐"
        case .snack: return "加餐"
        }
    }

    var icon: String {
        switch self {
        case .breakfast: return "sun.rise.fill"
        case .lunch: return "sun.max.fill"
        case .dinner: return "moon.stars.fill"
        case .snack: return "cup.and.saucer.fill"
        }
    }

    var color: String {
        switch self {
        case .breakfast: return "FDCB6E"
        case .lunch: return "00CEC9"
        case .dinner: return "6C5CE7"
        case .snack: return "FD79A8"
        }
    }
}
