import SwiftUI

// MARK: - Stat Card

struct StatCard: View {
    let title: String
    let value: String
    let unit: String
    let icon: String
    var color: Color = AppTheme.primary
    var trend: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: AppTheme.spacingSM) {
            HStack(spacing: AppTheme.spacingXS) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 2) {
                Text(value)
                    .font(.system(size: 24, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
                Text(unit)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textMuted)

                Spacer()

                if let trend = trend {
                    HStack(spacing: 2) {
                        Image(systemName: trend >= 0 ? "arrow.up.right" : "arrow.down.right")
                            .font(.caption2)
                        Text("\(abs(trend), specifier: "%.1f")")
                            .font(.caption2)
                    }
                    .foregroundStyle(trend >= 0 ? AppTheme.danger : AppTheme.success)
                    .padding(.horizontal, 6)
                    .padding(.vertical, 3)
                    .background(
                        Capsule()
                            .fill((trend >= 0 ? AppTheme.danger : AppTheme.success).opacity(0.15))
                    )
                }
            }
        }
        .padding(AppTheme.spacingMD)
        .glassCard()
    }
}

// MARK: - Gradient Card

struct GradientCard<Content: View>: View {
    let gradient: LinearGradient
    @ViewBuilder let content: () -> Content

    var body: some View {
        content()
            .padding(AppTheme.spacingMD)
            .background(
                RoundedRectangle(cornerRadius: AppTheme.radiusLarge)
                    .fill(gradient)
            )
            .shadow(color: Color.black.opacity(0.15), radius: 8, x: 0, y: 4)
    }
}

// MARK: - Section Header

struct SectionHeader: View {
    let title: String
    var action: String? = nil
    var onAction: (() -> Void)? = nil

    var body: some View {
        HStack {
            Text(title)
                .font(.headline)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.textPrimary)

            Spacer()

            if let action = action {
                Button(action: { onAction?() }) {
                    Text(action)
                        .font(.subheadline)
                        .foregroundStyle(AppTheme.primary)
                }
            }
        }
    }
}

// MARK: - Empty State

struct EmptyStateView: View {
    let icon: String
    let title: String
    let message: String

    var body: some View {
        VStack(spacing: AppTheme.spacingMD) {
            Image(systemName: icon)
                .font(.system(size: 48))
                .foregroundStyle(AppTheme.textMuted)

            Text(title)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundStyle(AppTheme.textSecondary)

            Text(message)
                .font(.subheadline)
                .foregroundStyle(AppTheme.textMuted)
                .multilineTextAlignment(.center)
        }
        .padding(AppTheme.spacingXL)
    }
}

// MARK: - Macro Bar

struct MacroBar: View {
    let label: String
    let value: Double
    let maxValue: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(label)
                    .font(.caption)
                    .foregroundStyle(AppTheme.textSecondary)
                Spacer()
                Text("\(value, specifier: "%.0f")g")
                    .font(.caption)
                    .fontWeight(.medium)
                    .foregroundStyle(AppTheme.textPrimary)
            }

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.white.opacity(0.08))
                        .frame(height: 6)

                    Capsule()
                        .fill(color)
                        .frame(
                            width: max(0, min(geo.size.width, geo.size.width * value / max(maxValue, 1))),
                            height: 6
                        )
                        .animation(.spring(response: 0.6), value: value)
                }
            }
            .frame(height: 6)
        }
    }
}

// MARK: - Circular Progress

struct CircularProgress: View {
    let progress: Double // 0...1
    let color: Color
    let lineWidth: CGFloat
    let label: String
    let value: String

    var body: some View {
        VStack(spacing: 4) {
            ZStack {
                Circle()
                    .stroke(color.opacity(0.2), lineWidth: lineWidth)

                Circle()
                    .trim(from: 0, to: min(progress, 1.0))
                    .stroke(
                        color,
                        style: StrokeStyle(lineWidth: lineWidth, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .animation(.spring(response: 0.8), value: progress)

                Text(value)
                    .font(.system(size: 14, weight: .bold, design: .rounded))
                    .foregroundStyle(AppTheme.textPrimary)
            }
            .frame(width: 60, height: 60)

            Text(label)
                .font(.caption2)
                .foregroundStyle(AppTheme.textSecondary)
        }
    }
}
