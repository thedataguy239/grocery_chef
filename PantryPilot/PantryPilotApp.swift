import SwiftUI
import SwiftData

@main
struct PantryPilotApp: App {
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = false
    @State private var container: ModelContainer = {
        let schema = Schema([
            UserProfile.self,
            InventoryItem.self,
            Recipe.self,
            Meal.self,
            Rating.self,
            FlyerDeal.self,
            GroceryListItem.self
        ])
        let config = ModelConfiguration(schema: schema, isStoredInMemoryOnly: false)
        return try! ModelContainer(for: schema, configurations: [config])
    }()

    @State private var services = AppServices()

    init() {
        // Seed sample data on first launch
        SampleDataLoader.seedIfNeeded()
        BackgroundTasksManager.shared.registerTasks()
    }

    var body: some Scene {
        WindowGroup {
            Group {
                if hasOnboarded {
                    ContentView()
                } else {
                    OnboardingView(hasOnboarded: $hasOnboarded)
                }
            }
            .environment(services)
        }
        .modelContainer(container)
    }
}
