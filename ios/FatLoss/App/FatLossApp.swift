import SwiftUI
import SwiftData

@main
struct FatLossApp: App {
    var sharedModelContainer: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            WeightRecord.self,
            DietRecord.self,
            ExerciseRecord.self,
            ChatMessage.self,
            WeightGoal.self,
        ])
        let modelConfiguration = ModelConfiguration(
            schema: schema,
            isStoredInMemoryOnly: false
        )

        do {
            return try ModelContainer(
                for: schema,
                configurations: [modelConfiguration]
            )
        } catch {
            fatalError("Could not create ModelContainer: \(error)")
        }
    }()

    @AppStorage("has_completed_onboarding") private var hasCompletedOnboarding = false
    @AppStorage("appAppearance") private var appAppearance = "system"

    init() {
        // 将旧版 UserDefaults 中的 API Key 迁移到 Keychain
        KeychainHelper.migrateFromUserDefaults()
    }

    var colorScheme: ColorScheme? {
        switch appAppearance {
        case "light": return .light
        case "dark": return .dark
        default: return nil
        }
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasCompletedOnboarding {
                    MainTabView()
                } else {
                    OnboardingView(hasCompletedOnboarding: $hasCompletedOnboarding)
                }
            }
            .preferredColorScheme(colorScheme)
        }
        .modelContainer(sharedModelContainer)
    }
}
