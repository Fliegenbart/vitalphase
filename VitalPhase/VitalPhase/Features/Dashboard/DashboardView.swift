import SwiftUI

struct DashboardView: View {
    @Bindable var store: VitalPhaseStore

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    summaryCard
                    boneAndPhytoRow
                    phaseTipCard
                    mealsOverview
                    quickAddCard
                    premiumInsightsCard
                }
                .padding(16)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
            .navigationTitle("Heute")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(store.profilePhase.title)
                    .font(.title3.bold())
                Text("Kraftvoll durch den Wandel")
                    .foregroundStyle(.secondary)
            }
            Spacer()
            Label(store.profilePhase.badge, systemImage: store.profilePhase.icon)
                .font(.caption.bold())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(Color.vitalGold.opacity(0.15), in: Capsule())
        }
    }

    private var summaryCard: some View {
        VitalCard {
            HStack(spacing: 18) {
                ProgressRing(
                    value: store.totals.calories,
                    maximum: store.targets.calories,
                    lineWidth: 10,
                    tint: .vitalGold,
                    label: "kcal"
                )
                VStack(spacing: 12) {
                    NutrientBar(title: "Protein", symbol: "figure.strengthtraining.traditional", value: store.totals.protein, maximum: store.targets.protein, tint: .vitalAccent)
                    NutrientBar(title: "Carbs", symbol: "leaf", value: store.totals.carbs, maximum: store.targets.carbs, tint: .orange)
                    NutrientBar(title: "Fett", symbol: "drop", value: store.totals.fat, maximum: store.targets.fat, tint: .red)
                    NutrientBar(title: "Ballaststoffe", symbol: "tree", value: store.totals.fiber, maximum: store.targets.fiber, tint: .green)
                }
            }
        }
    }

    private var boneAndPhytoRow: some View {
        HStack(alignment: .top, spacing: 12) {
            boneHealthCard
            phytoCard
        }
    }

    private var boneHealthCard: some View {
        let calciumProgress = store.targets.calcium == 0 ? 0 : store.totals.calcium / store.targets.calcium
        let vitaminDProgress = store.targets.vitaminD == 0 ? 0 : store.totals.vitaminD / store.targets.vitaminD
        let proteinProgress = store.targets.protein == 0 ? 0 : store.totals.protein / store.targets.protein
        let score = Int(min(((calciumProgress + vitaminDProgress + proteinProgress) / 3) * 100, 100).rounded())

        return VitalCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Knochengesundheit")
                    .font(.headline)
                Text("\(score)%")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.vitalAccent)
                Text("Kalzium \(Int(store.totals.calcium)) mg\nVitamin D \(Int(store.totals.vitaminD)) ug")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phytoCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 8) {
                Text("Phyto Tracker")
                    .font(.headline)
                Text("\(Int(store.totals.phytoServings.rounded())) / 3")
                    .font(.system(.title, design: .rounded, weight: .bold))
                    .foregroundStyle(Color.vitalSage)
                Text("Portionen mit Isoflavonen oder Lignanen heute.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phaseTipCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 8) {
                Label(store.profilePhase.title, systemImage: store.profilePhase.icon)
                    .font(.headline)
                    .foregroundStyle(Color.vitalAccent)
                Text(store.profilePhase.summary)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .background(Color.orange.opacity(0.06), in: RoundedRectangle(cornerRadius: 24, style: .continuous))
    }

    private var mealsOverview: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mahlzeiten")
                .font(.headline)
            ForEach(MealType.allCases) { meal in
                let entries = store.mealsByType[meal, default: []]
                Button {
                    store.selectedMeal = meal
                    store.selectedTab = .food
                } label: {
                    HStack {
                        Label(meal.title, systemImage: meal.symbol)
                            .foregroundStyle(.primary)
                        Spacer()
                        VStack(alignment: .trailing) {
                            Text("\(Int(entries.reduce(0) { $0 + $1.calories * $1.servings }.rounded())) kcal")
                                .font(.subheadline.bold())
                            Text("\(entries.count) Eintraege")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding()
                    .background(Color.white.opacity(0.9), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var quickAddCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Kalzium-reich hinzufuegen")
                    .font(.headline)
                LazyVGrid(columns: [.init(.flexible()), .init(.flexible())], spacing: 10) {
                    ForEach(store.quickAddFoods, id: \.id) { food in
                        Button {
                            Task { await store.addFood(food, servings: 1, mealType: .snacks) }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                Label(food.name.components(separatedBy: "(").first ?? food.name, systemImage: food.symbol)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(.primary)
                                Text("\(Int(food.calcium)) mg Kalzium")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            .padding()
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(Color.vitalGold.opacity(0.12), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var premiumInsightsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Insights")
                        .font(.headline)
                    Spacer()
                    if store.isPremium {
                        Text("Premium aktiv")
                            .font(.caption.bold())
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.green.opacity(0.14), in: Capsule())
                    }
                }

                if store.isPremium {
                    Text("Historische Trends und Korrelationen werden in V1 hier eingeblendet, sobald mehrere Tage Daten vorliegen.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text("Verlauf, Symptom-Korrelationen und tiefere Naehrstoff-Trends sind Teil von Premium.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                    Button("Premium ansehen") {
                        store.paywallPresented = true
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.vitalAccent)
                }
            }
        }
    }
}
