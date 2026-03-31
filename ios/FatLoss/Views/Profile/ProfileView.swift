import SwiftUI
import SwiftData

struct ProfileView: View {
    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss
    @Query private var profiles: [UserProfile]
    @Query(sort: \WeightRecord.date, order: .reverse) private var weights: [WeightRecord]

    @State private var name: String = ""
    @State private var gender: Gender = .male
    @State private var birthDate: Date = Calendar.current.date(byAdding: .year, value: -25, to: Date()) ?? Date()
    @State private var height: Double = 175.0
    @State private var weight: Double = 70.0
    @State private var hasBodyFatGoal: Bool = false
    @State private var bodyFat: Double = 25.0
    @State private var activityLevel: ActivityLevel = .moderate
    @State private var isLoaded = false

    private var profile: UserProfile? { profiles.first }

    private var currentBMI: Double {
        let h = height / 100
        guard h > 0 else { return 0 }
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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Avatar
                    avatarSection

                    // Name
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("昵称")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        TextField("请输入昵称", text: $name)
                            .textFieldStyle(.plain)
                            .foregroundStyle(AppTheme.textPrimary)
                            .padding(AppTheme.spacingSM)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                    .fill(AppTheme.bgElevated)
                            )
                    }

                    // Gender
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("性别")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        HStack(spacing: AppTheme.spacingSM) {
                            ForEach(Gender.allCases, id: \.self) { g in
                                Button(action: {
                                    withAnimation { gender = g }
                                }) {
                                    HStack {
                                        Image(systemName: g.icon)
                                        Text(g.displayName)
                                    }
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(
                                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                            .fill(gender == g
                                                ? AppTheme.primary.opacity(0.2)
                                                : AppTheme.bgCard
                                            )
                                            .overlay(
                                                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                                    .stroke(
                                                        gender == g ? AppTheme.primary : .clear,
                                                        lineWidth: 1.5
                                                    )
                                            )
                                    )
                                    .foregroundStyle(
                                        gender == g ? AppTheme.primary : AppTheme.textMuted
                                    )
                                }
                            }
                        }
                    }

                    // Birthday
                    DatePicker(
                        "出生日期",
                        selection: $birthDate,
                        in: ...Date(),
                        displayedComponents: [.date]
                    )
                    .datePickerStyle(.compact)
                    .tint(AppTheme.primary)
                    .foregroundStyle(AppTheme.textPrimary)
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Height
                    VStack(spacing: AppTheme.spacingSM) {
                        HStack {
                            Text("身高")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Text("\(height, specifier: "%.0f") cm")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.primary)
                        }

                        Slider(value: $height, in: 120...220, step: 1)
                            .tint(AppTheme.primary)
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Weight
                    VStack(spacing: AppTheme.spacingSM) {
                        HStack {
                            Text("体重")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            Text("\(weight, specifier: "%.1f") kg")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(AppTheme.primary)
                        }

                        Slider(value: $weight, in: 30...200, step: 0.5)
                            .tint(AppTheme.primary)
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Body Fat
                    VStack(spacing: AppTheme.spacingSM) {
                        Toggle(isOn: $hasBodyFatGoal.animation()) {
                            Text("身体脂肪")
                                .font(.headline)
                                .foregroundStyle(AppTheme.textPrimary)
                        }
                        .tint(AppTheme.primary)

                        if hasBodyFatGoal {
                            HStack {
                                Spacer()
                                Text("\(bodyFat, specifier: "%.1f") %")
                                    .font(.title3)
                                    .fontWeight(.bold)
                                    .foregroundStyle(AppTheme.secondary)
                            }
                            Slider(value: $bodyFat, in: 3...60, step: 0.5)
                                .tint(AppTheme.secondary)
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // BMI
                    HStack {
                        Text("BMI 指数")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("\(currentBMI, specifier: "%.1f")")
                                .font(.title3)
                                .fontWeight(.bold)
                                .foregroundStyle(bmiStatus.color)
                            Text(bmiStatus.text)
                                .font(.caption)
                                .foregroundStyle(bmiStatus.color)
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()

                    // Activity Level
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("活动等级")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        ForEach(ActivityLevel.allCases, id: \.self) { level in
                            Button(action: {
                                withAnimation { activityLevel = level }
                            }) {
                                HStack {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(level.displayName)
                                            .font(.subheadline)
                                            .fontWeight(.medium)
                                        Text(level.description)
                                            .font(.caption)
                                            .foregroundStyle(AppTheme.textMuted)
                                    }

                                    Spacer()

                                    if activityLevel == level {
                                        Image(systemName: "checkmark.circle.fill")
                                            .foregroundStyle(AppTheme.primary)
                                    }
                                }
                                .padding(AppTheme.spacingSM)
                                .background(
                                    RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                                        .fill(activityLevel == level
                                            ? AppTheme.primary.opacity(0.1)
                                            : .clear
                                        )
                                )
                            }
                            .foregroundStyle(
                                activityLevel == level
                                    ? AppTheme.textPrimary
                                    : AppTheme.textSecondary
                            )
                        }
                    }
                    .padding(AppTheme.spacingMD)
                    .glassCard()
                }
                .padding(AppTheme.spacingMD)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("个人资料")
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
            .onAppear { loadProfile() }
        }
    }

    // MARK: - Avatar

    private var avatarSection: some View {
        VStack(spacing: AppTheme.spacingSM) {
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: [AppTheme.primary, AppTheme.secondary],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 80, height: 80)

                Image(systemName: gender.icon)
                    .font(.system(size: 36))
                    .foregroundStyle(.white)
            }
        }
    }

    // MARK: - Actions

    private func loadProfile() {
        guard !isLoaded, let p = profile else { return }
        name = p.name
        gender = p.gender
        birthDate = p.birthDate
        height = p.height
        activityLevel = p.activityLevel
        
        if let latestWeight = weights.first {
            weight = latestWeight.weight
            if let bf = latestWeight.bodyFat {
                hasBodyFatGoal = true
                bodyFat = bf
            }
        }
        
        isLoaded = true
    }

    private func save() {
        if let p = profile {
            p.name = name
            p.gender = gender
            p.birthDate = birthDate
            p.height = height
            p.activityLevel = activityLevel
        } else {
            let p = UserProfile(
                name: name,
                gender: gender,
                birthDate: birthDate,
                height: height,
                activityLevel: activityLevel
            )
            modelContext.insert(p)
        }
        
        // Always save a record if there's no record today, or if data is different from latest
        let shouldSaveRecord: Bool
        if let latest = weights.first {
            let isSameDay = Calendar.current.isDateInToday(latest.date)
            let bfToCompare = hasBodyFatGoal ? bodyFat : nil
            shouldSaveRecord = !isSameDay || latest.weight != weight || latest.bodyFat != bfToCompare
        } else {
            shouldSaveRecord = true
        }

        if shouldSaveRecord {
            let record = WeightRecord(
                weight: weight,
                bodyFat: hasBodyFatGoal ? bodyFat : nil,
                date: Date(),
                note: "个人资料更新"
            )
            modelContext.insert(record)
        }
        
        dismiss()
    }
}
