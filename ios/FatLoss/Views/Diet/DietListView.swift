import SwiftUI
import SwiftData

struct DietListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \DietRecord.date, order: .reverse) private var records: [DietRecord]
    @State private var showAddSheet = false
    @State private var selectedDate: Date = Date()

    private var todayRecords: [DietRecord] {
        records.filter { Calendar.current.isDate($0.date, inSameDayAs: selectedDate) }
    }

    private var groupedByMeal: [MealType: [DietRecord]] {
        Dictionary(grouping: todayRecords) { $0.mealType }
    }

    private var totalCalories: Double { todayRecords.reduce(0) { $0 + $1.calories } }
    private var totalProtein: Double { todayRecords.reduce(0) { $0 + $1.protein } }
    private var totalFat: Double { todayRecords.reduce(0) { $0 + $1.fat } }
    private var totalCarbs: Double { todayRecords.reduce(0) { $0 + $1.carbs } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Date Selector
                    dateSelector

                    // Daily Summary
                    dailySummary

                    // Meals
                    if todayRecords.isEmpty {
                        EmptyStateView(
                            icon: "fork.knife",
                            title: "今天还没有记录",
                            message: "点击 + 添加饮食记录"
                        )
                        .padding(.top, AppTheme.spacingLG)
                    } else {
                        ForEach(MealType.allCases, id: \.self) { meal in
                            if let items = groupedByMeal[meal], !items.isEmpty {
                                mealSection(meal: meal, items: items)
                            }
                        }
                    }
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("饮食记录")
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
                AddDietSheet()
            }
        }
    }

    // MARK: - Date Selector

    private var dateSelector: some View {
        HStack(spacing: AppTheme.spacingMD) {
            Button(action: {
                selectedDate = Calendar.current.date(byAdding: .day, value: -1, to: selectedDate) ?? selectedDate
            }) {
                Image(systemName: "chevron.left")
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Text(selectedDate.fullString)
                .font(.subheadline)
                .fontWeight(.medium)
                .foregroundStyle(AppTheme.textPrimary)

            Button(action: {
                selectedDate = Calendar.current.date(byAdding: .day, value: 1, to: selectedDate) ?? selectedDate
            }) {
                Image(systemName: "chevron.right")
                    .foregroundStyle(AppTheme.textSecondary)
            }

            Spacer()

            if !Calendar.current.isDateInToday(selectedDate) {
                Button("今天") {
                    withAnimation { selectedDate = Date() }
                }
                .font(.caption)
                .foregroundStyle(AppTheme.primary)
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }

    // MARK: - Daily Summary

    private var dailySummary: some View {
        VStack(spacing: AppTheme.spacingMD) {
            HStack(spacing: AppTheme.spacingMD) {
                CircularProgress(
                    progress: totalCalories / 2000.0,
                    color: AppTheme.primary,
                    lineWidth: 5,
                    label: "热量",
                    value: totalCalories.noDecimal
                )
                CircularProgress(
                    progress: totalProtein / 150.0,
                    color: AppTheme.secondary,
                    lineWidth: 5,
                    label: "蛋白质",
                    value: "\(totalProtein.noDecimal)g"
                )
                CircularProgress(
                    progress: totalFat / 80.0,
                    color: AppTheme.warning,
                    lineWidth: 5,
                    label: "脂肪",
                    value: "\(totalFat.noDecimal)g"
                )
                CircularProgress(
                    progress: totalCarbs / 250.0,
                    color: AppTheme.accent,
                    lineWidth: 5,
                    label: "碳水",
                    value: "\(totalCarbs.noDecimal)g"
                )
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }

    // MARK: - Meal Section

    private func mealSection(meal: MealType, items: [DietRecord]) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            HStack {
                Image(systemName: meal.icon)
                    .foregroundStyle(Color(hex: meal.color))
                Text(meal.displayName)
                    .font(.headline)
                    .foregroundStyle(AppTheme.textPrimary)
                Spacer()
                Text("\(items.reduce(0) { $0 + $1.calories }, specifier: "%.0f") kcal")
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            ForEach(items) { item in
                HStack {
                    Text(item.foodName.isEmpty ? "未命名" : item.foodName)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textPrimary)

                    Spacer()

                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(item.calories, specifier: "%.0f") kcal")
                            .font(.subheadline)
                            .fontWeight(.medium)
                            .foregroundStyle(AppTheme.textPrimary)
                        Text("蛋白\(item.protein, specifier: "%.0f")g · 脂肪\(item.fat, specifier: "%.0f")g · 碳水\(item.carbs, specifier: "%.0f")g")
                            .font(.caption2)
                            .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .padding(.vertical, 4)
                .contextMenu {
                    Button(role: .destructive) {
                        withAnimation { modelContext.delete(item) }
                    } label: {
                        Label("删除", systemImage: "trash")
                    }
                }
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }
}
