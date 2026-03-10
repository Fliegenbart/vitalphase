import Foundation
import SwiftData

enum AppTab: Hashable {
    case today
    case food
    case tracking
    case profile
}

enum MenopausePhase: String, CaseIterable, Codable, Identifiable {
    case periEarly = "peri_early"
    case periLate = "peri_late"
    case menopause = "meno"
    case post = "post"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .periEarly: "Fruehe Perimenopause"
        case .periLate: "Spaete Perimenopause"
        case .menopause: "Menopause"
        case .post: "Postmenopause"
        }
    }

    var badge: String {
        switch self {
        case .periEarly: "Frueh"
        case .periLate: "Spaet"
        case .menopause: "Aktiv"
        case .post: "Danach"
        }
    }

    var icon: String {
        switch self {
        case .periEarly: "sun.max"
        case .periLate: "sunset"
        case .menopause: "flame"
        case .post: "sparkles"
        }
    }

    var summary: String {
        switch self {
        case .periEarly:
            "Erste Zyklusunregelmaessigkeiten. Phytooestrogene, Kalzium und Omega-3 frueh aufbauen."
        case .periLate:
            "Mehr Symptome und Schlafstoerungen. Fokus auf Blutzucker, Magnesium und kuehlende Mahlzeiten."
        case .menopause:
            "Dauerhaft niedriges Oestrogen. Protein, Knochengesundheit und Vitamin D priorisieren."
        case .post:
            "Langfristige Herz-, Knochen- und Stoffwechselgesundheit stehen im Vordergrund."
        }
    }

    var calorieAdjustment: Double {
        switch self {
        case .periEarly: 0
        case .periLate: -50
        case .menopause: -100
        case .post: -100
        }
    }
}

enum MealType: String, CaseIterable, Codable, Identifiable {
    case breakfast
    case lunch
    case dinner
    case snacks

    var id: String { rawValue }

    var title: String {
        switch self {
        case .breakfast: "Fruehstueck"
        case .lunch: "Mittagessen"
        case .dinner: "Abendessen"
        case .snacks: "Snacks"
        }
    }

    var symbol: String {
        switch self {
        case .breakfast: "sunrise"
        case .lunch: "sun.max"
        case .dinner: "moon.stars"
        case .snacks: "leaf"
        }
    }

    var timeHint: String {
        switch self {
        case .breakfast: "7-10 Uhr"
        case .lunch: "12-14 Uhr"
        case .dinner: "18-20 Uhr"
        case .snacks: "Zwischendurch"
        }
    }
}

enum FoodSource: String, Codable {
    case seed
    case openFoodFacts
}

enum SymptomType: String, CaseIterable, Codable, Identifiable {
    case hotFlash
    case sleepQuality
    case sleepHours
    case nightSweat
    case mood
    case jointPain
    case brainFog

    var id: String { rawValue }

    var title: String {
        switch self {
        case .hotFlash: "Hitzewallung"
        case .sleepQuality: "Schlafqualitaet"
        case .sleepHours: "Schlafdauer"
        case .nightSweat: "Nachtschweiss"
        case .mood: "Stimmung"
        case .jointPain: "Gelenkschmerz"
        case .brainFog: "Brain Fog"
        }
    }

    var symbol: String {
        switch self {
        case .hotFlash: "thermometer.sun"
        case .sleepQuality: "bed.double"
        case .sleepHours: "clock"
        case .nightSweat: "drop"
        case .mood: "face.smiling"
        case .jointPain: "figure.walk"
        case .brainFog: "brain.head.profile"
        }
    }
}

enum SubscriptionStatus: String, Codable {
    case inactive
    case active
    case expired
}

struct NutrientTargets {
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let calcium: Double
    let vitaminD: Double

    static let base = NutrientTargets(
        calories: 1700,
        protein: 100,
        carbs: 140,
        fat: 60,
        fiber: 30,
        calcium: 1200,
        vitaminD: 20
    )

    static func forPhase(_ phase: MenopausePhase) -> NutrientTargets {
        NutrientTargets(
            calories: base.calories + phase.calorieAdjustment,
            protein: base.protein,
            carbs: base.carbs,
            fat: base.fat,
            fiber: base.fiber,
            calcium: base.calcium,
            vitaminD: base.vitaminD
        )
    }
}

