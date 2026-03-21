import SwiftUI

struct PremiumView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    hero
                    featureCards
                    plansCard
                    footer
                }
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Schliessen") { store.paywallPresented = false }
                }
            }
        }
    }

    private var hero: some View {
        VitalCard(backgroundColor: Color.vitalPrimary.opacity(0.08)) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Mehr sehen mit Premium")
                    .font(.vitalDisplay(34, weight: .semibold, relativeTo: .largeTitle))
                    .foregroundStyle(.primary)
                Text("Sieh mehr Verlauf, erkenne Muster und verstehe leichter, was dir gut tut.")
                    .font(.vitalBody(15, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
                HStack(spacing: 10) {
                    Label("Mehr Tage im Blick", systemImage: "chart.xyaxis.line")
                        .font(.vitalLabel(11, weight: .bold))
                        .foregroundStyle(Color.vitalPrimary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.vitalPrimary.opacity(0.12), in: Capsule())
                    Label("Muster erkennen", systemImage: "waveform.path.ecg")
                        .font(.vitalLabel(11, weight: .bold))
                        .foregroundStyle(Color.vitalSecondary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(Color.vitalSecondary.opacity(0.12), in: Capsule())
                }
            }
        }
    }

    private var featureCards: some View {
        VStack(alignment: .leading, spacing: 12) {
            VitalSectionHeader(
                eyebrow: "Premium",
                title: "Was du mit Premium bekommst",
                detail: "Mehr Verlauf, mehr Zusammenhaenge, mehr Klarheit."
            )

            VStack(spacing: 12) {
                PremiumFeatureRow(
                    title: "Mehr Tage im Blick",
                    detail: "Sieh, wie sich Energie, Essen und Stimmung ueber Zeit entwickeln.",
                    systemImage: "chart.xyaxis.line"
                )
                PremiumFeatureRow(
                    title: "Zusammenhaenge erkennen",
                    detail: "Verstehe besser, was Schlaf, Stimmung und Hitzewallungen beeinflusst.",
                    systemImage: "waveform.path.ecg"
                )
                PremiumFeatureRow(
                    title: "Mehr zu deiner Ernaehrung",
                    detail: "Sieh mehr Details zu Kalzium, Vitamin D, Protein und pflanzlichen Quellen.",
                    systemImage: "bone"
                )
            }
        }
    }

    private var plansCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 12) {
                Text("Abo waehlen")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                VStack(spacing: 12) {
                    ForEach(store.premiumProducts) { product in
                        Button {
                            Task { await store.buyPremium(product.id) }
                        } label: {
                            PremiumPlanRow(
                                title: product.title,
                                price: product.price,
                                detail: product.detail,
                                isBestValue: product.id.contains("year")
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }

                Button("Kaeufe wiederherstellen") {
                    Task { await store.restorePurchases() }
                }
                .buttonStyle(VitalSecondaryButtonStyle())
            }
        }
    }

    private var footer: some View {
        VitalGlassCard {
            VStack(alignment: .leading, spacing: 8) {
                Label("Einfach und transparent", systemImage: "hand.raised")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(Color.vitalPrimary)
                Text("Keine leeren Versprechen. Nur mehr Einblicke, wenn du sie brauchst.")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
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
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.vitalPrimary.opacity(0.12))
                Image(systemName: systemImage)
                    .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                    .foregroundStyle(Color.vitalPrimary)
            }
            .frame(width: 44, height: 44)

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.vitalDisplay(18, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)
                Text(detail)
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.04), lineWidth: 1)
        )
    }
}

private struct PremiumPlanRow: View {
    let title: String
    let price: String
    let detail: String
    let isBestValue: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .top) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.vitalDisplay(18, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Text(detail)
                        .font(.vitalBody(14, relativeTo: .subheadline))
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
                VStack(alignment: .trailing, spacing: 6) {
                    Text(price)
                        .font(.vitalDisplay(18, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(Color.vitalPrimary)
                    if isBestValue {
                        Text("Am meisten gewaehlt")
                            .font(.vitalLabel(11, weight: .bold))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(Color.vitalPrimary.opacity(0.14), in: Capsule())
                    }
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.vitalPrimary.opacity(isBestValue ? 0.18 : 0.06), lineWidth: 1)
        )
    }
}
