import Foundation

enum CutbackShared {
    static let appGroupIdentifier = "group.com.shansan.cutback.shared"
    static let persistedStateKey = "cutback.persisted.state"
    static let syncEnvelopeKey = "cutback.sync.envelope"
    static let widgetSnapshotKey = "cutback.widget.snapshot"
    static let widgetPremiumAccessKey = "cutback.widget.premium.access"
    static let widgetPendingRouteKey = "cutback.widget.pending.route"
    static let iCloudEnvelopeKey = "cutback.icloud.envelope"
    static let watchEnvelopeKey = "cutback.watch.envelope"
    static let watchSyncRequestKey = "cutback.watch.sync.request"
    static let syncDeviceIDKey = "cutback.sync.device.id"
    static let appGroupUpdateNotification = "group.com.shansan.cutback.shared.update"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

struct CutbackWidgetSnapshot: Codable {
    let userName: String
    let trackCigarettes: Bool
    let trackCoffee: Bool
    let cigaretteGoal: Int
    let coffeeGoal: Int
    let todayCigarettes: Int
    let todayCoffee: Int
    let updatedAt: Date
    let weekCigarettes: Int
    let weekCoffee: Int
    let lifetimeCigarettes: Int
    let lifetimeCoffee: Int
    let trackedDays: Int
    let cigarettePrice: Double
    let coffeePrice: Double
    let currencyCode: String

    init(
        userName: String,
        trackCigarettes: Bool,
        trackCoffee: Bool,
        cigaretteGoal: Int,
        coffeeGoal: Int,
        todayCigarettes: Int,
        todayCoffee: Int,
        updatedAt: Date,
        weekCigarettes: Int = 0,
        weekCoffee: Int = 0,
        lifetimeCigarettes: Int = 0,
        lifetimeCoffee: Int = 0,
        trackedDays: Int = 1,
        cigarettePrice: Double = 0,
        coffeePrice: Double = 0,
        currencyCode: String = "USD"
    ) {
        self.userName = userName
        self.trackCigarettes = trackCigarettes
        self.trackCoffee = trackCoffee
        self.cigaretteGoal = cigaretteGoal
        self.coffeeGoal = coffeeGoal
        self.todayCigarettes = todayCigarettes
        self.todayCoffee = todayCoffee
        self.updatedAt = updatedAt
        self.weekCigarettes = weekCigarettes
        self.weekCoffee = weekCoffee
        self.lifetimeCigarettes = lifetimeCigarettes
        self.lifetimeCoffee = lifetimeCoffee
        self.trackedDays = trackedDays
        self.cigarettePrice = cigarettePrice
        self.coffeePrice = coffeePrice
        self.currencyCode = currencyCode
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        userName = try container.decode(String.self, forKey: .userName)
        trackCigarettes = try container.decode(Bool.self, forKey: .trackCigarettes)
        trackCoffee = try container.decode(Bool.self, forKey: .trackCoffee)
        cigaretteGoal = try container.decode(Int.self, forKey: .cigaretteGoal)
        coffeeGoal = try container.decode(Int.self, forKey: .coffeeGoal)
        todayCigarettes = try container.decode(Int.self, forKey: .todayCigarettes)
        todayCoffee = try container.decode(Int.self, forKey: .todayCoffee)
        updatedAt = try container.decode(Date.self, forKey: .updatedAt)
        weekCigarettes = try container.decodeIfPresent(Int.self, forKey: .weekCigarettes) ?? 0
        weekCoffee = try container.decodeIfPresent(Int.self, forKey: .weekCoffee) ?? 0
        lifetimeCigarettes = try container.decodeIfPresent(Int.self, forKey: .lifetimeCigarettes) ?? 0
        lifetimeCoffee = try container.decodeIfPresent(Int.self, forKey: .lifetimeCoffee) ?? 0
        trackedDays = try container.decodeIfPresent(Int.self, forKey: .trackedDays) ?? 1
        cigarettePrice = try container.decodeIfPresent(Double.self, forKey: .cigarettePrice) ?? 0
        coffeePrice = try container.decodeIfPresent(Double.self, forKey: .coffeePrice) ?? 0
        currencyCode = try container.decodeIfPresent(String.self, forKey: .currencyCode) ?? "USD"
    }
}

struct CutbackSyncEnvelope: Codable {
    let revision: Date
    let sourceDeviceID: String
    let stateData: Data
}
