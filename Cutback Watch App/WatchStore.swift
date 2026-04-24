import Combine
import Foundation
import SwiftUI
import WidgetKit
import WatchConnectivity

enum WatchShared {
    static let appGroupIdentifier = "group.com.shansan.cutback.shared"
    static let localEnvelopeKey = "cutback.sync.envelope"
    static let widgetSnapshotKey = "cutback.watch.widget.snapshot"
    static let watchEnvelopeKey = "cutback.watch.envelope"
    static let watchSyncRequestKey = "cutback.watch.sync.request"
    static let syncDeviceIDKey = "cutback.watch.sync.device.id"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

enum WatchHabitKind: String, CaseIterable, Identifiable {
    case cigarettes
    case coffee

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cigarettes:
            return "Cigarettes"
        case .coffee:
            return "Coffee"
        }
    }

    var shortTitle: String {
        switch self {
        case .cigarettes:
            return "Cigs"
        case .coffee:
            return "Coffee"
        }
    }

    var iconName: String {
        switch self {
        case .cigarettes:
            return "smoke.fill"
        case .coffee:
            return "cup.and.saucer.fill"
        }
    }
}

enum WatchTrendSelection: String, CaseIterable, Identifiable {
    case cigarettes
    case coffee
    case total

    var id: String { rawValue }

    var title: String {
        switch self {
        case .cigarettes:
            return "Cigs"
        case .coffee:
            return "Coffee"
        case .total:
            return "Total"
        }
    }
}

struct WatchSyncEnvelope: Codable {
    let revision: Date
    let sourceDeviceID: String
    let stateData: Data
}

struct WatchArchivedDay: Codable {
    let date: Date
    let coffee: Int
    let cigarettes: Int
}

