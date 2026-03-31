import SwiftUI
import SwiftData
import Charts

struct WeightListView: View {
    @Environment(\.modelContext) private var modelContext
    @Query(sort: \WeightRecord.date, order: .reverse) private var records: [WeightRecord]
    @State private var showAddSheet = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: AppTheme.spacingLG) {
                    // Mini Chart
                    weightChart

                    // Records List
                    SectionHeader(title: "记录列表")
                        .padding(.horizontal, AppTheme.spacingMD)

                    if records.isEmpty {
                        EmptyStateView(
                            icon: "scalemass",
                            title: "暂无记录",
                            message: "点击右上角 + 开始记录体重"
                        )
                        .padding(.top, AppTheme.spacingXL)
                    } else {
                        LazyVStack(spacing: AppTheme.spacingSM) {
                            ForEach(records) { record in
                                weightRow(record)
                            }
                        }
                        .padding(.horizontal, AppTheme.spacingMD)
                    }
                }
                .padding(.bottom, AppTheme.spacingXL)
            }
            .background(AppTheme.bgPrimary)
            .navigationTitle("体重记录")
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
                AddWeightSheet()
            }
        }
    }

    // MARK: - Chart

    private var weightChart: some View {
        Group {
            let recent = Array(records.prefix(30).reversed())
            if recent.count >= 2 {
                Chart(recent, id: \.date) { record in
                    LineMark(
                        x: .value("日期", record.date),
                        y: .value("体重", record.weight)
                    )
                    .foregroundStyle(AppTheme.primary)
                    .interpolationMethod(.catmullRom)
                    .lineStyle(StrokeStyle(lineWidth: 2.5))

                    AreaMark(
                        x: .value("日期", record.date),
                        y: .value("体重", record.weight)
                    )
                    .foregroundStyle(
                        LinearGradient(
                            colors: [AppTheme.primary.opacity(0.3), .clear],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                    .interpolationMethod(.catmullRom)
                }
                .chartYScale(domain: .automatic(includesZero: false))
                .chartXAxis {
                    AxisMarks(values: .automatic(desiredCount: 4)) { value in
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
                            if let w = value.as(Double.self) {
                                Text("\(w, specifier: "%.0f")")
                                    .font(.caption2)
                                    .foregroundStyle(AppTheme.textMuted)
                            }
                        }
                    }
                }
                .frame(height: 180)
                .padding(AppTheme.spacingMD)
                .glassCard()
                .padding(.horizontal, AppTheme.spacingMD)
            }
        }
    }

    // MARK: - Row

    private func weightRow(_ record: WeightRecord) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            VStack(alignment: .leading, spacing: 2) {
                Text(record.date.mediumString)
                    .font(.subheadline)
                    .fontWeight(.medium)
                    .foregroundStyle(AppTheme.textPrimary)
                if let note = record.note, !note.isEmpty {
                    Text(note)
                        .font(.caption)
                        .foregroundStyle(AppTheme.textMuted)
                }
            }

            Spacer()

            VStack(alignment: .trailing, spacing: 2) {
                Text("\(record.weight, specifier: "%.1f") kg")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.textPrimary)

                if let bf = record.bodyFat {
                    Text("体脂 \(bf, specifier: "%.1f")%")
                        .font(.caption)
                        .foregroundStyle(AppTheme.secondary)
                }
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
