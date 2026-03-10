import SwiftUI

struct FoodLogView: View {
    @Bindable var store: VitalPhaseStore
    @State private var servings: Double = 1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    searchCard
                    resultsCard
                    mealsCard
                }
                .padding(16)
            }
            .background(Color.vitalBackground.ignoresSafeArea())
            .navigationTitle("Essen")
            .navigationBarTitleDisplayMode(.large)
            .task(id: store.searchText + "\(store.searchUsesAPI)") {
                await store.refreshSearch()
            }
        }
    }

    private var searchCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                Text("Lebensmittel suchen")
                    .font(.headline)
                Picker("Quelle", selection: $store.searchUsesAPI) {
                    Text("VitalPhase").tag(false)
                    Text("OpenFoodFacts").tag(true)
                }
                .pickerStyle(.segmented)

                TextField("Suche nach Produkt oder Benefit", text: $store.searchText)
                    .padding()
                    .background(Color.black.opacity(0.04), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Picker("Mahlzeit", selection: $store.selectedMeal) {
                    ForEach(MealType.allCases) { meal in
                        Text(meal.title).tag(meal)
                    }
                }
                .pickerStyle(.segmented)

                HStack {
                    Text("Portionen")
                    Spacer()
                    Stepper(value: $servings, in: 0.5 ... 4, step: 0.5) {
                        Text("\(servings, specifier: "%.1f")x")
                    }
                    .fixedSize()
                }
                .font(.subheadline)
            }
        }
    }

    private var resultsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    Text(store.searchUsesAPI ? "API Ergebnisse" : "Lokale Basisdaten")
                        .font(.headline)
                    Spacer()
                    if store.isSearching {
                        ProgressView()
                    }
                }

                if store.activeFoods.isEmpty {
                    Text("Noch keine Treffer.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(store.activeFoods.prefix(10), id: \.id) { food in
                        Button {
                            Task { await store.addFood(food, servings: servings, mealType: store.selectedMeal) }
                        } label: {
                            VStack(alignment: .leading, spacing: 6) {
                                HStack {
                                    Label(food.name, systemImage: food.symbol)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Text("+")
                                        .font(.headline.bold())
                                        .foregroundStyle(Color.vitalAccent)
                                }
                                Text("\(Int(food.calories * servings)) kcal · P \(Int(food.protein * servings)) g · Ca \(Int(food.calcium * servings)) mg")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                                if !food.benefit.isEmpty {
                                    Text(food.benefit)
                                        .font(.caption)
                                        .foregroundStyle(Color.vitalSage)
                                }
                            }
                            .padding(.vertical, 4)
                        }
                        .buttonStyle(.plain)
                        Divider()
                    }
                }
            }
        }
    }

    private var mealsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            ForEach(MealType.allCases) { meal in
                VitalCard {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack {
                            Label(meal.title, systemImage: meal.symbol)
                                .font(.headline)
                            Spacer()
                            Text(meal.timeHint)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }

                        let entries = store.mealsByType[meal, default: []]
                        if entries.isEmpty {
                            Text("Noch keine Eintraege.")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        } else {
                            ForEach(entries, id: \.id) { entry in
                                HStack {
                                    VStack(alignment: .leading, spacing: 4) {
                                        Label(entry.foodName, systemImage: entry.symbol)
                                            .font(.subheadline.weight(.semibold))
                                        Text("\(entry.servings, specifier: "%.1f")x · \(Int((entry.calories * entry.servings).rounded())) kcal")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    Button(role: .destructive) {
                                        Task { await store.deleteMealEntry(entry) }
                                    } label: {
                                        Image(systemName: "trash")
                                    }
                                }
                            }
                        }
                    }
                }
            }
        }
    }
}
