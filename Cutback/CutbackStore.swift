import Combine
import Foundation
import SwiftUI
import WidgetKit
#if canImport(WatchConnectivity)
import WatchConnectivity
#endif

final class CutbackStore: ObservableObject {
    private enum PersistenceMode {
        case persistent
        case transient
    }

    @Published private(set) var state: PersistedState {
        didSet {
            save()
        }
    }

    private let calendar = Calendar.current
    private let cloudStore = NSUbiquitousKeyValueStore.default
    private let watchSyncHelper = WatchAppSyncHelper()
    private let deviceID: String
    private var currentEnvelope: CutbackSyncEnvelope
    private var pendingEnvelope: CutbackSyncEnvelope?
    private var suppressPersistence = false
    private var iCloudObserver: NSObjectProtocol?
    private var defaultsObserver: NSObjectProtocol?
    private var isDarwinObserverRegistered = false
    private let persistenceMode: PersistenceMode

    init() {
#if DEBUG
        if let debugState = Self.debugLaunchStateIfNeeded() {
            let resolvedDeviceID = UUID().uuidString
            let stateData = (try? JSONEncoder().encode(debugState)) ?? Data()
            let debugEnvelope = CutbackSyncEnvelope(
                revision: debugState.lastEntryDate,
                sourceDeviceID: resolvedDeviceID,
                stateData: stateData
            )

            persistenceMode = .transient
            deviceID = resolvedDeviceID
            state = debugState
            currentEnvelope = debugEnvelope
            return
        }
#endif

        let defaults = CutbackShared.sharedDefaults
        let resolvedDeviceID = Self.loadOrCreateDeviceID(from: defaults)
        let loadedEnvelope = Self.loadLocalEnvelope(from: defaults) ?? Self.loadLegacyEnvelope(from: defaults, deviceID: resolvedDeviceID)
        let loadedState = Self.decodeState(from: loadedEnvelope) ?? PersistedState.defaultState

        persistenceMode = .persistent
        deviceID = resolvedDeviceID
        state = loadedState
        currentEnvelope = loadedEnvelope

        refreshForToday()
        configureExternalSync()
        save()
    }

#if DEBUG
    init(debugState: PersistedState) {
        let resolvedDeviceID = UUID().uuidString
        let stateData = (try? JSONEncoder().encode(debugState)) ?? Data()

        persistenceMode = .transient
        deviceID = resolvedDeviceID
        state = debugState
        currentEnvelope = CutbackSyncEnvelope(
            revision: debugState.lastEntryDate,
            sourceDeviceID: resolvedDeviceID,
            stateData: stateData
        )
    }
#endif

    deinit {
        if let iCloudObserver {
            NotificationCenter.default.removeObserver(iCloudObserver)
        }
        if let defaultsObserver {
            NotificationCenter.default.removeObserver(defaultsObserver)
        }
        unregisterAppGroupUpdateObserver()
    }

    var hasCompletedOnboarding: Bool { state.hasCompletedOnboarding }
    var userName: String { state.userName }
    var trackCigarettes: Bool { state.trackCigarettes }
    var trackCoffee: Bool { state.trackCoffee }
    var cigaretteGoal: Int { state.cigaretteGoal }
    var coffeeGoal: Int { state.coffeeGoal }
    var todayCigarettes: Int { state.todayCigarettes }
    var todayCoffee: Int { state.todayCoffee }
    var lifetimeCigarettes: Int { state.lifetimeCigarettes }
    var lifetimeCoffee: Int { state.lifetimeCoffee }
    var cigaretteMindfulness: Bool { state.cigaretteMindfulness }
    var coffeeMindfulness: Bool { state.coffeeMindfulness }
    var cigaretteBreatheDuration: Int { state.cigaretteBreatheDuration }
    var coffeeSipDuration: Int { state.coffeeSipDuration }
    var logEntries: [HabitLogEntry] { state.logEntries }
    var extendedArchive: [ArchivedDay] { state.extendedArchive }
    var cigaretteTaperPlan: TaperPlanConfig? { state.cigaretteTaperPlan }
    var coffeeTaperPlan: TaperPlanConfig? { state.coffeeTaperPlan }
    var remindersEnabled: Bool { state.remindersEnabled }
    var reminderTimes: [ReminderTime] { state.reminderTimes }
    var cigarettePrice: Double { state.cigarettePrice }
    var coffeePrice: Double { state.coffeePrice }
    var currencyCode: String { state.currencyCode }

