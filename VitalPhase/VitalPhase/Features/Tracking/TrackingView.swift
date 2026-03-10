import SwiftUI

struct TrackingView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    hotFlashCard
                    wellbeingCard
                    supplementsCard
                }
                .padding(16)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
            .navigationTitle("Tracking")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var hotFlashCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Hitzewallungen")
                        .font(.headline)
                    Spacer()
                    Text("Heute \(store.todayHotFlashes.count)")
                        .font(.caption.bold())
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(Color.red.opacity(0.12), in: Capsule())
                }

                HStack(spacing: 10) {
                    ForEach([1.0, 2.0, 3.0], id: \.self) { severity in
                        Button {
                            Task { await store.logHotFlash(severity: severity) }
                        } label: {
                            VStack(spacing: 8) {
                                Image(systemName: "flame.fill")
                                    .font(.title3)
                                Text(severity == 1 ? "Leicht" : severity == 2 ? "Mittel" : "Stark")
                                    .font(.caption.bold())
                            }
                            .foregroundStyle(.white)
                            .padding()
                            .frame(maxWidth: .infinity)
                            .background(severity == 1 ? Color.orange : severity == 2 ? Color.red.opacity(0.8) : Color.red, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }

                if !store.todayHotFlashes.isEmpty {
                    ForEach(store.todayHotFlashes.prefix(5), id: \.id) { flash in
                        Text("\(flash.timestamp.formatted(date: .omitted, time: .shortened)) · Intensitaet \(Int(flash.severity))")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
    }

    private var wellbeingCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 14) {
                Text("Wohlbefinden")
                    .font(.headline)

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
                WellbeingSlider(title: "Gelenke", symbol: "figure.walk", value: store.symptomValues[.jointPain] ?? 0) { value in
                    Task { await store.updateMetric(.jointPain, value: value) }
                }
                WellbeingSlider(title: "Brain Fog", symbol: "brain.head.profile", value: store.symptomValues[.brainFog] ?? 0) { value in
                    Task { await store.updateMetric(.brainFog, value: value) }
                }
            }
        }
    }

    private var supplementsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Supplemente")
                    .font(.headline)
                ForEach(SupplementDefinition.all) { supplement in
                    Button {
                        Task { await store.toggleSupplement(supplement.key) }
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 4) {
                                Label(supplement.title, systemImage: supplement.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("\(supplement.detail)\(supplement.isCritical ? " · wichtig" : "")")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: (store.snapshot?.supplements.first(where: { $0.supplementKey == supplement.key })?.taken ?? false) ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(Color.vitalAccent)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Text("\(draftValue, specifier: "%.1f")")
                    .font(.caption.bold())
                    .foregroundStyle(.secondary)
            }
            Slider(value: $draftValue, in: range, step: range.upperBound == 12 ? 0.5 : 1)
                .tint(.vitalAccent)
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
