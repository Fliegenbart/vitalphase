import SwiftUI

struct DashboardView: View {
    @Bindable var store: VitalPhaseStore

    private let quickAddColumns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]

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
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .navigationTitle("Heute")
            .navigationBarTitleDisplayMode(.large)
        }
    }

    private var header: some View {
        HStack(alignment: .top, spacing: 12) {
            VitalSectionHeader(
                eyebrow: "Heute",
                title: store.profilePhase.title,
                detail: "Alles Wichtige fuer heute."
            )

            Spacer()

            Label(store.profilePhase.badge, systemImage: store.profilePhase.icon)
                .font(.vitalLabel(11, weight: .bold))
                .foregroundStyle(Color.vitalPrimary)
                .padding(.horizontal, 12)
                .padding(.vertical, 9)
                .background(Color.vitalPrimary.opacity(0.12), in: Capsule())
        }
    }

    private var summaryCard: some View {
        VitalCard {
            HStack(alignment: .center, spacing: 18) {
                ProgressRing(
                    value: store.totals.calories,
                    maximum: store.targets.calories,
                    lineWidth: 11,
                    tint: .vitalPrimary,
                    label: "Kalorien"
                )

                VStack(spacing: 12) {
                    NutrientBar(title: "Protein", symbol: "figure.strengthtraining.traditional", value: store.totals.protein, maximum: store.targets.protein, tint: .vitalPrimary)
                    NutrientBar(title: "Kohlenhydrate", symbol: "leaf", value: store.totals.carbs, maximum: store.targets.carbs, tint: .vitalSecondary)
                    NutrientBar(title: "Fett", symbol: "drop", value: store.totals.fat, maximum: store.targets.fat, tint: .vitalWarm)
                    NutrientBar(title: "Ballaststoffe", symbol: "tree", value: store.totals.fiber, maximum: store.targets.fiber, tint: .vitalPrimaryContainer)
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

        return VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Knochengesundheit", systemImage: "bone")
                    .font(.vitalBody(16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)
                Text("\(score)%")
                    .font(.vitalDisplay(32, weight: .bold, relativeTo: .largeTitle))
                    .foregroundStyle(Color.vitalPrimary)
                Text("Kalzium \(Int(store.totals.calcium)) mg\nVitamin D \(Int(store.totals.vitaminD)) ug")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phytoCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 10) {
                Label("Pflanzliche Quellen", systemImage: "sprout")
                    .font(.vitalBody(16, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)
                Text("\(Int(store.totals.phytoServings.rounded())) / 3")
                    .font(.vitalDisplay(32, weight: .bold, relativeTo: .largeTitle))
                    .foregroundStyle(Color.vitalSecondary)
                Text("So viele pflanzliche Portionen du heute schon hattest.")
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var phaseTipCard: some View {
        VitalCard(backgroundColor: Color.vitalPrimary.opacity(0.06)) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label(store.profilePhase.title, systemImage: store.profilePhase.icon)
                        .font(.vitalBody(16, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(Color.vitalPrimary)
                    Spacer()
                    Text("Tipp fuer heute")
                        .font(.vitalLabel(11, weight: .bold))
                        .kerning(1.2)
                        .foregroundStyle(.secondary)
                        .textCase(.uppercase)
                }
                Text(store.profilePhase.summary)
                    .font(.vitalBody(14, relativeTo: .subheadline))
                    .foregroundStyle(.secondary)
            }
        }
    }

    private var mealsOverview: some View {
        VStack(alignment: .leading, spacing: 12) {
            VitalSectionHeader(
                eyebrow: "Mahlzeiten",
                title: "Deine Mahlzeiten",
                detail: "Tippe auf eine Mahlzeit, um sie im Essensbereich zu oeffnen."
            )

            ForEach(MealType.allCases) { meal in
                let entries = store.mealsByType[meal, default: []]
                Button {
                    withAnimation(.snappy(duration: 0.25)) {
                        store.selectedMeal = meal
                        store.selectedTab = .food
                    }
                } label: {
                    HStack(alignment: .top, spacing: 14) {
                        ZStack {
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(Color.vitalPrimary.opacity(0.12))
                            Image(systemName: meal.symbol)
                                .font(.vitalBody(20, weight: .semibold, relativeTo: .title3))
                                .foregroundStyle(Color.vitalPrimary)
                        }
                        .frame(width: 48, height: 48)

                        VStack(alignment: .leading, spacing: 4) {
                            Text(meal.title)
                                .font(.vitalBody(16, weight: .semibold, relativeTo: .headline))
                                .foregroundStyle(.primary)
                            Text(meal.timeHint)
                                .font(.vitalLabel(12, relativeTo: .caption))
                                .foregroundStyle(.secondary)
                        }

                        Spacer()

                        VStack(alignment: .trailing, spacing: 4) {
                            Text("\(Int(entries.reduce(0) { $0 + $1.calories * $1.servings }.rounded())) kcal")
                                .font(.vitalBody(16, weight: .semibold, relativeTo: .headline))
                                .foregroundStyle(Color.vitalPrimary)
                            Text("\(entries.count) Eintraege")
                                .font(.vitalLabel(12, relativeTo: .caption))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .padding(16)
                    .background(Color.vitalSurfaceLow, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.black.opacity(0.03), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var quickAddCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Schnell eintragen")
                            .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                            .foregroundStyle(.primary)
                        Text("Beliebte Lebensmittel fuer heute.")
                            .font(.vitalLabel(12, relativeTo: .caption))
                            .foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "sparkles")
                        .foregroundStyle(Color.vitalPrimary)
                }

                LazyVGrid(columns: quickAddColumns, spacing: 12) {
                    ForEach(store.quickAddFoods, id: \.id) { food in
                        Button {
                            Task { await store.addFood(food, servings: 1, mealType: .snacks) }
                        } label: {
                            VStack(alignment: .leading, spacing: 8) {
                                Label(food.name.components(separatedBy: "(").first ?? food.name, systemImage: food.symbol)
                                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                    .foregroundStyle(.primary)
                                    .lineLimit(2)
                                Text("\(Int(food.calcium)) mg Kalzium")
                                    .font(.vitalLabel(12, relativeTo: .caption))
                                    .foregroundStyle(.secondary)
                            }
                            .padding(14)
                            .frame(maxWidth: .infinity, minHeight: 96, alignment: .leading)
                            .background(Color.vitalSurfaceLow, in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 18, style: .continuous)
                                    .stroke(Color.black.opacity(0.03), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    private var premiumInsightsCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text("Mehr sehen")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    if store.isPremium {
                        Text("Mehr Details freigeschaltet")
                            .font(.vitalLabel(11, weight: .bold))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(Color.green.opacity(0.14), in: Capsule())
                    }
                }

                if store.isPremium {
                    Text("Sobald du genug Tage gespeichert hast, zeigen wir dir hier mehr Muster.")
                        .font(.vitalBody(14, relativeTo: .subheadline))
                        .foregroundStyle(.secondary)
                } else {
                    Text("Mit Premium siehst du Verlauf und Zusammenhaenge ueber mehrere Tage.")
                        .font(.vitalBody(14, relativeTo: .subheadline))
                        .foregroundStyle(.secondary)

                    Button("Premium ansehen") {
                        store.paywallPresented = true
                    }
                    .buttonStyle(VitalPrimaryButtonStyle())
                }
            }
        }
    }
}
