import Foundation
import SwiftData

@MainActor
protocol DailyLogRepository {
    func loadLog(for localDate: String) throws -> DailyLogSnapshot
    func saveMealEntry(_ item: FoodSeedItem, servings: Double, mealType: MealType, localDate: String) throws
    func saveSymptomEntry(type: SymptomType, severity: Double, value: Double, localDate: String, timestamp: Date) throws
    func saveSupplementEntry(key: String, taken: Bool, localDate: String) throws
    func deleteMealEntry(id: String) throws
    func deleteAccountData(for userID: String) throws
}

@MainActor
final class SwiftDataDailyLogRepository: DailyLogRepository {
    private let context: ModelContext
    private var userSession: () -> AppSession?

    init(context: ModelContext, userSession: @escaping () -> AppSession?) {
        self.context = context
        self.userSession = userSession
    }

    func setSessionProvider(_ provider: @escaping () -> AppSession?) {
        userSession = provider
    }

    func loadLog(for localDate: String) throws -> DailyLogSnapshot {
        let user = try currentSession()
        let profile = try upsertUserProfile(for: user)
        let targets = NutrientTargets.forPhase(profile.menopausePhase)
        let log = try upsertDailyLog(userID: user.userID, localDate: localDate, calorieTarget: targets.calories)

        let mealEntries = try context.fetch(FetchDescriptor<MealEntryEntity>(
            predicate: #Predicate { $0.userID == user.userID && $0.localDate == localDate },
            sortBy: [SortDescriptor(\.createdAt)]
        ))

        let groupedMeals = Dictionary(grouping: mealEntries, by: \.mealType)
        let mappedMeals = Dictionary(uniqueKeysWithValues: MealType.allCases.map { type in
            (type, groupedMeals[type, default: []])
        })

        let symptoms = try context.fetch(FetchDescriptor<SymptomEntryEntity>(
            predicate: #Predicate { $0.userID == user.userID && $0.localDate == localDate },
            sortBy: [SortDescriptor(\.timestamp, order: .reverse)]
        ))

        let supplements = try context.fetch(FetchDescriptor<SupplementEntryEntity>(
            predicate: #Predicate { $0.userID == user.userID && $0.localDate == localDate }
        ))

        let reminder = try context.fetch(FetchDescriptor<ReminderPreferenceEntity>(
            predicate: #Predicate { $0.userID == user.userID }
        )).first

        return DailyLogSnapshot(log: log, meals: mappedMeals, symptoms: symptoms, supplements: supplements, reminder: reminder)
    }

    func saveMealEntry(_ item: FoodSeedItem, servings: Double, mealType: MealType, localDate: String) throws {
        let user = try currentSession()
        let log = try upsertDailyLog(
            userID: user.userID,
            localDate: localDate,
            calorieTarget: NutrientTargets.forPhase(try upsertUserProfile(for: user).menopausePhase).calories
        )
        let entry = MealEntryEntity(
            userID: user.userID,
            dailyLogID: log.id,
            localDate: localDate,
            mealType: mealType,
            foodSource: item.brand == nil ? .seed : .openFoodFacts,
            foodName: item.name,
            servings: servings,
            calories: item.calories,
            protein: item.protein,
            carbs: item.carbs,
            fat: item.fat,
            fiber: item.fiber,
            calcium: item.calcium,
            vitaminD: item.vitaminD,
            isPhyto: item.isPhyto,
            symbol: item.symbol,
            tags: item.tags,
            benefit: item.benefit
        )
        context.insert(entry)
        log.updatedAt = .now
        try context.save()
    }

    func saveSymptomEntry(type: SymptomType, severity: Double, value: Double, localDate: String, timestamp: Date) throws {
        let user = try currentSession()
        let log = try upsertDailyLog(
            userID: user.userID,
            localDate: localDate,
            calorieTarget: NutrientTargets.forPhase(try upsertUserProfile(for: user).menopausePhase).calories
        )

        if type == .sleepQuality || type == .sleepHours || type == .nightSweat || type == .mood || type == .jointPain || type == .brainFog {
            let entries = try context.fetch(FetchDescriptor<SymptomEntryEntity>(
                predicate: #Predicate { $0.userID == user.userID && $0.localDate == localDate && $0.typeRaw == type.rawValue }
            ))
            for entry in entries {
                entry.severity = severity
                entry.value = value
                entry.timestamp = timestamp
                entry.updatedAt = .now
            }
            if entries.isEmpty {
                context.insert(SymptomEntryEntity(
                    userID: user.userID,
                    dailyLogID: log.id,
                    localDate: localDate,
                    type: type,
                    severity: severity,
                    value: value,
                    timestamp: timestamp
                ))
            }
        } else {
            context.insert(SymptomEntryEntity(
                userID: user.userID,
                dailyLogID: log.id,
                localDate: localDate,
                type: type,
                severity: severity,
                value: value,
                timestamp: timestamp
            ))
        }

        log.updatedAt = .now
        try context.save()
    }

    func saveSupplementEntry(key: String, taken: Bool, localDate: String) throws {
        let user = try currentSession()
        let log = try upsertDailyLog(
            userID: user.userID,
            localDate: localDate,
            calorieTarget: NutrientTargets.forPhase(try upsertUserProfile(for: user).menopausePhase).calories
        )
        let existing = try context.fetch(FetchDescriptor<SupplementEntryEntity>(
            predicate: #Predicate { $0.userID == user.userID && $0.localDate == localDate && $0.supplementKey == key }
        )).first

        if let existing {
            existing.taken = taken
            existing.timestamp = .now
            existing.updatedAt = .now
        } else {
            context.insert(SupplementEntryEntity(
                userID: user.userID,
                dailyLogID: log.id,
                localDate: localDate,
                supplementKey: key,
                taken: taken
            ))
        }
        log.updatedAt = .now
        try context.save()
    }

