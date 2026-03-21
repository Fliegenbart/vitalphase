import SwiftData
import SwiftUI

@main
struct VitalPhaseApp: App {
    private let modelContainer: ModelContainer?
    private let bootstrapError: String?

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
        do {
            modelContainer = try ModelContainer(for: schema, configurations: [configuration])
            bootstrapError = nil
        } catch {
            modelContainer = nil
            bootstrapError = "VitalPhase konnte deine Daten gerade nicht laden: \(error.localizedDescription)"
        }
    }

    var body: some Scene {
        WindowGroup {
            if let modelContainer {
                RootBootstrapView()
                    .modelContainer(modelContainer)
            } else {
                StartupErrorView(message: bootstrapError ?? "VitalPhase kann gerade nicht starten. Bitte versuche es noch einmal.")
            }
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
                ProgressView("Daten werden geladen ...")
                    .task {
                        store = VitalPhaseStore(modelContext: modelContext)
                    }
            }
        }
    }
}

private struct StartupErrorView: View {
    let message: String

    var body: some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.system(size: 40))
                .foregroundStyle(.orange)
            Text("VitalPhase kann gerade nicht starten")
                .font(.vitalDisplay(22, weight: .semibold, relativeTo: .title2))
            Text(message)
                .font(.vitalBody(14, relativeTo: .body))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
        }
        .padding(24)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color.vitalBackground.ignoresSafeArea())
    }
}
