import SwiftUI
import Charts

/// HealthKit 健康数据展示视图
struct HealthDataView: View {
    @StateObject private var healthKit = HealthKitManager.shared
    @State private var showAuthAlert = false
    @State private var todayDistance: Double = 0

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    if !healthKit.isAuthorized {
                        authorizationCard
                    } else {
                        // Today's Activity Summary
                        activitySummarySection

                        // Heart Rate
                        heartRateSection

                        // Weekly Steps Chart
                        weeklyStepsChart

                        // Distance
                        distanceSection
                    }
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("健康数据")
            .navigationBarTitleDisplayMode(.large)
            
            .toolbar {
                if healthKit.isAuthorized {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button(action: {
                            Task { await healthKit.refreshAllData() }
                        }) {
                            Image(systemName: "arrow.clockwise")
                                .foregroundStyle(AppTheme.primary)
                                .rotationEffect(.degrees(healthKit.isLoading ? 360 : 0))
                                .animation(
                                    healthKit.isLoading
                                        ? .linear(duration: 1).repeatForever(autoreverses: false)
                                        : .default,
                                    value: healthKit.isLoading
                                )
                        }
                    }
                }
            }
        }
    }

    // MARK: - Authorization Card

    private var authorizationCard: some View {
        VStack(spacing: AppTheme.spacingLG) {
            Spacer(minLength: 40)

            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.accent.opacity(0.3), AppTheme.primary.opacity(0.2)],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Image(systemName: "heart.text.clipboard.fill")
                    .font(.system(size: 50))
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.accent, AppTheme.primary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            VStack(spacing: AppTheme.spacingSM) {
                Text("连接 Apple 健康")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.textPrimary)

                Text("同步你的步数、心率和活动数据\n获取更精准的减脂分析")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
            }

            VStack(spacing: AppTheme.spacingSM) {
                healthBenefitRow(icon: "figure.walk", text: "自动同步每日步数", color: AppTheme.success)
                healthBenefitRow(icon: "heart.fill", text: "实时心率 & 静息心率", color: AppTheme.accent)
                healthBenefitRow(icon: "flame.fill", text: "活动消耗自动计入能量平衡", color: AppTheme.warning)
                healthBenefitRow(icon: "scalemass.fill", text: "双向同步体重数据", color: AppTheme.primary)
            }
            .padding(AppTheme.spacingMD)
            .glassCard()

            Button(action: {
                Task { await healthKit.requestAuthorization() }
            }) {
                HStack {
                    Image(systemName: "heart.fill")
                    Text("授权 HealthKit")
                }
                .font(.headline)
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(
                    LinearGradient(
                        colors: [AppTheme.accent, AppTheme.primary],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                )
                .clipShape(RoundedRectangle(cornerRadius: AppTheme.radiusLarge))
            }
            .padding(.top, AppTheme.spacingSM)

            if let error = healthKit.errorMessage {
                Text(error)
                    .font(.caption)
                    .foregroundStyle(AppTheme.danger)
            }

            Spacer(minLength: 40)
        }
    }

    private func healthBenefitRow(icon: String, text: String, color: Color) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 28)

            Text(text)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
                .foregroundStyle(AppTheme.success.opacity(0.5))
        }
    }

    // MARK: - Activity Summary

    private var activitySummarySection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "今日活动")

            HStack(spacing: AppTheme.spacingSM) {
                // Steps Card
                activityCard(
                    icon: "figure.walk",
                    title: "步数",
                    value: healthKit.todaySteps.noDecimal,
                    unit: "步",
                    target: "10,000",
                    progress: healthKit.todaySteps / 10000.0,
                    color: AppTheme.success
                )

                // Active Calories Card
                activityCard(
                    icon: "flame.fill",
                    title: "活动消耗",
                    value: healthKit.todayActiveCalories.noDecimal,
                    unit: "kcal",
                    target: "500",
                    progress: healthKit.todayActiveCalories / 500.0,
                    color: AppTheme.warning
                )
            }
        }
    }

    private func activityCard(
        icon: String,
        title: String,
        value: String,
        unit: String,
        target: String,
        progress: Double,
        color: Color
    ) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            HStack(spacing: AppTheme.spacingXS) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 22, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }

            // Progress bar
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(color.opacity(0.15))
                        .frame(height: 5)

                    Capsule()
                        .fill(color)
                        .frame(
                            width: max(0, min(geo.size.width, geo.size.width * progress)),
                            height: 5
                        )
                        .animation(.spring(response: 0.8), value: progress)
                }
            }
            .frame(height: 5)

            Text("目标 \(target)")
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }

    // MARK: - Heart Rate Section

    private var heartRateSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "心率")

            HStack(spacing: AppTheme.spacingSM) {
                // Current Heart Rate
                VStack(spacing: AppTheme.spacingSM) {
                    ZStack {
                        Circle()
                            .fill(AppTheme.accent.opacity(0.15))
                            .frame(width: 70, height: 70)

                        VStack(spacing: 0) {
                            Image(systemName: "heart.fill")
                                .font(.title3)
                                .foregroundStyle(AppTheme.accent)
                                .symbolEffect(.pulse, options: .repeating)

                            Text(healthKit.latestHeartRate > 0
                                ? "\(Int(healthKit.latestHeartRate))"
                                : "--")
                                .font(.system(size: 18, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                    }

                    Text("当前心率")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textSecondary)

                    Text("bpm")
                        .font(.caption2)
                        .foregroundStyle(AppTheme.textMuted)
                }
                .frame(maxWidth: .infinity)

                // Divider
                Rectangle()
                    .fill(Color.white.opacity(0.08))
                    .frame(width: 1, height: 80)

                // Heart Rate Stats
                VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                    heartRateStatRow(
                        label: "静息心率",
                        value: healthKit.restingHeartRate > 0 ? "\(Int(healthKit.restingHeartRate))" : "--",
                        icon: "bed.double.fill",
                        color: AppTheme.secondary
                    )

                    if healthKit.todayHeartRateRange.min > 0 {
                        heartRateStatRow(
                            label: "今日最低",
                            value: "\(Int(healthKit.todayHeartRateRange.min))",
                            icon: "arrow.down",
                            color: AppTheme.success
                        )

                        heartRateStatRow(
                            label: "今日最高",
                            value: "\(Int(healthKit.todayHeartRateRange.max))",
                            icon: "arrow.up",
                            color: AppTheme.danger
                        )
                    }
                }
                .frame(maxWidth: .infinity)
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
    }

    private func heartRateStatRow(label: String, value: String, icon: String, color: Color) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.caption)
                .foregroundStyle(color)
                .frame(width: 18)

            Text(label)
                .font(.caption)
                .foregroundStyle(AppTheme.textSecondary)

            Spacer()

            HStack(spacing: 2) {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(AppTheme.textPrimary)
                Text("bpm")
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
    }

    // MARK: - Weekly Steps Chart

    private var weeklyStepsChart: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "本周步数")

            if healthKit.weeklySteps.isEmpty {
                EmptyStateView(
                    icon: "figure.walk",
                    title: "暂无步数数据",
                    message: "佩戴 Apple Watch 或携带 iPhone 以记录步数"
                )
                .glassCard()
            } else {
                Chart(healthKit.weeklySteps) { daily in
                    BarMark(
                        x: .value("日期", daily.date, unit: .day),
                        y: .value("步数", daily.steps)
                    )
                    .foregroundStyle(
                        daily.steps >= 10000
                            ? AppTheme.success
                            : AppTheme.primary.opacity(0.7)
                    )
                    .cornerRadius(4)

                    // Target line
                    RuleMark(y: .value("目标", 10000))
                        .foregroundStyle(AppTheme.accent.opacity(0.5))
                        .lineStyle(StrokeStyle(lineWidth: 1, dash: [5, 5]))
                        .annotation(position: .top, alignment: .trailing) {
                            Text("目标")
                                .font(.caption2)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                }
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 7)) { value in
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
                            if let steps = value.as(Double.self) {
                                Text("\(Int(steps / 1000))k")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .frame(height: 180)
                .padding(AppTheme.spacingMD)
                .glassCard()
            }
        }
    }

    // MARK: - Distance Section

    private var distanceSection: some View {
        VStack(spacing: AppTheme.spacingMD) {
            SectionHeader(title: "今日运动距离")

            HStack(spacing: AppTheme.spacingMD) {
                Image(systemName: "map.fill")
                    .font(.title2)
                    .foregroundStyle(AppTheme.secondary)
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(AppTheme.secondary.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("步行 + 跑步")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(todayDistance > 0 ? String(format: "%.2f", todayDistance) : "--")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("km")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }

                Spacer()
            }
            .padding(AppTheme.spacingMD)
            .glassCard()
        }
        .task {
            todayDistance = await healthKit.fetchTodayDistance()
        }
    }
}
