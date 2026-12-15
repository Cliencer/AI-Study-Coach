// SPDX-License-Identifier: AGPL-3.0-only
import Combine
import Foundation
import StoreKit

@MainActor
final class Purchases: ObservableObject {
    @Published private(set) var access = Entitlement()
    @Published private(set) var products: [Offer: Product] = [:]
    @Published private(set) var busy = false
    @Published private(set) var ready = false
    @Published var message: String?
    private var listener: Task<Void, Never>?
    private var expiryTask: Task<Void, Never>?
    private var generation = 0

    func start() async {
        guard listener == nil else { return }
        listener = Task { [weak self] in
            for await event in Transaction.updates {
                guard let self, !Task.isCancelled else { return }
                await self.process(event)
            }
        }
        await refresh()
        for await event in Transaction.unfinished { await process(event) }
    }

    func refresh() async {
        generation += 1
        let current = generation
        var found = Entitlement()
        for await event in Transaction.currentEntitlements {
            guard case .verified(let item) = event, Offer(rawValue: item.productID) != nil else { continue }
            var expiry = item.expirationDate
            if item.productID == Offer.monthly.rawValue, (expiry ?? .distantPast) <= Date(),
                let status = await item.subscriptionStatus, status.state == .inGracePeriod,
                case .verified(let renewal) = status.renewalInfo,
                case .verified(let active) = status.transaction, active.id == item.id
            {
                expiry = renewal.gracePeriodExpirationDate
            }
            found.accept(
                productID: item.productID, verified: true, revoked: item.revocationDate != nil,
                upgraded: item.isUpgraded, until: expiry)
        }
        guard current == generation else { return }
        access = found
        ready = true
        expiryTask?.cancel()
        if let end = found.expiry, end > Date() {
            expiryTask = Task { [weak self] in
                do { try await Task.sleep(for: .seconds(max(1, end.timeIntervalSinceNow + 1))) } catch { return }
                await self?.refresh()
            }
        }
    }

    private func process(_ event: VerificationResult<Transaction>) async {
        guard case .verified(let item) = event else {
            message = "unverified"
            return
        }
        guard Offer(rawValue: item.productID) != nil else { return }
        await refresh()
        await item.finish()
    }

    func load() async {
        guard !busy else { return }
        busy = true
        message = nil
        defer { busy = false }
        await refresh()
        do {
            var catalog: [Offer: Product] = [:]
            for item in try await Product.products(for: Offer.allCases.map(\.rawValue)) {
                guard let offer = Offer(rawValue: item.id) else { continue }
                switch offer {
                case .lifetime: guard item.type == .nonConsumable else { continue }
                case .monthly:
                    guard item.type == .autoRenewable, let period = item.subscription?.subscriptionPeriod,
                        period.unit == .month, period.value == 1
                    else { continue }
                }
                catalog[offer] = item
            }
            products = catalog
            if products.count < Offer.allCases.count { message = "noProducts" }
        } catch { message = "noProducts" }
    }

    func buy(_ offer: Offer) async {
        guard let product = products[offer], ready, !busy else { return }
        busy = true
        message = nil
        defer { busy = false }
        await refresh()
        guard !access.active(at: Date()) else { return }
        do {
            switch try await product.purchase() {
            case .success(let result): await process(result)
            case .pending: message = "pending"
            case .userCancelled: break
            @unknown default: message = "storeError"
            }
        } catch { message = "storeError" }
    }

    func restore() async {
        guard !busy else { return }
        busy = true
        message = nil
        defer { busy = false }
        do {
            try await AppStore.sync()
            await refresh()
            message = access.active(at: Date()) ? "restored" : "nothing"
        } catch { message = "storeError" }
    }
}
