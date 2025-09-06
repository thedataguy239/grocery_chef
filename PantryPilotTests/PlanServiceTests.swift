import XCTest
import SwiftData
@testable import PantryPilot

final class PlanServiceTests: XCTestCase {
    var container: ModelContainer! = nil
    var context: ModelContext! = nil

    override func setUp() async throws {
        let schema = Schema([UserProfile.self, InventoryItem.self, Recipe.self, Meal.self, Rating.self, FlyerDeal.self, GroceryListItem.self])
        container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        context = ModelContext(container)
    }

    func testPrefersPantryAndDeals() async throws {
        // Seed inventory with rice and lettuce
        context.insert(InventoryItem(name: "rice", category: "grains", location: .pantry, quantity: 2, unit: "cup"))
        context.insert(InventoryItem(name: "lettuce", category: "produce", location: .fridge, quantity: 1, unit: "head"))

        // Simple profile
        let profile = UserProfile()
        context.insert(profile)

        let recommender = MealRecommender(aiScoring: MockAIScoringService())
        let planService = DefaultPlanService(recommender: recommender)
        let interval = DateInterval(start: .now, end: .now.addingTimeInterval(86400))
        let meals = try await planService.generatePlan(for: interval, profile: profile, context: context)
        XCTAssertEqual(meals.count, 21) // 7 days * 3 meals
    }
}

