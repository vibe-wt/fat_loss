import Foundation
import UserNotifications

/// 智能提醒管理器 — 管理所有减脂相关通知
@MainActor
class ReminderManager: ObservableObject {

    static let shared = ReminderManager()

    @Published var isAuthorized = false
    @Published var morningWeighIn = true        // 早晨称重提醒
    @Published var mealReminders = true         // 三餐记录提醒
    @Published var exerciseReminder = true      // 运动提醒
    @Published var eveningReview = true         // 晚间总结

    @Published var morningTime = DateComponents(hour: 7, minute: 30)
    @Published var breakfastTime = DateComponents(hour: 8, minute: 0)
    @Published var lunchTime = DateComponents(hour: 12, minute: 0)
    @Published var dinnerTime = DateComponents(hour: 18, minute: 30)
    @Published var exerciseTime = DateComponents(hour: 17, minute: 0)
    @Published var eveningTime = DateComponents(hour: 21, minute: 0)

    private let center = UNUserNotificationCenter.current()
    private let defaults = UserDefaults.standard

    // MARK: - Keys

    private enum Keys {
        static let morningWeighIn = "reminder_morning_weigh"
        static let mealReminders = "reminder_meals"
        static let exerciseReminder = "reminder_exercise"
        static let eveningReview = "reminder_evening"
        static let morningHour = "reminder_morning_hour"
        static let morningMinute = "reminder_morning_min"
        static let breakfastHour = "reminder_breakfast_hour"
        static let breakfastMinute = "reminder_breakfast_min"
        static let lunchHour = "reminder_lunch_hour"
        static let lunchMinute = "reminder_lunch_min"
        static let dinnerHour = "reminder_dinner_hour"
        static let dinnerMinute = "reminder_dinner_min"
        static let exerciseHour = "reminder_exercise_hour"
        static let exerciseMinute = "reminder_exercise_min"
        static let eveningHour = "reminder_evening_hour"
        static let eveningMinute = "reminder_evening_min"
    }

    // MARK: - Init

    init() {
        loadSettings()
        Task {
            await checkAuthorizationStatus()
        }
    }

    // MARK: - Authorization

    func requestAuthorization() async {
        do {
            let granted = try await center.requestAuthorization(options: [.alert, .badge, .sound])
            isAuthorized = granted
            if granted {
                scheduleAllReminders()
            }
        } catch {
            print("通知授权失败: \(error)")
        }
    }

    func checkAuthorizationStatus() async {
        let settings = await center.notificationSettings()
        isAuthorized = settings.authorizationStatus == .authorized
    }

    // MARK: - Schedule Reminders

    func scheduleAllReminders() {
        // Clear all existing
        center.removeAllPendingNotificationRequests()

        if morningWeighIn {
            scheduleReminder(
                id: "morning_weigh",
                title: "⚖️ 早安！该称体重了",
                body: "空腹称重最准确哦，记录一下今天的体重吧",
                time: morningTime,
                categoryId: "weight"
            )
        }

        if mealReminders {
            scheduleReminder(
                id: "breakfast",
                title: "🍳 记录早餐",
                body: "吃了什么早餐呢？花10秒记录一下",
                time: breakfastTime,
                categoryId: "diet"
            )
            scheduleReminder(
                id: "lunch",
                title: "🥗 记录午餐",
                body: "午餐吃了什么？别忘了记录哦",
                time: lunchTime,
                categoryId: "diet"
            )
            scheduleReminder(
                id: "dinner",
                title: "🍽 记录晚餐",
                body: "晚餐记录好，热量心中有数",
                time: dinnerTime,
                categoryId: "diet"
            )
        }

        if exerciseReminder {
            scheduleReminder(
                id: "exercise",
                title: "💪 运动时间到！",
                body: "今天运动了吗？动起来，离目标更近一步",
                time: exerciseTime,
                categoryId: "exercise"
            )
        }

        if eveningReview {
            scheduleReminder(
                id: "evening_review",
                title: "📊 今日回顾",
                body: "看看今天的减脂成绩单吧",
                time: eveningTime,
                categoryId: "review"
            )
        }
    }

