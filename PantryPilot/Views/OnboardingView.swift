import SwiftUI
import SwiftData

struct OnboardingView: View {
    @Environment(\.modelContext) private var context
    @Binding var hasOnboarded: Bool

    @State private var step: Int = 0

    // Local draft state
    @State private var name: String = ""
    @State private var allergens: Set<String> = []
    @State private var dietTags: Set<String> = []
    @State private var disliked: String = ""
    @State private var dislikedList: [String] = []
    @State private var likedCuisines: Set<String> = []
    @State private var kcal: Double = 2200
    @State private var protein: Double = 120
    @State private var carbs: Double = 220
    @State private var fat: Double = 70
    @State private var household: Double = 2
    @State private var budget: Double = 3
    @State private var allowEmail = false
    @State private var preferredStores: Set<String> = []

    private let allergenOptions = ["dairy","peanut","tree-nut","coconut","egg","soy","gluten","fish","shellfish"]
    private let dietOptions = ["vegetarian","vegan","kosher","halal"]
    private let cuisineOptions = ["american","mexican","asian","italian","indian","mediterranean"]
    private var storeOptions: [String] { SampleDataLoader.shared.stores }

    var body: some View {
        NavigationStack {
            VStack {
                ProgressView(value: Double(step+1), total: 5)
                    .padding(.horizontal)
                TabView(selection: $step) {
                    stepIntro.tag(0)
                    stepAllergens.tag(1)
                    stepMacros.tag(2)
                    stepCuisines.tag(3)
                    stepHousehold.tag(4)
                }
                .tabViewStyle(.page(indexDisplayMode: .never))
                .animation(.easeInOut, value: step)

                HStack {
                    if step > 0 {
                        Button("Back") { withAnimation { step -= 1 } }
                    }
                    Spacer()
                    Button(step == 4 ? "Finish" : "Next") {
                        if step < 4 { withAnimation { step += 1 } }
                        else { saveAndFinish() }
                    }
                    .buttonStyle(.borderedProminent)
                }
                .padding()
            }
            .navigationTitle("Welcome")
        }
    }

    // MARK: Steps

    private var stepIntro: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Let’s personalize PantryPilot")
                .font(.title).bold()
            Text("We’ll use your preferences, allergies, and favorite stores to plan weekly meals and save on groceries.")
                .foregroundStyle(.secondary)
            TextField("Your name (optional)", text: $name)
                .textFieldStyle(.roundedBorder)
            VStack(alignment: .leading) {
                Text("Dietary pattern")
                FlexibleChips(options: dietOptions, selection: $dietTags)
            }
            Toggle("Enable email-based flyers in the future (stub)", isOn: $allowEmail)
            Spacer()
        }
        .padding()
    }

    private var stepAllergens: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Allergies & dislikes").font(.title2).bold()
            Text("Hard-block allergens and optionally list ingredients you avoid.")
                .foregroundStyle(.secondary)
            FlexibleChips(options: allergenOptions, selection: $allergens)
            HStack {
                TextField("Add disliked ingredient", text: $disliked)
                Button("Add") {
                    let trimmed = disliked.trimmingCharacters(in: .whitespaces)
                    guard !trimmed.isEmpty else { return }
                    dislikedList.append(trimmed)
                    disliked = ""
                }
            }
            ScrollView(.horizontal) {
                HStack { ForEach(dislikedList, id: \.self) { Chip(text: $0) } }
            }
            Spacer()
        }
        .padding()
    }

    private var stepMacros: some View {
        Form {
            Section("Calorie target") {
                Slider(value: $kcal, in: 1200...3500, step: 50) { Text("Calories") } minimumValueLabel: { Text("1200") } maximumValueLabel: { Text("3500") }
                Text("\(Int(kcal)) kcal/day")
            }
            Section("Macros (grams/day)") {
                LabeledContent("Protein") { Stepper("\(Int(protein)) g", value: $protein, in: 0...300) }
                LabeledContent("Carbs") { Stepper("\(Int(carbs)) g", value: $carbs, in: 0...500) }
                LabeledContent("Fat") { Stepper("\(Int(fat)) g", value: $fat, in: 0...200) }
            }
        }
    }

    private var stepCuisines: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Cuisine likes")
                .font(.title2).bold()
            Text("Pick cuisines you enjoy. We’ll prioritize variety while matching deals.")
                .foregroundStyle(.secondary)
            FlexibleChips(options: cuisineOptions, selection: $likedCuisines)
            Spacer()
        }
        .padding()
    }

    private var stepHousehold: some View {
        Form {
            Section("Household & Budget") {
                Stepper("Household size: \(Int(household))", value: $household, in: 1...10)
                Stepper("Budget sensitivity: \(Int(budget))", value: $budget, in: 1...5)
            }
            Section("Preferred stores") {
                MultiSelectList(options: storeOptions, selection: $preferredStores)
            }
        }
    }

    // MARK: Actions

    private func saveAndFinish() {
        let profile = SampleDataLoader.shared.ensureProfile(context: context)!
        profile.name = name.isEmpty ? profile.name : name
        profile.allergens = Array(allergens)
        profile.dietTags = Array(dietTags)
        profile.dislikedIngredients = dislikedList
        profile.likedCuisines = Array(likedCuisines)
        profile.kcalTarget = Int(kcal)
        profile.macroProteinG = Int(protein)
        profile.macroCarbG = Int(carbs)
        profile.macroFatG = Int(fat)
        profile.householdSize = Int(household)
        profile.budgetSensitivity = Int(budget)
        profile.allowEmailDeals = allowEmail
        profile.preferredStores = Array(preferredStores)
        profile.updatedAt = .now
        try? context.save()
        hasOnboarded = true
    }
}

