import SwiftUI

struct TrackingView: View {
    @Bindable var store: VitalPhaseStore

    private let flashColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    hotFlashCard
                    wellbeingCard
                    supplementsCard
                    insightCard
                }
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .navigationTitle("Verlauf")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var header: some View {
        VitalSectionHeader(
            eyebrow: "Dein Check-in",
            title: "Wie es dir heute geht",
            detail: "Hitzewallungen, Schlaf und Nahrungsergaenzung in wenigen Sekunden festhalten."
        )
    }

    private var hotFlashCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Hitzewallungen")
                            .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(.primary)
                        Text("Heute \(store.todayHotFlashes.count) Mal")
                            .font(.vitalLabel(12, relativeTo: .caption))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Text("Schnell eintragen")
                        .font(.vitalLabel(11, weight: .bold))
                        .kerning(1.2)
                        .foregroundStyle(Color.vitalWarm)
                        .textCase(.uppercase)
                }

                LazyVGrid(columns: flashColumns, spacing: 12) {
                    hotFlashButton(label: "Leicht", severity: 1.0, tint: .orange)
                    hotFlashButton(label: "Mittel", severity: 2.0, tint: .vitalWarm)
                    hotFlashButton(label: "Stark", severity: 3.0, tint: .red)
                    hotFlashButton(label: "Intensiv", severity: 4.0, tint: .red.opacity(0.8))
                }

                if !store.todayHotFlashes.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        ForEach(store.todayHotFlashes.prefix(5), id: \.id) { flash in
                            Text("\(flash.timestamp.formatted(date: .omitted, time: .shortened)) · Intensitaet \(Int(flash.severity))")
                                .font(.vitalLabel(12, relativeTo: .caption))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(.top, 4)
                }
            }
        }
    }

    private var wellbeingCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("Wohlbefinden")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    Text("Heute")
                        .font(.vitalLabel(11, weight: .bold))
                        .kerning(1.2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                }

                WellbeingSlider(title: "Schlafqualitaet", symbol: "bed.double", value: store.symptomValues[.sleepQuality] ?? 0) { value in
                    Task { await store.updateMetric(.sleepQuality, value: value) }
                }
                WellbeingSlider(title: "Schlafdauer", symbol: "clock", value: store.symptomValues[.sleepHours] ?? 7, range: 0 ... 12) { value in
                    Task { await store.updateMetric(.sleepHours, value: value) }
                }
                WellbeingSlider(title: "Nachtschweiss", symbol: "drop", value: store.symptomValues[.nightSweat] ?? 0) { value in
                    Task { await store.updateMetric(.nightSweat, value: value) }
                }
                WellbeingSlider(title: "Stimmung", symbol: "face.smiling", value: store.symptomValues[.mood] ?? 5) { value in
                    Task { await store.updateMetric(.mood, value: value) }
                }
                WellbeingSlider(title: "Gelenkschmerzen", symbol: "figure.walk", value: store.symptomValues[.jointPain] ?? 0) { value in
                    Task { await store.updateMetric(.jointPain, value: value) }
                }
                WellbeingSlider(title: "Klarer Kopf", symbol: "brain.head.profile", value: store.symptomValues[.brainFog] ?? 0) { value in
                    Task { await store.updateMetric(.brainFog, value: value) }
                }
            }
        }
    }

    private var supplementsCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Nahrungsergaenzung")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .foregroundStyle(Color.vitalPrimary)
                }

                ForEach(SupplementDefinition.all) { supplement in
                    Button {
                        Task { await store.toggleSupplement(supplement.key) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Label(supplement.title, systemImage: supplement.symbol)
                                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                    .foregroundStyle(.primary)
                                Text("\(supplement.detail)\(supplement.isCritical ? " · wichtig" : "")")
                                    .font(.vitalLabel(12, relativeTo: .caption))
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: (store.snapshot?.supplements.first(where: { $0.supplementKey == supplement.key })?.taken ?? false) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(Color.vitalPrimary)
                                .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                        }
                        .padding(14)
                        .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(Color.black.opacity(0.03), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var insightCard: some View {
        VitalGlassCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("Hinweis fuer heute", systemImage: "sparkles")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Color.vitalPrimary)
                Text("Trink heute genug und nimm dir eine kurze Pause. Ein kleiner Check-in reicht.")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private func hotFlashButton(label: String, severity: Double, tint: Color) -> some View {
        Button {
            Task { await store.logHotFlash(severity: severity) }
        } label: {
            VStack(spacing: 8) {
                Image(systemName: severity >= 3 ? "flame.fill" : "flame")
                    .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                Text(label)
                    .font(.vitalLabel(12, weight: .bold))
            }
            .foregroundStyle(.white)
            .padding(.vertical, 14)
            .frame(maxWidth: .infinity)
            .background(
                LinearGradient(
                    colors: [tint, tint.opacity(0.82)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ),
                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
            )
            .shadow(color: tint.opacity(0.18), radius: 10, y: 4)
        }
        .buttonStyle(.plain)
    }
}

private struct WellbeingSlider: View {
    let title: String
    let symbol: String
    let value: Double
    var range: ClosedRange<Double> = 0 ... 10
    let onCommit: (Double) -> Void

    @State private var draftValue: Double = 0

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(title, systemImage: symbol)
                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                    .foregroundStyle(.primary)
                Spacer()
                Text("\(draftValue, specifier: "%.1f")")
                    .font(.vitalLabel(12, weight: .bold))
                    .foregroundStyle(.secondary)
            }
            Slider(value: $draftValue, in: range, step: range.upperBound == 12 ? 0.5 : 1)
                .tint(.vitalPrimary)
                .onChange(of: draftValue) { _, newValue in
                    onCommit(newValue)
                }
        }
        .onAppear { draftValue = value }
        .onChange(of: value) { _, newValue in
            draftValue = newValue
        }
    }
}
