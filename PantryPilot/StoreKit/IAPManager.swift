import Foundation
import StoreKit

final class IAPManager: NSObject, ObservableObject, SubscriptionService {
    static let shared = IAPManager()
    @Published private(set) var isEntitled: Bool = false
    @Published var products: [Product] = []

    private override init() { super.init() }

    func refreshProducts() async {
        do {
            let ids: Set<String> = ["pantrypilot.monthly", "pantrypilot.annual"]
            let products = try await Product.products(for: Array(ids))
            await MainActor.run { self.products = products }
        } catch {
            await MainActor.run { self.products = [] }
        }
    }

    func purchase(_ product: Product) async {
        do {
            let result = try await product.purchase()
            switch result {
            case .success: await updateEntitlement()
            default: break
            }
        } catch { }
    }

    func updateEntitlement() async {
        // In a real app, check transactions/entitlements; here we toggle for demo/testing
        await MainActor.run { self.isEntitled = true }
    }
}

