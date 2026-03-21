import SwiftUI

struct FoodLogView: View {
    @Bindable var store: VitalPhaseStore
    @State private var servings: Double = 1

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    header
                    searchCard
                    resultsCard
                    mealsCard
                }
                .padding(20)
            }
            .background(VitalAppBackground().ignoresSafeArea())
            .navigationTitle("Lebensmittel")
            .navigationBarTitleDisplayMode(.large)
            .task(id: store.searchText + "\(store.searchUsesAPI)") {
                await store.refreshSearch()
            }
        }
    }

    private var header: some View {
        VitalSectionHeader(
            eyebrow: "Ernaehrung",
            title: "Lebensmittel eintragen",
            detail: "Suche in deinen Favoriten oder online nach passenden Lebensmitteln."
        )
    }

    private var searchCard: some View {
        VitalCard(backgroundColor: .vitalSurfaceLow) {
            VStack(alignment: .leading, spacing: 14) {
                Text("Lebensmittel suchen")
                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                    .foregroundStyle(.primary)

                HStack(spacing: 12) {
                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            store.searchUsesAPI = false
                        }
                    } label: {
                        VitalSelectorPill(
                            title: "Meine Lebensmittel",
                            symbol: "tray.full",
                            subtitle: nil,
                            isSelected: !store.searchUsesAPI
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        withAnimation(.snappy(duration: 0.25)) {
                            store.searchUsesAPI = true
                        }
                    } label: {
                        VitalSelectorPill(
                            title: "Online-Suche",
                            symbol: "barcode.viewfinder",
                            subtitle: nil,
                            isSelected: store.searchUsesAPI
                        )
                    }
                    .buttonStyle(.plain)
                }

                TextField("Suche nach einem Lebensmittel", text: $store.searchText)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.vitalBody(16, relativeTo: .body))
                    .padding(.horizontal, 16)
                    .padding(.vertical, 14)
                    .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(Color.vitalPrimary.opacity(0.08), lineWidth: 1)
                    )

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 10) {
                        ForEach(MealType.allCases) { meal in
                            Button {
                                withAnimation(.snappy(duration: 0.25)) {
                                    store.selectedMeal = meal
                                }
                            } label: {
                                VitalSelectorPill(
                                    title: meal.title,
                                    symbol: meal.symbol,
                                    subtitle: meal.timeHint,
                                    isSelected: store.selectedMeal == meal
                                )
                                .frame(width: 168)
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }

                HStack {
                    Text("Portionen")
                        .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                        .foregroundStyle(.primary)
                    Spacer()
                    Stepper(value: $servings, in: 0.5 ... 4, step: 0.5) {
                        Text("\(servings, specifier: "%.1f")x")
                            .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                            .foregroundStyle(Color.vitalPrimary)
                    }
                    .fixedSize()
                    .tint(.vitalPrimary)
                }
            }
        }
    }

    private var resultsCard: some View {
        VitalCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text(store.searchUsesAPI ? "Online-Treffer" : "Meine Lebensmittel")
                        .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                        .foregroundStyle(.primary)
                    Spacer()
                    if store.isSearching {
                        ProgressView()
                            .tint(.vitalPrimary)
                    }
                }

                if store.activeFoods.isEmpty {
                    Text("Noch keine Treffer.")
                        .font(.vitalBody(14, relativeTo: .subheadline))
                        .foregroundStyle(.secondary)
                        .padding(.vertical, 6)
                } else {
                    VStack(spacing: 10) {
                        ForEach(store.activeFoods.prefix(10), id: \.id) { food in
                            Button {
                                Task { await store.addFood(food, servings: servings, mealType: store.selectedMeal) }
                            } label: {
                                HStack(alignment: .top, spacing: 12) {
                                    ZStack {
                                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                                            .fill(Color.vitalPrimary.opacity(0.12))
                                        Image(systemName: food.symbol)
                                            .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                            .foregroundStyle(Color.vitalPrimary)
                                    }
                                    .frame(width: 44, height: 44)

                                    VStack(alignment: .leading, spacing: 4) {
                                        HStack {
                                            Text(food.name)
                                                .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                                .foregroundStyle(.primary)
                                                .lineLimit(2)
                                            Spacer()
                                            Image(systemName: "plus.circle.fill")
                                                .foregroundStyle(Color.vitalPrimary)
                                        }
                                        Text("\(Int(food.calories * servings)) kcal · Protein \(Int(food.protein * servings)) g · Kalzium \(Int(food.calcium * servings)) mg")
                                            .font(.vitalLabel(12, relativeTo: .caption))
                                            .foregroundStyle(.secondary)
                                        if !food.benefit.isEmpty {
                                            Text(food.benefit)
                                                .font(.vitalLabel(12, relativeTo: .caption))
                                                .foregroundStyle(Color.vitalSecondary)
                                                .lineLimit(2)
                                        }
                                    }
                                }
                                .padding(14)
                                .frame(maxWidth: .infinity, alignment: .leading)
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
    }

    private var mealsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            VitalSectionHeader(
                eyebrow: "Tageslog",
                title: "Gespeicherte Mahlzeiten",
                detail: "Tippe auf eine Mahlzeit, um sie zu entfernen oder neue Eintraege hinzuzufuegen."
            )

            VStack(spacing: 12) {
                ForEach(MealType.allCases) { meal in
                    VitalCard(backgroundColor: .vitalSurfaceLow) {
                        VStack(alignment: .leading, spacing: 12) {
                            HStack {
                                Label(meal.title, systemImage: meal.symbol)
                                    .font(.vitalDisplay(20, weight: .semibold, relativeTo: .headline))
                                    .foregroundStyle(.primary)
                                Spacer()
                                Text(meal.timeHint)
                                    .font(.vitalLabel(12, relativeTo: .caption))
                                    .foregroundStyle(.secondary)
                            }

                            let entries = store.mealsByType[meal, default: []]
                            if entries.isEmpty {
                                Text("Noch keine Eintraege.")
                                    .font(.vitalBody(14, relativeTo: .subheadline))
                                    .foregroundStyle(.secondary)
                            } else {
                                VStack(spacing: 10) {
                                    ForEach(entries, id: \.id) { entry in
                                        HStack(alignment: .top, spacing: 12) {
                                            VStack(alignment: .leading, spacing: 4) {
                                                Text(entry.foodName)
                                                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                                    .foregroundStyle(.primary)
                                                Text("\(entry.servings, specifier: "%.1f")x · \(Int((entry.calories * entry.servings).rounded())) kcal")
                                                    .font(.vitalLabel(12, relativeTo: .caption))
                                                    .foregroundStyle(.secondary)
                                            }
                                            Spacer()
                                            Button(role: .destructive) {
                                                Task { await store.deleteMealEntry(entry) }
                                            } label: {
                                                Image(systemName: "trash")
                                                    .font(.vitalBody(15, weight: .semibold, relativeTo: .subheadline))
                                            }
                                            .tint(.red)
                                        }
                                        .padding(12)
                                        .background(Color.vitalSurface, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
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