struct WatchPersistedState: Codable {
    var hasCompletedOnboarding: Bool
    var userName: String
    var trackCigarettes: Bool
    var trackCoffee: Bool
    var cigaretteGoal: Int
    var coffeeGoal: Int
    var todayCigarettes: Int
    var todayCoffee: Int
    var lifetimeCigarettes: Int
    var lifetimeCoffee: Int
    var trackingStartedAt: Date
    var lastEntryDate: Date
    var archivedDays: [WatchArchivedDay]
    var cigaretteMindfulness: Bool
    var coffeeMindfulness: Bool
    var cigaretteBreatheDuration: Int
    var coffeeSipDuration: Int

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        hasCompletedOnboarding = try container.decode(Bool.self, forKey: .hasCompletedOnboarding)
        userName = try container.decode(String.self, forKey: .userName)
        trackCigarettes = try container.decode(Bool.self, forKey: .trackCigarettes)
        trackCoffee = try container.decode(Bool.self, forKey: .trackCoffee)
        cigaretteGoal = try container.decode(Int.self, forKey: .cigaretteGoal)
        coffeeGoal = try container.decode(Int.self, forKey: .coffeeGoal)
        todayCigarettes = try container.decode(Int.self, forKey: .todayCigarettes)
        todayCoffee = try container.decode(Int.self, forKey: .todayCoffee)
        lifetimeCigarettes = try container.decodeIfPresent(Int.self, forKey: .lifetimeCigarettes) ?? todayCigarettes
        lifetimeCoffee = try container.decodeIfPresent(Int.self, forKey: .lifetimeCoffee) ?? todayCoffee
        trackingStartedAt = try container.decode(Date.self, forKey: .trackingStartedAt)
        lastEntryDate = try container.decode(Date.self, forKey: .lastEntryDate)
        archivedDays = try container.decode([WatchArchivedDay].self, forKey: .archivedDays)
        cigaretteMindfulness = try container.decodeIfPresent(Bool.self, forKey: .cigaretteMindfulness) ?? true
        coffeeMindfulness = try container.decodeIfPresent(Bool.self, forKey: .coffeeMindfulness) ?? true
        cigaretteBreatheDuration = try container.decodeIfPresent(Int.self, forKey: .cigaretteBreatheDuration) ?? 60
        coffeeSipDuration = try container.decodeIfPresent(Int.self, forKey: .coffeeSipDuration) ?? 20
    }

    init(
        hasCompletedOnboarding: Bool,
        userName: String,
        trackCigarettes: Bool,
        trackCoffee: Bool,
        cigaretteGoal: Int,
        coffeeGoal: Int,
        todayCigarettes: Int,
        todayCoffee: Int,
        lifetimeCigarettes: Int,
        lifetimeCoffee: Int,
        trackingStartedAt: Date,
        lastEntryDate: Date,
        archivedDays: [WatchArchivedDay],
        cigaretteMindfulness: Bool = true,
        coffeeMindfulness: Bool = true,
        cigaretteBreatheDuration: Int = 60,
        coffeeSipDuration: Int = 20
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.userName = userName
        self.trackCigarettes = trackCigarettes
        self.trackCoffee = trackCoffee
        self.cigaretteGoal = cigaretteGoal
        self.coffeeGoal = coffeeGoal
        self.todayCigarettes = todayCigarettes
        self.todayCoffee = todayCoffee
        self.lifetimeCigarettes = lifetimeCigarettes
        self.lifetimeCoffee = lifetimeCoffee
        self.trackingStartedAt = trackingStartedAt
        self.lastEntryDate = lastEntryDate
        self.archivedDays = archivedDays
        self.cigaretteMindfulness = cigaretteMindfulness
        self.coffeeMindfulness = coffeeMindfulness
        self.cigaretteBreatheDuration = cigaretteBreatheDuration
        self.coffeeSipDuration = coffeeSipDuration
    }

    static var defaultState: WatchPersistedState {
        let today = Calendar.current.startOfDay(for: Date())
        return WatchPersistedState(
            hasCompletedOnboarding: false,
            userName: "Guest",
            trackCigarettes: true,
            trackCoffee: true,
            cigaretteGoal: 5,
            coffeeGoal: 3,
            todayCigarettes: 0,
            todayCoffee: 0,
            lifetimeCigarettes: 0,
            lifetimeCoffee: 0,
            trackingStartedAt: today,
            lastEntryDate: today,
            archivedDays: []
        )
    }
}

struct WatchDayRecord: Identifiable {
    let id = UUID()
    let date: Date
    let shortName: String
    let coffee: Int
    let cigarettes: Int

    var total: Int {
        coffee + cigarettes
    }

    init(date: Date, coffee: Int, cigarettes: Int) {
        self.date = date
        self.shortName = date.formatted(.dateTime.weekday(.abbreviated))
        self.coffee = coffee
        self.cigarettes = cigarettes
    }
}

struct WatchWidgetSnapshot: Codable {
    let updatedAt: Date
    let userName: String
    let trackCigarettes: Bool
    let trackCoffee: Bool
    let cigaretteGoal: Int
    let coffeeGoal: Int
    let todayCigarettes: Int
    let todayCoffee: Int
}

final class WatchCutbackStore: NSObject, ObservableObject, WCSessionDelegate {
    @Published private(set) var state: WatchPersistedState {
        didSet {
            save()
        }
    }

    private let calendar = Calendar.current
    private let defaults = WatchShared.sharedDefaults
    private let deviceID: String
    private var currentEnvelope: WatchSyncEnvelope
    private var pendingEnvelope: WatchSyncEnvelope?
    private var suppressPersistence = false

    override init() {
        let resolvedDeviceID = Self.loadOrCreateDeviceID(from: WatchShared.sharedDefaults)
        let localEnvelope = Self.loadLocalEnvelope(from: WatchShared.sharedDefaults)
        let sessionEnvelope = Self.loadSessionEnvelope()
        let selectedEnvelope = Self.newerEnvelope(localEnvelope, sessionEnvelope)
            ?? Self.loadLegacyEnvelope(from: WatchShared.sharedDefaults, deviceID: resolvedDeviceID)
        let decodedState = Self.decodeState(from: selectedEnvelope) ?? .defaultState

        deviceID = resolvedDeviceID
        state = decodedState
        currentEnvelope = selectedEnvelope
        super.init()

        refreshForToday()
        configureSession()
        save()
    }

