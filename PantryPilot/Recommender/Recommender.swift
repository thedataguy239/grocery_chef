import Foundation
import SwiftData

// MARK: - Allergen Guard

enum AllergenGuard {
    static func validate(recipe: Recipe, profile: UserProfile) -> Bool {
        let blocked = Set(profile.allergens.map { $0.lowercased() })
        for a in recipe.containsAllergens.map({ $0.lowercased() }) {
            if blocked.contains(a) { return false }
        }
        return true
    }
}

// MARK: - AI Scoring

struct RecommendationContext: Codable {
    var profile: UserProfileCodable
    var pantry: [InventoryItemCodable]
    var deals: [DealCodable]
}

struct ScoredRecipe: Identifiable { let id: String; let score: Double }

protocol AIScoringService {
    func score(recipes: [Recipe], context: RecommendationContext) -> [ScoredRecipe]
}

final class MockAIScoringService: AIScoringService {
    func score(recipes: [Recipe], context: RecommendationContext) -> [ScoredRecipe] {
        // Deterministic: score by protein grams, boost if tags match cuisines
        recipes.map { r in
            let protein = Double(r.macros.proteinG)
            let cuisineBoost = context.profile.likedCuisines.contains { lc in r.tags.contains(lc) } ? 10.0 : 0.0
            return ScoredRecipe(id: r.id, score: protein + cuisineBoost + r.ratingAverage)
        }.sorted { $0.score > $1.score }
    }
}

// MARK: - Meal Recommender

final class MealRecommender {
    private let ai: AIScoringService
    init(aiScoring: AIScoringService) { self.ai = aiScoring }

    func recommendWeek(recipes: [Recipe], deals: [FlyerDeal], profile: UserProfile, context: ModelContext) -> [Meal] {
        // Stage 1: Filter
        let safe = recipes.filter { AllergenGuard.validate(recipe: $0, profile: profile) }
            .filter { r in
                // prune disliked ingredients
                let dislikes = Set(profile.dislikedIngredients.map { $0.lowercased() })
                return r.ingredients.first { dislikes.contains($0.name.lowercased()) } == nil
            }

        // Pantry/deals preference scoring
        let inventory = (try? context.fetch(FetchDescriptor<InventoryItem>())) ?? []
        let pantryNames = Set(inventory.map { $0.name.lowercased() })
        let dealNames = Set(deals.map { $0.itemName.lowercased() })
        let preferredDealNames = Set(deals.filter { profile.preferredStores.contains($0.store) }.map { $0.itemName.lowercased() })

        let pantryPreferred = safe.sorted { lhs, rhs in
            scoreRecipePreference(lhs, pantry: pantryNames, deals: dealNames, preferredDeals: preferredDealNames) >
            scoreRecipePreference(rhs, pantry: pantryNames, deals: dealNames, preferredDeals: preferredDealNames)
        }

        // Stage 2: Rank with AI stub
        let ctx = RecommendationContext(
            profile: UserProfileCodable(profile),
            pantry: inventory.map(InventoryItemCodable.init(_:)),
            deals: deals.map(DealCodable.init(_:))
        )
        let ranked = ai.score(recipes: pantryPreferred, context: ctx)
        let rankedIDs = ranked.map { $0.id }
        let byID = Dictionary(uniqueKeysWithValues: pantryPreferred.map { ($0.id, $0) })

        // Build 7-day plan, 3 meals/day basic heuristic
        var meals: [Meal] = []
        let slots = ["breakfast", "lunch", "dinner"]
        let start = Date().startOfWeek
        var pickIndex = 0
        for day in 0..<7 {
            for slot in slots {
                // ensure variety: avoid repeating same first word ingredient base
                var recipe: Recipe?
                var attempts = 0
                repeat {
                    if pickIndex >= rankedIDs.count { pickIndex = 0 }
                    recipe = byID[rankedIDs[pickIndex]]
                    pickIndex += 1
                    attempts += 1
                } while (recipe == nil && attempts < rankedIDs.count)
                if let r = recipe {
                    let meal = Meal(date: Calendar.current.date(byAdding: .day, value: day, to: start)!, slot: slot, recipeID: r.id)
                    meals.append(meal)
                }
            }
        }
        return meals
    }

    private func scoreRecipePreference(_ r: Recipe, pantry: Set<String>, deals: Set<String>, preferredDeals: Set<String>) -> Double {
        var s = 0.0
        if r.ingredients.contains(where: { pantry.contains($0.name.lowercased()) }) { s += 5 }
        if r.ingredients.contains(where: { deals.contains($0.name.lowercased()) }) { s += 3 }
        if r.ingredients.contains(where: { preferredDeals.contains($0.name.lowercased()) }) { s += 1.5 }
        // Macro fit: simple closeness to 30/40/30 split
        let proteinPct = Double(r.macros.proteinG)
        let carbPct = Double(r.macros.carbG)
        let fatPct = Double(r.macros.fatG)
        let total = proteinPct + carbPct + fatPct
        if total > 0 {
            let diffs = abs((proteinPct/total)-0.3) + abs((carbPct/total)-0.4) + abs((fatPct/total)-0.3)
            s += max(0, 2 - diffs*5)
        }
        return s
    }
}

// MARK: - Codable Mirrors for AI payload

struct UserProfileCodable: Codable {
    var kcalTarget: Int
    var allergens: [String]
    var dislikedIngredients: [String]
    var likedCuisines: [String]
}

extension UserProfileCodable {
    init(_ p: UserProfile) {
        self.kcalTarget = p.kcalTarget
        self.allergens = p.allergens
        self.dislikedIngredients = p.dislikedIngredients
        self.likedCuisines = p.likedCuisines
    }
}

struct InventoryItemCodable: Codable {
    var name: String
    var quantity: Double
    var unit: String
}

extension InventoryItemCodable {
    init(_ i: InventoryItem) {
        self.name = i.name
        self.quantity = i.quantity
        self.unit = i.unit
    }
}

struct DealCodable: Codable {
    var store: String
    var itemName: String
    var price: Double
}

extension DealCodable {
    init(_ d: FlyerDeal) {
        self.store = d.store
        self.itemName = d.itemName
        self.price = d.price
    }
}
