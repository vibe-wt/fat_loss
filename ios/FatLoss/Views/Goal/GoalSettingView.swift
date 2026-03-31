import SwiftUI
import SwiftData
import Charts

struct GoalSettingView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var goals: [WeightGoal]
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]
    @Query private var profiles: [UserProfile]

    @State private var showCreateGoal = false

    private var activeGoal: WeightGoal? {
        goals.first(where: { $0.isActive })
    }

    private var currentWeight: Double {
        weights.first?.weight ?? 70
    }

    private var profile: UserProfile? { profiles.first }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    if let goal = activeGoal {
                        goalProgressSection(goal)
                        goalStatsSection(goal)
                        goalWeightChart(goal)
                        goalAdviceSection(goal)
                    } else {
                        noGoalSection
                    }
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("减脂目标")
            .navigationBarTitleDisplayMode(.large)
            
            .toolbar {
                if activeGoal != nil {
                    ToolbarItem(placement: .topBarTrailing) {
                        Menu {
                            Button("修改目标", systemImage: "pencil") {
                                showCreateGoal = true
                            }
                            Button("放弃目标", systemImage: "xmark.circle", role: .destructive) {
                                if let goal = activeGoal {
                                    goal.isActive = false
                                }
                            }
                        } label: {
                            Image(systemName: "ellipsis.circle")
                                .foregroundStyle(AppTheme.textSecondary)
                        }
                    }
                }
            }
            .sheet(isPresented: $showCreateGoal) {
                CreateGoalSheet(currentWeight: currentWeight, currentBodyFat: weights.first?.bodyFat)
            }
        }
    }

    // MARK: - No Goal

    private var noGoalSection: some View {
        VStack(spacing: AppTheme.spacingLG) {
            Spacer(minLength: 60)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primary.opacity(0.3), AppTheme.secondary.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "target")
                    .font(.system(size: 50))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.primary, AppTheme.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(spacing: AppTheme.spacingSM) {
                Text("设定你的减脂目标")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.textPrimary)

                Text("设定目标体重和期限\n系统会为你计算每日热量建议")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            Button(action: { showCreateGoal = true }) {
                HStack {
                    Image(systemName: "plus.circle.fill")
                    Text("创建目标")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [AppTheme.primary, AppTheme.secondary],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusLarge))
            }

            Spacer(minLength: 60)
        }
    }

    // MARK: - Goal Progress

    private func goalProgressSection(_ goal: WeightGoal) -> some View {
        VStack(spacing: AppTheme.spacingMD) {
            // Circular progress
            ZStack {
                // Background
                Circle()
                    .stroke(AppTheme.bgElevated, lineWidth: 12)
                    .frame(width: 180, height: 180)

                // Time progress (outer)
                Circle()
                    .trim(from: 0, to: goal.timeProgress)
                    .stroke(
                        AppTheme.textMuted.opacity(0.3),
                        style: StrokeStyle(lineWidth: 6, lineCap: .round)
                    )
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(-90))

                // Weight progress (inner)
                Circle()
                    .trim(from: 0, to: goal.weightProgress(currentWeight: currentWeight))
                    .stroke(
                        LinearGradient(
                            colors: goal.isAheadOfSchedule(currentWeight: currentWeight)
                                ? [AppTheme.success, AppTheme.secondary]
                                : [AppTheme.warning, AppTheme.accent],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 12, lineCap: .round)
                    )
                    .frame(width: 180, height: 180)
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 1.0), value: currentWeight)

                // Center text
                VStack(spacing: 4) {
                    Text("\(Int(goal.weightProgress(currentWeight: currentWeight) * 100))%")
                        .font(.system(size: 36, weight: .bold, design: .rounded))
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("已完成")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)

                    HStack(spacing: 4) {
                        Image(systemName: goal.isAheadOfSchedule(currentWeight: currentWeight)
                              ? "checkmark.circle.fill" : "clock.fill")
                            .font(.caption2)
                        Text(goal.isAheadOfSchedule(currentWeight: currentWeight)
                             ? "领先计划" : "需加把劲")
                            .font(.caption2)
                    }
                    .foregroundStyle(
                        goal.isAheadOfSchedule(currentWeight: currentWeight)
                            ? AppTheme.success : AppTheme.warning
                    )
                }
            }
            .padding(.top, AppTheme.spacingMD)

            // Weight comparison
            HStack(spacing: AppTheme.spacingLG) {
                VStack(spacing: 2) {
                    Text("起始")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                    Text("\(goal.startWeight, specifier: "%.1f")")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.textSecondary)
                    Text("kg")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Image(systemName: "arrow.right")
                    .font(.title3)
                    .foregroundStyle(AppTheme.primary)

                VStack(spacing: 2) {
                    Text("当前")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                    Text("\(currentWeight, specifier: "%.1f")")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("kg")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Image(systemName: "arrow.right")
                    .font(.title3)
                    .foregroundStyle(AppTheme.primary)

                VStack(spacing: 2) {
                    Text("目标")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                    Text("\(goal.targetWeight, specifier: "%.1f")")
                        .font(.title3)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.success)
                    Text("kg")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    // MARK: - Goal Stats

    private func goalStatsSection(_ goal: WeightGoal) -> some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "目标详情")

            LazyVGrid(columns: [
                GridItem(.flexible()),
                GridItem(.flexible()),
            ], spacing: AppTheme.spacingSM) {
                goalStatCard(
                    icon: "calendar",
                    title: "剩余天数",
                    value: "\(goal.remainingDays)",
                    unit: "天",
                    color: AppTheme.primary
                )

                goalStatCard(
                    icon: "scalemass",
                    title: "还需减",
                    value: String(format: "%.1f", max(currentWeight - goal.targetWeight, 0)),
                    unit: "kg",
                    color: AppTheme.accent
                )

                goalStatCard(
                    icon: "flame",
                    title: "每日热量缺口",
                    value: "\(Int(goal.dailyCalorieDeficit))",
                    unit: "kcal",
                    color: AppTheme.warning
                )

                goalStatCard(
                    icon: "chart.line.downtrend.xyaxis",
                    title: "每周减重",
                    value: String(format: "%.2f", goal.weeklyWeightLoss),
                    unit: "kg/周",
                    color: goal.isHealthyPace ? AppTheme.success : AppTheme.danger
                )
            }
        }
    }

    private func goalStatCard(icon: String, title: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)

            Text(value)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            Text(unit)
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)

            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(AppTheme.spacingMD)
        .glassCard()
    }

    // MARK: - Weight vs Goal Chart

    private func goalWeightChart(_ goal: WeightGoal) -> some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "进度追踪")

            let recentWeights = weights
                .filter { $0.date >= goal.startDate }
                .sorted { $0.date < $1.date }

            if recentWeights.isEmpty {
                EmptyStateView(
                    icon: "chart.xyaxis.line",
                    title: "暂无数据",
                    message: "开始记录体重后可查看进度"
                )
                .glassCard()
            } else {
                Chart {
                    // Actual weight line
                    ForEach(recentWeights, id: \.date) { record in
                        LineMark(
                            x: .value("日期", record.date),
                            y: .value("体重", record.weight)
                        )
                        .foregroundStyle(AppTheme.primary)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))
                        .interpolationMethod(.catmullRom)

                        PointMark(
                            x: .value("日期", record.date),
                            y: .value("体重", record.weight)
                        )
                        .foregroundStyle(AppTheme.primary)
                        .symbolSize(25)
                    }

                    // Goal target line
                    RuleMark(y: .value("目标", goal.targetWeight))
                        .foregroundStyle(AppTheme.success.opacity(0.6))
                        .lineStyle(StrokeStyle(lineWidth: 1.5, dash: [6, 4]))
                        .annotation(position: .top, alignment: .trailing) {
                            Text("目标 \(goal.targetWeight, specifier: "%.1f")kg")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.success)
                        }

                    // Planned line (start -> target)
                    LineMark(
                        x: .value("日期", goal.startDate),
                        y: .value("计划", goal.startWeight)
                    )
                    .foregroundStyle(AppTheme.textMuted.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))

                    LineMark(
                        x: .value("日期", goal.targetDate),
                        y: .value("计划", goal.targetWeight)
                    )
                    .foregroundStyle(AppTheme.textMuted.opacity(0.4))
                    .lineStyle(StrokeStyle(lineWidth: 1, dash: [4, 4]))
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { value in
                        AxisValueLabel {
                            if let date = value.as(Date.self) {
                                Text(date.shortString)
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisValueLabel {
                            if let kg = value.as(Double.self) {
                                Text("\(kg, specifier: "%.0f")")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .frame(height: 200)
                .padding(AppTheme.spacingMD)
                .glassCard()
            }
        }
    }

    // MARK: - Advice Section

    private func goalAdviceSection(_ goal: WeightGoal) -> some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "建议")

            VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                if let p = profile {
                    let bmr = MetabolicEngine.calculateBMR(
                        weightKg: currentWeight,
                        bodyFatPct: weights.first?.bodyFat,
                        heightCm: p.height,
                        age: p.age,
                        gender: p.gender
                    )
                    let tdee = MetabolicEngine.calculateTDEE(bmr: bmr, activityLevel: p.activityLevel)
                    let targetIntake = max(tdee - goal.dailyCalorieDeficit, bmr * 0.8)

                    adviceRow(
                        icon: "flame.fill",
                        text: "每日 TDEE: \(Int(tdee)) kcal",
                        color: AppTheme.warning
                    )

                    adviceRow(
                        icon: "arrow.down.circle.fill",
                        text: "建议每日摄入: \(Int(targetIntake)) kcal",
                        color: AppTheme.success
                    )

                    adviceRow(
                        icon: "minus.circle.fill",
                        text: "每日热量缺口: \(Int(goal.dailyCalorieDeficit)) kcal",
                        color: AppTheme.accent
                    )

                    if !goal.isHealthyPace {
                        adviceRow(
                            icon: "exclamationmark.triangle.fill",
                            text: "减重速度偏快，建议每周不超过 1kg",
                            color: AppTheme.danger
                        )
                    }

                    let proteinMin = currentWeight * 1.2
                    let proteinMax = currentWeight * 2.0
                    adviceRow(
                        icon: "fish.fill",
                        text: "建议蛋白质: \(Int(proteinMin))-\(Int(proteinMax))g/天 (依活动强度1.2-2.0g/kg)",
                        color: AppTheme.secondary
                    )
                }
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    private func adviceRow(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
                .frame(width: 24)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Create Goal Sheet

struct CreateGoalSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var goals: [WeightGoal]

    @State private var startWeight: Double
    @State private var targetWeight: Double
    @State private var startBodyFat: Double
    @State private var targetBodyFat: Double
    @State private var hasBodyFatGoal: Bool
    
    @State private var targetDate = Date().daysLater(90)
    @State private var selectedPreset: Int? = 90

    init(currentWeight: Double, currentBodyFat: Double?) {
        self._startWeight = State(initialValue: currentWeight > 0 ? currentWeight : 70.0)
        self._targetWeight = State(initialValue: currentWeight > 0 ? max(currentWeight - 5, 40) : 60.0)
        self._startBodyFat = State(initialValue: currentBodyFat ?? 25.0)
        self._targetBodyFat = State(initialValue: (currentBodyFat ?? 25.0) - 5)
        self._hasBodyFatGoal = State(initialValue: currentBodyFat != nil)
    }

    private let presets = [30, 60, 90, 120, 180]

    private var totalDays: Int {
        max(Calendar.current.dateComponents([.day], from: Date(), to: targetDate).day ?? 1, 1)
    }

    private var weeklyLoss: Double {
        let weeks = Double(totalDays) / 7.0
        return (startWeight - targetWeight) / max(weeks, 1)
    }

    private var dailyDeficit: Double {
        let total = (startWeight - targetWeight) * 7700
        return total / Double(totalDays)
    }

    private var isHealthy: Bool { weeklyLoss <= 1.0 && weeklyLoss > 0 }
    private var isValid: Bool { targetWeight < startWeight && targetDate > Date() }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Start & Target Weight
                    VStack(spacing: AppTheme.spacingMD) {
                        Text("体重目标 (kg)")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack {
                            VStack(spacing: 8) {
                                Text("当前")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text("\(startWeight, specifier: "%.1f")")
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            
                            Image(systemName: "arrow.right")
                                .font(.title)
                                .foregroundStyle(AppTheme.primary)
                                .padding(.horizontal)
                            
                            VStack(spacing: 8) {
                                Text("目标")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textSecondary)
                                Text("\(targetWeight, specifier: "%.1f")")
                                    .font(.system(size: 32, weight: .bold, design: .rounded))
                                    .foregroundStyle(AppTheme.success)
                            }
                        }

                        VStack(spacing: 4) {
                            HStack {
                                Text("起步体重")
                                Spacer()
                                Text("\(startWeight, specifier: "%.1f") kg")
                            }
                            .font(.caption)
                            .foregroundStyle(AppTheme.textMuted)
                            Slider(value: $startWeight, in: 30...200, step: 0.5)
                                .tint(AppTheme.textMuted)
                        }
                        
                        VStack(spacing: 4) {
                            HStack {
                                Text("目标体重")
                                Spacer()
                                Text("\(targetWeight, specifier: "%.1f") kg")
                            }
                            .font(.caption)
                            .foregroundStyle(AppTheme.textMuted)
                            Slider(
                                value: $targetWeight,
                                in: max(startWeight - 50, 30)...max(startWeight - 1, 30),
                                step: 0.5
                            )
                            .tint(AppTheme.primary)
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()
                    
                    // Body Fat Goal
                    VStack(spacing: AppTheme.spacingMD) {
                        Toggle(isOn: $hasBodyFatGoal.animation()) {
                            Text("设定体脂目标")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .tint(AppTheme.primary)
                        
                        if hasBodyFatGoal {
                            VStack(spacing: 16) {
                                HStack {
                                    VStack(spacing: 8) {
                                        Text("当前 (%)")
                                            .font(.caption)
                                        Text("\(startBodyFat, specifier: "%.1f")")
                                            .font(.title2)
                                            .fontWeight(.bold)
                                    }
                                    
                                    Image(systemName: "arrow.right")
                                        .foregroundStyle(AppTheme.primary)
                                        .padding(.horizontal)
                                    
                                    VStack(spacing: 8) {
                                        Text("目标 (%)")
                                            .font(.caption)
                                        Text("\(targetBodyFat, specifier: "%.1f")")
                                            .font(.title2)
                                            .fontWeight(.bold)
                                            .foregroundStyle(AppTheme.success)
                                    }
                                }
                                .foregroundStyle(AppTheme.textPrimary)
                                
                                Slider(value: $startBodyFat, in: 3...60, step: 0.5) {
                                    Text("当前体脂")
                                }
                                .tint(AppTheme.textMuted)
                                
                                Slider(value: $targetBodyFat, in: 3...max(startBodyFat - 1, 4), step: 0.5) {
                                    Text("目标体脂")
                                }
                                .tint(AppTheme.primary)
                            }
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Duration Presets
                    VStack(spacing: AppTheme.spacingMD) {
                        Text("目标期限")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack(spacing: AppTheme.spacingSM) {
                            ForEach(presets, id: \.self) { days in
                                Button(action: {
                                    selectedPreset = days
                                    targetDate = Date().daysLater(days)
                                }) {
                                    VStack(spacing: 2) {
                                        Text("\(days)")
                                            .font(.headline)
                                        Text("天")
                                            .font(.caption2)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(
                                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                            .fill(selectedPreset == days
                                                ? AppTheme.primary
                                                : AppTheme.bgElevated)
                                    )
                                    .foregroundStyle(selectedPreset == days ? .white : AppTheme.textSecondary)
                                }
                            }
                        }

                        DatePicker("自定义日期", selection: $targetDate, in: Date()..., displayedComponents: .date)
                            .datePickerStyle(.compact)
                            .foregroundStyle(AppTheme.textSecondary)
                            .tint(AppTheme.primary)
                            .onChange(of: targetDate) {
                                selectedPreset = nil
                            }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Preview
                    VStack(spacing: AppTheme.spacingSM) {
                        Text("计划预览")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack(spacing: AppTheme.spacingLG) {
                            previewStat(
                                label: "每周减",
                                value: String(format: "%.2f", weeklyLoss),
                                unit: "kg",
                                color: isHealthy ? AppTheme.success : AppTheme.danger
                            )
                            previewStat(
                                label: "每日缺口",
                                value: "\(Int(dailyDeficit))",
                                unit: "kcal",
                                color: AppTheme.warning
                            )
                            previewStat(
                                label: "预计用时",
                                value: "\(totalDays)",
                                unit: "天",
                                color: AppTheme.primary
                            )
                        }

                        if !isHealthy {
                            HStack(spacing: 4) {
                                Image(systemName: "exclamationmark.triangle.fill")
                                Text("减重速度偏快，建议延长期限至每周 ≤ 1kg")
                            }
                            .font(.caption)
                            .foregroundStyle(AppTheme.danger)
                            .padding(AppTheme.spacingSM)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                    .fill(AppTheme.danger.opacity(0.1))
                            )
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Create Button
                    Button(action: createGoal) {
                        HStack {
                            Image(systemName: "target")
                            Text("设定目标")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                                .fill(
                                    isValid
                                        ? AppTheme.primary
                                        : AppTheme.textMuted
                                )
                        )
                    }
                    .disabled(!isValid)
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.vertical, AppTheme.spacingMD)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("创建目标")
            .navigationBarTitleDisplayMode(.inline)
            
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    private func previewStat(label: String, value: String, unit: String, color: Color) -> some View {
        VStack(spacing: 2) {
            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)
            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 18, weight: .bold, design: .rounded))
                Text(unit)
                    .font(.caption2)
            }
            .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity)
    }

    private func createGoal() {
        // Deactivate existing goals
        for goal in goals where goal.isActive {
            goal.isActive = false
        }

        let newGoal = WeightGoal(
            targetWeight: targetWeight,
            targetBodyFat: hasBodyFatGoal ? targetBodyFat : nil,
            targetDate: targetDate,
            startWeight: startWeight,
            startBodyFat: hasBodyFatGoal ? startBodyFat : nil,
            dailyCalorieTarget: dailyDeficit
        )
        modelContext.insert(newGoal)
        
        // Also insert/update this start data as a WeightRecord for today if user adjusted it
        let record = WeightRecord(
            weight: startWeight,
            bodyFat: hasBodyFatGoal ? startBodyFat : nil,
            date: Date(),
            note: "设定减脂目标基准"
        )
        modelContext.insert(record)
        
        dismiss()
    }
}
