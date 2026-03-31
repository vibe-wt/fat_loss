import SwiftUI

struct AddDietSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var mealType: MealType = .lunch
    @State private var foodName: String = ""
    @State private var calories: String = ""
    @State private var protein: String = ""
    @State private var fat: String = ""
    @State private var carbs: String = ""
    @State private var date: Date = Date()
    @State private var showFoodSearch = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Meal Type
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("餐次")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack(spacing: AppTheme.spacingSM) {
                            ForEach(MealType.allCases, id: \.self) { type in
                                mealTypeButton(type)
                            }
                        }
                    }

                    // Quick Add from Database
                    Button(action: { showFoodSearch = true }) {
                        HStack {
                            Image(systemName: "text.book.closed.fill")
                                .font(.title3)
                                .foregroundStyle(AppTheme.success)

                            VStack(alignment: .leading, spacing: 2) {
                                Text("从食物库选择")
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(AppTheme.textPrimary)
                                Text("44种常见食物，一键填入营养数据")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }

                            Spacer()

                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(AppTheme.textMuted)
                        }
                        .padding(AppTheme.spacingMD)
                        .background(
                            RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                .fill(AppTheme.success.opacity(0.08))
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                        .stroke(AppTheme.success.opacity(0.2), lineWidth: 1)
                                )
                        )
                    }

                    // Food Name
                    inputField(title: "食物名称", placeholder: "例：鸡胸肉沙拉", text: $foodName)

                    // Nutrition
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("营养素")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                        ], spacing: AppTheme.spacingSM) {
                            numberInput(label: "热量", unit: "kcal", text: $calories, color: AppTheme.primary)
                            numberInput(label: "蛋白质", unit: "g", text: $protein, color: AppTheme.secondary)
                            numberInput(label: "脂肪", unit: "g", text: $fat, color: AppTheme.warning)
                            numberInput(label: "碳水", unit: "g", text: $carbs, color: AppTheme.accent)
                        }
                    }

                    // Date
                    DatePicker("日期", selection: $date, displayedComponents: [.date])
                        .datePickerStyle(.compact)
                        .tint(AppTheme.primary)
                        .foregroundStyle(AppTheme.textPrimary)
                        .padding(AppTheme.spacingMD)
                        .glassCard()
                }
                .padding(AppTheme.spacingMD)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("添加饮食")
            .navigationBarTitleDisplayMode(.inline)
            
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("取消") { dismiss() }
                        .foregroundStyle(AppTheme.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("保存") { save() }
                        .fontWeight(.semibold)
                        .foregroundStyle(AppTheme.primary)
                        .disabled(calories.isEmpty)
                }
            }
        }
        .presentationDetents([.large])
        .sheet(isPresented: $showFoodSearch) {
            FoodSearchView(mealType: mealType) { food, servings in
                foodName = food.name
                calories = String(format: "%.0f", food.servingCalories * servings)
                protein = String(format: "%.1f", food.servingProtein * servings)
                fat = String(format: "%.1f", food.servingFat * servings)
                carbs = String(format: "%.1f", food.servingCarbs * servings)
            }
        }
    }

    private func mealTypeButton(_ type: MealType) -> some View {
        Button(action: { mealType = type }) {
            VStack(spacing: 4) {
                Image(systemName: type.icon)
                    .font(.title3)
                Text(type.displayName)
                    .font(.caption)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, AppTheme.spacingSM)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                    .fill(mealType == type
                        ? Color(hex: type.color).opacity(0.2)
                        : AppTheme.bgCard
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .stroke(
                                mealType == type
                                    ? Color(hex: type.color)
                                    : Color.clear,
                                lineWidth: 1.5
                            )
                    )
            )
            .foregroundStyle(
                mealType == type
                    ? Color(hex: type.color)
                    : AppTheme.textMuted
            )
        }
    }

    private func inputField(title: String, placeholder: String, text: Binding<String>) -> some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            Text(title)
                .font(.headline)
                .foregroundStyle(AppTheme.textPrimary)

            TextField(placeholder, text: text)
                .textFieldStyle(.plain)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(AppTheme.spacingSM)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                        .fill(AppTheme.bgElevated)
                )
        }
    }

    private func numberInput(label: String, unit: String, text: Binding<String>, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(color)
                Spacer()
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(AppTheme.textMuted)
            }

            TextField("0", text: text)
                .keyboardType(.decimalPad)
                .textFieldStyle(.plain)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.textPrimary)
                .padding(AppTheme.spacingSM)
                .background(
                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                        .fill(AppTheme.bgElevated)
                )
        }
        .padding(AppTheme.spacingSM)
        .glassCard()
    }

    private func save() {
        let record = DietRecord(
            mealType: mealType,
            calories: Double(calories) ?? 0,
            protein: Double(protein) ?? 0,
            fat: Double(fat) ?? 0,
            carbs: Double(carbs) ?? 0,
            foodName: foodName,
            date: date
        )
        modelContext.insert(record)
        dismiss()
    }
}
