import SwiftUI
import SwiftData

struct AddExerciseSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]

    @State private var exerciseType: ExerciseType = .running
    @State private var duration: Int = 30
    @State private var date: Date = Date()
    @State private var note: String = ""

    private var currentWeight: Double {
        weights.first?.weight ?? 70.0
    }

    private var estimatedCalories: Double {
        exerciseType.estimateCalories(weightKg: currentWeight, durationMinutes: duration)
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Exercise Type Grid
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("运动类型")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        LazyVGrid(columns: [
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                            GridItem(.flexible()),
                        ], spacing: AppTheme.spacingSM) {
                            ForEach(ExerciseType.allCases, id: \.self) { type in
                                exerciseTypeButton(type)
                            }
                        }
                    }

                    // Duration
                    VStack(spacing: AppTheme.spacingSM) {
                        Text("运动时长")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(spacing: AppTheme.spacingSM) {
                            Text("\(duration)")
                                .font(.system(size: 48, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)

                            Text("分钟")
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textMuted)

                            HStack(spacing: AppTheme.spacingMD) {
                                ForEach([15, 30, 45, 60, 90], id: \.self) { mins in
                                    Button("\(mins)") {
                                        withAnimation(.spring(response: 0.3)) {
                                            duration = mins
                                        }
                                    }
                                    .font(.subheadline)
                                    .fontWeight(.medium)
                                    .foregroundStyle(
                                        duration == mins ? AppTheme.textPrimary : AppTheme.textMuted
                                    )
                                    .padding(.horizontal, 12)
                                    .padding(.vertical, 6)
                                    .background(
                                        Capsule()
                                            .fill(duration == mins
                                                ? AppTheme.primary.opacity(0.2)
                                                : AppTheme.bgElevated
                                            )
                                    )
                                }
                            }

                            Slider(value: Binding(
                                get: { Double(duration) },
                                set: { duration = Int($0) }
                            ), in: 5...180, step: 5)
                            .tint(AppTheme.primary)
                        }
                        .padding(AppTheme.spacingMD)
                        .glassCard()
                    }

                    // Estimated Calories
                    GradientCard(gradient: AppTheme.primaryGradient) {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Text("预计消耗")
                                    .font(.subheadline)
                                    .foregroundStyle(.white.opacity(0.8))
                                HStack(alignment: .firstTextBaseline, spacing: 4) {
                                    Text("\(estimatedCalories, specifier: "%.0f")")
                                        .font(.system(size: 32, weight: .bold, design: .rounded))
                                    Text("kcal")
                                        .font(.subheadline)
                                        .foregroundStyle(.white.opacity(0.8))
                                }
                            }
                            .foregroundStyle(.white)
                            Spacer()
                            Image(systemName: "flame.fill")
                                .font(.system(size: 40))
                                .foregroundStyle(.white.opacity(0.3))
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
            .navigationTitle("添加运动")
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
                }
            }
        }
        .presentationDetents([.large])
    }

    private func exerciseTypeButton(_ type: ExerciseType) -> some View {
        Button(action: {
            withAnimation(.spring(response: 0.3)) {
                exerciseType = type
            }
        }) {
            VStack(spacing: 6) {
                Image(systemName: type.icon)
                    .font(.title3)
                Text(type.displayName)
                    .font(.caption2)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                    .fill(exerciseType == type
                        ? Color(hex: type.color).opacity(0.2)
                        : AppTheme.bgCard
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .stroke(
                                exerciseType == type
                                    ? Color(hex: type.color)
                                    : Color.clear,
                                lineWidth: 1.5
                            )
                    )
            )
            .foregroundStyle(
                exerciseType == type
                    ? Color(hex: type.color)
                    : AppTheme.textMuted
            )
        }
    }

    private func save() {
        let record = ExerciseRecord(
            exerciseType: exerciseType,
            duration: duration,
            calories: estimatedCalories,
            date: date,
            note: note.isEmpty ? nil : note
        )
        modelContext.insert(record)
        dismiss()
    }
}
