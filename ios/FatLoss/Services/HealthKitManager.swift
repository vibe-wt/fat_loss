import Foundation
import HealthKit

/// HealthKit 健康数据管理器
@MainActor
class HealthKitManager: ObservableObject {
    static let shared = HealthKitManager()

    private let healthStore = HKHealthStore()

    @Published var isAuthorized = false
    @Published var todaySteps: Double = 0
    @Published var todayActiveCalories: Double = 0
    @Published var latestHeartRate: Double = 0
    @Published var todayHeartRateRange: (min: Double, max: Double) = (0, 0)
    @Published var restingHeartRate: Double = 0
    @Published var weeklySteps: [DailySteps] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    // MARK: - HealthKit Availability

    var isHealthKitAvailable: Bool {
        HKHealthStore.isHealthDataAvailable()
    }

    // MARK: - Data Types

    private let readTypes: Set<HKObjectType> = {
        var types = Set<HKObjectType>()
        // 步数
        if let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) {
            types.insert(stepType)
        }
        // 心率
        if let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) {
            types.insert(hrType)
        }
        // 静息心率
        if let restingHRType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) {
            types.insert(restingHRType)
        }
        // 活动消耗
        if let activeEnergyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) {
            types.insert(activeEnergyType)
        }
        // 体重
        if let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass) {
            types.insert(weightType)
        }
        // 体脂率
        if let bodyFatType = HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage) {
            types.insert(bodyFatType)
        }
        // 步行+跑步距离
        if let distanceType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning) {
            types.insert(distanceType)
        }
        return types
    }()

    private let writeTypes: Set<HKSampleType> = {
        var types = Set<HKSampleType>()
        if let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass) {
            types.insert(weightType)
        }
        if let bodyFatType = HKQuantityType.quantityType(forIdentifier: .bodyFatPercentage) {
            types.insert(bodyFatType)
        }
        return types
    }()

    // MARK: - Authorization

    func requestAuthorization() async {
        guard isHealthKitAvailable else {
            errorMessage = "此设备不支持 HealthKit"
            return
        }

        do {
            try await healthStore.requestAuthorization(toShare: writeTypes, read: readTypes)
            isAuthorized = true
            await refreshAllData()
        } catch {
            errorMessage = "HealthKit 授权失败: \(error.localizedDescription)"
        }
    }

    // MARK: - Refresh All Data

    func refreshAllData() async {
        isLoading = true
        defer { isLoading = false }

        async let steps = fetchTodaySteps()
        async let calories = fetchTodayActiveCalories()
        async let hr = fetchLatestHeartRate()
        async let hrRange = fetchTodayHeartRateRange()
        async let rhr = fetchRestingHeartRate()
        async let weekly = fetchWeeklySteps()

        todaySteps = await steps
        todayActiveCalories = await calories
        latestHeartRate = await hr
        todayHeartRateRange = await hrRange
        restingHeartRate = await rhr
        weeklySteps = await weekly
    }

    // MARK: - Steps

    func fetchTodaySteps() async -> Double {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return 0 }
        return await fetchTodayCumulativeSum(for: stepType, unit: .count())
    }

    func fetchWeeklySteps() async -> [DailySteps] {
        guard let stepType = HKQuantityType.quantityType(forIdentifier: .stepCount) else { return [] }

        let calendar = Calendar.current
        let endDate = Date()
        guard let startDate = calendar.date(byAdding: .day, value: -6, to: calendar.startOfDay(for: endDate)) else {
            return []
        }

        let interval = DateComponents(day: 1)
        let predicate = HKQuery.predicateForSamples(withStart: startDate, end: endDate, options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsCollectionQuery(
                quantityType: stepType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum,
                anchorDate: startDate,
                intervalComponents: interval
            )

            query.initialResultsHandler = { _, results, error in
                guard let results = results else {
                    continuation.resume(returning: [])
                    return
                }

                var dailySteps: [DailySteps] = []
                results.enumerateStatistics(from: startDate, to: endDate) { statistics, _ in
                    let steps = statistics.sumQuantity()?.doubleValue(for: .count()) ?? 0
                    dailySteps.append(DailySteps(date: statistics.startDate, steps: steps))
                }

                continuation.resume(returning: dailySteps)
            }

            healthStore.execute(query)
        }
    }

    // MARK: - Heart Rate

    func fetchLatestHeartRate() async -> Double {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return 0 }

        return await withCheckedContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: hrType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, _ in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: 0)
                    return
                }
                let hr = sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: hr)
            }
            healthStore.execute(query)
        }
    }

    func fetchTodayHeartRateRange() async -> (min: Double, max: Double) {
        guard let hrType = HKQuantityType.quantityType(forIdentifier: .heartRate) else { return (0, 0) }

        let startOfDay = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date(), options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: hrType,
                quantitySamplePredicate: predicate,
                options: [.discreteMin, .discreteMax]
            ) { _, statistics, _ in
                let unit = HKUnit.count().unitDivided(by: .minute())
                let minHR = statistics?.minimumQuantity()?.doubleValue(for: unit) ?? 0
                let maxHR = statistics?.maximumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: (min: minHR, max: maxHR))
            }
            healthStore.execute(query)
        }
    }

    func fetchRestingHeartRate() async -> Double {
        guard let rhrType = HKQuantityType.quantityType(forIdentifier: .restingHeartRate) else { return 0 }

        return await withCheckedContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: rhrType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, _ in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: 0)
                    return
                }
                let hr = sample.quantity.doubleValue(for: HKUnit.count().unitDivided(by: .minute()))
                continuation.resume(returning: hr)
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Active Calories

    func fetchTodayActiveCalories() async -> Double {
        guard let energyType = HKQuantityType.quantityType(forIdentifier: .activeEnergyBurned) else { return 0 }
        return await fetchTodayCumulativeSum(for: energyType, unit: .kilocalorie())
    }

    // MARK: - Body Weight (from HealthKit)

    func fetchLatestWeight() async -> (weight: Double, date: Date)? {
        guard let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass) else { return nil }

        return await withCheckedContinuation { continuation in
            let sortDescriptor = NSSortDescriptor(key: HKSampleSortIdentifierStartDate, ascending: false)
            let query = HKSampleQuery(
                sampleType: weightType,
                predicate: nil,
                limit: 1,
                sortDescriptors: [sortDescriptor]
            ) { _, samples, _ in
                guard let sample = samples?.first as? HKQuantitySample else {
                    continuation.resume(returning: nil)
                    return
                }
                let weight = sample.quantity.doubleValue(for: .gramUnit(with: .kilo))
                continuation.resume(returning: (weight: weight, date: sample.startDate))
            }
            healthStore.execute(query)
        }
    }

    // MARK: - Write Weight to HealthKit

    func saveWeight(_ weightKg: Double, date: Date = Date()) async -> Bool {
        guard let weightType = HKQuantityType.quantityType(forIdentifier: .bodyMass) else { return false }

        let quantity = HKQuantity(unit: .gramUnit(with: .kilo), doubleValue: weightKg)
        let sample = HKQuantitySample(type: weightType, quantity: quantity, start: date, end: date)

        do {
            try await healthStore.save(sample)
            return true
        } catch {
            errorMessage = "保存体重到 HealthKit 失败: \(error.localizedDescription)"
            return false
        }
    }

    // MARK: - Walking + Running Distance

    func fetchTodayDistance() async -> Double {
        guard let distanceType = HKQuantityType.quantityType(forIdentifier: .distanceWalkingRunning) else { return 0 }
        return await fetchTodayCumulativeSum(for: distanceType, unit: .meterUnit(with: .kilo))
    }

    // MARK: - Helpers

    private func fetchTodayCumulativeSum(for quantityType: HKQuantityType, unit: HKUnit) async -> Double {
        let startOfDay = Calendar.current.startOfDay(for: Date())
        let predicate = HKQuery.predicateForSamples(withStart: startOfDay, end: Date(), options: .strictStartDate)

        return await withCheckedContinuation { continuation in
            let query = HKStatisticsQuery(
                quantityType: quantityType,
                quantitySamplePredicate: predicate,
                options: .cumulativeSum
            ) { _, statistics, _ in
                let value = statistics?.sumQuantity()?.doubleValue(for: unit) ?? 0
                continuation.resume(returning: value)
            }
            healthStore.execute(query)
        }
    }
}

// MARK: - Data Models

struct DailySteps: Identifiable {
    let id = UUID()
    let date: Date
    let steps: Double
}