    var hasPricing: Bool { state.cigarettePrice > 0 || state.coffeePrice > 0 }

    var displayDayText: String {
        state.lastEntryDate.formatted(.dateTime.weekday(.wide))
    }

    var displayDateText: String {
        state.lastEntryDate.formatted(.dateTime.month(.wide).day().year())
    }

    var trackingSinceText: String {
        if calendar.isDateInToday(state.trackingStartedAt) {
            return "Tracking since today"
        }

        return "Tracking since \(state.trackingStartedAt.formatted(date: .abbreviated, time: .omitted))"
    }

    var weekRecords: [DayRecord] {
        let startOfToday = calendar.startOfDay(for: state.lastEntryDate)
        let archiveByDate = Dictionary(uniqueKeysWithValues: state.archivedDays.map { (calendar.startOfDay(for: $0.date), $0) })

        return (0..<7).map { dayOffset in
            let date = calendar.date(byAdding: .day, value: dayOffset - 6, to: startOfToday) ?? startOfToday

            if calendar.isDate(date, inSameDayAs: startOfToday) {
                return DayRecord(
                    date: date,
                    coffee: state.todayCoffee,
                    cigarettes: state.todayCigarettes,
                    breathingResets: state.todayBreathingResets
                )
            }

            let archived = archiveByDate[calendar.startOfDay(for: date)]
            return DayRecord(
                date: date,
                coffee: archived?.coffee ?? 0,
                cigarettes: archived?.cigarettes ?? 0,
                breathingResets: archived?.breathingResets ?? 0
            )
        }
    }

