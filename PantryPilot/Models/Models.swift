import Foundation
import SwiftData

enum StorageLocation: String, Codable, CaseIterable {
    case pantry, fridge, freezer
}

@Model final class UserProfile {
    @Attribute(.unique) var id: String
    var name: String?
    var householdSize: Int
    var kcalTarget: Int
    var macroProteinG: Int
    var macroCarbG: Int
    var macroFatG: Int
    var allergens: [String]
    var dietTags: [String]
    var dislikedIngredients: [String]
    var likedCuisines: [String]
    var preferredStores: [String]
    var budgetSensitivity: Int
    var allowEmailDeals: Bool
    var createdAt: Date
    var updatedAt: Date

    init(
        id: String = UUID().uuidString,
        name: String? = nil,
        householdSize: Int = 2,
        kcalTarget: Int = 2200,
        macroProteinG: Int = 120,
        macroCarbG: Int = 220,
        macroFatG: Int = 70,
        allergens: [String] = [],
        dietTags: [String] = [],
        dislikedIngredients: [String] = [],
        likedCuisines: [String] = ["american"],
        budgetSensitivity: Int = 3,
        preferredStores: [String] = [],
        allowEmailDeals: Bool = false,
        createdAt: Date = .now,
        updatedAt: Date = .now
    ) {
        self.id = id
        self.name = name
        self.householdSize = householdSize
        self.kcalTarget = kcalTarget
        self.macroProteinG = macroProteinG
        self.macroCarbG = macroCarbG
        self.macroFatG = macroFatG
        self.allergens = allergens
        self.dietTags = dietTags
        self.dislikedIngredients = dislikedIngredients
        self.likedCuisines = likedCuisines
        self.preferredStores = preferredStores
        self.budgetSensitivity = budgetSensitivity
        self.allowEmailDeals = allowEmailDeals
        self.createdAt = createdAt
        self.updatedAt = updatedAt
    }
}

@Model final class InventoryItem {
    @Attribute(.unique) var id: String
    var name: String
    var category: String
    var locationRaw: String
    var quantity: Double
    var unit: String
    var bestBy: Date?
    var lowStockThreshold: Double
    var lastUpdated: Date

    var location: StorageLocation {
        get { StorageLocation(rawValue: locationRaw) ?? .pantry }
        set { locationRaw = newValue.rawValue }
    }

    init(
        id: String = UUID().uuidString,
        name: String,
        category: String,
        location: StorageLocation,
        quantity: Double,
        unit: String,
        bestBy: Date? = nil,
        lowStockThreshold: Double = 1,
        lastUpdated: Date = .now
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.locationRaw = location.rawValue
        self.quantity = quantity
        self.unit = unit
        self.bestBy = bestBy
        self.lowStockThreshold = lowStockThreshold
        self.lastUpdated = lastUpdated
    }
}

struct Ingredient: Codable, Hashable {
    var name: String
    var amount: Double
    var unit: String
    var substitutions: [String]
}

struct Macros: Codable, Hashable {
    var proteinG: Int
    var carbG: Int
    var fatG: Int
}

@Model final class Recipe {
    @Attribute(.unique) var id: String
    var title: String
    var tags: [String]
    @Attribute(.transformable) var ingredients: [Ingredient]
    var instructions: String
    var kcal: Int
    @Attribute(.transformable) var macros: Macros
    var containsAllergens: [String]
    var ratingAverage: Double

    init(
        id: String = UUID().uuidString,
        title: String,
        tags: [String],
        ingredients: [Ingredient],
        instructions: String,
        kcal: Int,
        macros: Macros,
        containsAllergens: [String] = [],
        ratingAverage: Double = 0
    ) {
        self.id = id
        self.title = title
        self.tags = tags
        self.ingredients = ingredients
        self.instructions = instructions
        self.kcal = kcal
        self.macros = macros
        self.containsAllergens = containsAllergens
        self.ratingAverage = ratingAverage
    }
}

@Model final class Meal {
    @Attribute(.unique) var id: String
    var date: Date
    var slot: String // breakfast, lunch, dinner, snack
    var recipeID: String

    init(id: String = UUID().uuidString, date: Date, slot: String, recipeID: String) {
        self.id = id
        self.date = date
        self.slot = slot
        self.recipeID = recipeID
    }
}

@Model final class Rating {
    @Attribute(.unique) var id: String
    var recipeID: String
    var value: Int
    var createdAt: Date

    init(id: String = UUID().uuidString, recipeID: String, value: Int, createdAt: Date = .now) {
        self.id = id
        self.recipeID = recipeID
        self.value = value
        self.createdAt = createdAt
    }
}

@Model final class FlyerDeal {
    @Attribute(.unique) var id: String
    var store: String
    var itemName: String
    var brand: String?
    var category: String
    var price: Double
    var unitSize: String?
    var validFrom: Date
    var validTo: Date
    var imageURL: String?

    init(
        id: String = UUID().uuidString,
        store: String,
        itemName: String,
        brand: String? = nil,
        category: String,
        price: Double,
        unitSize: String? = nil,
        validFrom: Date,
        validTo: Date,
        imageURL: String? = nil
    ) {
        self.id = id
        self.store = store
        self.itemName = itemName
        self.brand = brand
        self.category = category
        self.price = price
        self.unitSize = unitSize
        self.validFrom = validFrom
        self.validTo = validTo
        self.imageURL = imageURL
    }
}

@Model final class GroceryListItem {
    @Attribute(.unique) var id: String
    var name: String
    var category: String
    var quantity: Double
    var unit: String
    var storeHint: String?
    var isChecked: Bool
    var weekOf: Date

    init(
        id: String = UUID().uuidString,
        name: String,
        category: String,
        quantity: Double,
        unit: String,
        storeHint: String? = nil,
        isChecked: Bool = false,
        weekOf: Date
    ) {
        self.id = id
        self.name = name
        self.category = category
        self.quantity = quantity
        self.unit = unit
        self.storeHint = storeHint
        self.isChecked = isChecked
        self.weekOf = weekOf
    }
}
