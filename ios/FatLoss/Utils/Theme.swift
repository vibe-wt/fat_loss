import SwiftUI

// MARK: - Theme Selection

enum ThemeSelection: String, CaseIterable, Identifiable {
    case purple = "purple"
    case blue = "blue"
    case green = "green"
    case orange = "orange"
    
    var id: String { rawValue }
    
    var displayName: String {
        switch self {
        case .purple: return "💜 幻影紫"
        case .blue: return "💙 深海蓝"
        case .green: return "💚 氧气绿"
        case .orange: return "🧡 活力橙"
        }
    }
}

// MARK: - App Theme

enum AppTheme {
    static var current: ThemeSelection {
        let val = UserDefaults.standard.string(forKey: "selectedThemeType") ?? "purple"
        return ThemeSelection(rawValue: val) ?? .purple
    }

    // MARK: Brand Colors
    static var primary: Color {
        switch current {
        case .blue: return Color(hex: "0984E3")
        case .green: return Color(hex: "00B894")
        case .orange: return Color(hex: "E17055")
        default: return Color(hex: "6C5CE7") // 幻影紫
        }
    }
    
    static var secondary: Color {
        switch current {
        case .blue: return Color(hex: "74B9FF")
        case .green: return Color(hex: "55E6C1")
        case .orange: return Color(hex: "FDCB6E")
        default: return Color(hex: "00CEC9")
        }
    }
    
    static var accent: Color {
        switch current {
        case .blue: return Color(hex: "FD79A8")
        case .green: return Color(hex: "FFEAA7")
        case .orange: return Color(hex: "00CEC9")
        default: return Color(hex: "FD79A8")
        }
    }

    static let warning = Color(hex: "FDCB6E")         // 黄色警告
    static let success = Color(hex: "00B894")         // 绿色成功
    static let danger = Color(hex: "E17055")          // 橙红色危险

    // MARK: Background
    static let bgPrimary = Color.dynamic(light: "F2F2F7", dark: "0A0A1A")       // 深色/浅色背景
    static let bgSecondary = Color.dynamic(light: "FFFFFF", dark: "141428")     // 次级背景
    static let bgCard = Color.dynamic(light: "FFFFFF", dark: "1E1E3A")          // 卡片背景
    static let bgElevated = Color.dynamic(light: "FFFFFF", dark: "282850")      // 浮起背景

    // MARK: Text
    static let textPrimary = Color.dynamic(light: "000000", dark: "FFFFFF")
    static let textSecondary = Color.dynamic(light: "636E72", dark: "A0A0C0")
    static let textMuted = Color.dynamic(light: "B2BEC3", dark: "606080")

    // MARK: Gradients
    static var primaryGradient: LinearGradient {
        LinearGradient(
            colors: [primary, primary.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var secondaryGradient: LinearGradient {
        LinearGradient(
            colors: [secondary, secondary.opacity(0.6)],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static var accentGradient: LinearGradient {
        LinearGradient(
            colors: [accent, warning],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    static let darkGradient = LinearGradient(
        colors: [bgPrimary, bgCard],
        startPoint: .top,
        endPoint: .bottom
    )

    static let cardGradient = LinearGradient(
        colors: [
            bgCard.opacity(0.8),
            bgElevated.opacity(0.6),
        ],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )

    // MARK: Corner Radius
    static let radiusSmall: CGFloat = 8
    static let radiusMedium: CGFloat = 12
    static let radiusLarge: CGFloat = 16
    static let radiusXL: CGFloat = 20
    static let radiusRound: CGFloat = 50

    // MARK: Spacing
    static let spacingXS: CGFloat = 4
    static let spacingSM: CGFloat = 8
    static let spacingMD: CGFloat = 16
    static let spacingLG: CGFloat = 24
    static let spacingXL: CGFloat = 32
}

// MARK: - Color Extension (Hex Support)

extension UIColor {
    convenience init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64
        switch hex.count {
        case 6:
            (a, r, g, b) = (255, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = ((int >> 24) & 0xFF, (int >> 16) & 0xFF, (int >> 8) & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }
        self.init(
            red: CGFloat(r) / 255,
            green: CGFloat(g) / 255,
            blue: CGFloat(b) / 255,
            alpha: CGFloat(a) / 255
        )
    }
}

extension Color {
    init(hex: String) {
        self.init(UIColor(hex: hex))
    }
    
    static func dynamic(light: String, dark: String) -> Color {
        Color(UIColor { traitCollection in
            if traitCollection.userInterfaceStyle == .dark {
                return UIColor(hex: dark)
            } else {
                return UIColor(hex: light)
            }
        })
    }
}