// MARK: - Reusable chips and multi-select

struct FlexibleChips: View {
    let options: [String]
    @Binding var selection: Set<String>
    var body: some View {
        FlowLayout(spacing: 8) {
            ForEach(options, id: \.self) { opt in
                let isOn = selection.contains(opt)
                Text(opt)
                    .padding(.vertical, 6).padding(.horizontal, 10)
                    .background(isOn ? Color.accentColor.opacity(0.2) : Color.gray.opacity(0.15))
                    .clipShape(Capsule())
                    .onTapGesture { if isOn { selection.remove(opt) } else { selection.insert(opt) } }
            }
        }
    }
}

struct Chip: View { let text: String; var body: some View { Text(text).padding(6).background(Color.gray.opacity(0.15)).clipShape(Capsule()) } }

struct MultiSelectList: View {
    let options: [String]
    @Binding var selection: Set<String>
    var body: some View {
        List(options, id: \.self) { opt in
            HStack {
                Text(opt)
                Spacer()
                Image(systemName: selection.contains(opt) ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(selection.contains(opt) ? .accentColor : .secondary)
            }
            .contentShape(Rectangle())
            .onTapGesture { if selection.contains(opt) { selection.remove(opt) } else { selection.insert(opt) } }
        }
        .frame(minHeight: 200)
    }
}

// Simple flow layout for chips
struct FlowLayout<Content: View>: View {
    let spacing: CGFloat
    let content: () -> Content
    init(spacing: CGFloat = 8, @ViewBuilder content: @escaping () -> Content) {
        self.spacing = spacing
        self.content = content
    }
    var body: some View {
        _FlowLayout(spacing: spacing, content: content)
    }
}

private struct _FlowLayout<Content: View>: Layout {
    let spacing: CGFloat
    let content: () -> Content
    init(spacing: CGFloat, @ViewBuilder content: @escaping () -> Content) { self.spacing = spacing; self.content = content }
    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let width = proposal.width ?? 300
        var x: CGFloat = 0, y: CGFloat = 0, rowHeight: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > width { x = 0; y += rowHeight + spacing; rowHeight = 0 }
            rowHeight = max(rowHeight, size.height)
            x += size.width + spacing
        }
        return CGSize(width: width, height: y + rowHeight)
    }
    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX, y = bounds.minY, rowHeight: CGFloat = 0
        for s in subviews {
            let size = s.sizeThatFits(.unspecified)
            if x + size.width > bounds.maxX { x = bounds.minX; y += rowHeight + spacing; rowHeight = 0 }
            s.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(width: size.width, height: size.height))
            x += size.width + spacing
            rowHeight = max(rowHeight, size.height)
        }
    }
}

#Preview {
    OnboardingView(hasOnboarded: .constant(false))
}
