import SwiftUI
import SwiftData

struct ExerciseListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \ExerciseRecord.date, order: .reverse) private var records: [ExerciseRecord]
    @State private var showAddSheet = false

    private var thisWeekRecords: [ExerciseRecord] {
        let weekAgo = Date().daysAgo(7)
        return records.filter { $0.date >= weekAgo }
    }

    private var weeklyCalories: Double {
        thisWeekRecords.reduce(0) { $0 + $1.calories }
    }

    private var weeklyDuration: Int {
        thisWeekRecords.reduce(0) { $0 + $1.duration }
    }

    private var weeklyCount: Int {
        let days = Set(thisWeekRecords.map { Calendar.current.startOfDay(for: $0.date) })
        return days.count
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Weekly Stats
                    weeklyStatsSection

                    // Records
                    SectionHeader(title: "运动记录")
                        .padding(.horizontal, AppTheme.spacingMD)

                    if records.isEmpty {
                        EmptyStateView(
                            icon: "figure.run",
                            title: "暂无记录",
                            message: "点击 + 开始记录运动"
                        )
                        .padding(.top, AppTheme.spacingLG)
                    } else {
                        LazyVStack(spacing: AppTheme.spacingSM) {
                            ForEach(records) { record in
                                exerciseRow(record)
                            }
                        }
                        .padding(.horizontal, AppTheme.spacingMD)
                    }
                }
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("运动记录")
            .navigationBarTitleDisplayMode(.large)
            
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button(action: { showAddSheet = true }) {
                        Image(systemName: "plus.circle.fill")
                            .font(.title3)
                            .foregroundStyle(AppTheme.primary)
                    }
                }
            }
            .sheet(isPresented: $showAddSheet) {
                AddExerciseSheet()
            }
        }
    }

    // MARK: - Weekly Stats

    private var weeklyStatsSection: some View {
        HStack(spacing: AppTheme.spacingSM) {
            StatCard(
                title: "本周消耗",
                value: weeklyCalories.noDecimal,
                unit: "kcal",
                icon: "flame.fill",
                color: AppTheme.accent
            )

            StatCard(
                title: "本周时长",
                value: "\(weeklyDuration)",
                unit: "分钟",
                icon: "timer",
                color: AppTheme.secondary
            )
        }
        .padding(.horizontal, AppTheme.spacingMD)
    }

    // MARK: - Exercise Row

    private func exerciseRow(_ record: ExerciseRecord) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: record.exerciseType.icon)
                .font(.title2)
                .foregroundStyle(Color(hex: record.exerciseType.color))
                .frame(width: 44, height: 44)
                .background(
                    Circle()
                        .fill(Color(hex: record.exerciseType.color).opacity(0.15))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(record.exerciseType.displayName)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppTheme.textPrimary)

                Text(record.date.mediumString)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(record.calories, specifier: "%.0f") kcal")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.success)

                Text("\(record.duration) 分钟")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
        .contextMenu {
            Button(role: .destructive) {
                withAnimation { modelContext.delete(record) }
            } label: {
                Label("删除", systemImage: "trash")
            }
        }
    }
}
