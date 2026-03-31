import SwiftUI
import SwiftData
import Charts

struct DashboardView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]
    @Query private var diets: [DietRecord]
    @Query private var exercises: [ExerciseRecord]
    @Query private var profiles: [UserProfile]
    @Query private var goals: [WeightGoal]

    @State private var showProfileSheet = false
    @State private var showAddWeight = false
    @StateObject private var healthKit = HealthKitManager.shared

    private var profile: UserProfile? { profiles.first }

    private var todayDiets: [DietRecord] {
        let today = Date().startOfDay
        return diets.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
    }

    private var todayExercises: [ExerciseRecord] {
        let today = Date().startOfDay
        return exercises.filter { Calendar.current.isDate($0.date, inSameDayAs: today) }
    }

    private var todayCalories: Double {
        todayDiets.reduce(0) { $0 + $1.calories }
    }

    private var todayExerciseCalories: Double {
        todayExercises.reduce(0) { $0 + $1.calories }
    }

    private var todayProtein: Double {
        todayDiets.reduce(0) { $0 + $1.protein }
    }

    private var todayFat: Double {
        todayDiets.reduce(0) { $0 + $1.fat }
    }

    private var todayCarbs: Double {
        todayDiets.reduce(0) { $0 + $1.carbs }
    }

    private var currentBMR: Double {
        guard let p = profile else { return 0 }
        return MetabolicEngine.calculateBMR(
            weightKg: weights.first?.weight ?? 70,
            bodyFatPct: weights.first?.bodyFat,
            heightCm: p.height,
            age: p.age,
            gender: p.gender
        )
    }

    private var currentTDEE: Double {
        guard let p = profile else { return 0 }
        return MetabolicEngine.calculateTDEE(bmr: currentBMR, activityLevel: p.activityLevel)
    }

    private var recentWeights: [WeightRecord] {
        let cutoff = Date().daysAgo(30)
        return weights
            .filter { $0.date >= cutoff }
            .sorted { $0.date < $1.date }
    }

    private var weightTrend: Double? {
        guard recentWeights.count >= 2 else { return nil }
        let latest = recentWeights.last!.weight
        let previous = recentWeights[recentWeights.count - 2].weight
        return latest - previous
    }

    var body: some View {
        NavigationStack {
            ZStack(alignment: .bottomTrailing) {
                ScrollView {
                    VStack(spacing: AppTheme.spacingLG) {
                        // Header
                        headerSection

                        // Quick Stats
                        quickStatsSection

                        // HealthKit Quick Glance
                        if healthKit.isAuthorized {
                            healthKitGlanceSection
                        }

                        // Goal Progress
                        if let goal = goals.first(where: { $0.isActive }) {
                            goalProgressSection(goal)
                        }

                        // Today's Energy
                        todayEnergySection

                        // Macros
                        macrosSection

                        // Weight Chart
                        weightChartSection

                        // Today's Exercise
                        todayExerciseSection
                    }
                    .padding(.horizontal, AppTheme.spacingMD)
                    .padding(.bottom, AppTheme.spacingXL)
                }
                
                // Floating Action Button
                Button(action: { showAddWeight = true }) {
                    Image(systemName: "plus")
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(AppTheme.primary)
                        .clipShape(Circle())
                        .shadow(color: AppTheme.primary.opacity(0.4), radius: 8, x: 0, y: 4)
                }
                .padding()
            }
            .background(AppTheme.bgPrimary)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showProfileSheet = true }) {
                        Image(systemName: "person.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.primary)
                    }
                }
            }
            .sheet(isPresented: $showProfileSheet) {
                ProfileView()
            }
            .sheet(isPresented: $showAddWeight) {
                AddWeightSheet()
            }
            .onAppear {
                if profiles.isEmpty {
                    showProfileSheet = true
                }
            }
            .task {
                if healthKit.isHealthKitAvailable && !healthKit.isAuthorized {
                    await healthKit.requestAuthorization()
                } else if healthKit.isAuthorized {
                    await healthKit.refreshAllData()
                }
            }
        }
    }

    // MARK: - Header

    private var headerSection: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingXS) {
            Text(Date().fullString)
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)

            Text("你好，\(profile?.name ?? "用户") 👋")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, AppTheme.spacingSM)
    }

    private var currentBMI: Double {
        guard let p = profile, p.height > 0 else { return 0 }
        let h = p.height / 100
        let weight = weights.first?.weight ?? 70
        return weight / (h * h)
    }

    private var bmiStatus: (text: String, color: Color) {
        let bmi = currentBMI
        if bmi == 0 { return ("未知", AppTheme.textMuted) }
        else if bmi < 18.5 { return ("偏瘦", AppTheme.secondary) }
        else if bmi < 24.0 { return ("正常(18.5-23.9)", AppTheme.success) }
        else if bmi < 28.0 { return ("超重", AppTheme.warning) }
        else { return ("肥胖", AppTheme.danger) }
    }

    private var quickStatsSection: some View {
        VStack(spacing: AppTheme.spacingSM) {
            HStack(spacing: AppTheme.spacingSM) {
                StatCard(
                    title: "体重",
                    value: weights.first?.weight.oneDecimal ?? "--",
                    unit: "kg",
                    icon: "scalemass.fill",
                    color: AppTheme.primary,
                    trend: weightTrend
                )

                StatCard(
                    title: "BMR",
                    value: profile != nil ? currentBMR.noDecimal : "--",
                    unit: "kcal",
                    icon: "flame.fill",
                    color: AppTheme.accent
                )
            }
            
            HStack(spacing: AppTheme.spacingSM) {
                StatCard(
                    title: "体脂率",
                    value: weights.first?.bodyFat?.oneDecimal ?? "--",
                    unit: "%",
                    icon: "percent",
                    color: AppTheme.secondary
                )
                
                StatCard(
                    title: "BMI",
                    value: currentBMI > 0 ? currentBMI.oneDecimal : "--",
                    unit: bmiStatus.text,
                    icon: "figure",
                    color: bmiStatus.color
                )
            }
        }
    }

    // MARK: - HealthKit Glance

    private var healthKitGlanceSection: some View {
        HStack(spacing: AppTheme.spacingSM) {
            StatCard(
                title: "今日步数",
                value: healthKit.todaySteps.noDecimal,
                unit: "步",
                icon: "figure.walk",
                color: AppTheme.success
            )

            StatCard(
                title: "心率",
                value: healthKit.latestHeartRate > 0 ? "\(Int(healthKit.latestHeartRate))" : "--",
                unit: "bpm",
                icon: "heart.fill",
                color: AppTheme.accent
            )
        }
    }

    // MARK: - Goal Progress

    private func goalProgressSection(_ goal: WeightGoal) -> some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "减脂目标")

            VStack(spacing: AppTheme.spacingSM) {
                // Progress bar
                HStack {
                    Text("\(goal.startWeight, specifier: "%.1f")")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)

                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            RoundedRectangle(cornerRadius: 4)
                                .fill(AppTheme.bgElevated)
                                .frame(height: 8)

                            RoundedRectangle(cornerRadius: 4)
                                .fill(
                                    LinearGradient(
                                        colors: [AppTheme.primary, AppTheme.success],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    )
                                )
                                .frame(
                                    width: geo.size.width * goal.weightProgress(currentWeight: weights.first?.weight ?? goal.startWeight),
                                    height: 8
                                )
                                .animation(.spring(response: 0.8), value: weights.first?.weight)
                        }
                    }
                    .frame(height: 8)

                    Text("\(goal.targetWeight, specifier: "%.1f")")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.success)
                }

                // Stats row
                HStack {
                    HStack(spacing: 4) {
                        Image(systemName: "scalemass")
                            .font(.caption2)
                        Text("当前 \(weights.first?.weight ?? goal.startWeight, specifier: "%.1f") kg")
                            .font(.caption)
                    }
                    .foregroundStyle(AppTheme.textSecondary)

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.caption2)
                        Text("剩余 \(goal.remainingDays) 天")
                            .font(.caption)
                    }
                    .foregroundStyle(AppTheme.textMuted)

                    Spacer()

                    HStack(spacing: 4) {
                        Image(systemName: goal.isAheadOfSchedule(currentWeight: weights.first?.weight ?? goal.startWeight)
                              ? "checkmark.circle.fill" : "clock.fill")
                            .font(.caption2)
                        Text(goal.isAheadOfSchedule(currentWeight: weights.first?.weight ?? goal.startWeight)
                             ? "领先计划" : "需加把劲")
                            .font(.caption)
                    }
                    .foregroundStyle(
                        goal.isAheadOfSchedule(currentWeight: weights.first?.weight ?? goal.startWeight)
                            ? AppTheme.success : AppTheme.warning
                    )
                }
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    // MARK: - Today's Energy

    private var todayEnergySection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "今日能量")

            GradientCard(gradient: AppTheme.cardGradient) {
                VStack(spacing: AppTheme.spacingMD) {
                    HStack(spacing: AppTheme.spacingLG) {
                        CircularProgress(
                            progress: currentTDEE > 0 ? todayCalories / currentTDEE : 0,
                            color: AppTheme.primary,
                            lineWidth: 5,
                            label: "摄入",
                            value: todayCalories.noDecimal
                        )

                        VStack(spacing: AppTheme.spacingSM) {
                            HStack {
                                Image(systemName: "arrow.down.circle.fill")
                                    .foregroundStyle(AppTheme.accent)
                                Text("摄入")
                                    .foregroundStyle(AppTheme.textSecondary)
                                Spacer()
                                Text("\(todayCalories, specifier: "%.0f") kcal")
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            .font(.subheadline)

                            HStack {
                                Image(systemName: "arrow.up.circle.fill")
                                    .foregroundStyle(AppTheme.success)
                                Text("消耗")
                                    .foregroundStyle(AppTheme.textSecondary)
                                Spacer()
                                Text("\(currentTDEE + todayExerciseCalories, specifier: "%.0f") kcal")
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                            .font(.subheadline)

                            Divider()
                                .overlay(Color.white.opacity(0.1))

                            HStack {
                                Image(systemName: "plusminus.circle.fill")
                                    .foregroundStyle(
                                        todayCalories - currentTDEE - todayExerciseCalories >= 0
                                        ? AppTheme.danger : AppTheme.success
                                    )
                                Text("能量差")
                                    .foregroundStyle(AppTheme.textSecondary)
                                Spacer()
                                Text("\(todayCalories - currentTDEE - todayExerciseCalories, specifier: "%.0f") kcal")
                                    .fontWeight(.bold)
                                    .foregroundStyle(
                                        todayCalories - currentTDEE - todayExerciseCalories >= 0
                                        ? AppTheme.danger : AppTheme.success
                                    )
                            }
                            .font(.subheadline)
                        }
                    }
                }
            }
        }
    }

    // MARK: - Macros

    private var macrosSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "三大营养素")

            VStack(spacing: AppTheme.spacingSM) {
                MacroBar(label: "蛋白质", value: todayProtein, maxValue: 150, color: AppTheme.secondary)
                MacroBar(label: "脂肪", value: todayFat, maxValue: 80, color: AppTheme.warning)
                MacroBar(label: "碳水", value: todayCarbs, maxValue: 250, color: AppTheme.accent)
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    // MARK: - Weight Chart

    private var weightChartSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "体重与体脂趋势（30天）")

            if recentWeights.isEmpty {
                EmptyStateView(
                    icon: "chart.xyaxis.line",
                    title: "暂无数据",
                    message: "记录数据后即可查看趋势"
                )
                .glassCard()
            } else {
                Chart {
                    ForEach(recentWeights, id: \.date) { record in
                        LineMark(
                            x: .value("日期", record.date),
                            y: .value("数值", record.weight)
                        )
                        .foregroundStyle(by: .value("指标", "体重 (kg)"))
                        .interpolationMethod(.catmullRom)
                        .lineStyle(StrokeStyle(lineWidth: 2.5))

                        PointMark(
                            x: .value("日期", record.date),
                            y: .value("数值", record.weight)
                        )
                        .foregroundStyle(by: .value("指标", "体重 (kg)"))
                        .symbolSize(30)

                        if let bf = record.bodyFat {
                            LineMark(
                                x: .value("日期", record.date),
                                y: .value("数值", bf)
                            )
                            .foregroundStyle(by: .value("指标", "体脂 (%)"))
                            .interpolationMethod(.catmullRom)
                            .lineStyle(StrokeStyle(lineWidth: 2.5, dash: [5, 5]))

                            PointMark(
                                x: .value("日期", record.date),
                                y: .value("数值", bf)
                            )
                            .foregroundStyle(by: .value("指标", "体脂 (%)"))
                            .symbolSize(30)
                        }
                    }
                }
                .chartForegroundStyleScale([
                    "体重 (kg)": AppTheme.primary,
                    "体脂 (%)": AppTheme.secondary
                ])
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

    // MARK: - Today's Exercise

    private var todayExerciseSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "今日运动")

            if todayExercises.isEmpty {
                EmptyStateView(
                    icon: "figure.run",
                    title: "今日还未运动",
                    message: "去运动记录页添加吧"
                )
                .glassCard()
            } else {
                VStack(spacing: AppTheme.spacingSM) {
                    ForEach(todayExercises) { exercise in
                        HStack(spacing: AppTheme.spacingSM) {
                            Image(systemName: exercise.exerciseType.icon)
                                .font(.title3)
                                .foregroundStyle(Color(hex: exercise.exerciseType.color))
                                .frame(width: 36, height: 36)
                                .background(
                                    Circle()
                                        .fill(Color(hex: exercise.exerciseType.color).opacity(0.15))
                                )

                            VStack(alignment: .leading, spacing: 2) {
                                Text(exercise.exerciseType.displayName)
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("\(exercise.duration) 分钟")
                                    .font(.caption)
                                    .foregroundStyle(AppTheme.textMuted)
                            }

                            Spacer()

                            Text("\(exercise.calories, specifier: "%.0f") kcal")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                                .foregroundStyle(AppTheme.success)
                        }
                        .padding(.vertical, AppTheme.spacingXS)
                    }
                }
                .padding(AppTheme.spacingMD)
                .glassCard()
            }
        }
    }
}
