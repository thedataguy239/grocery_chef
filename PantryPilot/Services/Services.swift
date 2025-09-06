import Foundation
import SwiftUI
import SwiftData

// MARK: - Environment Container

@Observable
final class AppServices {
    var dealsService: DealsService
    var inventoryService: InventoryService
    var recipeService: RecipeService
    var ratingsService: RatingsService
    var planService: PlanService
    var groceryService: GroceryListService
    var subscriptionService: SubscriptionService

    init() {
        // Deals provider
        switch DealsProviderManager.shared.selected {
        case .mock: self.dealsService = MockDealsService()
        case .email: self.dealsService = EmailDealsService()
        case .flipp: self.dealsService = FlippDealsService()
        case .kroger: self.dealsService = KrogerDealsService()
        }
        self.inventoryService = DefaultInventoryService()
        self.recipeService = DefaultRecipeService()
        self.ratingsService = DefaultRatingsService()
        // AI ranker
        let scorer: AIScoringService = (AIRankerManager.shared.selected == .remote) ? RemoteAIScoringService() : MockAIScoringService()
        let recommender = MealRecommender(aiScoring: scorer)
        self.planService = DefaultPlanService(recommender: recommender)
        self.groceryService = DefaultGroceryListService()
        self.subscriptionService = IAPManager.shared
    }
}

// MARK: - Deals

protocol DealsService {
    func fetchDeals(for week: DateInterval) async throws -> [FlyerDeal]
}

final class MockDealsService: DealsService {
    func fetchDeals(for week: DateInterval) async throws -> [FlyerDeal] {
        let deals: [SampleDeal] = try Bundle.main.decode([SampleDeal].self, from: "sample_deals.json")
        let formatter = ISO8601DateFormatter()
        return deals.compactMap { d in
            guard let from = formatter.date(from: d.validFrom), let to = formatter.date(from: d.validTo) else { return nil }
            return FlyerDeal(store: d.store, itemName: d.itemName, brand: d.brand, category: d.category, price: d.price, unitSize: d.unitSize, validFrom: from, validTo: to, imageURL: d.imageURL)
        }
    }
}

/// Stub for future Gmail/IMAP parsing. Returns mock data for now.
final class EmailDealsService: DealsService {
    func fetchDeals(for week: DateInterval) async throws -> [FlyerDeal] {
        // TODO: Integrate Gmail/IMAP OAuth and parsing pipeline.
        return try await MockDealsService().fetchDeals(for: week)
    }
}

// MARK: - Inventory

protocol InventoryService {
    func lowStockItems(context: ModelContext) -> [InventoryItem]
    func decrement(using recipe: Recipe, context: ModelContext)
}

final class DefaultInventoryService: InventoryService {
    func lowStockItems(context: ModelContext) -> [InventoryItem] {
        let descriptor = FetchDescriptor<InventoryItem>()
        let items = (try? context.fetch(descriptor)) ?? []
        return items.filter { $0.quantity <= $0.lowStockThreshold }
    }

    func decrement(using recipe: Recipe, context: ModelContext) {
        for ing in recipe.ingredients {
            let name = ing.name.lowercased()
            let descriptor = FetchDescriptor<InventoryItem>(predicate: #Predicate { $0.name.lowercased() == name })
            if let item = try? context.fetch(descriptor).first {
                item.quantity = max(0, item.quantity - ing.amount)
                item.lastUpdated = .now
            }
        }
        try? context.save()
    }
}

// MARK: - Recipes

protocol RecipeService {
    func allRecipes() -> [Recipe]
}

final class DefaultRecipeService: RecipeService {
    func allRecipes() -> [Recipe] {
        SampleDataLoader.shared.recipes
    }
}

// MARK: - Ratings

protocol RatingsService {
    func save(rating: Int, for recipeID: String, context: ModelContext)
    func average(for recipeID: String, context: ModelContext) -> Double
}

final class DefaultRatingsService: RatingsService {
    func save(rating: Int, for recipeID: String, context: ModelContext) {
        let r = Rating(recipeID: recipeID, value: rating)
        context.insert(r)
        try? context.save()
    }

    func average(for recipeID: String, context: ModelContext) -> Double {
        let descriptor = FetchDescriptor<Rating>(predicate: #Predicate { $0.recipeID == recipeID })
        let ratings = (try? context.fetch(descriptor)) ?? []
        guard !ratings.isEmpty else { return 0 }
        return Double(ratings.map { $0.value }.reduce(0, +)) / Double(ratings.count)
    }
}

// MARK: - Planning

protocol PlanService {
    func generatePlan(for week: DateInterval, profile: UserProfile, context: ModelContext) async throws -> [Meal]
}

final class DefaultPlanService: PlanService {
    private let recommender: MealRecommender
    init(recommender: MealRecommender) { self.recommender = recommender }

    func generatePlan(for week: DateInterval, profile: UserProfile, context: ModelContext) async throws -> [Meal] {
        let all = SampleDataLoader.shared.recipes
        let deals = try await MockDealsService().fetchDeals(for: week)
        let plan = recommender.recommendWeek(recipes: all, deals: deals, profile: profile, context: context)
        // Persist meals
        for m in plan { context.insert(m) }
        try? context.save()
        return plan
    }
}

// MARK: - Grocery List

protocol GroceryListService {
    func buildList(from meals: [Meal], weekOf: Date, context: ModelContext) -> [GroceryListItem]
}

final class DefaultGroceryListService: GroceryListService {
    func buildList(from meals: [Meal], weekOf: Date, context: ModelContext) -> [GroceryListItem] {
        let recipesByID = Dictionary(uniqueKeysWithValues: SampleDataLoader.shared.recipes.map { ($0.id, $0) })
        var groups: [String: (qty: Double, unit: String, cat: String)] = [:]
        for meal in meals {
            guard let recipe = recipesByID[meal.recipeID] else { continue }
            for ing in recipe.ingredients {
                let key = "\(ing.name.lowercased())|\(ing.unit)"
                let cat = inferCategory(for: ing.name)
                let prev = groups[key] ?? (0, ing.unit, cat)
                groups[key] = (prev.qty + ing.amount, ing.unit, cat)
            }
        }
        let items = groups.map { key, v in
            GroceryListItem(name: key.components(separatedBy: "|").first ?? key, category: v.cat, quantity: v.qty, unit: v.unit, weekOf: weekOf)
        }
        items.forEach { context.insert($0) }
        try? context.save()
        return items
    }

    private func inferCategory(for name: String) -> String {
        let lower = name.lowercased()
        if lower.contains("milk") || lower.contains("cheese") { return "dairy-alt" }
        if lower.contains("chicken") || lower.contains("beef") || lower.contains("tofu") { return "proteins" }
        if lower.contains("lettuce") || lower.contains("tomato") || lower.contains("onion") { return "produce" }
        return "staples"
    }
}

// MARK: - Subscription

protocol SubscriptionService: AnyObject {
    var isEntitled: Bool { get }
    func refreshProducts() async
}