struct FoodSeedItem: Codable, Identifiable, Hashable {
    let id: String
    let name: String
    let calories: Double
    let protein: Double
    let carbs: Double
    let fat: Double
    let fiber: Double
    let calcium: Double
    let vitaminD: Double
    let isPhyto: Bool
    let symbol: String
    let tags: [String]
    let benefit: String
    let brand: String?
}

struct DailyTotals {
    var calories: Double = 0
    var protein: Double = 0
    var carbs: Double = 0
    var fat: Double = 0
    var fiber: Double = 0
    var calcium: Double = 0
    var vitaminD: Double = 0
    var phytoServings: Double = 0
}

struct DailyLogSnapshot {
    let log: DailyLogEntity
    let meals: [MealType: [MealEntryEntity]]
    let symptoms: [SymptomEntryEntity]
    let supplements: [SupplementEntryEntity]
    let reminder: ReminderPreferenceEntity?

    var totals: DailyTotals {
        var totals = DailyTotals()
        for mealEntries in meals.values {
            for entry in mealEntries {
                totals.calories += entry.calories * entry.servings
                totals.protein += entry.protein * entry.servings
                totals.carbs += entry.carbs * entry.servings
                totals.fat += entry.fat * entry.servings
                totals.fiber += entry.fiber * entry.servings
                totals.calcium += entry.calcium * entry.servings
                totals.vitaminD += entry.vitaminD * entry.servings
                if entry.isPhyto { totals.phytoServings += entry.servings }
            }
        }
        return totals
    }
}

struct SupplementDefinition: Identifiable {
    let key: String
    let title: String
    let detail: String
    let symbol: String
    let isCritical: Bool

    var id: String { key }

    static let all: [SupplementDefinition] = [
        .init(key: "vitD", title: "Vitamin D3", detail: "2000 IE", symbol: "sun.max", isCritical: true),
        .init(key: "calcium", title: "Kalzium", detail: "500 mg", symbol: "bone", isCritical: true),
        .init(key: "magnesium", title: "Magnesium", detail: "400 mg", symbol: "moon.zzz", isCritical: false),
        .init(key: "omega3", title: "Omega-3", detail: "1000 mg", symbol: "fish", isCritical: false),
        .init(key: "vitK2", title: "Vitamin K2", detail: "100 ug", symbol: "drop.circle", isCritical: false),
        .init(key: "b12", title: "Vitamin B12", detail: "500 ug", symbol: "bolt", isCritical: false)
    ]
}

struct AppSession: Codable, Equatable {
    let userID: String
    let email: String?
    let displayName: String
    let authProviders: [String]
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date

    var needsRefresh: Bool {
        expiresAt <= Date().addingTimeInterval(300)
    }
}

extension Calendar {
    static let vitalPhase = Calendar(identifier: .gregorian)
}

enum LocalDate {
    static func todayString() -> String {
        from(Date())
    }

    static func from(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.calendar = .vitalPhase
        formatter.locale = Locale(identifier: "de_DE")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd"
        return formatter.string(from: date)
    }
}

@Model
final class UserProfileEntity {
    @Attribute(.unique) var id: String
    var displayName: String
    var email: String?
    var authProviders: [String]
    var menopausePhaseRaw: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String,
        displayName: String,
        email: String?,
        authProviders: [String],
        menopausePhase: MenopausePhase,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.displayName = displayName
        self.email = email
        self.authProviders = authProviders
        self.menopausePhaseRaw = menopausePhase.rawValue
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var menopausePhase: MenopausePhase {
        get { MenopausePhase(rawValue: menopausePhaseRaw) ?? .periEarly }
        set { menopausePhaseRaw = newValue.rawValue }
    }
}

@Model
final class DailyLogEntity {
    @Attribute(.unique) var id: String
    var userID: String
    var localDate: String
    var calorieTarget: Double
    var notes: String
    var updatedAt: Date

    init(
        id: String,
        userID: String,
        localDate: String,
        calorieTarget: Double,
        notes: String = "",
        updatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.localDate = localDate
        self.calorieTarget = calorieTarget
        self.notes = notes
        self.updatedAt = updatedAt
    }
}

