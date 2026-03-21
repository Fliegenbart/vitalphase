import SwiftUI

struct ProfileView: View {
    @Bindable var store: VitalPhaseStore
    @State private var reminderDate = Calendar.vitalPhase.date(from: DateComponents(hour: 20, minute: 0)) ?? .now
    @State private var remindersEnabled = false
    @State private var showDeleteConfirmation = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    accountCard
                    cloudCard
                    phaseCard
                    goalsCard
                    reminderCard
                    premiumCard
                    actionsCard
                }
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .navigationTitle("Profil")
            .navigationBarTitleDisplayMode(.large)
            .onAppear {
                if let reminder = store.reminderPreference {
                    remindersEnabled = reminder.enabled
                    reminderDate = Calendar.vitalPhase.date(from: DateComponents(hour: reminder.localHour, minute: reminder.localMinute)) ?? reminderDate
                }
            }
            .confirmationDialog(
                "Konto jetzt loeschen?",
                isPresented: $showDeleteConfirmation,
                titleVisibility: .visible
            ) {
                Button("Konto loeschen", role: .destructive) {
                    Task { await store.deleteAccount() }
                }
                Button("Abbrechen", role: .cancel) {}
            } message: {
                Text("Das loescht deine Daten auf diesem Geraet sofort. Falls eingerichtet, wird auch dein Konto auf dem Server geloescht.")
            }
        }
    }

    private var header: some View {
        VitalSectionHeader(
            eyebrow: "Profil",
            title: "Dein Profil",
            detail: "Passe Phase, Ziele, Erinnerungen und dein Konto an."
        )
    }

    private var accountCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    ZStack {
                        Circle()
                            .fill(Color.vitalPrimary.opacity(0.14))
                        Image(systemName: "person.fill")
                            .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                            .foregroundStyle(Color.vitalPrimary)
                    }
                    .frame(width: 48, height: 48)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(store.session?.displayName ?? "VitalPhase")
                            .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(.primary)
                        Text(store.session?.email ?? "Apple-Konto")
                            .font(.vitalBody(14, relativeTo: .subheadline))
                            .foregroundStyle(.secondary)
                        Text("Verbunden ueber: \(store.session?.authProviders.joined(separator: ", ") ?? "-")")
                            .font(.vitalLabel(12, relativeTo: .caption))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                }
            }
        }
    }

    private var cloudCard: some View {
        VitalGlassCard {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("Deine Daten")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color.vitalPrimary)
                }
                Text(store.cloudStatusMessage ?? "Deine Daten werden geladen.")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phaseCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Deine Phase")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 12) {
                        ForEach(MenopausePhase.allCases) { phase in
                            Button {
                                Task { await store.updateMenopausePhase(phase) }
                            } label: {
                                VitalSelectorPill(
                                    title: phase.title,
                                    symbol: phase.icon,
                                    subtitle: phase.badge,
                                    isSelected: store.profilePhase == phase
                                )
                                .frame(width: 180)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }

    private var goalsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                Text("Deine Tagesziele")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)
                goalRow("Kalorien", value: "\(Int(store.targets.calories)) kcal", systemImage: "flame")
                goalRow("Protein", value: "\(Int(store.targets.protein)) g", systemImage: "figure.strengthtraining.traditional")
                goalRow("Kalzium", value: "\(Int(store.targets.calcium)) mg", systemImage: "bone")
                goalRow("Vitamin D", value: "\(Int(store.targets.vitaminD)) ug", systemImage: "sun.max")
                goalRow("Ballaststoffe", value: "\(Int(store.targets.fiber)) g", systemImage: "leaf")
            }
        }
    }

    private var reminderCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Erinnerung")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                }
                Toggle("Taegliche Erinnerung", isOn: $remindersEnabled)
                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                    .tint(.vitalPrimary)
                DatePicker("Uhrzeit", selection: $reminderDate, displayedComponents: .hourAndMinute)
                    .datePickerStyle(.compact)
                Button("Erinnerung speichern") {
                    Task { await store.updateReminder(enabled: remindersEnabled, date: reminderDate) }
                }
                .buttonStyle(VitalPrimaryButtonStyle())
            }
        }
    }

    private var premiumCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Premium")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text(store.isPremium ? "Aktiv" : "Gratis")
                        .font(.vitalLabel(11, weight: .bold))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background((store.isPremium ? Color.green : Color.vitalPrimary).opacity(0.14), in: Capsule())
                }
                Text(store.isPremium ? "Mehr Verlauf und Zusammenhaenge sind fuer dein Konto freigeschaltet." : "Mit Premium siehst du mehr Verlauf und erkennst Muster leichter.")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
                Button(store.isPremium ? "Abo verwalten" : "Premium freischalten") {
                    store.paywallPresented = true
                }
                .buttonStyle(VitalPrimaryButtonStyle())
            }
        }
    }

    private var actionsCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Konto")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                Button("Abmelden") {
                    Task { await store.signOut() }
                }
                .buttonStyle(VitalSecondaryButtonStyle())

                Button("Konto und Daten loeschen", role: .destructive) {
                    showDeleteConfirmation = true
                }
                .buttonStyle(.plain)
                .foregroundStyle(Color.vitalWarm)
                .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
            }
        }
    }

    private func goalRow(_ title: String, value: String, systemImage: String) -> some View {
        HStack {
            Label(title, systemImage: systemImage)
                .foregroundStyle(.primary)
            Spacer()
            Text(value)
                .fontWeight(.semibold)
                .foregroundStyle(Color.vitalPrimary)
        }
        .font(.vitalBody(14, relativeTo: .subheadline))
        .padding(.vertical, 2)
    }
}