    func deleteMealEntry(id: String) throws {
        let predicateID = id
        let entry = try context.fetch(FetchDescriptor<MealEntryEntity>(
            predicate: #Predicate { $0.id == predicateID }
        )).first
        if let entry {
            let tombstoneID = "meal_entries:\(entry.id)"
            let existingTombstone = try context.fetch(FetchDescriptor<SyncTombstoneEntity>(
                predicate: #Predicate { $0.id == tombstoneID }
            )).first

            if let existingTombstone {
                existingTombstone.deletedAt = .now
            } else {
                context.insert(SyncTombstoneEntity(
                    id: tombstoneID,
                    tableName: "meal_entries",
                    recordID: entry.id,
                    userID: entry.userID,
                    deletedAt: .now
                ))
            }
            context.delete(entry)
            try context.save()
        }
    }

    func deleteAccountData(for userID: String) throws {
        let profiles = try context.fetch(FetchDescriptor<UserProfileEntity>(
            predicate: #Predicate { $0.id == userID }
        ))
        let logs = try context.fetch(FetchDescriptor<DailyLogEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let meals = try context.fetch(FetchDescriptor<MealEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let symptoms = try context.fetch(FetchDescriptor<SymptomEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let supplements = try context.fetch(FetchDescriptor<SupplementEntryEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let reminders = try context.fetch(FetchDescriptor<ReminderPreferenceEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let entitlements = try context.fetch(FetchDescriptor<SubscriptionEntitlementEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))
        let tombstones = try context.fetch(FetchDescriptor<SyncTombstoneEntity>(
            predicate: #Predicate { $0.userID == userID }
        ))

        profiles.forEach { context.delete($0) }
        logs.forEach { context.delete($0) }
        meals.forEach { context.delete($0) }
        symptoms.forEach { context.delete($0) }
        supplements.forEach { context.delete($0) }
        reminders.forEach { context.delete($0) }
        entitlements.forEach { context.delete($0) }
        tombstones.forEach { context.delete($0) }
        try context.save()
    }

    func updateMenopausePhase(_ phase: MenopausePhase) throws {
        let user = try currentSession()
        let profile = try upsertUserProfile(for: user)
        profile.menopausePhase = phase
        profile.updatedAt = .now

        let todaysDate = LocalDate.todayString()
        let targets = NutrientTargets.forPhase(phase)
        let dailyLog = try upsertDailyLog(userID: user.userID, localDate: todaysDate, calorieTarget: targets.calories)
        dailyLog.calorieTarget = targets.calories
        dailyLog.updatedAt = .now
        try context.save()
    }

    func saveReminderPreference(enabled: Bool, hour: Int, minute: Int) throws {
        let user = try currentSession()
        let existing = try context.fetch(FetchDescriptor<ReminderPreferenceEntity>(
            predicate: #Predicate { $0.userID == user.userID }
        )).first

        if let existing {
            existing.enabled = enabled
            existing.localHour = hour
            existing.localMinute = minute
            existing.updatedAt = .now
        } else {
            context.insert(ReminderPreferenceEntity(
                userID: user.userID,
                enabled: enabled,
                localHour: hour,
                localMinute: minute
            ))
        }
        try context.save()
    }

    func profile() throws -> UserProfileEntity {
        let user = try currentSession()
        return try upsertUserProfile(for: user)
    }

    func saveEntitlement(_ entitlement: SubscriptionEntitlementEntity) throws {
        let userID = entitlement.userID
        let existing = try context.fetch(FetchDescriptor<SubscriptionEntitlementEntity>(
            predicate: #Predicate { $0.userID == userID }
        )).first
        if let existing {
            existing.productID = entitlement.productID
            existing.status = entitlement.status
            existing.expiresAt = entitlement.expiresAt
            existing.updatedAt = .now
        } else {
            context.insert(entitlement)
        }
        try context.save()
    }

    func entitlement(for userID: String) throws -> SubscriptionEntitlementEntity? {
        try context.fetch(FetchDescriptor<SubscriptionEntitlementEntity>(
            predicate: #Predicate { $0.userID == userID }
        )).first
    }

    private func currentSession() throws -> AppSession {
        guard let session = userSession() else {
            throw VitalPhaseError.authFailed
        }
        return session
    }

    private func upsertUserProfile(for session: AppSession) throws -> UserProfileEntity {
        let userID = session.userID
        if let existing = try context.fetch(FetchDescriptor<UserProfileEntity>(
            predicate: #Predicate { $0.id == userID }
        )).first {
            if existing.displayName != session.displayName ||
                existing.email != session.email ||
                existing.authProviders != session.authProviders {
                existing.displayName = session.displayName
                existing.email = session.email
                existing.authProviders = session.authProviders
                existing.updatedAt = .now
            }
            return existing
        }

        let created = UserProfileEntity(
            id: userID,
            displayName: session.displayName,
            email: session.email,
            authProviders: session.authProviders,
            menopausePhase: .periEarly
        )
        context.insert(created)
        try context.save()
        return created
    }

    private func upsertDailyLog(userID: String, localDate: String, calorieTarget: Double) throws -> DailyLogEntity {
        if let existing = try context.fetch(FetchDescriptor<DailyLogEntity>(
            predicate: #Predicate { $0.userID == userID && $0.localDate == localDate }
        )).first {
            existing.calorieTarget = calorieTarget
            return existing
        }

        let log = DailyLogEntity(
            id: "\(userID)-\(localDate)",
            userID: userID,
            localDate: localDate,
            calorieTarget: calorieTarget
        )
        context.insert(log)
        try context.save()
        return log
    }
}