    var hasCompletedOnboarding: Bool { state.hasCompletedOnboarding }
    var userName: String { state.userName }
    var trackCigarettes: Bool { state.trackCigarettes }
    var trackCoffee: Bool { state.trackCoffee }
    var cigaretteGoal: Int { state.cigaretteGoal }
    var coffeeGoal: Int { state.coffeeGoal }
    var todayCigarettes: Int { state.todayCigarettes }
    var todayCoffee: Int { state.todayCoffee }
    var cigaretteMindfulness: Bool { state.cigaretteMindfulness }
    var coffeeMindfulness: Bool { state.coffeeMindfulness }
    var cigaretteBreatheDuration: Int { state.cigaretteBreatheDuration }
    var coffeeSipDuration: Int { state.coffeeSipDuration }
    var todayTotal: Int { state.todayCoffee + state.todayCigarettes }
    var combinedGoal: Int {
        (trackCigarettes ? cigaretteGoal : 0) + (trackCoffee ? coffeeGoal : 0)
    }
    var isWithinAllTrackedLimits: Bool {
        (!trackCigarettes || todayCigarettes <= cigaretteGoal)
            && (!trackCoffee || todayCoffee <= coffeeGoal)
    }

    var weekRecords: [WatchDayRecord] {
        let startOfToday = calendar.startOfDay(for: state.lastEntryDate)
        let archiveByDate = Dictionary(uniqueKeysWithValues: state.archivedDays.map { (calendar.startOfDay(for: $0.date), $0) })

        return (0..<7).map { offset in
            let date = calendar.date(byAdding: .day, value: offset - 6, to: startOfToday) ?? startOfToday

            if calendar.isDate(date, inSameDayAs: startOfToday) {
                return WatchDayRecord(date: date, coffee: state.todayCoffee, cigarettes: state.todayCigarettes)
            }

            let archived = archiveByDate[calendar.startOfDay(for: date)]
            return WatchDayRecord(date: date, coffee: archived?.coffee ?? 0, cigarettes: archived?.cigarettes ?? 0)
        }
    }

    func addCoffee() {
        refreshForToday()
        state.todayCoffee += 1
        state.lifetimeCoffee += 1
    }

    func addCigarette() {
        refreshForToday()
        state.todayCigarettes += 1
        state.lifetimeCigarettes += 1
    }

    func goal(for habit: WatchHabitKind) -> Int {
        switch habit {
        case .cigarettes:
            return cigaretteGoal
        case .coffee:
            return coffeeGoal
        }
    }

    func count(for habit: WatchHabitKind) -> Int {
        switch habit {
        case .cigarettes:
            return todayCigarettes
        case .coffee:
            return todayCoffee
        }
    }

    func isMindfulnessEnabled(for habit: WatchHabitKind) -> Bool {
        switch habit {
        case .cigarettes:
            return cigaretteMindfulness
        case .coffee:
            return coffeeMindfulness
        }
    }

    func mindfulnessDuration(for habit: WatchHabitKind) -> Int {
        switch habit {
        case .cigarettes:
            return cigaretteBreatheDuration
        case .coffee:
            return coffeeSipDuration
        }
    }

    func value(for selection: WatchTrendSelection, in record: WatchDayRecord) -> Int {
        switch selection {
        case .cigarettes:
            return record.cigarettes
        case .coffee:
            return record.coffee
        case .total:
            return record.total
        }
    }

    func progress(for habit: WatchHabitKind) -> Double {
        Double(count(for: habit)) / Double(max(goal(for: habit), 1))
    }

