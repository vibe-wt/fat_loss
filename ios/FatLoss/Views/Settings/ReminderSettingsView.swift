import SwiftUI

struct ReminderSettingsView: View {
    @StateObject private var reminderManager = ReminderManager.shared

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Authorization
                    if !reminderManager.isAuthorized {
                        authorizationCard
                    }

                    // Morning Weight
                    reminderSection(
                        icon: "scalemass.fill",
                        title: "晨间称重",
                        subtitle: "空腹称重更准确",
                        color: AppTheme.primary,
                        isOn: $reminderManager.morningWeighIn,
                        time: $reminderManager.morningTime
                    )

                    // Meals
                    mealRemindersSection

                    // Exercise
                    reminderSection(
                        icon: "figure.run",
                        title: "运动提醒",
                        subtitle: "坚持运动，加速减脂",
                        color: AppTheme.secondary,
                        isOn: $reminderManager.exerciseReminder,
                        time: $reminderManager.exerciseTime
                    )

                    // Evening Review
                    reminderSection(
                        icon: "chart.bar.fill",
                        title: "晚间回顾",
                        subtitle: "总结今天的减脂成绩",
                        color: AppTheme.accent,
                        isOn: $reminderManager.eveningReview,
                        time: $reminderManager.eveningTime
                    )

                    // Save Button
                    Button(action: {
                        reminderManager.saveSettings()
                    }) {
                        HStack {
                            Image(systemName: "bell.badge.fill")
                            Text("保存提醒设置")
                        }
                        .font(.headline)
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 14)
                        .background(
                            RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                                .fill(AppTheme.primary)
                        )
                    }
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("智能提醒")
            .navigationBarTitleDisplayMode(.large)
            
        }
        .task {
            await reminderManager.checkAuthorizationStatus()
        }
    }

    // MARK: - Authorization Card

    private var authorizationCard: some View {
        VStack(spacing: AppTheme.spacingMD) {
            Image(systemName: "bell.slash.fill")
                .font(.system(size: 36))
                .foregroundStyle(AppTheme.warning)

            Text("通知权限未开启")
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            Text("开启通知后才能收到减脂提醒哦")
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Button(action: {
                Task { await reminderManager.requestAuthorization() }
            }) {
                Text("开启通知")
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 24)
                    .padding(.vertical, 10)
                    .background(
                        Capsule().fill(AppTheme.primary)
                    )
            }
        }
        .padding(AppTheme.spacingLG)
        .frame(maxWidth: .infinity)
        .glassCard()
    }

    // MARK: - Meal Reminders

    private var mealRemindersSection: some View {
        VStack(spacing: AppTheme.spacingSM) {
            // Header
            HStack {
                Image(systemName: "fork.knife")
                    .font(.title3)
                    .foregroundStyle(AppTheme.warning)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(AppTheme.warning.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text("饮食记录提醒")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text("三餐按时记录")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Spacer()

                Toggle("", isOn: $reminderManager.mealReminders)
                    .tint(AppTheme.warning)
                    .labelsHidden()
            }

            if reminderManager.mealReminders {
                VStack(spacing: AppTheme.spacingSM) {
                    mealTimeRow(
                        label: "🍳 早餐",
                        time: $reminderManager.breakfastTime
                    )
                    Divider().overlay(Color.white.opacity(0.06))

                    mealTimeRow(
                        label: "🥗 午餐",
                        time: $reminderManager.lunchTime
                    )
                    Divider().overlay(Color.white.opacity(0.06))

                    mealTimeRow(
                        label: "🍽 晚餐",
                        time: $reminderManager.dinnerTime
                    )
                }
                .padding(.top, AppTheme.spacingXS)
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
        .animation(.spring(response: 0.3), value: reminderManager.mealReminders)
    }

    private func mealTimeRow(label: String, time: Binding<DateComponents>) -> some View {
        HStack {
            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Spacer()

            DatePicker(
                "",
                selection: Binding(
                    get: { reminderManager.dateFromComponents(time.wrappedValue) },
                    set: { time.wrappedValue = reminderManager.componentsFromDate($0) }
                ),
                displayedComponents: .hourAndMinute
            )
            .labelsHidden()
            .tint(AppTheme.primary)
        }
    }

    // MARK: - Generic Reminder Section

    private func reminderSection(
        icon: String,
        title: String,
        subtitle: String,
        color: Color,
        isOn: Binding<Bool>,
        time: Binding<DateComponents>
    ) -> some View {
        VStack(spacing: AppTheme.spacingSM) {
            HStack {
                Image(systemName: icon)
                    .font(.title3)
                    .foregroundStyle(color)
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 10)
                            .fill(color.opacity(0.15))
                    )

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.textPrimary)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }

                Spacer()

                Toggle("", isOn: isOn)
                    .tint(color)
                    .labelsHidden()
            }

            if isOn.wrappedValue {
                HStack {
                    Text("提醒时间")
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)

                    Spacer()

                    DatePicker(
                        "",
                        selection: Binding(
                            get: { reminderManager.dateFromComponents(time.wrappedValue) },
                            set: { time.wrappedValue = reminderManager.componentsFromDate($0) }
                        ),
                        displayedComponents: .hourAndMinute
                    )
                    .labelsHidden()
                    .tint(AppTheme.primary)
                }
                .transition(.opacity.combined(with: .move(edge: .top)))
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
        .animation(.spring(response: 0.3), value: isOn.wrappedValue)
    }
}
