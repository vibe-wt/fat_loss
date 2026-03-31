import SwiftUI

struct AddWeightSheet: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    @State private var weight: Double = 70.0
    @State private var bodyFat: Double = 20.0
    @State private var hasBodyFat: Bool = false
    @State private var date: Date = Date()
    @State private var note: String = ""

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Weight Input
                    VStack(spacing: AppTheme.spacingMD) {
                        Text("体重")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                            .frame(maxWidth: .infinity, alignment: .leading)

                        VStack(spacing: AppTheme.spacingSM) {
                            Text("\(weight, specifier: "%.1f")")
                                .font(.system(size: 56, weight: .bold, design: .rounded))
                                .foregroundStyle(AppTheme.textPrimary)

                            Text("kg")
                                .font(.title3)
                                .foregroundStyle(AppTheme.textMuted)

                            Slider(value: $weight, in: 30...200, step: 0.1)
                                .tint(AppTheme.primary)
                        }
                        .padding(AppTheme.spacingLG)
                        .glassCard()
                    }

                    // Body Fat Toggle + Input
                    VStack(spacing: AppTheme.spacingMD) {
                        Toggle(isOn: $hasBodyFat) {
                            HStack {
                                Image(systemName: "percent")
                                    .foregroundStyle(AppTheme.secondary)
                                Text("记录体脂率")
                                    .foregroundStyle(AppTheme.textPrimary)
                            }
                        }
                        .tint(AppTheme.primary)

                        if hasBodyFat {
                            VStack(spacing: AppTheme.spacingSM) {
                                Text("\(bodyFat, specifier: "%.1f")%")
                                    .font(.system(size: 36, weight: .bold, design: .rounded))
                                    .foregroundStyle(AppTheme.secondary)

                                Slider(value: $bodyFat, in: 3...60, step: 0.1)
                                    .tint(AppTheme.secondary)
                            }
                            .padding(AppTheme.spacingMD)
                            .glassCard()
                            .transition(.scale.combined(with: .opacity))
                        }
                    }
                    .animation(.spring(response: 0.4), value: hasBodyFat)

                    // Date
                    DatePicker(
                        "日期",
                        selection: $date,
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.primary)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Note
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("备注")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)

                        TextField("可选", text: $note)
                            .textFieldStyle(.plain)
                            .foregroundStyle(AppTheme.textPrimary)
                            .padding(AppTheme.spacingSM)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                    .fill(AppTheme.bgElevated)
                            )
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()
                }
                .padding(AppTheme.spacingMD)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("记录体重")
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

    private func save() {
        let record = WeightRecord(
            weight: weight,
            bodyFat: hasBodyFat ? bodyFat : nil,
            date: date,
            note: note.isEmpty ? nil : note
        )
        modelContext.insert(record)
        dismiss()
    }
}