    func remainingOrOverText(for habit: WatchHabitKind) -> String {
        let currentCount = count(for: habit)
        let goalCount = goal(for: habit)

        if currentCount == 0 {
            return "Fresh start"
        }

        if currentCount < goalCount {
            return "\(goalCount - currentCount) left today"
        }

        if currentCount == goalCount {
            return "At today’s limit"
        }

        return "\(currentCount - goalCount) over today"
    }

    func totalThisWeek(for selection: WatchTrendSelection) -> Int {
        weekRecords.reduce(0) { $0 + value(for: selection, in: $1) }
    }

    func averageThisWeek(for selection: WatchTrendSelection) -> Double {
        Double(totalThisWeek(for: selection)) / Double(max(weekRecords.count, 1))
    }

    func todaySummaryTitle() -> String {
        if todayTotal == 0 {
            return "Nothing logged yet"
        }

        return isWithinAllTrackedLimits ? "Within today’s limits" : "Past one limit"
    }

    func todaySummaryDetail() -> String {
        if todayTotal == 0 {
            return "Log from the watch to keep today honest."
        }

        if isWithinAllTrackedLimits {
            return "\(todayTotal) logged across today’s habits."
        }

        return "\(todayTotal) logged so far. Use the pause before the next one."
    }

    func availableTrendSelections() -> [WatchTrendSelection] {
        var selections: [WatchTrendSelection] = []
        if trackCigarettes {
            selections.append(.cigarettes)
        }
        if trackCoffee {
            selections.append(.coffee)
        }
        if trackCigarettes && trackCoffee {
            selections.insert(.total, at: 0)
        }
        return selections
    }

    private func configureSession() {
        guard WCSession.isSupported() else { return }

        let session = WCSession.default
        session.delegate = self
        session.activate()

        applyIncomingEnvelopeIfNeeded(Self.loadSessionEnvelope())
        requestLatestStateIfNeeded(using: session)
    }

    private func applyIncomingEnvelopeIfNeeded(_ envelope: WatchSyncEnvelope?) {
        guard let envelope else { return }
        guard envelope.revision > currentEnvelope.revision else { return }
        guard let decodedState = Self.decodeState(from: envelope) else { return }

        suppressPersistence = true
        pendingEnvelope = envelope
        state = decodedState
        refreshForToday()
        suppressPersistence = false
        save()
    }

    private func refreshForToday() {
        let currentDay = calendar.startOfDay(for: Date())
        let storedDay = calendar.startOfDay(for: state.lastEntryDate)

        guard currentDay > storedDay else {
            state.lastEntryDate = currentDay
            return
        }

        let archivedToday = WatchArchivedDay(
            date: storedDay,
            coffee: state.todayCoffee,
            cigarettes: state.todayCigarettes
        )

        var archive = state.archivedDays
        archive.removeAll { calendar.isDate($0.date, inSameDayAs: storedDay) }
        archive.append(archivedToday)

        if let daysBetween = calendar.dateComponents([.day], from: storedDay, to: currentDay).day, daysBetween > 1 {
            for missingOffset in 1..<daysBetween {
                if let missingDate = calendar.date(byAdding: .day, value: missingOffset, to: storedDay) {
                    archive.append(WatchArchivedDay(date: missingDate, coffee: 0, cigarettes: 0))
                }
            }
        }

        let oldestAllowed = calendar.date(byAdding: .day, value: -6, to: currentDay) ?? currentDay
        archive = archive
            .filter { calendar.startOfDay(for: $0.date) >= oldestAllowed }
            .sorted { $0.date < $1.date }

        state.archivedDays = archive
        state.todayCoffee = 0
        state.todayCigarettes = 0
        state.lastEntryDate = currentDay
    }

