import SwiftUI
import SwiftData
import Charts

struct PredictionView: View {
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]
    @Query private var diets: [DietRecord]
    @Query private var exercises: [ExerciseRecord]
    @Query private var profiles: [UserProfile]

    @State private var predictionDays: Int = 90
    @State private var customIntake: Double = 1800
    @State private var customExercise: Double = 300
    @State private var useCustom: Bool = false

    private var profile: UserProfile? { profiles.first }

    // Average intake from last 7 days
    private var averageIntake: Double {
        let weekAgo = Date().daysAgo(7)
        let recent = diets.filter { $0.date >= weekAgo }
        guard !recent.isEmpty else { return 1800 }
        let days = Set(recent.map { Calendar.current.startOfDay(for: $0.date) }).count
        return recent.reduce(0) { $0 + $1.calories } / max(Double(days), 1)
    }

    // Average exercise from last 7 days
    private var averageExercise: Double {
        let weekAgo = Date().daysAgo(7)
        let recent = exercises.filter { $0.date >= weekAgo }
        guard !recent.isEmpty else { return 0 }
        let days = Set(recent.map { Calendar.current.startOfDay(for: $0.date) }).count
        return recent.reduce(0) { $0 + $1.calories } / max(Double(days), 1)
    }

    private var effectiveIntake: Double {
        useCustom ? customIntake : averageIntake
    }

    private var effectiveExercise: Double {
        useCustom ? customExercise : averageExercise
    }

    private var predictions: [PredictionPoint] {
        guard let p = profile, let w = weights.first else { return [] }
        return PredictionEngine.predict(
            currentWeight: w.weight,
            bodyFatPct: w.bodyFat,
            heightCm: p.height,
            age: p.age,
            gender: p.gender,
            activityLevel: p.activityLevel,
            dailyIntake: effectiveIntake,
            dailyExerciseCalories: effectiveExercise,
            days: predictionDays
        )
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    if profile == nil || weights.isEmpty {
                        EmptyStateView(
                            icon: "chart.line.uptrend.xyaxis",
                            title: "需要更多数据",
                            message: "请先完善个人资料并记录至少一次体重"
                        )
                        .padding(.top, 60)
                    } else {
                        // Prediction Chart
                        predictionChart

                        // Key Milestones
                        milestonesSection

                        // Controls
                        controlsSection

                        // Details
                        detailsSection
                    }
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("体重预测")
            .navigationBarTitleDisplayMode(.large)
            
        }
    }

    // MARK: - Chart

    private var predictionChart: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text("预测体重趋势")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            if predictions.isEmpty {
                Text("数据不足")
                    .foregroundStyle(AppTheme.textMuted)
            } else {
                Chart(predictions) { point in
                    LineMark(
                        x: .value("天", point.day),
                        y: .value("体重", point.weight)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.primary, AppTheme.secondary],
                            startPoint: .leading,
                            endPoint: .trailing
                        )
                    )
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 3))

                    AreaMark(
                        x: .value("天", point.day),
                        y: .value("体重", point.weight)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.primary.opacity(0.2), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 5)) { value in
                        AxisValueLabel {
                            if let day = value.as(Int.self) {
                                Text("第\(day)天")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .chartYAxis {
                    AxisMarks(position: .leading) { value in
                        AxisValueLabel {
                            if let w = value.as(Double.self) {
                                Text("\(w, specifier: "%.0f")")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .frame(height: 220)
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }

    // MARK: - Milestones

    private var milestonesSection: some View {
        HStack(spacing: AppTheme.spacingSM) {
            if let start = predictions.first, let d30 = predictions.first(where: { $0.day == 30 }) {
                milestoneCard(
                    title: "30 天",
                    weight: d30.weight,
                    change: d30.weight - start.weight,
                    color: AppTheme.primary
                )
            }

            if let start = predictions.first, let d60 = predictions.first(where: { $0.day == 60 }) {
                milestoneCard(
                    title: "60 天",
                    weight: d60.weight,
                    change: d60.weight - start.weight,
                    color: AppTheme.secondary
                )
            }

            if let start = predictions.first, let d90 = predictions.first(where: { $0.day == 90 }) {
                milestoneCard(
                    title: "90 天",
                    weight: d90.weight,
                    change: d90.weight - start.weight,
                    color: AppTheme.accent
                )
            }
        }
    }

    private func milestoneCard(title: String, weight: Double, change: Double, color: Color) -> some View {
        VStack(spacing: 6) {
            Text(title)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Text("\(weight, specifier: "%.1f")")
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .foregroundStyle(AppTheme.textPrimary)

            Text("kg")
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)

            HStack(spacing: 2) {
                Image(systemName: change >= 0 ? "arrow.up" : "arrow.down")
                    .font(.caption2)
                Text("\(abs(change), specifier: "%.1f")")
                    .font(.caption2)
            }
            .foregroundStyle(change >= 0 ? AppTheme.danger : AppTheme.success)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, AppTheme.spacingMD)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                .fill(color.opacity(0.1))
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                        .stroke(color.opacity(0.3), lineWidth: 1)
                )
        )
    }

    // MARK: - Controls

    private var controlsSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "参数设置")

            // Prediction Days
            VStack(spacing: AppTheme.spacingSM) {
                HStack {
                    Text("预测天数")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)
                    Spacer()
                    Text("\(predictionDays) 天")
                        .font(.subheadline)
                        .fontWeight(.medium)
                        .foregroundStyle(AppTheme.textPrimary)
                }

                HStack(spacing: AppTheme.spacingSM) {
                    ForEach([30, 60, 90, 180], id: \.self) { days in
                        Button("\(days)天") {
                            withAnimation(.spring(response: 0.3)) {
                                predictionDays = days
                            }
                        }
                        .font(.caption)
                        .fontWeight(.medium)
                        .foregroundStyle(
                            predictionDays == days ? .white : AppTheme.textMuted
                        )
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(
                            Capsule()
                                .fill(predictionDays == days
                                    ? AppTheme.primary
                                    : AppTheme.bgElevated
                                )
                        )
                    }
                }
            }
            .padding(AppTheme.spacingMD)
            .glassCard()

            // Custom Mode
            Toggle(isOn: $useCustom.animation(.spring(response: 0.4))) {
                HStack {
                    Image(systemName: "slider.horizontal.3")
                        .foregroundStyle(AppTheme.primary)
                    Text("假设分析模式")
                        .foregroundStyle(AppTheme.textPrimary)
                }
            }
            .tint(AppTheme.primary)
            .padding(AppTheme.spacingMD)
            .glassCard()

            if useCustom {
                VStack(spacing: AppTheme.spacingMD) {
                    sliderRow(
                        title: "每日摄入",
                        value: $customIntake,
                        range: 1000...3500,
                        unit: "kcal",
                        color: AppTheme.accent
                    )

                    sliderRow(
                        title: "每日运动消耗",
                        value: $customExercise,
                        range: 0...1000,
                        unit: "kcal",
                        color: AppTheme.success
                    )
                }
                .padding(AppTheme.spacingMD)
                .glassCard()
                .transition(.scale.combined(with: .opacity))
            }
        }
    }

    private func sliderRow(
        title: String,
        value: Binding<Double>,
        range: ClosedRange<Double>,
        unit: String,
        color: Color
    ) -> some View {
        VStack(spacing: 4) {
            HStack {
                Text(title)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(value.wrappedValue, specifier: "%.0f") \(unit)")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppTheme.textPrimary)
            }
            Slider(value: value, in: range, step: 50)
                .tint(color)
        }
    }

    // MARK: - Details Table

    private var detailsSection: some View {
        VStack(spacing: AppTheme.spacingSM) {
            SectionHeader(title: "数据基础")

            VStack(spacing: AppTheme.spacingSM) {
                detailRow(label: "当前体重", value: "\(weights.first?.weight.oneDecimal ?? "--") kg")
                detailRow(label: "当前体脂", value: weights.first?.bodyFat != nil ? "\(weights.first!.bodyFat!.oneDecimal)%" : "未记录")
                detailRow(label: "7日均摄入", value: "\(averageIntake.noDecimal) kcal")
                detailRow(label: "7日均运动消耗", value: "\(averageExercise.noDecimal) kcal")

                if let first = predictions.first {
                    detailRow(label: "预估 BMR", value: "\(first.bmr.noDecimal) kcal")
                    detailRow(label: "预估 TDEE", value: "\(first.tdee.noDecimal) kcal")
                    detailRow(label: "每日能量差", value: "\(first.energyGap.noDecimal) kcal")
                }
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.textPrimary)
        }
    }
}
