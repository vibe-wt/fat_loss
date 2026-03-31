import SwiftUI

/// 首次启动引导页面 — 4 步引导
struct OnboardingView: View {
    @Binding var hasCompletedOnboarding: Bool
    @State private var currentPage = 0

    private let pages: [OnboardingPage] = [
        OnboardingPage(
            icon: "flame.fill",
            iconColors: ["#A29BFE", "#6C5CE7"],
            title: "欢迎使用 AI 减脂",
            subtitle: "科学减脂，数据驱动\n让每一步都看得见",
            features: [
                ("chart.line.uptrend.xyaxis", "基于代谢科学的精准计算"),
                ("brain.head.profile", "AI 教练个性化指导"),
                ("heart.fill", "Apple Health 无缝同步"),
            ]
        ),
        OnboardingPage(
            icon: "pencil.and.list.clipboard",
            iconColors: ["#00CEC9", "#00B894"],
            title: "轻松记录",
            subtitle: "体重 · 饮食 · 运动\n10秒完成一次记录",
            features: [
                ("scalemass.fill", "每日体重趋势追踪"),
                ("fork.knife", "三大营养素智能分析"),
                ("figure.run", "8种运动 MET 消耗计算"),
            ]
        ),
        OnboardingPage(
            icon: "sparkles",
            iconColors: ["#FDCB6E", "#E17055"],
            title: "智能分析",
            subtitle: "AI 教练基于你的真实数据\n给出专属减脂建议",
            features: [
                ("target", "个性化目标与计划"),
                ("chart.bar.fill", "每周减脂进度报告"),
                ("bell.badge.fill", "智能提醒养成习惯"),
            ]
        ),
        OnboardingPage(
            icon: "person.fill",
            iconColors: ["#FD79A8", "#E84393"],
            title: "创建你的档案",
            subtitle: "填写基本信息\n系统将为你计算专属代谢数据",
            features: []
        ),
    ]

    var body: some View {
        ZStack {
            // Background
            AppTheme.bgPrimary.ignoresSafeArea()

            VStack(spacing: 0) {
                // Skip button
                HStack {
                    Spacer()
                    if currentPage < pages.count - 1 {
                        Button("跳过") {
                            withAnimation { currentPage = pages.count - 1 }
                        }
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.textMuted)
                    }
                }
                .padding(.horizontal, AppTheme.spacingLG)
                .frame(height: 44)

                // Page content
                TabView(selection: $currentPage) {
                    ForEach(0..<pages.count, id: \.self) { index in
                        OnboardingPageView(
                            page: pages[index],
                            isLastPage: index == pages.count - 1,
                            onComplete: completeOnboarding
                        )
                        .tag(index)
                    }
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.spring(response: 0.4), value: currentPage)

                // Bottom area
                VStack(spacing: AppTheme.spacingMD) {
                    // Page dots
                    HStack(spacing: 8) {
                        ForEach(0..<pages.count, id: \.self) { index in
                            Capsule()
                                .fill(index == currentPage ? AppTheme.primary : AppTheme.textMuted.opacity(0.3))
                                .frame(width: index == currentPage ? 24 : 8, height: 8)
                                .animation(.spring(response: 0.3), value: currentPage)
                        }
                    }

                    // Next / Start button
                    Button(action: {
                        if currentPage < pages.count - 1 {
                            withAnimation { currentPage += 1 }
                        } else {
                            completeOnboarding()
                        }
                    }) {
                        Text(currentPage == pages.count - 1 ? "开始使用" : "下一步")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                                    .fill(
                                        LinearGradient(
                                            colors: pages[currentPage].iconColors.map { Color(hex: $0) },
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                            )
                    }
                    .padding(.horizontal, AppTheme.spacingLG)
                }
                .padding(.bottom, 40)
            }
        }
    }

    private func completeOnboarding() {
        UserDefaults.standard.set(true, forKey: "has_completed_onboarding")
        withAnimation(.spring(response: 0.5)) {
            hasCompletedOnboarding = true
        }
    }
}

// MARK: - Data Model

struct OnboardingPage {
    let icon: String
    let iconColors: [String]
    let title: String
    let subtitle: String
    let features: [(String, String)] // (icon, text)
}

// MARK: - Page View

struct OnboardingPageView: View {
    let page: OnboardingPage
    let isLastPage: Bool
    var onComplete: () -> Void = {}

    var body: some View {
        VStack(spacing: AppTheme.spacingLG) {
            Spacer()

            // Icon
            ZStack {
                Circle()
                    .fill(
                        LinearGradient(
                            colors: page.iconColors.map { Color(hex: $0).opacity(0.2) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 120, height: 120)

                Circle()
                    .fill(
                        LinearGradient(
                            colors: page.iconColors.map { Color(hex: $0).opacity(0.4) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
                    .frame(width: 90, height: 90)

                Image(systemName: page.icon)
                    .font(.system(size: 40))
                    .foregroundStyle(
                        LinearGradient(
                            colors: page.iconColors.map { Color(hex: $0) },
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        )
                    )
            }

            // Text
            VStack(spacing: AppTheme.spacingSM) {
                Text(page.title)
                    .font(.title)
                    .fontWeight(.bold)
                    .foregroundStyle(AppTheme.textPrimary)

                Text(page.subtitle)
                    .font(.subheadline)
                    .foregroundStyle(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
            }

            // Features
            if !page.features.isEmpty {
                VStack(spacing: AppTheme.spacingSM) {
                    ForEach(page.features, id: \.1) { feature in
                        HStack(spacing: AppTheme.spacingSM) {
                            Image(systemName: feature.0)
                                .font(.body)
                                .foregroundStyle(Color(hex: page.iconColors.first ?? "#A29BFE"))
                                .frame(width: 32, height: 32)
                                .background(
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color(hex: page.iconColors.first ?? "#A29BFE").opacity(0.12))
                                )

                            Text(feature.1)
                                .font(.subheadline)
                                .foregroundStyle(AppTheme.textPrimary)

                            Spacer()
                        }
                        .padding(.horizontal, AppTheme.spacingMD)
                    }
                }
                .padding(.top, AppTheme.spacingSM)
            }

            Spacer()
            Spacer()
        }
        .padding(.horizontal, AppTheme.spacingLG)
    }
}
