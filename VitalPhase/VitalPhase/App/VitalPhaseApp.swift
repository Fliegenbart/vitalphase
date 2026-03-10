import SwiftData
import SwiftUI

@main
struct VitalPhaseApp: App {
    private let modelContainer: ModelContainer

    init() {
        let schema = Schema([
            UserProfileEntity.self,
            DailyLogEntity.self,
            MealEntryEntity.self,
            SymptomEntryEntity.self,
            SupplementEntryEntity.self,
            ReminderPreferenceEntity.self,
            SubscriptionEntitlementEntity.self,
            SyncTombstoneEntity.self
        ])
        let configuration = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        modelContainer = try! ModelContainer(for: schema, configurations: [configuration])
    }

    var body: some Scene {
        WindowGroup {
            RootBootstrapView()
                .modelContainer(modelContainer)
        }
    }
}

private struct RootBootstrapView: View {
    @Environment(\.modelContext) private var modelContext
    @State private var store: VitalPhaseStore?

    var body: some View {
        Group {
            if let store {
                RootView(store: store)
            } else {
                ProgressView("VitalPhase startet ...")
                    .task {
                        store = VitalPhaseStore(modelContext: modelContext)
                    }
            }
        }
    }
}
