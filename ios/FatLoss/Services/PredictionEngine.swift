import Foundation

/// 体重预测数据点
struct PredictionPoint: Identifiable {
    let id = UUID()
    let day: Int
    let date: Date
    let weight: Double
    let bodyFatPct: Double?
    let bmr: Double
    let tdee: Double
    let energyGap: Double
}

/// 体重预测引擎 — 逐日模拟未来体重变化
struct PredictionEngine {

    /// 预测未来体重变化
    /// - Parameters:
    ///   - currentWeight: 当前体重 (kg)
    ///   - bodyFatPct: 当前体脂率 (%)，可选
    ///   - heightCm: 身高 (cm)
    ///   - age: 年龄
    ///   - gender: 性别
    ///   - activityLevel: 活动等级
    ///   - dailyIntake: 每日平均摄入热量 (kcal)
    ///   - dailyExerciseCalories: 每日平均运动消耗 (kcal)
    ///   - days: 预测天数
    /// - Returns: 每日预测数据点数组
    static func predict(
        currentWeight: Double,
        bodyFatPct: Double?,
        heightCm: Double,
        age: Int,
        gender: Gender,
        activityLevel: ActivityLevel,
        dailyIntake: Double,
        dailyExerciseCalories: Double,
        days: Int
    ) -> [PredictionPoint] {
        var predictions: [PredictionPoint] = []
        var weight = currentWeight
        var fatPct = bodyFatPct
        let startDate = Date()

        for day in 0...days {
            // Step 1: 计算 BMR
            let bmr = MetabolicEngine.calculateBMR(
                weightKg: weight,
                bodyFatPct: fatPct,
                heightCm: heightCm,
                age: age,
                gender: gender
            )

            // Step 2: 计算 TDEE
            let baseTDEE = MetabolicEngine.calculateTDEE(
                bmr: bmr,
                activityLevel: activityLevel
            )
            let tdee = baseTDEE + dailyExerciseCalories

            // Step 3: 计算能量差
            let gap = MetabolicEngine.energyGap(
                intake: dailyIntake,
                expenditure: tdee
            )

            // Step 4: 记录预测点
            let date = Calendar.current.date(
                byAdding: .day,
                value: day,
                to: startDate
            ) ?? startDate

            predictions.append(PredictionPoint(
                day: day,
                date: date,
                weight: round(weight * 100) / 100,
                bodyFatPct: fatPct.map { round($0 * 100) / 100 },
                bmr: round(bmr),
                tdee: round(tdee),
                energyGap: round(gap)
            ))

            // Step 5: 更新体重（跳过第0天）
            if day < days {
                let deltaWeight = MetabolicEngine.weightChange(energyGapKcal: gap)
                weight += deltaWeight

                // Step 6: 更新体脂率（简化模型：假设变化来自脂肪）
                if let bf = fatPct {
                    let currentFatMass = weight * (bf / 100.0) + deltaWeight
                    fatPct = max(3.0, min(60.0, (currentFatMass / weight) * 100.0))
                }

                // 体重不能低于合理值
                weight = max(30.0, weight)
            }
        }

        return predictions
    }

    /// 快速预测关键节点
    static func keyPredictions(
        currentWeight: Double,
        bodyFatPct: Double?,
        heightCm: Double,
        age: Int,
        gender: Gender,
        activityLevel: ActivityLevel,
        dailyIntake: Double,
        dailyExerciseCalories: Double
    ) -> (day30: Double, day60: Double, day90: Double) {
        let all = predict(
            currentWeight: currentWeight,
            bodyFatPct: bodyFatPct,
            heightCm: heightCm,
            age: age,
            gender: gender,
            activityLevel: activityLevel,
            dailyIntake: dailyIntake,
            dailyExerciseCalories: dailyExerciseCalories,
            days: 90
        )

        let d30 = all.first(where: { $0.day == 30 })?.weight ?? currentWeight
        let d60 = all.first(where: { $0.day == 60 })?.weight ?? currentWeight
        let d90 = all.first(where: { $0.day == 90 })?.weight ?? currentWeight

        return (d30, d60, d90)
    }
}
