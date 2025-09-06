import SwiftUI
import SwiftData

struct DealsView: View {
    @Environment(AppServices.self) private var services
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @State private var deals: [FlyerDeal] = []
    @State private var selectedStore: String = "All"
    @State private var preferredOnly: Bool = false
    @State private var isLoading = false

    var body: some View {
        NavigationStack {
            VStack {
                Picker("Store", selection: $selectedStore) {
                    Text("All").tag("All")
                    ForEach(Array(Set(deals.map { $0.store })).sorted(), id: \.self) { s in
                        Text(s).tag(s)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                if let p = profiles.first, !p.preferredStores.isEmpty {
                    Toggle(isOn: $preferredOnly) {
                        Label("Preferred stores only", systemImage: "star.fill")
                    }
                    .padding(.horizontal)
                }

                List(filteredDeals) { deal in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading) {
                            Text(deal.itemName).font(.headline)
                            HStack(spacing: 6) {
                                if isPreferred(store: deal.store) {
                                    Image(systemName: "star.fill").foregroundStyle(.yellow)
                                }
                                Text("\(deal.store) • $\(deal.price, specifier: "%.2f")")
                            }
                            .font(.caption)
                            .foregroundStyle(.secondary)
                        }
                        Spacer()
                        Button("Add to List") {
                            let item = GroceryListItem(name: deal.itemName, category: deal.category, quantity: 1, unit: deal.unitSize ?? "unit", storeHint: deal.store, weekOf: Date().startOfWeek)
                            context.insert(item)
                            try? context.save()
                        }
                        .buttonStyle(.borderedProminent)
                    }
                }
                .overlay { if isLoading { ProgressView() } }
            }
            .navigationTitle("Deals")
            .task { await loadDeals() }
        }
    }

    var filteredDeals: [FlyerDeal] {
        var base = deals
        if selectedStore != "All" {
            base = base.filter { $0.store == selectedStore }
        }
        if preferredOnly, let p = profiles.first, !p.preferredStores.isEmpty {
            base = base.filter { p.preferredStores.contains($0.store) }
        }
        return base
    }

    private func loadDeals() async {
        isLoading = true
        defer { isLoading = false }
        let interval = DateInterval(start: .now.startOfWeek, end: .now.startOfWeek.addingTimeInterval(7*24*3600))
        do {
            var fetched = try await services.dealsService.fetchDeals(for: interval)
            fetched = DealNormalizer().normalizeDeals(fetched)
            deals = fetched
            // Default to preferred-only if the user has preferred stores
            if let p = profiles.first, !p.preferredStores.isEmpty {
                preferredOnly = true
            }
        } catch {
            deals = []
        }
    }

    private func isPreferred(store: String) -> Bool {
        guard let p = profiles.first else { return false }
        return p.preferredStores.contains(store)
    }
}

#Preview {
    DealsView().environment(AppServices())
}