    func completeOnboarding(_ data: OnboardingData) {
        state.hasCompletedOnboarding = true
        state.userName = data.name.isEmpty ? "Guest" : data.name
        state.trackCigarettes = data.trackCigarettes
        state.trackCoffee = data.trackCoffee
        state.cigaretteGoal = data.cigaretteGoal
        state.coffeeGoal = data.coffeeGoal
        state.trackingStartedAt = Date()
        refreshForToday()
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

    func updateName(_ name: String) {
        state.userName = name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Guest" : name
    }

    func updateMindfulDuration(for habit: HabitKind, duration: Int) {
        switch habit {
        case .cigarettes:
            state.cigaretteBreatheDuration = duration
        case .coffee:
            state.coffeeSipDuration = duration
        }
    }

    func logMindfulMoment(for habit: HabitKind) {
        refreshForToday()

        if habit == .cigarettes {
            state.todayBreathingResets += 1
        }
    }

    func updateSettings(
        name: String,
        trackCigarettes: Bool,
        trackCoffee: Bool,
        cigaretteGoal: Int,
        coffeeGoal: Int,
        cigaretteMindfulness: Bool,
        coffeeMindfulness: Bool,
        cigaretteBreatheDuration: Int,
        coffeeSipDuration: Int
    ) {
        state.userName = name.isEmpty ? "Guest" : name
        state.trackCigarettes = trackCigarettes || !trackCoffee
        state.trackCoffee = trackCoffee || !trackCigarettes
        state.cigaretteGoal = cigaretteGoal
        state.coffeeGoal = coffeeGoal
        state.cigaretteMindfulness = cigaretteMindfulness
        state.coffeeMindfulness = coffeeMindfulness
        state.cigaretteBreatheDuration = cigaretteBreatheDuration
        state.coffeeSipDuration = coffeeSipDuration
    }

    // MARK: - Premium Features

    func addLogEntry(habit: HabitKind, triggers: [LogTrigger]) {
        let entry = HabitLogEntry(date: Date(), habit: habit, triggers: triggers)
        state.logEntries.append(entry)
        trimLogEntries()
    }

    func setCigaretteTaperPlan(_ plan: TaperPlanConfig?) {
        state.cigaretteTaperPlan = plan
    }

    func setCoffeeTaperPlan(_ plan: TaperPlanConfig?) {
        state.coffeeTaperPlan = plan
    }

    func activeTaperGoal(for habit: HabitKind) -> Int? {
        let plan: TaperPlanConfig?
        switch habit {
        case .cigarettes: plan = state.cigaretteTaperPlan
        case .coffee: plan = state.coffeeTaperPlan
        }
        guard let plan, plan.isActive else { return nil }
        return plan.goalForDate()
    }

    func setRemindersEnabled(_ enabled: Bool) {
        state.remindersEnabled = enabled
    }

    func setReminderTimes(_ times: [ReminderTime]) {
        state.reminderTimes = times
    }

    func updatePricing(cigarettePrice: Double, coffeePrice: Double, currencyCode: String) {
        state.cigarettePrice = cigarettePrice
        state.coffeePrice = coffeePrice
        state.currencyCode = currencyCode
    }

    func triggerSummary(for days: Int = 30) -> [LogTrigger: Int] {
        let cutoff = Calendar.current.date(byAdding: .day, value: -days, to: Date()) ?? Date()
        let recent = state.logEntries.filter { $0.date >= cutoff }
        var counts: [LogTrigger: Int] = [:]
        for entry in recent {
            for trigger in entry.triggers {
                counts[trigger, default: 0] += 1
            }
        }
        return counts
    }

    func extendedRecords(for month: Date) -> [ArchivedDay] {
        let calendar = Calendar.current
        let range = calendar.range(of: .day, in: .month, for: month) ?? 1..<2
        let year = calendar.component(.year, from: month)
        let monthNum = calendar.component(.month, from: month)

        let today = calendar.startOfDay(for: Date())
        let archiveByDate = Dictionary(
            uniqueKeysWithValues: state.extendedArchive.map { (calendar.startOfDay(for: $0.date), $0) }
        )

        return range.compactMap { day -> ArchivedDay? in
            var components = DateComponents()
            components.year = year
            components.month = monthNum
            components.day = day
            guard let date = calendar.date(from: components) else { return nil }
            let dayStart = calendar.startOfDay(for: date)

            if calendar.isDate(dayStart, inSameDayAs: today) {
                return ArchivedDay(
                    date: dayStart,
                    coffee: state.todayCoffee,
                    cigarettes: state.todayCigarettes,
                    breathingResets: state.todayBreathingResets
                )
            }

            return archiveByDate[dayStart]
        }
    }

    private func trimLogEntries() {
        let maxEntries = 200
        if state.logEntries.count > maxEntries {
            state.logEntries = Array(state.logEntries.suffix(maxEntries))
        }
    }

    private func configureExternalSync() {
        guard persistenceMode == .persistent else { return }
        let defaults = CutbackShared.sharedDefaults

        watchSyncHelper.onEnvelopeReceived = { [weak self] envelope in
            self?.applyIncomingEnvelopeIfNeeded(envelope)
        }
        watchSyncHelper.activate()

        iCloudObserver = NotificationCenter.default.addObserver(
            forName: NSUbiquitousKeyValueStore.didChangeExternallyNotification,
            object: cloudStore,
            queue: .main
        ) { [weak self] notification in
            guard let self else { return }

            if let changedKeys = notification.userInfo?[NSUbiquitousKeyValueStoreChangedKeysKey] as? [String],
               !changedKeys.contains(CutbackShared.iCloudEnvelopeKey)
            {
                return
            }

            self.applyIncomingEnvelopeIfNeeded(Self.loadCloudEnvelope(from: self.cloudStore))
        }

        defaultsObserver = NotificationCenter.default.addObserver(
            forName: UserDefaults.didChangeNotification,
            object: defaults,
            queue: .main
        ) { [weak self] _ in
            guard let self else { return }
            self.applyIncomingEnvelopeIfNeeded(Self.loadLocalEnvelope(from: defaults))
        }

        registerAppGroupUpdateObserver()

        cloudStore.synchronize()
        applyIncomingEnvelopeIfNeeded(Self.loadCloudEnvelope(from: cloudStore))
        applyIncomingEnvelopeIfNeeded(watchSyncHelper.checkForNewerEnvelope(after: currentEnvelope.revision))
    }

    func refreshFromSharedStore() {
        guard persistenceMode == .persistent else { return }
        let defaults = CutbackShared.sharedDefaults
        applyIncomingEnvelopeIfNeeded(Self.loadLocalEnvelope(from: defaults))
        applyIncomingEnvelopeIfNeeded(Self.loadCloudEnvelope(from: cloudStore))
    }

    private func applyIncomingEnvelopeIfNeeded(_ envelope: CutbackSyncEnvelope?) {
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

        let archivedToday = ArchivedDay(
            date: storedDay,
            coffee: state.todayCoffee,
            cigarettes: state.todayCigarettes,
            breathingResets: state.todayBreathingResets
        )

        var archive = state.archivedDays
        archive.removeAll { calendar.isDate($0.date, inSameDayAs: storedDay) }
        archive.append(archivedToday)

        if let daysBetween = calendar.dateComponents([.day], from: storedDay, to: currentDay).day, daysBetween > 1 {
            for missingOffset in 1..<daysBetween {
                if let missingDate = calendar.date(byAdding: .day, value: missingOffset, to: storedDay) {
                    archive.append(ArchivedDay(date: missingDate, coffee: 0, cigarettes: 0, breathingResets: 0))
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
        state.todayBreathingResets = 0
        state.lastEntryDate = currentDay

        var extended = state.extendedArchive
        extended.removeAll { calendar.isDate($0.date, inSameDayAs: storedDay) }
        extended.append(archivedToday)
        let oldestExtended = calendar.date(byAdding: .day, value: -90, to: currentDay) ?? currentDay
        extended = extended
            .filter { calendar.startOfDay(for: $0.date) >= oldestExtended }
            .sorted { $0.date < $1.date }
        state.extendedArchive = extended
    }

    private func save() {
        guard persistenceMode == .persistent else { return }
        guard !suppressPersistence else { return }
        guard let stateData = try? JSONEncoder().encode(state) else { return }

        let envelope: CutbackSyncEnvelope
        if let pendingEnvelope, pendingEnvelope.stateData == stateData {
            envelope = pendingEnvelope
        } else {
            envelope = CutbackSyncEnvelope(revision: Date(), sourceDeviceID: deviceID, stateData: stateData)
        }

        self.pendingEnvelope = nil
        currentEnvelope = envelope

        guard let envelopeData = try? JSONEncoder().encode(envelope) else { return }

        guard let data = try? JSONEncoder().encode(state) else { return }
        let defaults = CutbackShared.sharedDefaults
        defaults.set(data, forKey: CutbackShared.persistedStateKey)
        defaults.set(envelopeData, forKey: CutbackShared.syncEnvelopeKey)

        let snapshotWeekRecords = weekRecords
        let weekCigTotal = snapshotWeekRecords.reduce(0) { $0 + $1.cigarettes }
        let weekCofTotal = snapshotWeekRecords.reduce(0) { $0 + $1.coffee }
        let trackedDayCount = max(snapshotWeekRecords.count, 1)

        let snapshot = CutbackWidgetSnapshot(
            userName: state.userName,
            trackCigarettes: state.trackCigarettes,
            trackCoffee: state.trackCoffee,
            cigaretteGoal: state.cigaretteGoal,
            coffeeGoal: state.coffeeGoal,
            todayCigarettes: state.todayCigarettes,
            todayCoffee: state.todayCoffee,
            updatedAt: state.lastEntryDate,
            weekCigarettes: weekCigTotal,
            weekCoffee: weekCofTotal,
            lifetimeCigarettes: state.lifetimeCigarettes,
            lifetimeCoffee: state.lifetimeCoffee,
            trackedDays: trackedDayCount,
            cigarettePrice: state.cigarettePrice,
            coffeePrice: state.coffeePrice,
            currencyCode: state.currencyCode
        )

        if let snapshotData = try? JSONEncoder().encode(snapshot) {
            defaults.set(snapshotData, forKey: CutbackShared.widgetSnapshotKey)
        }

        cloudStore.set(envelopeData, forKey: CutbackShared.iCloudEnvelopeKey)
        cloudStore.synchronize()
        watchSyncHelper.publish(envelopeData)
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func loadOrCreateDeviceID(from defaults: UserDefaults) -> String {
        if let existing = defaults.string(forKey: CutbackShared.syncDeviceIDKey), !existing.isEmpty {
            return existing
        }

        let newValue = UUID().uuidString
        defaults.set(newValue, forKey: CutbackShared.syncDeviceIDKey)
        return newValue
    }

    private static func loadLocalEnvelope(from defaults: UserDefaults) -> CutbackSyncEnvelope? {
        guard let data = defaults.data(forKey: CutbackShared.syncEnvelopeKey) else { return nil }
        return try? JSONDecoder().decode(CutbackSyncEnvelope.self, from: data)
    }

    private static func loadCloudEnvelope(from store: NSUbiquitousKeyValueStore) -> CutbackSyncEnvelope? {
        guard let data = store.data(forKey: CutbackShared.iCloudEnvelopeKey) else { return nil }
        return try? JSONDecoder().decode(CutbackSyncEnvelope.self, from: data)
    }

    private static func loadLegacyEnvelope(from defaults: UserDefaults, deviceID: String) -> CutbackSyncEnvelope {
        if
            let data = defaults.data(forKey: CutbackShared.persistedStateKey),
            let decoded = try? JSONDecoder().decode(PersistedState.self, from: data)
        {
            return CutbackSyncEnvelope(
                revision: decoded.lastEntryDate,
                sourceDeviceID: deviceID,
                stateData: data
            )
        }

        let defaultState = PersistedState.defaultState
        let defaultData = (try? JSONEncoder().encode(defaultState)) ?? Data()
        return CutbackSyncEnvelope(
            revision: defaultState.lastEntryDate,
            sourceDeviceID: deviceID,
            stateData: defaultData
        )
    }

    private static func decodeState(from envelope: CutbackSyncEnvelope) -> PersistedState? {
        try? JSONDecoder().decode(PersistedState.self, from: envelope.stateData)
    }

    private func registerAppGroupUpdateObserver() {
        guard !isDarwinObserverRegistered else { return }

        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque())
        let name = CutbackShared.appGroupUpdateNotification as CFString

        CFNotificationCenterAddObserver(
            center,
            observer,
            { _, observer, _, _, _ in
                guard let observer else { return }
                let store = Unmanaged<CutbackStore>.fromOpaque(observer).takeUnretainedValue()
                DispatchQueue.main.async {
                    store.refreshFromSharedStore()
                }
            },
            name,
            nil,
            .deliverImmediately
        )

        isDarwinObserverRegistered = true
    }

    private func unregisterAppGroupUpdateObserver() {
        guard isDarwinObserverRegistered else { return }

        let center = CFNotificationCenterGetDarwinNotifyCenter()
        let observer = UnsafeRawPointer(Unmanaged.passUnretained(self).toOpaque())
        let name = CutbackShared.appGroupUpdateNotification as CFString

        CFNotificationCenterRemoveObserver(
            center,
            observer,
            CFNotificationName(name),
            nil
        )

        isDarwinObserverRegistered = false
    }

#if DEBUG
    private static func debugLaunchStateIfNeeded() -> PersistedState? {
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("-cutback-disable-simulator-debug-data") {
            return nil
        }

        if arguments.contains("-cutback-debug-sample-data") {
            return .debugSampleState
        }

#if targetEnvironment(simulator)
        switch UIDevice.current.userInterfaceIdiom {
        case .phone, .pad:
            return .debugSampleState
        default:
            return nil
        }
#else
        return nil
#endif
    }
#endif
}

struct PersistedState: Codable {
    var hasCompletedOnboarding: Bool
    var userName: String
    var trackCigarettes: Bool
    var trackCoffee: Bool
    var cigaretteGoal: Int
    var coffeeGoal: Int
    var todayCigarettes: Int
    var todayCoffee: Int
    var todayBreathingResets: Int
    var lifetimeCigarettes: Int
    var lifetimeCoffee: Int
    var trackingStartedAt: Date
    var lastEntryDate: Date
    var archivedDays: [ArchivedDay]
    var cigaretteMindfulness: Bool
    var coffeeMindfulness: Bool
    var cigaretteBreatheDuration: Int
    var coffeeSipDuration: Int
    var logEntries: [HabitLogEntry]
    var extendedArchive: [ArchivedDay]
    var cigaretteTaperPlan: TaperPlanConfig?
    var coffeeTaperPlan: TaperPlanConfig?
    var remindersEnabled: Bool
    var reminderTimes: [ReminderTime]
    var cigarettePrice: Double
    var coffeePrice: Double
    var currencyCode: String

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
        todayBreathingResets = try container.decodeIfPresent(Int.self, forKey: .todayBreathingResets) ?? 0
        lifetimeCigarettes = try container.decodeIfPresent(Int.self, forKey: .lifetimeCigarettes) ?? todayCigarettes
        lifetimeCoffee = try container.decodeIfPresent(Int.self, forKey: .lifetimeCoffee) ?? todayCoffee
        trackingStartedAt = try container.decode(Date.self, forKey: .trackingStartedAt)
        lastEntryDate = try container.decode(Date.self, forKey: .lastEntryDate)
        archivedDays = try container.decode([ArchivedDay].self, forKey: .archivedDays)
        cigaretteMindfulness = try container.decodeIfPresent(Bool.self, forKey: .cigaretteMindfulness) ?? true
        coffeeMindfulness = try container.decodeIfPresent(Bool.self, forKey: .coffeeMindfulness) ?? true
        cigaretteBreatheDuration = try container.decodeIfPresent(Int.self, forKey: .cigaretteBreatheDuration) ?? 60
        coffeeSipDuration = try container.decodeIfPresent(Int.self, forKey: .coffeeSipDuration) ?? 20
        logEntries = try container.decodeIfPresent([HabitLogEntry].self, forKey: .logEntries) ?? []
        extendedArchive = try container.decodeIfPresent([ArchivedDay].self, forKey: .extendedArchive) ?? []
        cigaretteTaperPlan = try container.decodeIfPresent(TaperPlanConfig.self, forKey: .cigaretteTaperPlan)
        coffeeTaperPlan = try container.decodeIfPresent(TaperPlanConfig.self, forKey: .coffeeTaperPlan)
        remindersEnabled = try container.decodeIfPresent(Bool.self, forKey: .remindersEnabled) ?? false
        reminderTimes = try container.decodeIfPresent([ReminderTime].self, forKey: .reminderTimes) ?? []
        cigarettePrice = try container.decodeIfPresent(Double.self, forKey: .cigarettePrice) ?? 0
        coffeePrice = try container.decodeIfPresent(Double.self, forKey: .coffeePrice) ?? 0
        currencyCode = try container.decodeIfPresent(String.self, forKey: .currencyCode) ?? (Locale.current.currency?.identifier ?? "USD")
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
        todayBreathingResets: Int = 0,
        lifetimeCigarettes: Int,
        lifetimeCoffee: Int,
        trackingStartedAt: Date,
        lastEntryDate: Date,
        archivedDays: [ArchivedDay],
        cigaretteMindfulness: Bool = true,
        coffeeMindfulness: Bool = true,
        cigaretteBreatheDuration: Int = 60,
        coffeeSipDuration: Int = 20,
        logEntries: [HabitLogEntry] = [],
        extendedArchive: [ArchivedDay] = [],
        cigaretteTaperPlan: TaperPlanConfig? = nil,
        coffeeTaperPlan: TaperPlanConfig? = nil,
        remindersEnabled: Bool = false,
        reminderTimes: [ReminderTime] = [],
        cigarettePrice: Double = 0,
        coffeePrice: Double = 0,
        currencyCode: String = Locale.current.currency?.identifier ?? "USD"
    ) {
        self.hasCompletedOnboarding = hasCompletedOnboarding
        self.userName = userName
        self.trackCigarettes = trackCigarettes
        self.trackCoffee = trackCoffee
        self.cigaretteGoal = cigaretteGoal
        self.coffeeGoal = coffeeGoal
        self.todayCigarettes = todayCigarettes
        self.todayCoffee = todayCoffee
        self.todayBreathingResets = todayBreathingResets
        self.lifetimeCigarettes = lifetimeCigarettes
        self.lifetimeCoffee = lifetimeCoffee
        self.trackingStartedAt = trackingStartedAt
        self.lastEntryDate = lastEntryDate
        self.archivedDays = archivedDays
        self.cigaretteMindfulness = cigaretteMindfulness
        self.coffeeMindfulness = coffeeMindfulness
        self.cigaretteBreatheDuration = cigaretteBreatheDuration
        self.coffeeSipDuration = coffeeSipDuration
        self.logEntries = logEntries
        self.extendedArchive = extendedArchive
        self.cigaretteTaperPlan = cigaretteTaperPlan
        self.coffeeTaperPlan = coffeeTaperPlan
        self.remindersEnabled = remindersEnabled
        self.reminderTimes = reminderTimes
        self.cigarettePrice = cigarettePrice
        self.coffeePrice = coffeePrice
        self.currencyCode = currencyCode
    }

    static var defaultState: PersistedState {
        let today = Calendar.current.startOfDay(for: Date())
        return PersistedState(
            hasCompletedOnboarding: false,
            userName: "Guest",
            trackCigarettes: true,
            trackCoffee: true,
            cigaretteGoal: 5,
            coffeeGoal: 3,
            todayCigarettes: 0,
            todayCoffee: 0,
            todayBreathingResets: 0,
            lifetimeCigarettes: 0,
            lifetimeCoffee: 0,
            trackingStartedAt: today,
            lastEntryDate: today,
            archivedDays: [],
            cigaretteMindfulness: true,
            coffeeMindfulness: true,
            cigaretteBreatheDuration: 60,
            coffeeSipDuration: 20
        )
    }

#if DEBUG
    static var debugSampleState: PersistedState {
        let calendar = Calendar.current
        let today = calendar.startOfDay(for: Date())
        let archivedOffsetsAndValues: [(Int, Int, Int, Int)] = [
            (-6, 2, 4, 1),
            (-5, 1, 3, 0),
            (-4, 3, 2, 1),
            (-3, 0, 2, 1),
            (-2, 2, 1, 0),
            (-1, 1, 1, 1)
        ]

        let archivedDays = archivedOffsetsAndValues.compactMap { offset, coffee, cigarettes, breathingResets -> ArchivedDay? in
            guard let date = calendar.date(byAdding: .day, value: offset, to: today) else { return nil }
            return ArchivedDay(date: date, coffee: coffee, cigarettes: cigarettes, breathingResets: breathingResets)
        }

        return PersistedState(
            hasCompletedOnboarding: true,
            userName: "Amogh",
            trackCigarettes: true,
            trackCoffee: true,
            cigaretteGoal: 5,
            coffeeGoal: 3,
            todayCigarettes: 1,
            todayCoffee: 2,
            todayBreathingResets: 1,
            lifetimeCigarettes: 87,
            lifetimeCoffee: 142,
            trackingStartedAt: calendar.date(byAdding: .day, value: -32, to: today) ?? today,
            lastEntryDate: today,
            archivedDays: archivedDays,
            cigaretteMindfulness: true,
            coffeeMindfulness: true,
            cigaretteBreatheDuration: 60,
            coffeeSipDuration: 20,
            cigarettePrice: 15,
            coffeePrice: 5,
            currencyCode: "INR"
        )
    }
#endif
}

struct ArchivedDay: Codable {
    let date: Date
    let coffee: Int
    let cigarettes: Int
    let breathingResets: Int

    init(date: Date, coffee: Int, cigarettes: Int, breathingResets: Int = 0) {
        self.date = date
        self.coffee = coffee
        self.cigarettes = cigarettes
        self.breathingResets = breathingResets
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        date = try container.decode(Date.self, forKey: .date)
        coffee = try container.decode(Int.self, forKey: .coffee)
        cigarettes = try container.decode(Int.self, forKey: .cigarettes)
        breathingResets = try container.decodeIfPresent(Int.self, forKey: .breathingResets) ?? 0
    }
}

#if canImport(WatchConnectivity)
private final class WatchAppSyncHelper: NSObject, WCSessionDelegate {
    var onEnvelopeReceived: ((CutbackSyncEnvelope) -> Void)?
    private var latestEnvelopeData: Data?

    func activate() {
        guard WCSession.isSupported() else { return }

        let session = WCSession.default
        if session.delegate !== self {
            session.delegate = self
        }
        session.activate()
        attemptPublishIfPossible(using: session)
    }

    func publish(_ envelopeData: Data) {
        guard WCSession.isSupported() else { return }
        latestEnvelopeData = envelopeData
        attemptPublishIfPossible(using: WCSession.default)
    }

    func checkForNewerEnvelope(after revision: Date) -> CutbackSyncEnvelope? {
        guard WCSession.isSupported() else { return nil }
        guard let data = WCSession.default.receivedApplicationContext[CutbackShared.watchEnvelopeKey] as? Data else { return nil }
        guard let envelope = try? JSONDecoder().decode(CutbackSyncEnvelope.self, from: data) else { return nil }
        return envelope.revision > revision ? envelope : nil
    }

    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        attemptPublishIfPossible(using: session)
    }

    func sessionDidBecomeInactive(_ session: WCSession) {}

    func sessionDidDeactivate(_ session: WCSession) {
        session.activate()
    }

    func sessionWatchStateDidChange(_ session: WCSession) {
        attemptPublishIfPossible(using: session)
    }

    func session(_ session: WCSession, didReceiveApplicationContext applicationContext: [String: Any]) {
        guard let data = applicationContext[CutbackShared.watchEnvelopeKey] as? Data else { return }
        guard let envelope = try? JSONDecoder().decode(CutbackSyncEnvelope.self, from: data) else { return }

        DispatchQueue.main.async { [weak self] in
            self?.onEnvelopeReceived?(envelope)
        }
    }

    func session(_ session: WCSession, didReceiveUserInfo userInfo: [String: Any] = [:]) {
        guard let data = userInfo[CutbackShared.watchEnvelopeKey] as? Data else { return }
        guard let envelope = try? JSONDecoder().decode(CutbackSyncEnvelope.self, from: data) else { return }

        DispatchQueue.main.async { [weak self] in
            self?.onEnvelopeReceived?(envelope)
        }
    }

    func session(
        _ session: WCSession,
        didReceiveMessage message: [String: Any],
        replyHandler: @escaping ([String: Any]) -> Void
    ) {
        guard message[CutbackShared.watchSyncRequestKey] as? Bool == true else { return }

        let envelopeData = latestEnvelopeData
            ?? CutbackShared.sharedDefaults.data(forKey: CutbackShared.syncEnvelopeKey)

        guard let envelopeData else {
            replyHandler([:])
            return
        }

        replyHandler([CutbackShared.watchEnvelopeKey: envelopeData])
        attemptPublishIfPossible(using: session)
    }

    private func attemptPublishIfPossible(using session: WCSession) {
        guard let latestEnvelopeData else { return }
        guard session.activationState == .activated else { return }
        guard session.isWatchAppInstalled else { return }

        do {
            try session.updateApplicationContext([CutbackShared.watchEnvelopeKey: latestEnvelopeData])
        } catch {
            return
        }

        session.outstandingUserInfoTransfers
            .filter { $0.userInfo[CutbackShared.watchEnvelopeKey] != nil }
            .forEach { $0.cancel() }

        session.transferUserInfo([CutbackShared.watchEnvelopeKey: latestEnvelopeData])
    }
}
#else
private final class WatchAppSyncHelper {
    var onEnvelopeReceived: ((CutbackSyncEnvelope) -> Void)?

    func activate() {}

    func publish(_ envelopeData: Data) {}

    func checkForNewerEnvelope(after revision: Date) -> CutbackSyncEnvelope? {
        nil
    }
}
#endif
