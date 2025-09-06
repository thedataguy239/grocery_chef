import SwiftUI
import SwiftData

struct AccountView: View {
    @Environment(\.modelContext) private var context
    @Environment(AppServices.self) private var services
    @Query private var profiles: [UserProfile]
    @AppStorage("hasOnboarded") private var hasOnboarded: Bool = true

    @State private var allowEmailDeals = false
    @State private var showingOnboarding = false
    @State private var newDisliked: String = ""

    var body: some View {
        NavigationStack {
            Form {
                Section("Profile") {
                    let profile = ensureProfile()
                    TextField("Name", text: Binding(
                        get: { profile.name ?? "" },
                        set: { profile.name = $0; try? context.save() }
                    ))
                    Stepper("Household: \(profile.householdSize)", value: Binding(get: { profile.householdSize }, set: { profile.householdSize = $0; try? context.save() }), in: 1...10)
                    Toggle("Allow Email Deals (stub)", isOn: Binding(get: { profile.allowEmailDeals }, set: { profile.allowEmailDeals = $0; try? context.save() }))
                }
                Section("Nutrition") {
                    ProfileMacroEditor()
                }
                Section("Allergens") { AllergenEditor() }
                Section("Subscription") {
                    HStack { Text("Entitled"); Spacer(); Image(systemName: services.subscriptionService.isEntitled ? "checkmark.seal.fill" : "xmark.seal").foregroundStyle(services.subscriptionService.isEntitled ? .green : .red) }
                    NavigationLink("Manage Subscription") { PaywallView() }
                }
                Section("Deals Provider") {
                    Picker("Provider", selection: Binding(
                        get: { DealsProviderManager.shared.selected },
                        set: { services.setDealsProvider($0) }
                    )) {
                        ForEach(DealsProvider.allCases) { p in
                            Text(p.title).tag(p)
                        }
                    }
                }
                Section("Data") {
                    Button("Reset Seed Data") { SampleDataLoader.resetAndSeed(context: context) }
                    Button("Re-run Onboarding") { showingOnboarding = true }
                }
                Section("Email Flyers") {
                    NavigationLink("Connect Email (Stub)") { EmailDealsStubView() }
                }
                Section("Disliked Ingredients") { DislikedEditor(newDisliked: $newDisliked) }
                Section("Cuisines") { CuisineEditor() }
                Section("Preferred Stores") { PreferredStoresEditor() }
            }
            .navigationTitle("Account")
        }
        .sheet(isPresented: $showingOnboarding) {
            OnboardingView(hasOnboarded: $hasOnboarded)
        }
    }

    private func ensureProfile() -> UserProfile {
        if let p = profiles.first { return p }
        return SampleDataLoader.shared.ensureProfile(context: context)!
    }
}

struct ProfileMacroEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    var body: some View {
        let p = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context)!
        VStack(alignment: .leading) {
            Stepper("Calories: \(p.kcalTarget)", value: Binding(get: { p.kcalTarget }, set: { p.kcalTarget = $0; try? context.save() }), in: 1200...3500)
            Stepper("Protein (g): \(p.macroProteinG)", value: Binding(get: { p.macroProteinG }, set: { p.macroProteinG = $0; try? context.save() }), in: 0...300)
            Stepper("Carbs (g): \(p.macroCarbG)", value: Binding(get: { p.macroCarbG }, set: { p.macroCarbG = $0; try? context.save() }), in: 0...500)
            Stepper("Fat (g): \(p.macroFatG)", value: Binding(get: { p.macroFatG }, set: { p.macroFatG = $0; try? context.save() }), in: 0...200)
        }
    }
}

