import SwiftUI

struct ContentView: View {
    var body: some View {
        TabView {
            PlanView()
                .tabItem { Label("Plan", systemImage: "calendar") }
            InventoryView()
                .tabItem { Label("Inventory", systemImage: "shippingbox") }
            DealsView()
                .tabItem { Label("Deals", systemImage: "tag") }
            RecipesView()
                .tabItem { Label("Recipes", systemImage: "book") }
            AccountView()
                .tabItem { Label("Account", systemImage: "person.crop.circle") }
        }
    }
}

#Preview {
    ContentView()
        .environment(AppServices())
}

