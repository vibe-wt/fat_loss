import Foundation
import SwiftData

@Model
final class ExerciseRecord {
    var exerciseTypeRaw: String
    var duration: Int       // minutes
    var calories: Double    // kcal (computed or manual)
    var date: Date
    var note: String?

    var exerciseType: ExerciseType {
        get { ExerciseType(rawValue: exerciseTypeRaw) ?? .running }
        set { exerciseTypeRaw = newValue.rawValue }
    }

    init(
        exerciseType: ExerciseType = .running,
        duration: Int = 30,
        calories: Double = 0,
        date: Date = Date(),
        note: String? = nil
    ) {
        self.exerciseTypeRaw = exerciseType.rawValue
        self.duration = duration
        self.calories = calories
        self.date = date
        self.note = note
    }
}

enum ExerciseType: String, Codable, CaseIterable {
    case running = "running"
    case cycling = "cycling"
    case strength = "strength"
    case swimming = "swimming"
    case hiit = "hiit"
    case walking = "walking"
    case yoga = "yoga"
    case other = "other"

    var displayName: String {
        switch self {
        case .running: return "跑步"
        case .cycling: return "骑行"
        case .strength: return "力量训练"
        case .swimming: return "游泳"
        case .hiit: return "HIIT"
        case .walking: return "快走"
        case .yoga: return "瑜伽"
        case .other: return "其他"
        }
    }

    var icon: String {
        switch self {
        case .running: return "figure.run"
        case .cycling: return "figure.outdoor.cycle"
        case .strength: return "dumbbell.fill"
        case .swimming: return "figure.pool.swim"
        case .hiit: return "bolt.heart.fill"
        case .walking: return "figure.walk"
        case .yoga: return "figure.mind.and.body"
        case .other: return "figure.mixed.cardio"
        }
    }

    var color: String {
        switch self {
        case .running: return "00CEC9"
        case .cycling: return "6C5CE7"
        case .strength: return "E17055"
        case .swimming: return "0984E3"
        case .hiit: return "FD79A8"
        case .walking: return "00B894"
        case .yoga: return "FDCB6E"
        case .other: return "A0A0C0"
        }
    }

    /// MET value (Metabolic Equivalent of Task)
    var met: Double {
        switch self {
        case .running: return 9.8
        case .cycling: return 6.8
        case .strength: return 6.0
        case .swimming: return 7.0
        case .hiit: return 10.0
        case .walking: return 3.5
        case .yoga: return 3.0
        case .other: return 5.0
        }
    }

    /// Estimate calories burned
    func estimateCalories(weightKg: Double, durationMinutes: Int) -> Double {
        return met * weightKg * Double(durationMinutes) / 60.0
    }
}
