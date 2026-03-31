import SwiftUI

/// 触感反馈工具 — 在关键操作时提供震动反馈
struct HapticManager {

    // MARK: - Impact

    /// 轻微反馈：切换 Tab、选择选项
    static func light() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
    }

    /// 中等反馈：保存成功、添加记录
    static func medium() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
    }

    /// 强烈反馈：目标达成、里程碑
    static func heavy() {
        UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
    }

    // MARK: - Notification

    /// 成功反馈：保存成功、达成目标
    static func success() {
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    /// 警告反馈：接近限制
    static func warning() {
        UINotificationFeedbackGenerator().notificationOccurred(.warning)
    }

    /// 错误反馈：操作失败
    static func error() {
        UINotificationFeedbackGenerator().notificationOccurred(.error)
    }

    // MARK: - Selection

    /// 选择反馈：列表滑动、选择变更
    static func selection() {
        UISelectionFeedbackGenerator().selectionChanged()
    }
}
