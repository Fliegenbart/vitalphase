import Foundation

@MainActor
protocol FoodRepository {
    func localQuickAdd(limit: Int) async -> [FoodSeedItem]
    func searchLocalFoods(query: String) async -> [FoodSeedItem]
    func searchOpenFoodFacts(query: String) async throws -> [FoodSeedItem]
}

@MainActor
struct FoodCatalogRepository: FoodRepository {
    private let decoder = JSONDecoder()

    func localQuickAdd(limit: Int) async -> [FoodSeedItem] {
        let foods = loadSeedFoods()
        return foods.sorted { $0.calcium > $1.calcium }.prefix(limit).map { $0 }
    }

    func searchLocalFoods(query: String) async -> [FoodSeedItem] {
        let foods = loadSeedFoods()
        guard !query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return foods.sorted { $0.calcium > $1.calcium }
        }

        let search = query.lowercased()
        return foods.filter { item in
            item.name.lowercased().contains(search)
                || item.tags.contains(where: { $0.lowercased().contains(search) })
                || item.benefit.lowercased().contains(search)
        }
    }

    func searchOpenFoodFacts(query: String) async throws -> [FoodSeedItem] {
        guard query.count >= 2 else { return [] }
        let escaped = query.addingPercentEncoding(withAllowedCharacters: .urlQueryAllowed) ?? query
        let urlString = "https://world.openfoodfacts.org/cgi/search.pl?search_terms=\(escaped)&search_simple=1&action=process&json=1&page_size=12&fields=product_name,nutriments,image_small_url,brands"
        guard let url = URL(string: urlString) else { return [] }
        let (data, _) = try await URLSession.shared.data(from: url)
        let response = try decoder.decode(OpenFoodFactsSearchResponse.self, from: data)

        return response.products.compactMap { product in
            guard let name = product.productName, !name.isEmpty else { return nil }
            let brand = product.brands?.isEmpty == false ? product.brands : nil
            return FoodSeedItem(
                id: "off-\(UUID().uuidString)",
                name: brand.map { "\(name) (\($0))" } ?? name,
                calories: product.nutriments.energyKcal100g ?? 0,
                protein: product.nutriments.proteins100g ?? 0,
                carbs: product.nutriments.carbohydrates100g ?? 0,
                fat: product.nutriments.fat100g ?? 0,
                fiber: product.nutriments.fiber100g ?? 0,
                calcium: product.nutriments.calcium100g ?? 0,
                vitaminD: 0,
                isPhyto: false,
                symbol: "shippingbox",
                tags: [],
                benefit: "Online gefunden",
                brand: brand
            )
        }
    }

    private func loadSeedFoods() -> [FoodSeedItem] {
        guard let url = Bundle.main.url(forResource: "FoodsSeed", withExtension: "json"),
              let data = try? Data(contentsOf: url),
              let decoded = try? decoder.decode([FoodSeedItem].self, from: data) else {
            return []
        }
        return decoded
    }
}

private struct OpenFoodFactsSearchResponse: Decodable {
    let products: [OpenFoodFactsProduct]
}

private struct OpenFoodFactsProduct: Decodable {
    let productName: String?
    let brands: String?
    let nutriments: OpenFoodFactsNutriments

    enum CodingKeys: String, CodingKey {
        case productName = "product_name"
        case brands
        case nutriments
    }
}

private struct OpenFoodFactsNutriments: Decodable {
    let energyKcal100g: Double?
    let proteins100g: Double?
    let carbohydrates100g: Double?
    let fat100g: Double?
    let fiber100g: Double?
    let calcium100g: Double?

    enum CodingKeys: String, CodingKey {
        case energyKcal100g = "energy-kcal_100g"
        case proteins100g = "proteins_100g"
        case carbohydrates100g = "carbohydrates_100g"
        case fat100g = "fat_100g"
        case fiber100g = "fiber_100g"
        case calcium100g = "calcium_100g"
    }
}
