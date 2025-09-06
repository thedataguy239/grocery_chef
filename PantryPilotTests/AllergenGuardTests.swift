import XCTest
@testable import PantryPilot

final class AllergenGuardTests: XCTestCase {
    func testBlocksPeanut() throws {
        let profile = UserProfile(allergens: ["peanut"])
        let r = Recipe(title: "Peanut Noodles", tags: [], ingredients: [], instructions: "", kcal: 0, macros: .init(proteinG: 0, carbG: 0, fatG: 0), containsAllergens: ["peanut"])
        XCTAssertFalse(AllergenGuard.validate(recipe: r, profile: profile))
    }

    func testBlocksTreeNutAndCoconutAndDairy() throws {
        let allergens = ["tree-nut", "coconut", "dairy"]
        for a in allergens {
            let profile = UserProfile(allergens: [a])
            let r = Recipe(title: "Test", tags: [], ingredients: [], instructions: "", kcal: 0, macros: .init(proteinG: 0, carbG: 0, fatG: 0), containsAllergens: [a])
            XCTAssertFalse(AllergenGuard.validate(recipe: r, profile: profile))
        }
    }
}

