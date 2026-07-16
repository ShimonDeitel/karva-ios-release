import Foundation
import StoreKit
import Observation

@MainActor
@Observable
final class ProStore {
    static let productID = "com.deitel.hairpin.pro.monthly"

    private(set) var isPro = false
    private(set) var product: Product?
    private(set) var purchaseInFlight = false

    /// UI-test-only override so Pro-gated screens can be exercised without
    /// driving the real StoreKit purchase sheet. Never true outside that launch argument.
    private let forcedForTesting = CommandLine.arguments.contains("-forcePro")

    private var updatesTask: Task<Void, Never>?

    func startListening() {
        guard updatesTask == nil else { return }
        updatesTask = Task { [weak self] in
            for await update in Transaction.updates {
                if case .verified(let transaction) = update {
                    await transaction.finish()
                }
                await self?.refreshEntitlement()
            }
        }
    }

    func load() async {
        product = try? await Product.products(for: [Self.productID]).first
        await refreshEntitlement()
    }

    func refreshEntitlement() async {
        var entitled = forcedForTesting
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result,
               transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                entitled = true
            }
        }
        isPro = entitled
    }

    /// Returns true when the purchase succeeded.
    @discardableResult
    func purchase() async -> Bool {
        guard let product, !purchaseInFlight else { return false }
        purchaseInFlight = true
        defer { purchaseInFlight = false }
        guard let result = try? await product.purchase() else { return false }
        switch result {
        case .success(let verification):
            if case .verified(let transaction) = verification {
                await transaction.finish()
                await refreshEntitlement()
                return true
            }
            return false
        case .userCancelled, .pending:
            return false
        @unknown default:
            return false
        }
    }

    func restore() async {
        try? await AppStore.sync()
        await refreshEntitlement()
    }
}