struct AllergenEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @State private var newAllergen: String = ""
    var body: some View {
        let p = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context)!
        VStack(alignment: .leading) {
            HStack {
                TextField("Add allergen (e.g., dairy)", text: $newAllergen)
                Button("Add") {
                    let val = newAllergen.trimmingCharacters(in: .whitespaces)
                    guard !val.isEmpty else { return }
                    p.allergens.append(val)
                    try? context.save()
                    newAllergen = ""
                }
            }
            ScrollView(.horizontal) {
                HStack {
                    ForEach(Array(p.allergens.enumerated()), id: \.element) { idx, a in
                        HStack {
                            Text(a)
                            Image(systemName: "xmark.circle.fill").onTapGesture {
                                p.allergens.remove(at: idx)
                                try? context.save()
                            }
                        }
                        .padding(6)
                        .background(.gray.opacity(0.15))
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }
}

struct DislikedEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @Binding var newDisliked: String
    var body: some View {
        let p = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context)!
        VStack(alignment: .leading) {
            HStack {
                TextField("Add disliked ingredient", text: $newDisliked)
                Button("Add") {
                    let val = newDisliked.trimmingCharacters(in: .whitespaces)
                    guard !val.isEmpty else { return }
                    p.dislikedIngredients.append(val)
                    try? context.save()
                    newDisliked = ""
                }
            }
            ScrollView(.horizontal) {
                HStack {
                    ForEach(Array(p.dislikedIngredients.enumerated()), id: \.element) { idx, a in
                        HStack {
                            Text(a)
                            Image(systemName: "xmark.circle.fill").onTapGesture {
                                p.dislikedIngredients.remove(at: idx)
                                try? context.save()
                            }
                        }
                        .padding(6)
                        .background(.gray.opacity(0.15))
                        .clipShape(Capsule())
                    }
                }
            }
        }
    }
}

struct CuisineEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    private let cuisineOptions = ["american","mexican","asian","italian","indian","mediterranean"]
    var body: some View {
        let p = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context)!
        FlexibleChips(options: cuisineOptions, selection: Binding(get: { Set(p.likedCuisines) }, set: { p.likedCuisines = Array($0); try? context.save() }))
            .padding(.vertical, 4)
    }
}

struct PreferredStoresEditor: View {
    @Environment(\.modelContext) private var context
    @Query private var profiles: [UserProfile]
    @State private var newStore: String = ""
    private var commonStores: [String] { SampleDataLoader.shared.stores }
    var body: some View {
        let p = profiles.first ?? SampleDataLoader.shared.ensureProfile(context: context)!
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                TextField("Add store", text: $newStore)
                Button("Add") {
                    let s = newStore.trimmingCharacters(in: .whitespaces)
                    guard !s.isEmpty else { return }
                    if !p.preferredStores.contains(s) { p.preferredStores.append(s); try? context.save() }
                    newStore = ""
                }
            }
            FlexibleChips(options: Array(Set(commonStores + p.preferredStores)).sorted(), selection: Binding(
                get: { Set(p.preferredStores) },
                set: { p.preferredStores = Array($0); try? context.save() }
            ))
        }
        .padding(.vertical, 4)
    }
}

struct PaywallView: View {
    @Environment(AppServices.self) private var services
    var body: some View {
        VStack(spacing: 16) {
            Text("PantryPilot Plus").font(.largeTitle).bold()
            Text("Unlimited AI plans, advanced filters, and email flyer parsing.").multilineTextAlignment(.center)
            Button("Start 7-day free trial") { Task { await services.subscriptionService.refreshProducts() } }
                .buttonStyle(.borderedProminent)
            Text("Monthly and annual options available.").font(.footnote).foregroundStyle(.secondary)
            Divider().padding(.vertical, 8)
            AIRankerSettings()
            Spacer()
        }
        .padding()
        .navigationTitle("Subscription")
    }
}

struct AIRankerSettings: View {
    @Environment(AppServices.self) private var services
    @State private var endpoint: String = UserDefaults.standard.string(forKey: "aiRankerEndpoint") ?? ""
    @State private var selected: AIRanker = AIRankerManager.shared.selected
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("AI Ranker").font(.headline)
            Picker("Ranker", selection: $selected) {
                Text("Mock").tag(AIRanker.mock)
                Text("Remote").tag(AIRanker.remote)
            }
            .pickerStyle(.segmented)
            .onChange(of: selected) { _, newValue in
                services.setAIRanker(newValue)
            }
            if selected == .remote {
                TextField("Endpoint URL", text: $endpoint)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                Button("Save Endpoint") {
                    UserDefaults.standard.set(endpoint, forKey: "aiRankerEndpoint")
                }
            }
        }
    }
}

struct EmailDealsStubView: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Connect Email for Flyers")
                .font(.title2).bold()
            Text("TODO: Add Gmail/IMAP OAuth and parse weekly flyers. For now, we use mock data from local JSON.")
            Spacer()
        }
        .padding()
        .navigationTitle("Email Flyers")
    }
}

#Preview {
    NavigationStack { AccountView() }.environment(AppServices())
}
