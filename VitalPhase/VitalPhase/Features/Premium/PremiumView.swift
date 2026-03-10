import SwiftUI

struct PremiumView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text("VitalPhase Premium")
                            .font(.largeTitle.bold())
                        Text("Mehr Verlauf, tiefere Einblicke und persoenliche Zusammenhaenge fuer deine Menopause-Begleitung.")
                            .foregroundStyle(.secondary)
                    }

                    VStack(alignment: .leading, spacing: 12) {
                        PremiumFeatureRow(title: "Verlauf & Trends", detail: "Mehrtaegige Auswertungen fuer Energie, Knochen und Symptome.", systemImage: "chart.xyaxis.line")
                        PremiumFeatureRow(title: "Symptom-Korrelationen", detail: "Erkenne Zusammenhaenge zwischen Schlaf, Stimmung und Hitzewallungen.", systemImage: "waveform.path.ecg")
                        PremiumFeatureRow(title: "Tiefere Naehrstoff-Insights", detail: "Mehr Details zu Kalzium, Vitamin D, Protein und Phyto-Quellen.", systemImage: "bone")
                    }

                    VStack(spacing: 12) {
                        ForEach(store.premiumProducts) { product in
                            Button {
                                Task { await store.buyPremium(product.id) }
                            } label: {
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack {
                                        Text(product.title)
                                            .font(.headline)
                                        Spacer()
                                        Text(product.price)
                                            .font(.headline)
                                    }
                                    Text(product.detail)
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .padding()
                                .frame(maxWidth: .infinity)
                                .background(.thinMaterial, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                            }
                            .buttonStyle(.plain)
                        }

                        Button("Kaeufe wiederherstellen") {
                            Task { await store.restorePurchases() }
                        }
                        .font(.subheadline.weight(.semibold))
                    }
                }
                .padding(20)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schliessen") { store.paywallPresented = false }
                }
            }
        }
    }
}

private struct PremiumFeatureRow: View {
    let title: String
    let detail: String
    let systemImage: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            Image(systemName: systemImage)
                .font(.title3.weight(.semibold))
                .foregroundStyle(Color.vitalAccent)
                .frame(width: 34)
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.headline)
                Text(detail)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .padding()
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }
}