    private func save() {
        guard !suppressPersistence else { return }
        guard let stateData = try? JSONEncoder().encode(state) else { return }

        let envelope: WatchSyncEnvelope
        if let pendingEnvelope, pendingEnvelope.stateData == stateData {
            envelope = pendingEnvelope
        } else {
            envelope = WatchSyncEnvelope(revision: Date(), sourceDeviceID: deviceID, stateData: stateData)
        }

        pendingEnvelope = nil
        currentEnvelope = envelope

        guard let envelopeData = try? JSONEncoder().encode(envelope) else { return }
        defaults.set(envelopeData, forKey: WatchShared.localEnvelopeKey)

        let snapshot = WatchWidgetSnapshot(
            updatedAt: state.lastEntryDate,
            userName: state.userName,
            trackCigarettes: state.trackCigarettes,
            trackCoffee: state.trackCoffee,
            cigaretteGoal: state.cigaretteGoal,
            coffeeGoal: state.coffeeGoal,
            todayCigarettes: state.todayCigarettes,
            todayCoffee: state.todayCoffee
        )

        if let snapshotData = try? JSONEncoder().encode(snapshot) {
            defaults.set(snapshotData, forKey: WatchShared.widgetSnapshotKey)
        }

        WidgetCenter.shared.reloadAllTimelines()
        publishToPhone(envelopeData)
    }

    private func publishToPhone(_ envelopeData: Data) {
        guard WCSession.isSupported() else { return }

        let session = WCSession.default
        guard session.activationState == .activated else { return }

        do {
            try session.updateApplicationContext([WatchShared.watchEnvelopeKey: envelopeData])
        } catch {
            return
        }
    }

    private static func loadOrCreateDeviceID(from defaults: UserDefaults) -> String {
        if let existing = defaults.string(forKey: WatchShared.syncDeviceIDKey), !existing.isEmpty {
            return existing
        }

        let newValue = UUID().uuidString
        defaults.set(newValue, forKey: WatchShared.syncDeviceIDKey)
        return newValue
    }

    private static func loadLocalEnvelope(from defaults: UserDefaults) -> WatchSyncEnvelope? {
        guard let data = defaults.data(forKey: WatchShared.localEnvelopeKey) else { return nil }
        return try? JSONDecoder().decode(WatchSyncEnvelope.self, from: data)
    }

    private static func loadSessionEnvelope() -> WatchSyncEnvelope? {
        guard WCSession.isSupported() else { return nil }
        guard let data = WCSession.default.receivedApplicationContext[WatchShared.watchEnvelopeKey] as? Data else { return nil }
        return try? JSONDecoder().decode(WatchSyncEnvelope.self, from: data)
    }

    private static func newerEnvelope(_ lhs: WatchSyncEnvelope?, _ rhs: WatchSyncEnvelope?) -> WatchSyncEnvelope? {
        switch (lhs, rhs) {
        case (.some(let left), .some(let right)):
            return left.revision >= right.revision ? left : right
        case (.some(let left), .none):
            return left
        case (.none, .some(let right)):
            return right
        case (.none, .none):
            return nil
        }
    }

    private static func loadLegacyEnvelope(from defaults: UserDefaults, deviceID: String) -> WatchSyncEnvelope {
        if
            let data = defaults.data(forKey: "cutback.persisted.state"),
            let decoded = try? JSONDecoder().decode(WatchPersistedState.self, from: data)
        {
            return WatchSyncEnvelope(revision: decoded.lastEntryDate, sourceDeviceID: deviceID, stateData: data)
        }

        let defaultState = WatchPersistedState.defaultState
        let defaultData = (try? JSONEncoder().encode(defaultState)) ?? Data()
        return WatchSyncEnvelope(revision: defaultState.lastEntryDate, sourceDeviceID: deviceID, stateData: defaultData)
    }

