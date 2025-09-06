import XCTest
import SwiftData
@testable import PantryPilot

final class GroceryListServiceTests: XCTestCase {
    var container: ModelContainer! = nil
    var context: ModelContext! = nil

    override func setUp() async throws {
        let schema = Schema([UserProfile.self, InventoryItem.self, Recipe.self, Meal.self, Rating.self, FlyerDeal.self, GroceryListItem.self])
        container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true)])
        context = ModelContext(container)
    }

    func testMergesIngredients() throws {
        // 2 meals using tomato should merge
        let r1 = Recipe(title: "Salad", tags: [], ingredients: [Ingredient(name: "tomato", amount: 1, unit: "pcs", substitutions: [])], instructions: "", kcal: 0, macros: .init(proteinG: 0, carbG: 0, fatG: 0))
        let r2 = Recipe(title: "Taco", tags: [], ingredients: [Ingredient(name: "tomato", amount: 2, unit: "pcs", substitutions: [])], instructions: "", kcal: 0, macros: .init(proteinG: 0, carbG: 0, fatG: 0))
        let meals = [Meal(date: .now, slot: "lunch", recipeID: r1.id), Meal(date: .now, slot: "dinner", recipeID: r2.id)]
        let service = DefaultGroceryListService()
        let items = service.buildList(from: meals, weekOf: Date().startOfWeek, context: context)
        XCTAssertEqual(items.count, 1)
        XCTAssertEqual(items.first?.quantity, 3)
    }
}

