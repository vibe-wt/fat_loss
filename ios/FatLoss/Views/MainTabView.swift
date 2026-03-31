import SwiftUI

struct MainTabView: View {
    @State private var selectedTab = 0
    @AppStorage("selectedThemeType") private var themeType = "purple"

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .tabItem {
                    Label("首页", systemImage: "house.fill")
                }
                .tag(0)

            AICoachView()
                .tabItem {
                    Label("教练", systemImage: "sparkles")
                }
                .tag(1)

            DietListView()
                .tabItem {
                    Label("饮食", systemImage: "fork.knife")
                }
                .tag(2)

            ExerciseListView()
                .tabItem {
                    Label("运动", systemImage: "figure.run")
                }
                .tag(3)

            MoreView()
                .tabItem {
                    Label("更多", systemImage: "ellipsis.circle.fill")
                }
                .tag(4)
        }
        .tint(AppTheme.primary)
        .id(themeType)
        .onAppear {
            configureTabBarAppearance()
        }
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AppTheme.bgPrimary)

        appearance.stackedLayoutAppearance.normal.iconColor = UIColor(AppTheme.textMuted)
        appearance.stackedLayoutAppearance.normal.titleTextAttributes = [
            .foregroundColor: UIColor(AppTheme.textMuted)
        ]

        UITabBar.appearance().standardAppearance = appearance
        UITabBar.appearance().scrollEdgeAppearance = appearance
    }
}

// MARK: - More View (汇集其他功能入口)

struct MoreView: View {
    var body: some View {
        NavigationStack {
            List {
                Section {
                    NavigationLink(destination: GoalSettingView()) {
                        menuRow(icon: "target", title: "减脂目标", color: AppTheme.success)
                    }
                    NavigationLink(destination: WeightListView()) {
                        menuRow(icon: "scalemass.fill", title: "体重记录", color: AppTheme.primary)
                    }
                    NavigationLink(destination: HealthDataView()) {
                        menuRow(icon: "heart.fill", title: "健康数据", color: AppTheme.accent)
                    }
                    NavigationLink(destination: PredictionView()) {
                        menuRow(icon: "chart.line.uptrend.xyaxis", title: "体重预测", color: AppTheme.secondary)
                    }
                } header: {
                    Text("功能")
                        .foregroundStyle(AppTheme.textMuted)
                }

                Section {
                    NavigationLink(destination: ProfileView()) {
                        menuRow(icon: "person.fill", title: "个人资料", color: AppTheme.warning)
                    }
                    NavigationLink(destination: ReminderSettingsView()) {
                        menuRow(icon: "bell.badge.fill", title: "智能提醒", color: AppTheme.accent)
                    }
                    NavigationLink(destination: ThemeSettingsView()) {
                        menuRow(icon: "paintpalette.fill", title: "应用主题", color: AppTheme.primary)
                    }
                    NavigationLink(destination: DataExportView()) {
                        menuRow(icon: "square.and.arrow.up.fill", title: "数据导出", color: AppTheme.secondary)
                    }
                } header: {
                    Text("设置")
                        .foregroundStyle(AppTheme.textMuted)
                }
            }
            .scrollContentBackground(.hidden)
            .background(AppTheme.bgPrimary)
            .navigationTitle("更多")
            .navigationBarTitleDisplayMode(.large)
            
        }
    }

    private func menuRow(icon: String, title: String, color: Color) -> some View {
        HStack(spacing: AppTheme.spacingSM) {
            Image(systemName: icon)
                .font(.body)
                .foregroundStyle(color)
                .frame(width: 30, height: 30)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(color.opacity(0.15))
                )

            Text(title)
                .font(.body)
                .foregroundStyle(AppTheme.textPrimary)
        }
        .listRowBackground(AppTheme.bgCard)
    }
}

// MARK: - Theme Settings View

enum AppAppearance: String, CaseIterable, Identifiable {
    case system = "system"
    case light = "light"
    case dark = "dark"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .system: return "跟随系统"
        case .light: return "浅色模式"
        case .dark: return "深色模式"
        }
    }
}

struct ThemeSettingsView: View {
    @AppStorage("selectedThemeType") private var themeType = "purple"
    @AppStorage("appAppearance") private var appAppearance = "system"
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        Form {
            Section {
                Picker("外观模式", selection: $appAppearance) {
                    ForEach(AppAppearance.allCases) { appearance in
                        Text(appearance.displayName).tag(appearance.rawValue)
                    }
                }
                .pickerStyle(.segmented)
                .listRowBackground(AppTheme.bgElevated)
            } header: {
                Text("整体外观，立即生效")
                    .foregroundStyle(AppTheme.textMuted)
            }
            
            Section {
                ForEach(ThemeSelection.allCases) { theme in
                    Button(action: {
                        themeType = theme.rawValue
                    }) {
                        HStack {
                            Text(theme.displayName)
                                .foregroundStyle(AppTheme.textPrimary)
                            Spacer()
                            if themeType == theme.rawValue {
                                Image(systemName: "checkmark")
                                    .foregroundStyle(AppTheme.primary)
                            }
                        }
                    }
                    .listRowBackground(AppTheme.bgElevated)
                }
            } header: {
                Text("选择一个配色方案，部分颜色切换标签后全面生效")
                    .foregroundStyle(AppTheme.textMuted)
            }
        }
        .scrollContentBackground(.hidden)
        .background(AppTheme.bgPrimary)
        .navigationTitle("界面外观")
        .navigationBarTitleDisplayMode(.inline)
    }
}
