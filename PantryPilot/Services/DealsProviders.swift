import Foundation
import SwiftData

// MARK: - Provider Selection

enum DealsProvider: String, CaseIterable, Identifiable {
    case mock, email, flipp, kroger
    var id: String { rawValue }
    var title: String {
        switch self { case .mock: return "Mock JSON"; case .email: return "Email (Stub)"; case .flipp: return "Flipp (Stub)"; case .kroger: return "Kroger (Stub)" }
    }
}

final class DealsProviderManager {
    static let shared = DealsProviderManager()
    private init() {}
    private let key = "dealsProvider"
    var selected: DealsProvider {
        get { DealsProvider(rawValue: UserDefaults.standard.string(forKey: key) ?? "mock") ?? .mock }
        set { UserDefaults.standard.set(newValue.rawValue, forKey: key) }
    }
}

extension AppServices {
    func setDealsProvider(_ provider: DealsProvider) {
        DealsProviderManager.shared.selected = provider
        switch provider {
        case .mock: self.dealsService = MockDealsService()
        case .email: self.dealsService = EmailDealsService()
        case .flipp: self.dealsService = FlippDealsService()
        case .kroger: self.dealsService = KrogerDealsService()
        }
    }
}

// MARK: - Normalization

struct DealNormalizer {
    private let synonyms: [String: String]
    init() {
        self.synonyms = DealNormalizer.loadSynonyms()
    }

    static func loadSynonyms() -> [String: String] {
        struct Syns: Codable { let synonyms: [String: String] }
        if let url = Bundle.main.url(forResource: "synonyms", withExtension: "json"),
           let data = try? Data(contentsOf: url),
           let decoded = try? JSONDecoder().decode(Syns.self, from: data) {
            return decoded.synonyms
        }
        // Fallback defaults
        return [
            "garbanzo": "chickpea",
            "chick peas": "chickpea",
            "bell pepper": "pepper",
            "ground turkey": "turkey",
            "ground beef": "beef",
            "greek yogurt": "yogurt",
            "brown rice": "rice"
        ]
    }

    func normalizeName(_ name: String) -> String {
        let lower = name.lowercased()
        if let mapped = synonyms[lower] { return mapped }
        if lower.hasSuffix("es") { return String(lower.dropLast(2)) }
        if lower.hasSuffix("s") { return String(lower.dropLast()) }
        return lower
    }

    func mapCategory(_ name: String, existing: String) -> String {
        let n = name.lowercased()
        if ["lettuce","tomato","onion","broccoli","spinach","cucumber","pepper"].contains(n) { return "produce" }
        if ["chicken","beef","turkey","salmon","tofu"].contains(n) { return "proteins" }
        if ["rice","pasta","oats","quinoa"].contains(n) { return "grains" }
        return existing
    }

    func normalizeDeals(_ deals: [FlyerDeal]) -> [FlyerDeal] {
        deals.map { d in
            let normName = normalizeName(d.itemName)
            d.itemName = normName
            d.category = mapCategory(normName, existing: d.category)
            return d
        }
    }
}

// MARK: - Flipp Stub

final class FlippDealsService: DealsService {
    func fetchDeals(for week: DateInterval) async throws -> [FlyerDeal] {
        // TODO: Integrate Flipp partner API. For now reuse mock data and tag store names.
        let deals = try await MockDealsService().fetchDeals(for: week)
        return deals.map { d in d }
    }
}

// MARK: - Kroger Stub

final class KrogerDealsService: DealsService {
    func fetchDeals(for week: DateInterval) async throws -> [FlyerDeal] {
        // TODO: OAuth 2.0 + promotions endpoint. For now, return mock data with store set to "Kroger" for demo.
        let formatter = ISO8601DateFormatter()
        let start = formatter.string(from: week.start)
        _ = start // suppress unused in stub
        let base = try await MockDealsService().fetchDeals(for: week)
        return base.map { d in
            d.store = "Kroger"
            return d
        }
    }
}