@Model
final class MealEntryEntity {
    @Attribute(.unique) var id: String
    var userID: String
    var dailyLogID: String
    var localDate: String
    var mealTypeRaw: String
    var foodSourceRaw: String
    var foodName: String
    var servings: Double
    var calories: Double
    var protein: Double
    var carbs: Double
    var fat: Double
    var fiber: Double
    var calcium: Double
    var vitaminD: Double
    var isPhyto: Bool
    var symbol: String
    var tags: [String]
    var benefit: String
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        userID: String,
        dailyLogID: String,
        localDate: String,
        mealType: MealType,
        foodSource: FoodSource,
        foodName: String,
        servings: Double,
        calories: Double,
        protein: Double,
        carbs: Double,
        fat: Double,
        fiber: Double,
        calcium: Double,
        vitaminD: Double,
        isPhyto: Bool,
        symbol: String,
        tags: [String],
        benefit: String,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.mealTypeRaw = mealType.rawValue
        self.foodSourceRaw = foodSource.rawValue
        self.foodName = foodName
        self.servings = servings
        self.calories = calories
        self.protein = protein
        self.carbs = carbs
        self.fat = fat
        self.fiber = fiber
        self.calcium = calcium
        self.vitaminD = vitaminD
        self.isPhyto = isPhyto
        self.symbol = symbol
        self.tags = tags
        self.benefit = benefit
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }

    var mealType: MealType {
        MealType(rawValue: mealTypeRaw) ?? .snacks
    }

    var foodSource: FoodSource {
        FoodSource(rawValue: foodSourceRaw) ?? .seed
    }
}

@Model
final class SymptomEntryEntity {
    @Attribute(.unique) var id: String
    var userID: String
    var dailyLogID: String
    var localDate: String
    var typeRaw: String
    var severity: Double
    var value: Double
    var timestamp: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        userID: String,
        dailyLogID: String,
        localDate: String,
        type: SymptomType,
        severity: Double,
        value: Double,
        timestamp: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.typeRaw = type.rawValue
        self.severity = severity
        self.value = value
        self.timestamp = timestamp
        self.updatedAt = updatedAt
    }

    var type: SymptomType {
        SymptomType(rawValue: typeRaw) ?? .mood
    }
}

@Model
final class SupplementEntryEntity {
    @Attribute(.unique) var id: String
    var userID: String
    var dailyLogID: String
    var localDate: String
    var supplementKey: String
    var taken: Bool
    var timestamp: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        userID: String,
        dailyLogID: String,
        localDate: String,
        supplementKey: String,
        taken: Bool,
        timestamp: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.dailyLogID = dailyLogID
        self.localDate = localDate
        self.supplementKey = supplementKey
        self.taken = taken
        self.timestamp = timestamp
        self.updatedAt = updatedAt
    }
}

@Model
final class ReminderPreferenceEntity {
    @Attribute(.unique) var id: String
    var userID: String
    var enabled: Bool
    var localHour: Int
    var localMinute: Int
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        userID: String,
        enabled: Bool,
        localHour: Int,
        localMinute: Int,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.userID = userID
        self.enabled = enabled
        self.localHour = localHour
        self.localMinute = localMinute
        self.updatedAt = updatedAt
    }
}

@Model
final class SubscriptionEntitlementEntity {
    @Attribute(.unique) var userID: String
    var productID: String
    var statusRaw: String
    var expiresAt: Date?
    var updatedAt: Date

    init(
        userID: String,
        productID: String,
        status: SubscriptionStatus,
        expiresAt: Date?,
        updatedAt: Date = .now
    ) {
        self.userID = userID
        self.productID = productID
        self.statusRaw = status.rawValue
        self.expiresAt = expiresAt
        self.updatedAt = updatedAt
    }

    var status: SubscriptionStatus {
        get { SubscriptionStatus(rawValue: statusRaw) ?? .inactive }
        set { statusRaw = newValue.rawValue }
    }
}

@Model
final class SyncTombstoneEntity {
    @Attribute(.unique) var id: String
    var tableName: String
    var recordID: String
    var userID: String
    var deletedAt: Date

    init(
        id: String,
        tableName: String,
        recordID: String,
        userID: String,
        deletedAt: Date = .now
    ) {
        self.id = id
        self.tableName = tableName
        self.recordID = recordID
        self.userID = userID
        self.deletedAt = deletedAt
    }
}
