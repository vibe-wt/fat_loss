import Foundation
import SwiftData

@Model
final class WeightGoal {
    var id: String
    var targetWeight: Double        // 目标体重 (kg)
    var targetBodyFat: Double?      // 目标体脂率 (%)
    var targetDate: Date            // 目标日期
    var startWeight: Double         // 开始时的体重 (kg)
    var startBodyFat: Double?       // 开始时的体脂率 (%)
    var startDate: Date             // 开始日期
    var dailyCalorieTarget: Double  // 每日目标热量 (kcal)
    var isActive: Bool              // 是否为当前目标

    init(
        targetWeight: Double,
        targetBodyFat: Double? = nil,
        targetDate: Date,
        startWeight: Double,
        startBodyFat: Double? = nil,
        dailyCalorieTarget: Double = 0
    ) {
        self.id = UUID().uuidString
        self.targetWeight = targetWeight
        self.targetBodyFat = targetBodyFat
        self.targetDate = targetDate
        self.startWeight = startWeight
        self.startBodyFat = startBodyFat
        self.startDate = Date()
        self.dailyCalorieTarget = dailyCalorieTarget
        self.isActive = true
    }

    // MARK: - Computed

    /// 总共需要减掉的体重 (kg)
    var totalWeightToLose: Double {
        startWeight - targetWeight
    }

    /// 总天数
    var totalDays: Int {
        max(Calendar.current.dateComponents([.day], from: startDate, to: targetDate).day ?? 1, 1)
    }

    /// 已过去的天数
    var elapsedDays: Int {
        let days = Calendar.current.dateComponents([.day], from: startDate, to: Date()).day ?? 0
        return min(days, totalDays)
    }

    /// 剩余天数
    var remainingDays: Int {
        max(totalDays - elapsedDays, 0)
    }

    /// 时间进度 (0-1)
    var timeProgress: Double {
        Double(elapsedDays) / Double(totalDays)
    }

    /// 每周需要减少的体重 (kg)
    var weeklyWeightLoss: Double {
        let weeks = Double(totalDays) / 7.0
        return totalWeightToLose / max(weeks, 1)
    }

    /// 每日需要的热量缺口 (kcal)
    /// 1 kg 脂肪 ≈ 7700 kcal
    var dailyCalorieDeficit: Double {
        let totalCalories = totalWeightToLose * 7700
        return totalCalories / Double(totalDays)
    }

    /// 是否是健康的减重速度 (每周 <= 1 kg)
    var isHealthyPace: Bool {
        weeklyWeightLoss <= 1.0
    }

    /// 目标是否已完成
    var isCompleted: Bool {
        Date() >= targetDate || remainingDays == 0
    }

    /// 计算当前体重下的进度
    func weightProgress(currentWeight: Double) -> Double {
        guard totalWeightToLose > 0 else { return 0 }
        let lost = startWeight - currentWeight
        return min(max(lost / totalWeightToLose, 0), 1.0)
    }

    /// 是否领先于计划
    func isAheadOfSchedule(currentWeight: Double) -> Bool {
        let expectedProgress = timeProgress
        let actualProgress = weightProgress(currentWeight: currentWeight)
        return actualProgress >= expectedProgress
    }
}
