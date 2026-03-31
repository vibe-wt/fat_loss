import SwiftUI

/// 食物搜索选择页面 — 快速添加饮食记录
struct FoodSearchView: View {
    @Environment(\.dismiss) private var dismiss

    let mealType: MealType
    let onSelect: (FoodItem, Double) -> Void  // 选中食物 + 份数

    @State private var searchText = ""
    @State private var selectedCategory: FoodCategory? = nil
    @State private var selectedFood: FoodItem? = nil
    @State private var servings: Double = 1.0

    private let database = FoodDatabase.shared

    private var filteredFoods: [FoodItem] {
        var results = database.foods
        if !searchText.isEmpty {
            results = database.search(searchText)
        } else if let cat = selectedCategory {
            results = database.foods(in: cat)
        }
        return results
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                // Search bar
                searchBar

                // Category filter
                categoryFilter

                // Food list or detail
                if let food = selectedFood {
                    foodDetailView(food)
                } else {
                    foodListView
                }
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("选择食物")
            .navigationBarTitleDisplayMode(.inline)
            
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
            }
        }
    }

    // MARK: - Search Bar

    private var searchBar: some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(AppTheme.textMuted)

            TextField("搜索食物...", text: $searchText)
                .foregroundStyle(AppTheme.textPrimary)

            if !searchText.isEmpty {
                Button(action: { searchText = "" }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
        }
        .padding(AppTheme.spacingSM)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                .fill(AppTheme.bgElevated)
        )
        .padding(.horizontal, AppTheme.spacingMD)
        .padding(.vertical, AppTheme.spacingSM)
    }

    // MARK: - Category Filter

    private var categoryFilter: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: AppTheme.spacingSM) {
                categoryChip(nil, label: "全部", icon: "square.grid.2x2")

                ForEach(database.categories) { category in
                    categoryChip(category, label: "\(category.icon) \(category.rawValue)", icon: nil)
                }
            }
            .padding(.horizontal, AppTheme.spacingMD)
            .padding(.bottom, AppTheme.spacingSM)
        }
    }

    private func categoryChip(_ category: FoodCategory?, label: String, icon: String?) -> some View {
        Button(action: {
            withAnimation(.spring(response: 0.2)) {
                selectedCategory = category
                selectedFood = nil
            }
        }) {
            HStack(spacing: 4) {
                if let icon = icon {
                    Image(systemName: icon)
                        .font(.caption2)
                }
                Text(label)
                    .font(.caption)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                Capsule()
                    .fill(selectedCategory == category
                        ? AppTheme.primary
                        : AppTheme.bgElevated)
            )
            .foregroundStyle(selectedCategory == category
                ? .white
                : AppTheme.textSecondary)
        }
    }

    // MARK: - Food List

    private var foodListView: some View {
        ScrollView {
            LazyVStack(spacing: AppTheme.spacingSM) {
                if filteredFoods.isEmpty {
                    EmptyStateView(
                        icon: "magnifyingglass",
                        title: "未找到食物",
                        message: "试试其他关键词\n或手动输入"
                    )
                    .padding(.top, 40)
                } else {
                    ForEach(filteredFoods) { food in
                        Button(action: {
                            withAnimation(.spring(response: 0.3)) {
                                selectedFood = food
                                servings = 1.0
                            }
                        }) {
                            foodRow(food)
                        }
                    }
                }
            }
            .padding(.horizontal, AppTheme.spacingMD)
            .padding(.bottom, AppTheme.spacingXL)
        }
    }

    private func foodRow(_ food: FoodItem) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            // Category emoji
            Text(food.category.icon)
                .font(.title3)
                .frame(width: 36, height: 36)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(Color(hex: food.category.color).opacity(0.12))
                )

            VStack(alignment: .leading, spacing: 2) {
                Text(food.name)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppTheme.textPrimary)

                Text("\(food.servingName) · \(Int(food.servingCalories)) kcal")
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)
            }

            Spacer()

            // Macros mini display
            HStack(spacing: 8) {
                macroTag("蛋", String(format: "%.0f", food.servingProtein), "00CEC9")
                macroTag("脂", String(format: "%.0f", food.servingFat), "FDCB6E")
                macroTag("碳", String(format: "%.0f", food.servingCarbs), "A29BFE")
            }

            Image(systemName: "chevron.right")
                .font(.caption)
                .foregroundStyle(AppTheme.textMuted)
        }
        .padding(AppTheme.spacingSM)
        .background(
            RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                .fill(AppTheme.bgCard.opacity(0.5))
        )
    }

    private func macroTag(_ label: String, _ value: String, _ color: String) -> some View {
        VStack(spacing: 0) {
            Text(value)
                .font(.caption2)
                .fontWeight(.bold)
                .foregroundStyle(Color(hex: color))
            Text(label)
                .font(.system(size: 8))
                .foregroundStyle(AppTheme.textMuted)
        }
    }

    // MARK: - Food Detail

    private func foodDetailView(_ food: FoodItem) -> some View {
        ScrollView {
            VStack(spacing: AppTheme.spacingLG) {
                // Back button
                HStack {
                    Button(action: {
                        withAnimation { selectedFood = nil }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.left")
                            Text("返回列表")
                        }
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.primary)
                    }
                    Spacer()
                }

                // Food header
                VStack(spacing: AppTheme.spacingSM) {
                    Text(food.category.icon)
                        .font(.system(size: 50))

                    Text(food.name)
                        .font(.title2)
                        .fontWeight(.bold)
                        .foregroundStyle(AppTheme.textPrimary)

                    Text("\(food.servingName)（\(Int(food.servingSize))g）")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                }

                // Servings
                VStack(spacing: AppTheme.spacingSM) {
                    Text("份数")
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textSecondary)

                    HStack(spacing: AppTheme.spacingLG) {
                        Button(action: { if servings > 0.5 { servings -= 0.5 } }) {
                            Image(systemName: "minus.circle.fill")
                                .font(.title2)
                                .foregroundStyle(servings > 0.5 ? AppTheme.accent : AppTheme.textMuted)
                        }
                        .disabled(servings <= 0.5)

                        Text(String(format: servings == Double(Int(servings)) ? "%.0f" : "%.1f", servings))
                            .font(.system(size: 36, weight: .bold, design: .rounded))
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(minWidth: 50)

                        Button(action: { servings += 0.5 }) {
                            Image(systemName: "plus.circle.fill")
                                .font(.title2)
                                .foregroundStyle(AppTheme.primary)
                        }
                    }
                }
                .padding(AppTheme.spacingMD)
                .glassCard()

                // Nutrition breakdown
                VStack(spacing: AppTheme.spacingSM) {
                    nutritionRow(
                        label: "热量",
                        value: "\(Int(food.servingCalories * servings))",
                        unit: "kcal",
                        color: AppTheme.warning,
                        icon: "flame.fill"
                    )
                    nutritionRow(
                        label: "蛋白质",
                        value: String(format: "%.1f", food.servingProtein * servings),
                        unit: "g",
                        color: Color(hex: "00CEC9"),
                        icon: "fish.fill"
                    )
                    nutritionRow(
                        label: "脂肪",
                        value: String(format: "%.1f", food.servingFat * servings),
                        unit: "g",
                        color: Color(hex: "FDCB6E"),
                        icon: "drop.fill"
                    )
                    nutritionRow(
                        label: "碳水化合物",
                        value: String(format: "%.1f", food.servingCarbs * servings),
                        unit: "g",
                        color: Color(hex: "A29BFE"),
                        icon: "leaf.fill"
                    )
                }
                .padding(AppTheme.spacingMD)
                .glassCard()

                // Add button
                Button(action: {
                    onSelect(food, servings)
                    dismiss()
                }) {
                    HStack {
                        Image(systemName: "plus.circle.fill")
                        Text("添加到\(mealType.displayName)")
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
    }

    private func nutritionRow(label: String, value: String, unit: String, color: Color, icon: String) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.subheadline)
                .foregroundStyle(color)
                .frame(width: 24)

            Text(label)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textSecondary)

            Spacer()

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.subheadline)
                    .fontWeight(.bold)
                Text(unit)
                    .font(.caption)
            }
            .foregroundStyle(AppTheme.textPrimary)
        }
        .padding(.vertical, 4)
    }
}
