import SwiftUI
import SwiftData

struct DataExportView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightRecord.date) private var weights: [WeightRecord]
    @Query(sort: \DietRecord.date) private var diets: [DietRecord]
    @Query(sort: \ExerciseRecord.date) private var exercises: [ExerciseRecord]
    @Query private var profiles: [UserProfile]

    @State private var showShareSheet = false
    @State private var exportURL: URL?
    @State private var exportType: ExportType = .all
    @State private var isExporting = false

    enum ExportType: String, CaseIterable {
        case all = "全部数据"
        case weight = "体重记录"
        case diet = "饮食记录"
        case exercise = "运动记录"

        var icon: String {
            switch self {
            case .all: return "square.and.arrow.up"
            case .weight: return "scalemass.fill"
            case .diet: return "fork.knife"
            case .exercise: return "figure.run"
            }
        }

        var color: String {
            switch self {
            case .all: return "6C5CE7"
            case .weight: return "0984E3"
            case .diet: return "00CEC9"
            case .exercise: return "FDCB6E"
            }
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Header
                    VStack(spacing: AppTheme.spacingSM) {
                        Image(systemName: "doc.text.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(AppTheme.primary)

                        Text("导出你的减脂数据")
                            .font(.title3)
                            .fontWeight(.bold)
                            .foregroundStyle(AppTheme.textPrimary)

                        Text("导出 CSV 文件，方便查看或分享给教练")
                            .font(.subheadline)
                            .foregroundStyle(AppTheme.textSecondary)
                    }

                    // Data summary
                    dataSummarySection

                    // Export type selection
                    VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
                        Text("选择导出内容")
                            .font(.headline)
                            .foregroundStyle(AppTheme.textPrimary)

                        ForEach(ExportType.allCases, id: \.rawValue) { type in
                            exportTypeRow(type)
                        }
                    }

                    // Export button
                    Button(action: exportData) {
                        HStack {
                            if isExporting {
                                ProgressView()
                                    .tint(.white)
                            } else {
                                Image(systemName: "square.and.arrow.up.fill")
                            }
                            Text(isExporting ? "导出中..." : "导出 CSV")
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
                    .disabled(isExporting)
                }
                .padding(.horizontal, AppTheme.spacingMD)
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("数据导出")
            .navigationBarTitleDisplayMode(.large)
            
            .sheet(isPresented: $showShareSheet) {
                if let url = exportURL {
                    ShareSheet(activityItems: [url])
                }
            }
        }
    }

    // MARK: - Data Summary

    private var dataSummarySection: some View {
        HStack(spacing: AppTheme.spacingSM) {
            summaryCard(count: weights.count, label: "体重", icon: "scalemass.fill", color: AppTheme.primary)
            summaryCard(count: diets.count, label: "饮食", icon: "fork.knife", color: AppTheme.success)
            summaryCard(count: exercises.count, label: "运动", icon: "figure.run", color: AppTheme.warning)
        }
    }

    private func summaryCard(count: Int, label: String, icon: String, color: Color) -> some View {
        VStack(spacing: 4) {
            Image(systemName: icon)
                .font(.title3)
                .foregroundStyle(color)

            Text("\(count)")
                .font(.title3)
                .fontWeight(.bold)
                .foregroundStyle(AppTheme.textPrimary)

            Text("\(label)记录")
                .font(.caption2)
                .foregroundStyle(AppTheme.textMuted)
        }
        .frame(maxWidth: .infinity)
        .padding(AppTheme.spacingSM)
        .glassCard()
    }

    // MARK: - Export Type Row

    private func exportTypeRow(_ type: ExportType) -> some View {
        Button(action: { exportType = type }) {
            HStack(spacing: AppTheme.spacingSM) {
                Image(systemName: type.icon)
                    .font(.title3)
                    .foregroundStyle(Color(hex: type.color))
                    .frame(width: 36, height: 36)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(Color(hex: type.color).opacity(0.12))
                    )

                Text(type.rawValue)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textPrimary)

                Spacer()

                Image(systemName: exportType == type
                    ? "checkmark.circle.fill"
                    : "circle")
                    .foregroundStyle(exportType == type
                        ? AppTheme.primary
                        : AppTheme.textMuted)
            }
            .padding(AppTheme.spacingSM)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                    .fill(exportType == type
                        ? AppTheme.primary.opacity(0.08)
                        : AppTheme.bgCard.opacity(0.5))
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusMedium)
                            .stroke(exportType == type
                                ? AppTheme.primary.opacity(0.3)
                                : Color.clear, lineWidth: 1)
                    )
            )
        }
    }

    // MARK: - Export Logic

    private func exportData() {
        isExporting = true

        let dateFormatter = DateFormatter()
        dateFormatter.dateFormat = "yyyy-MM-dd"

        let timeFormatter = DateFormatter()
        timeFormatter.dateFormat = "yyyy-MM-dd HH:mm"

        let fileName = "AI减脂_\(dateFormatter.string(from: Date())).csv"
        let tempURL = FileManager.default.temporaryDirectory.appendingPathComponent(fileName)

        var csvContent = ""

        switch exportType {
        case .all:
            csvContent += generateWeightCSV(dateFormatter: dateFormatter)
            csvContent += "\n\n"
            csvContent += generateDietCSV(timeFormatter: timeFormatter)
            csvContent += "\n\n"
            csvContent += generateExerciseCSV(timeFormatter: timeFormatter)

        case .weight:
            csvContent = generateWeightCSV(dateFormatter: dateFormatter)

        case .diet:
            csvContent = generateDietCSV(timeFormatter: timeFormatter)

        case .exercise:
            csvContent = generateExerciseCSV(timeFormatter: timeFormatter)
        }

        // Add BOM for Excel compatibility
        let bom = "\u{FEFF}"
        let fullContent = bom + csvContent

        do {
            try fullContent.write(to: tempURL, atomically: true, encoding: .utf8)
            exportURL = tempURL
            isExporting = false
            showShareSheet = true
        } catch {
            isExporting = false
        }
    }

    private func generateWeightCSV(dateFormatter: DateFormatter) -> String {
        var csv = "【体重记录】\n"
        csv += "日期,体重(kg),体脂率(%),BMI\n"

        let profile = profiles.first
        for record in weights {
            let bmi: String
            if let h = profile?.height, h > 0 {
                let val = record.weight / pow(h / 100, 2)
                bmi = String(format: "%.1f", val)
            } else {
                bmi = ""
            }

            let bf = record.bodyFat.map { String(format: "%.1f", $0) } ?? ""

            csv += "\(dateFormatter.string(from: record.date)),\(String(format: "%.1f", record.weight)),\(bf),\(bmi)\n"
        }
        return csv
    }

    private func generateDietCSV(timeFormatter: DateFormatter) -> String {
        var csv = "【饮食记录】\n"
        csv += "日期,餐次,食物,热量(kcal),蛋白质(g),脂肪(g),碳水(g)\n"

        for record in diets {
            csv += "\(timeFormatter.string(from: record.date)),\(record.mealType.displayName),\(record.foodName),\(Int(record.calories)),\(String(format: "%.1f", record.protein)),\(String(format: "%.1f", record.fat)),\(String(format: "%.1f", record.carbs))\n"
        }
        return csv
    }

    private func generateExerciseCSV(timeFormatter: DateFormatter) -> String {
        var csv = "【运动记录】\n"
        csv += "日期,运动类型,时长(分钟),消耗(kcal),备注\n"

        for record in exercises {
            let note = record.note ?? ""
            csv += "\(timeFormatter.string(from: record.date)),\(record.exerciseType.displayName),\(Int(record.duration)),\(Int(record.calories)),\(note)\n"
        }
        return csv
    }
}

// MARK: - Share Sheet (UIKit bridge)

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}
