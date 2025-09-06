import Foundation
import SwiftData

extension Date {
    var startOfDay: Date { Calendar.current.startOfDay(for: self) }
    var startOfWeek: Date {
        let cal = Calendar.current
        let comps = cal.dateComponents([.yearForWeekOfYear, .weekOfYear], from: self)
        return cal.date(from: comps) ?? self.startOfDay
    }
}

extension Bundle {
    func decode<T: Decodable>(_ type: T.Type, from filename: String) throws -> T {
        guard let url = self.url(forResource: filename, withExtension: nil) else {
            throw NSError(domain: "Missing file", code: -1)
        }
        let data = try Data(contentsOf: url)
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        return try decoder.decode(T.self, from: data)
    }
}

// MARK: - Sample Data Loader

struct SampleDeal: Codable { let store: String; let itemName: String; let brand: String?; let category: String; let price: Double; let unitSize: String?; let validFrom: String; let validTo: String; let imageURL: String? }

final class SampleDataLoader {
    static let shared = SampleDataLoader()
    private(set) var recipes: [Recipe] = []
    private(set) var stores: [String] = ["FreshMart", "BudgetFoods"]
    private init() { load() }

    static func seedIfNeeded() {
        // Ensure at least one profile exists
        // Note: Using a temporary in-memory container for seeding convenience is out-of-scope; 
        // models are inserted during app runtime via ensureProfile and when user interacts.
        _ = SampleDataLoader.shared
    }

    @discardableResult
    func ensureProfile(context: ModelContext) -> UserProfile? {
        let existing = (try? context.fetch(FetchDescriptor<UserProfile>())) ?? []
        if let p = existing.first { return p }
        let p = UserProfile(name: "Guest", allergens: ["peanut"], dietTags: [], dislikedIngredients: ["olives"], likedCuisines: ["american", "mexican"], allowEmailDeals: false)
        context.insert(p)
        try? context.save()
        return p
    }

    static func resetAndSeed(context: ModelContext) {
        // Simple reset: delete Meals and GroceryListItems
        let meals = (try? context.fetch(FetchDescriptor<Meal>())) ?? []
        meals.forEach { context.delete($0) }
        let items = (try? context.fetch(FetchDescriptor<GroceryListItem>())) ?? []
        items.forEach { context.delete($0) }
        try? context.save()
        _ = SampleDataLoader.shared
    }

    private func load() {
        do {
            struct SampleRecipe: Codable {
                let id: String
                let title: String
                let tags: [String]
                let instructions: String
                let kcal: Int
                let macros: Macros
                let containsAllergens: [String]
                let ingredients: [Ingredient]
            }
            let sample: [SampleRecipe] = try Bundle.main.decode([SampleRecipe].self, from: "sample_recipes.json")
            self.recipes = sample.map { s in
                Recipe(id: s.id, title: s.title, tags: s.tags, ingredients: s.ingredients, instructions: s.instructions, kcal: s.kcal, macros: s.macros, containsAllergens: s.containsAllergens, ratingAverage: 0)
            }
        } catch {
            self.recipes = []
        }
        do {
            struct StoreList: Codable { let stores: [String] }
            let list: StoreList = try Bundle.main.decode(StoreList.self, from: "stores.json")
            self.stores = list.stores
        } catch {
            // keep defaults
        }
    }
}
