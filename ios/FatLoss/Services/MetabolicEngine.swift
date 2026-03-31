import Foundation

/// 代谢模型引擎 — 计算 BMR / TDEE / 能量平衡
struct MetabolicEngine {

    // MARK: - BMR Calculation

    /// Katch-McArdle 公式（需要体脂率）
    /// BMR = 370 + 21.6 × FFM
    static func bmrKatchMcArdle(weightKg: Double, bodyFatPct: Double) -> Double {
        let ffm = weightKg * (1.0 - bodyFatPct / 100.0)
        return 370.0 + 21.6 * ffm
    }

    /// Mifflin-St Jeor 公式（不需要体脂率）
    static func bmrMifflinStJeor(
        weightKg: Double,
        heightCm: Double,
        age: Int,
        gender: Gender
    ) -> Double {
        let base = 10.0 * weightKg + 6.25 * heightCm - 5.0 * Double(age)
        switch gender {
        case .male:   return base + 5.0
        case .female: return base - 161.0
        }
    }

    /// 智能 BMR 计算：有体脂率用 Katch-McArdle，否则用 Mifflin-St Jeor
    static func calculateBMR(
        weightKg: Double,
        bodyFatPct: Double?,
        heightCm: Double,
        age: Int,
        gender: Gender
    ) -> Double {
        if let bf = bodyFatPct, bf > 0 {
            return bmrKatchMcArdle(weightKg: weightKg, bodyFatPct: bf)
        } else {
            return bmrMifflinStJeor(
                weightKg: weightKg,
                heightCm: heightCm,
                age: age,
                gender: gender
            )
        }
    }

    // MARK: - TDEE Calculation

    /// TDEE = BMR × Activity Factor
    static func calculateTDEE(bmr: Double, activityLevel: ActivityLevel) -> Double {
        return bmr * activityLevel.factor
    }

    /// 详细 TDEE = BMR + TEF + NEAT + Exercise
    static func calculateDetailedTDEE(
        bmr: Double,
        dailyIntake: Double,
        exerciseCalories: Double,
        neat: Double = 300.0
    ) -> Double {
        let tef = dailyIntake * 0.10 // 食物热效应 ≈ 10%
        return bmr + tef + neat + exerciseCalories
    }

    // MARK: - Energy Balance

    /// 计算能量差
    static func energyGap(intake: Double, expenditure: Double) -> Double {
        return intake - expenditure
    }

    /// 体重变化（kg） = 能量差 / 7700
    static func weightChange(energyGapKcal: Double) -> Double {
        return energyGapKcal / 7700.0
    }

    // MARK: - Exercise Calories

    /// 运动消耗 = MET × 体重 × 时长(小时)
    static func exerciseCalories(
        met: Double,
        weightKg: Double,
        durationMinutes: Int
    ) -> Double {
        return met * weightKg * Double(durationMinutes) / 60.0
    }

    // MARK: - Body Composition

    /// 去脂体重
    static func fatFreeMass(weightKg: Double, bodyFatPct: Double) -> Double {
        return weightKg * (1.0 - bodyFatPct / 100.0)
    }

    /// 脂肪体重
    static func fatMass(weightKg: Double, bodyFatPct: Double) -> Double {
        return weightKg * (bodyFatPct / 100.0)
    }

    // MARK: - Goal Calculations

    /// 计算达到目标体重所需天数（估算）
    static func daysToGoal(
        currentWeight: Double,
        goalWeight: Double,
        dailyDeficit: Double
    ) -> Int? {
        guard dailyDeficit > 0 else { return nil }
        let totalToLose = currentWeight - goalWeight
        guard totalToLose > 0 else { return 0 }
        let days = (totalToLose * 7700.0) / dailyDeficit
        return Int(ceil(days))
    }
}