    private func scheduleReminder(
        id: String,
        title: String,
        body: String,
        time: DateComponents,
        categoryId: String
    ) {
        let content = UNMutableNotificationContent()
        content.title = title
        content.body = body
        content.sound = .default
        content.categoryIdentifier = categoryId

        let trigger = UNCalendarNotificationTrigger(
            dateMatching: time,
            repeats: true
        )

        let request = UNNotificationRequest(
            identifier: "fatloss_\(id)",
            content: content,
            trigger: trigger
        )

        center.add(request)
    }

    // MARK: - Persistence

    func saveSettings() {
        defaults.set(morningWeighIn, forKey: Keys.morningWeighIn)
        defaults.set(mealReminders, forKey: Keys.mealReminders)
        defaults.set(exerciseReminder, forKey: Keys.exerciseReminder)
        defaults.set(eveningReview, forKey: Keys.eveningReview)

        defaults.set(morningTime.hour, forKey: Keys.morningHour)
        defaults.set(morningTime.minute, forKey: Keys.morningMinute)
        defaults.set(breakfastTime.hour, forKey: Keys.breakfastHour)
        defaults.set(breakfastTime.minute, forKey: Keys.breakfastMinute)
        defaults.set(lunchTime.hour, forKey: Keys.lunchHour)
        defaults.set(lunchTime.minute, forKey: Keys.lunchMinute)
        defaults.set(dinnerTime.hour, forKey: Keys.dinnerHour)
        defaults.set(dinnerTime.minute, forKey: Keys.dinnerMinute)
        defaults.set(exerciseTime.hour, forKey: Keys.exerciseHour)
        defaults.set(exerciseTime.minute, forKey: Keys.exerciseMinute)
        defaults.set(eveningTime.hour, forKey: Keys.eveningHour)
        defaults.set(eveningTime.minute, forKey: Keys.eveningMinute)

        scheduleAllReminders()
    }

    private func loadSettings() {
        if defaults.object(forKey: Keys.morningWeighIn) != nil {
            morningWeighIn = defaults.bool(forKey: Keys.morningWeighIn)
            mealReminders = defaults.bool(forKey: Keys.mealReminders)
            exerciseReminder = defaults.bool(forKey: Keys.exerciseReminder)
            eveningReview = defaults.bool(forKey: Keys.eveningReview)

            morningTime = DateComponents(
                hour: defaults.integer(forKey: Keys.morningHour),
                minute: defaults.integer(forKey: Keys.morningMinute)
            )
            breakfastTime = DateComponents(
                hour: defaults.integer(forKey: Keys.breakfastHour),
                minute: defaults.integer(forKey: Keys.breakfastMinute)
            )
            lunchTime = DateComponents(
                hour: defaults.integer(forKey: Keys.lunchHour),
                minute: defaults.integer(forKey: Keys.lunchMinute)
            )
            dinnerTime = DateComponents(
                hour: defaults.integer(forKey: Keys.dinnerHour),
                minute: defaults.integer(forKey: Keys.dinnerMinute)
            )
            exerciseTime = DateComponents(
                hour: defaults.integer(forKey: Keys.exerciseHour),
                minute: defaults.integer(forKey: Keys.exerciseMinute)
            )
            eveningTime = DateComponents(
                hour: defaults.integer(forKey: Keys.eveningHour),
                minute: defaults.integer(forKey: Keys.eveningMinute)
            )
        }
    }

    // MARK: - Helpers

    func timeString(from components: DateComponents) -> String {
        String(format: "%02d:%02d", components.hour ?? 0, components.minute ?? 0)
    }

    func dateFromComponents(_ components: DateComponents) -> Date {
        var cal = Calendar.current
        cal.timeZone = .current
        return cal.date(from: components) ?? Date()
    }

    func componentsFromDate(_ date: Date) -> DateComponents {
        Calendar.current.dateComponents([.hour, .minute], from: date)
    }
}
