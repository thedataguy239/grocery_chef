import SwiftUI
import SwiftData

struct PlanView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.modelContext) private var context
    @Query(sort: \Meal.date) private var meals: [Meal]
    @Query private var profiles: [UserProfile]

    @State private var isGenerating = false
    @State private var alertText: String?

    var body: some View {
        NavigationStack {
            List {
                if showPaywallCard {
                    Section { PaywallInlineCard() }
                }
                ForEach(groupMealsByDay(meals), id: \ .0) { day, dayMeals in
                    Section(header: Text(day.formatted(date: .abbreviated, time: .omitted))) {
                        ForEach(dayMeals, id: \.id) { meal in
                            HStack {
                                Text(meal.slot.capitalized)
                                Spacer()
                                Text(recipeTitle(for: meal.recipeID))
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .overlay {
                if meals.isEmpty { ContentUnavailableView("No Plan", systemImage: "calendar.badge.exclamationmark", description: Text("Generate a weekly plan.")) }
            }
            .navigationTitle("Weekly Plan")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Generate") { Task { await generatePlan() } }
                        .disabled(isGenerating)
                }
                if showPaywallCard {
                    ToolbarItem(placement: .navigationBarLeading) {
                        NavigationLink("Subscribe") { PaywallView() }
                    }
                }
                ToolbarItem(placement: .bottomBar) {
                    NavigationLink {
                        GroceryListView()
                    } label: {
                        Label("Create Grocery List", systemImage: "cart")
                    }
                    .disabled(meals.isEmpty)
                }
            }
        }
        .alert("Notice", isPresented: Binding(get: { alertText != nil }, set: { if !$0 { alertText = nil } })) {
            Button("OK", role: .cancel) {}
        } message: { Text(alertText ?? "") }
    }

    private func recipeTitle(for id: String) -> String {
        SampleDataLoader.shared.recipes.first { $0.id == id }?.title ?? "Recipe"
    }

    private var showPaywallCard: Bool {
        let entitled = services.subscriptionService.isEntitled
        let used = UserDefaults.standard.integer(forKey: "freePlansUsed")
        return !entitled && used >= 3
    }

    private func groupMealsByDay(_ meals: [Meal]) -> [(Date, [Meal])] {
        let grouped = Dictionary(grouping: meals) { $0.date.startOfDay }
        return grouped.keys.sorted().map { ($0, grouped[$0]!.sorted { $0.slot < $1.slot }) }
    }

    private func generatePlan() async {
        guard let profile = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context) else { return }
        // Entitlement gating: free tier allows 3 plans total
        if services.subscriptionService.isEntitled == false {
            let used = UserDefaults.standard.integer(forKey: "freePlansUsed")
            if used >= 3 {
                alertText = "Free tier limit reached. Subscribe to generate unlimited plans."
                return
            }
        }
        isGenerating = true
        defer { isGenerating = false }
        let interval = DateInterval(start: Date().startOfWeek, end: Date().startOfWeek.addingTimeInterval(7*24*3600))
        do {
            _ = try await services.planService.generatePlan(for: interval, profile: profile, context: context)
            if services.subscriptionService.isEntitled == false {
                let used = UserDefaults.standard.integer(forKey: "freePlansUsed")
                UserDefaults.standard.set(used + 1, forKey: "freePlansUsed")
            }
        } catch {
            alertText = "Failed to generate plan: \(error.localizedDescription)"
        }
    }
}

// MARK: - Inline Paywall Card
struct PaywallInlineCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "star.circle.fill").foregroundStyle(.yellow)
                Text("Unlock unlimited weekly planning").font(.headline)
            }
            Text("Free tier includes 3 plans. Subscribe to continue planning without limits and get advanced filters and email flyer parsing when available.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
            NavigationLink { PaywallView() } label: {
                Text("View subscription options").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
        .background(.ultraThinMaterial, in: RoundedRectangle(cornerRadius: 12))
    }
}

struct GroceryListView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.modelContext) private var context
    @Query(sort: \Meal.date) private var meals: [Meal]
    @Query(sort: \GroceryListItem.name) private var items: [GroceryListItem]

    var body: some View {
        List {
            ForEach(items) { item in
                HStack {
                    Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                        .foregroundStyle(item.isChecked ? .green : .secondary)
                    VStack(alignment: .leading) {
                        Text(item.name.capitalized)
                        Text("\(item.quantity, specifier: "%.1f") \(item.unit) • \(item.category)")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            }
        }
        .navigationTitle("Grocery List")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button("Build") {
                    let weekOf = Date().startOfWeek
                    _ = services.groceryService.buildList(from: meals, weekOf: weekOf, context: context)
                }
                .disabled(meals.isEmpty)
            }
        }
    }
}

#Preview {
    NavigationStack { PlanView() }.environment(AppServices())
}
