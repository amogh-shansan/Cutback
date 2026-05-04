import Combine
import Foundation
import RevenueCat
import WidgetKit

@MainActor
final class SubscriptionManager: ObservableObject {
    static let entitlementID = "Cutback Habits Pro"
    static let monthlyProductID = "subscription_monthly_1"
    static let yearlyProductID = "subscription_yearly_1"
    static let apiKey = "appl_IMYKYUTTNVqAiAQKbQRCisPfpDM"

    @Published private(set) var isPremium = false
    @Published private(set) var customerInfo: CustomerInfo?
    @Published private(set) var currentOffering: Offering?
    @Published private(set) var monthlyPackage: Package?
    @Published private(set) var yearlyPackage: Package?
    @Published private(set) var isLoading = false
    @Published private(set) var statusMessage: String?
    @Published private(set) var lastError: String?

    private var delegateHandler: DelegateHandler?
    private var hasConfigured = false

    static func configureRevenueCat() {
#if DEBUG
        Purchases.logLevel = .debug
#else
        Purchases.logLevel = .warn
#endif

        Purchases.configure(withAPIKey: Self.apiKey)
    }

    func configure() async {
        guard !hasConfigured else { return }
        hasConfigured = true

        let handler = DelegateHandler { [weak self] info in
            Task { @MainActor [weak self] in
                self?.apply(customerInfo: info)
            }
        }

        delegateHandler = handler
        Purchases.shared.delegate = handler

        await refreshSubscriptionStatus()
    }

    func refreshSubscriptionStatus() async {
        await refreshCustomerInfo()
        await refreshOfferings()
    }

    func refreshCustomerInfo() async {
        do {
            let info = try await Purchases.shared.customerInfo()
            apply(customerInfo: info)
            lastError = nil
        } catch {
            lastError = SubscriptionError.customerInfoUnavailable(error).errorDescription
        }
    }

    func refreshOfferings() async {
        do {
            let offerings = try await Purchases.shared.offerings()
            currentOffering = offerings.current
            monthlyPackage = package(matching: Self.monthlyProductID, in: offerings.current)
            yearlyPackage = package(matching: Self.yearlyProductID, in: offerings.current)
            logOfferingDetails(offerings)
            lastError = nil
        } catch {
            lastError = SubscriptionError.offeringsUnavailable(error).errorDescription
        }
    }

    func purchase(_ package: Package) async throws -> Bool {
        isLoading = true
        statusMessage = "Purchasing \(package.storeProduct.localizedTitle)…"
        defer { isLoading = false }

        let result = try await Purchases.shared.purchase(package: package)
        if result.userCancelled {
            statusMessage = "Purchase cancelled."
            return false
        }

        apply(customerInfo: result.customerInfo)
        lastError = nil
        statusMessage = isPremium
            ? "Cutback Habits Pro unlocked."
            : "Purchase completed, but the entitlement is not active yet."
        return isPremium
    }

    func restorePurchases() async throws -> Bool {
        isLoading = true
        statusMessage = "Restoring purchases…"
        defer { isLoading = false }

        let info = try await Purchases.shared.restorePurchases()
        apply(customerInfo: info)
        lastError = nil
        statusMessage = isPremium ? "Purchases restored." : "No active subscription was found."
        return isPremium
    }

    func packageForDisplay(identifier: String) -> Package? {
        guard let currentOffering else { return nil }
        return package(matching: identifier, in: currentOffering)
    }

    func handlePaywallCustomerInfo(_ customerInfo: CustomerInfo) {
        apply(customerInfo: customerInfo)
        lastError = nil
    }

    func setLastError(_ message: String?) {
        lastError = message
    }

    private func apply(customerInfo: CustomerInfo) {
        self.customerInfo = customerInfo

        let configuredEntitlementIsActive = customerInfo.entitlements[Self.entitlementID]?.isActive == true
        let hasAnyActiveEntitlement = !customerInfo.entitlements.active.isEmpty

        isPremium = configuredEntitlementIsActive || hasAnyActiveEntitlement
        syncPremiumWidgetAccess(isPremium)
        statusMessage = isPremium ? "Cutback Habits Pro is active." : "Free plan active."
    }

    private func syncPremiumWidgetAccess(_ isPremium: Bool) {
        let defaults = CutbackShared.sharedDefaults
        defaults.set(isPremium, forKey: CutbackShared.widgetPremiumAccessKey)
        defaults.synchronize()
        WidgetCenter.shared.reloadAllTimelines()
    }

    private func package(matching identifier: String, in offering: Offering?) -> Package? {
        guard let offering else { return nil }

        return offering.availablePackages.first { package in
            package.identifier == identifier || package.storeProduct.productIdentifier == identifier
        }
    }

    private func logOfferingDetails(_ offerings: Offerings) {
        guard let current = offerings.current else {
            print("No current offering")
            return
        }

        print("CURRENT OFFERING:", current.identifier)

        for package in current.availablePackages {
            print("PACKAGE:", package.identifier)
            print("PRODUCT ID:", package.storeProduct.productIdentifier)
            print("LOCALIZED PRICE:", package.storeProduct.localizedPriceString)
            print("PRICE DECIMAL:", package.storeProduct.price)
            print("SUBSCRIPTION PERIOD:", package.storeProduct.subscriptionPeriod?.debugDescription ?? "none")
        }
    }
}

private final class DelegateHandler: NSObject, PurchasesDelegate {
    let onUpdate: (CustomerInfo) -> Void

    init(onUpdate: @escaping (CustomerInfo) -> Void) {
        self.onUpdate = onUpdate
    }

    func purchases(_ purchases: Purchases, receivedUpdated customerInfo: CustomerInfo) {
        onUpdate(customerInfo)
    }
}

private enum SubscriptionError: LocalizedError {
    case customerInfoUnavailable(Error)
    case offeringsUnavailable(Error)

    var errorDescription: String? {
        switch self {
        case .customerInfoUnavailable(let error):
            return "Unable to refresh subscription status: \(error.localizedDescription)"
        case .offeringsUnavailable(let error):
            return "Unable to load subscription products: \(error.localizedDescription)"
        }
    }
}
