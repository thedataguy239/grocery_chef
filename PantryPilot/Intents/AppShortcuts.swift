import AppIntents
import SwiftData

struct GenerateWeeklyPlanIntent: AppIntent {
    static var title: LocalizedStringResource = "Generate This Week’s Plan"
    static var description = IntentDescription("Creates a 7-day meal plan using your preferences and deals.")

    func perform() async throws -> some IntentResult {
        // Stub for demo; real implementation would access shared container
        return .result()
    }
}

struct AddToPantryIntent: AppIntent {
    static var title: LocalizedStringResource = "Add to Pantry"
    static var description = IntentDescription("Quickly add an item to your pantry.")

    @Parameter(title: "Item Name") var name: String
    @Parameter(title: "Quantity") var quantity: Double
    @Parameter(title: "Unit") var unit: String

    func perform() async throws -> some IntentResult {
        // TODO: Wire into shared model container if available
        return .result()
    }
}

struct AppShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(intent: GenerateWeeklyPlanIntent(), phrases: ["Generate plan in \(.applicationName)"])
        AppShortcut(intent: AddToPantryIntent(), phrases: ["Add to pantry in \(.applicationName)"])
    }
}

