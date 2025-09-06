import SwiftUI
import SwiftData

struct RecipesView: View {
    @Environment(\.modelContext) private var context
    @State private var query: String = ""
    private var recipes: [Recipe] { SampleDataLoader.shared.recipes }

    var filtered: [Recipe] {
        if query.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { return recipes }
        return recipes.filter { $0.title.localizedCaseInsensitiveContains(query) }
    }

    var body: some View {
        NavigationStack {
            List(filtered) { r in
                NavigationLink(r.title) { RecipeDetailView(recipe: r) }
            }
            .searchable(text: $query)
            .navigationTitle("Recipes")
        }
    }
}

struct RecipeDetailView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppServices.self) private var services
    let recipe: Recipe
    @State private var rating: Int = 0

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text(recipe.title).font(.title).bold()
                Text("Tags: \(recipe.tags.joined(separator: ", "))").font(.subheadline).foregroundStyle(.secondary)
                VStack(alignment: .leading) {
                    Text("Ingredients").font(.headline)
                    ForEach(recipe.ingredients, id: \.self) { ing in
                        Text("• \(ing.name) — \(ing.amount, specifier: "%.1f") \(ing.unit)")
                    }
                }
                VStack(alignment: .leading) {
                    Text("Instructions").font(.headline)
                    Text(recipe.instructions)
                }
                HStack {
                    Stepper("Rate: \(rating)", value: $rating, in: 0...5)
                    Button("Save Rating") { services.ratingsService.save(rating: rating, for: recipe.id, context: context) }
                }
                Button("Cook Now") {
                    services.inventoryService.decrement(using: recipe, context: context)
                }
                .buttonStyle(.borderedProminent)
            }
            .padding()
        }
        .navigationBarTitleDisplayMode(.inline)
    }
}

#Preview {
    NavigationStack { RecipesView() }
        .environment(AppServices())
}

