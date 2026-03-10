import SwiftUI

struct ProfileView: View {
    @Bindable var store: VitalPhaseStore
    @State private var reminderDate = Calendar.vitalPhase.date(from: DateComponents(hour: 20, minute: 0)) ?? .now
    @State private var remindersEnabled = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    accountCard
                    cloudCard
                    phaseCard
                    goalsCard
                    reminderCard
                    premiumCard
                    Button("Abmelden", role: .destructive) {
                        Task { await store.signOut() }
                    }
                    .frame(maxWidth: .infinity)
                    .buttonStyle(.bordered)
                }
                .padding(16)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if let reminder = store.reminderPreference {
                    remindersEnabled = reminder.enabled
                    reminderDate = Calendar.vitalPhase.date(from: DateComponents(hour: reminder.localHour, minute: reminder.localMinute)) ?? reminderDate
                }
            }
        }
    }

    private var accountCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 8) {
                Text(store.session?.displayName ?? "VitalPhase")
                    .font(.title3.bold())
                Text(store.session?.email ?? "Apple Anmeldung")
                    .foregroundStyle(.secondary)
                Text("Anbieter: \(store.session?.authProviders.joined(separator: ", ") ?? "-")")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var cloudCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Cloud & Sync")
                    .font(.headline)
                Text(store.cloudStatusMessage ?? "Cloudstatus wird geladen.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phaseCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Meine Phase")
                    .font(.headline)
                ForEach(MenopausePhase.allCases) { phase in
                    Button {
                        Task { await store.updateMenopausePhase(phase) }
                    } label: {
                        HStack {
                            Label(phase.title, systemImage: phase.icon)
                                .foregroundStyle(.primary)
                            Spacer()
                            if store.profilePhase == phase {
                                Image(systemName: "checkmark.circle.fill")
                                    .foregroundStyle(Color.vitalAccent)
                            }
                        }
                        .padding()
                        .background((store.profilePhase == phase ? Color.orange.opacity(0.15) : Color.black.opacity(0.03)), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var goalsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Taegliche Ziele")
                    .font(.headline)
                goalRow("Kalorien", value: "\(Int(store.targets.calories)) kcal", systemImage: "flame")
                goalRow("Protein", value: "\(Int(store.targets.protein)) g", systemImage: "figure.strengthtraining.traditional")
                goalRow("Kalzium", value: "\(Int(store.targets.calcium)) mg", systemImage: "bone")
                goalRow("Vitamin D", value: "\(Int(store.targets.vitaminD)) ug", systemImage: "sun.max")
                goalRow("Ballaststoffe", value: "\(Int(store.targets.fiber)) g", systemImage: "leaf")
            }
        }
    }

    private var reminderCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Taegliche Erinnerung", isOn: $remindersEnabled)
                    .font(.headline)
                DatePicker("Uhrzeit", selection: $reminderDate, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                Button("Erinnerung speichern") {
                    Task { await store.updateReminder(enabled: remindersEnabled, date: reminderDate) }
                }
                .buttonStyle(.borderedProminent)
                .tint(.vitalAccent)
            }
        }
    }

    private var premiumCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Premium")
                        .font(.headline)
                    Spacer()
                    Text(store.isPremium ? "Aktiv" : "Free")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background((store.isPremium ? Color.green : Color.orange).opacity(0.15), in: Capsule())
                }
                Text(store.isPremium ? "Historische Insights sind fuer dieses Konto freigeschaltet." : "Mehrtaegige Insights, Korrelationen und Verlauf mit Premium.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                Button(store.isPremium ? "Premium verwalten" : "Premium freischalten") {
                    store.paywallPresented = true
                }
                .buttonStyle(.borderedProminent)
                .tint(.vitalAccent)
            }
        }
    }

    private func goalRow(_ title: String, value: String, systemImage: String) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(Color.vitalAccent)
        }
        .font(.subheadline)
    }
}
