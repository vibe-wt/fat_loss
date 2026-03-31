import Foundation
import SwiftData

@Model
final class WeightRecord {
    var weight: Double    // kg
    var bodyFat: Double?  // %
    var date: Date
    var note: String?

    init(weight: Double, bodyFat: Double? = nil, date: Date = Date(), note: String? = nil) {
        self.weight = weight
        self.bodyFat = bodyFat
        self.date = date.startOfDay
        self.note = note
    }
}