    private static func decodeState(from envelope: WatchSyncEnvelope) -> WatchPersistedState? {
        try? JSONDecoder().decode(WatchPersistedState.self, from: envelope.stateData)
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        Task { @MainActor in
            self.applyIncomingEnvelopeIfNeeded(Self.loadSessionEnvelope())
            self.requestLatestStateIfNeeded(using: session)
        }
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String : Any]) {
        guard let data = applicationContext[WatchShared.watchEnvelopeKey] as? Data else { return }
        guard let envelope = try? JSONDecoder().decode(WatchSyncEnvelope.self, from: data) else { return }

        Task { @MainActor in
            self.applyIncomingEnvelopeIfNeeded(envelope)
        }
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String : Any] = [:]) {
        guard let data = userInfo[WatchShared.watchEnvelopeKey] as? Data else { return }
        guard let envelope = try? JSONDecoder().decode(WatchSyncEnvelope.self, from: data) else { return }

        Task { @MainActor in
            self.applyIncomingEnvelopeIfNeeded(envelope)
        }
    }

    private func requestLatestStateIfNeeded(using session: WCSession) {
        guard !state.hasCompletedOnboarding else { return }
        guard session.activationState == .activated else { return }

        session.sendMessage([WatchShared.watchSyncRequestKey: true]) { reply in
            guard let data = reply[WatchShared.watchEnvelopeKey] as? Data else { return }
            guard let envelope = try? JSONDecoder().decode(WatchSyncEnvelope.self, from: data) else { return }

            Task { @MainActor in
                self.applyIncomingEnvelopeIfNeeded(envelope)
            }
        } errorHandler: { _ in
            return
        }
    }
}

extension Color {
    init(hex: String) {
        let hex = hex.trimmingCharacters(in: CharacterSet.alphanumerics.inverted)
        var int: UInt64 = 0
        Scanner(string: hex).scanHexInt64(&int)
        let a, r, g, b: UInt64

        switch hex.count {
        case 3:
            (a, r, g, b) = (255, (int >> 8) * 17, (int >> 4 & 0xF) * 17, (int & 0xF) * 17)
        case 6:
            (a, r, g, b) = (255, int >> 16, int >> 8 & 0xFF, int & 0xFF)
        case 8:
            (a, r, g, b) = (int >> 24, int >> 16 & 0xFF, int >> 8 & 0xFF, int & 0xFF)
        default:
            (a, r, g, b) = (255, 0, 0, 0)
        }

        self.init(
            .sRGB,
            red: Double(r) / 255,
            green: Double(g) / 255,
            blue: Double(b) / 255,
            opacity: Double(a) / 255
        )
    }
}

func watchCoffeeGradient(for count: Int, goal: Int) -> [Color] {
    let ratio = Double(count) / Double(max(goal, 1))

    switch ratio {
    case ..<0.5:
        return [Color(hex: "F4E6D2"), Color(hex: "E7D4BC"), Color(hex: "D8BB98")]
    case ..<0.75:
        return [Color(hex: "E9D3B7"), Color(hex: "D8B48C"), Color(hex: "C59568")]
    case ..<1.0:
        return [Color(hex: "D2A579"), Color(hex: "BA8658"), Color(hex: "956746")]
    case 1.0:
        return [Color(hex: "A47A54"), Color(hex: "865E40"), Color(hex: "6B4831")]
    default:
        return [Color(hex: "845C3F"), Color(hex: "66462F"), Color(hex: "4D3423")]
    }
}

func watchCigaretteGradient(for count: Int, goal: Int) -> [Color] {
    let ratio = Double(count) / Double(max(goal, 1))

    switch ratio {
    case ..<0.5:
        return [Color(hex: "FFB9B5"), Color(hex: "FF8E89"), Color(hex: "F96E6A")]
    case ..<0.75:
        return [Color(hex: "FF8A83"), Color(hex: "F46C67"), Color(hex: "D95A54")]
    case ..<1.0:
        return [Color(hex: "F97B74"), Color(hex: "EF6761"), Color(hex: "DD5651")]
    case 1.0:
        return [Color(hex: "F46C67"), Color(hex: "DF5550"), Color(hex: "C94843")]
    default:
        return [Color(hex: "D45753"), Color(hex: "BD4945"), Color(hex: "9B3E3A")]
    }
}
