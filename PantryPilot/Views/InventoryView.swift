import SwiftUI
import SwiftData

struct InventoryView: View {
    @Environment(\.modelContext) private var context
    @Query(sort: \InventoryItem.name) private var items: [InventoryItem]
    @State private var selected: StorageLocation = .pantry
    @State private var showingAdd = false

    var body: some View {
        VStack {
            Picker("Location", selection: $selected) {
                ForEach(StorageLocation.allCases, id: \.self) { loc in
                    Text(loc.rawValue.capitalized).tag(loc)
                }
            }
            .pickerStyle(.segmented)
            .padding(.horizontal)

            List {
                ForEach(items.filter { $0.location == selected }) { item in
                    HStack {
                        VStack(alignment: .leading) {
                            Text(item.name.capitalized)
                            Text("\(item.quantity, specifier: "%.1f") \(item.unit) • \(item.category)")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                        if item.quantity <= item.lowStockThreshold {
                            Text("Low")
                                .font(.caption2)
                                .padding(4)
                                .background(.orange.opacity(0.2))
                                .clipShape(Capsule())
                        }
                    }
                }
            }
        }
        .navigationTitle("Inventory")
        .toolbar {
            ToolbarItem(placement: .navigationBarTrailing) {
                Button(action: { showingAdd = true }) { Image(systemName: "plus") }
            }
        }
        .sheet(isPresented: $showingAdd) {
            AddInventoryItemView(selectedLocation: selected)
        }
    }
}

struct AddInventoryItemView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context

    @State var name: String = ""
    @State var category: String = "staples"
    @State var location: StorageLocation
    @State var quantity: Double = 1
    @State var unit: String = "unit"
    @State var threshold: Double = 1

    init(selectedLocation: StorageLocation) {
        _location = State(initialValue: selectedLocation)
    }

    var body: some View {
        NavigationStack {
            Form {
                TextField("Name", text: $name)
                TextField("Category", text: $category)
                Picker("Location", selection: $location) {
                    ForEach(StorageLocation.allCases, id: \.self) { Text($0.rawValue.capitalized).tag($0) }
                }
                HStack { Text("Quantity"); Spacer(); TextField("Qty", value: $quantity, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
                TextField("Unit", text: $unit)
                HStack { Text("Low Stock Threshold"); Spacer(); TextField("Threshold", value: $threshold, format: .number).keyboardType(.decimalPad).multilineTextAlignment(.trailing) }
            }
            .navigationTitle("Add Item")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("Cancel", action: { dismiss() }) }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        let item = InventoryItem(name: name, category: category, location: location, quantity: quantity, unit: unit, lowStockThreshold: threshold)
                        context.insert(item)
                        try? context.save()
                        dismiss()
                    }.disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

#Preview {
    NavigationStack { InventoryView() }
}

