import AppIntents
import Foundation
import SwiftUI
import WidgetKit

enum CutbackWidgetMode {
    case cigarettes
    case coffee

    var kind: String {
        switch self {
        case .cigarettes:
            return "CutbackCigarettesWidget"
        case .coffee:
            return "CutbackCoffeeWidget"
        }
    }

    var title: String {
        switch self {
        case .cigarettes:
            return "Cigarettes"
        case .coffee:
            return "Coffee"
        }
    }

    var symbol: String {
        switch self {
        case .cigarettes:
            return "flame.fill"
        case .coffee:
            return "cup.and.saucer.fill"
        }
    }

    func metric(from snapshot: CutbackWidgetSnapshot) -> WidgetMetric {
        switch self {
        case .cigarettes:
            return WidgetMetric(
                title: title,
                symbol: symbol,
                count: snapshot.todayCigarettes,
                goal: snapshot.cigaretteGoal,
                accent: cigaretteColor(count: snapshot.todayCigarettes, goal: snapshot.cigaretteGoal),
                weekTotal: snapshot.weekCigarettes,
                lifetimeTotal: snapshot.lifetimeCigarettes,
                trackedDays: snapshot.trackedDays
            )
        case .coffee:
            return WidgetMetric(
                title: title,
                symbol: symbol,
                count: snapshot.todayCoffee,
                goal: snapshot.coffeeGoal,
                accent: coffeeColor(count: snapshot.todayCoffee, goal: snapshot.coffeeGoal),
                weekTotal: snapshot.weekCoffee,
                lifetimeTotal: snapshot.lifetimeCoffee,
                trackedDays: snapshot.trackedDays
            )
        }
    }
}

struct WidgetMetric {
    let title: String
    let symbol: String
    let count: Int
    let goal: Int
    let accent: Color
    let weekTotal: Int
    let lifetimeTotal: Int
    let trackedDays: Int

    var weekAverage: Double {
        Double(weekTotal) / Double(max(trackedDays, 1))
    }
}

struct CutbackWidgetEntry: TimelineEntry {
    let date: Date
    let metric: WidgetMetric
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

    static let empty = CutbackWidgetSnapshot(
        userName: "Guest",
        trackCigarettes: true,
        trackCoffee: true,
        cigaretteGoal: 5,
        coffeeGoal: 3,
        todayCigarettes: 0,
        todayCoffee: 0,
        updatedAt: .now,
        weekCigarettes: 0,
        weekCoffee: 0,
        lifetimeCigarettes: 0,
        lifetimeCoffee: 0,
        trackedDays: 1
    )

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
        trackedDays: Int = 1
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
    }
}

struct CutbackWidgetProvider: TimelineProvider {
    let mode: CutbackWidgetMode

    func placeholder(in context: Context) -> CutbackWidgetEntry {
        CutbackWidgetEntry(date: .now, metric: mode.metric(from: .empty))
    }

    func getSnapshot(in context: Context, completion: @escaping (CutbackWidgetEntry) -> Void) {
        completion(CutbackWidgetEntry(date: .now, metric: mode.metric(from: loadSnapshot())))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CutbackWidgetEntry>) -> Void) {
        let entry = CutbackWidgetEntry(date: .now, metric: mode.metric(from: loadSnapshot()))
        let nextRefresh = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> CutbackWidgetSnapshot {
        let defaults = WidgetShared.sharedDefaults

        if
            let envelopeData = defaults.data(forKey: WidgetShared.syncEnvelopeKey),
            let envelope = try? JSONDecoder().decode(WidgetSyncEnvelope.self, from: envelopeData),
            let state = try? JSONDecoder().decode(PersistedWidgetState.self, from: envelope.stateData)
        {
            let weekRecords = widgetWeekRecords(from: state)
            return CutbackWidgetSnapshot(
                userName: state.userName,
                trackCigarettes: state.trackCigarettes,
                trackCoffee: state.trackCoffee,
                cigaretteGoal: state.cigaretteGoal,
                coffeeGoal: state.coffeeGoal,
                todayCigarettes: state.todayCigarettes,
                todayCoffee: state.todayCoffee,
                updatedAt: state.lastEntryDate,
                weekCigarettes: weekRecords.reduce(0) { $0 + $1.cigarettes },
                weekCoffee: weekRecords.reduce(0) { $0 + $1.coffee },
                lifetimeCigarettes: state.lifetimeCigarettes,
                lifetimeCoffee: state.lifetimeCoffee,
                trackedDays: max(weekRecords.count, 1)
            )
        }

        if
            let data = defaults.data(forKey: WidgetShared.widgetSnapshotKey),
            let snapshot = try? JSONDecoder().decode(CutbackWidgetSnapshot.self, from: data)
        {
            return snapshot
        }

        return .empty
    }

    private func widgetWeekRecords(from state: PersistedWidgetState) -> [WidgetArchivedDay] {
        let calendar = Calendar.current
        let startOfToday = calendar.startOfDay(for: state.lastEntryDate)
        let archiveByDate = Dictionary(uniqueKeysWithValues: state.archivedDays.map { (calendar.startOfDay(for: $0.date), $0) })

        return (0..<7).map { dayOffset in
            let date = calendar.date(byAdding: .day, value: dayOffset - 6, to: startOfToday) ?? startOfToday

            if calendar.isDate(date, inSameDayAs: startOfToday) {
                return WidgetArchivedDay(date: date, coffee: state.todayCoffee, cigarettes: state.todayCigarettes)
            }

            let archived = archiveByDate[calendar.startOfDay(for: date)]
            return WidgetArchivedDay(date: date, coffee: archived?.coffee ?? 0, cigarettes: archived?.cigarettes ?? 0)
        }
    }
}

struct CutbackWidgetEntryView: View {
    let entry: CutbackWidgetEntry

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(backgroundGradient)

            Circle()
                .strokeBorder(.white.opacity(0.18), lineWidth: 4)
                .frame(width: 92, height: 92)
                .offset(x: -26, y: 70)

            Capsule()
                .fill(.white.opacity(0.12))
                .frame(width: 112, height: 26)
                .rotationEffect(.degrees(-18))
                .offset(x: 88, y: 18)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(entry.metric.title)
                            .font(.system(size: 15, weight: .black))
                            .foregroundStyle(.white)
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)

                        Text("Today")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.76))
                    }

                    Spacer(minLength: 8)

                    WidgetIncrementButton(metric: entry.metric)
                }

                Spacer(minLength: 0)

                HStack(alignment: .lastTextBaseline, spacing: 4) {
                    Text("\(entry.metric.count)")
                        .font(.system(size: 44, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .monospacedDigit()
                    Text("/\(entry.metric.goal)")
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .foregroundStyle(.white.opacity(0.82))
                        .monospacedDigit()
                }

                VStack(alignment: .leading, spacing: 8) {
                    GeometryReader { geometry in
                        let progress = min(max(Double(entry.metric.count) / Double(max(entry.metric.goal, 1)), 0), 1)

                        Capsule()
                            .fill(.white.opacity(0.18))
                            .overlay(alignment: .leading) {
                                Capsule()
                                    .fill(.white.opacity(0.98))
                                    .frame(width: max(geometry.size.width * progress, progress == 0 ? 0 : 12))
                            }
                    }
                    .frame(height: 10)

                    Text(statusText)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.8))
                        .lineLimit(1)
                }
            }
            .padding(18)
        }
        .containerBackground(.clear, for: .widget)
    }

    private var statusText: String {
        if entry.metric.count == 0 {
            return "Fresh start"
        }

        if entry.metric.count > entry.metric.goal {
            return "Over daily goal"
        }

        return "\(max(entry.metric.goal - entry.metric.count, 0)) left today"
    }

    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [entry.metric.accent.opacity(0.94), secondaryBackgroundColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var secondaryBackgroundColor: Color {
        switch entry.metric.title {
        case "Cigarettes":
            return Color(red: 0.977, green: 0.709, blue: 0.522)
        default:
            return Color(red: 0.847, green: 0.655, blue: 0.447)
        }
    }
}

struct CutbackMediumWidgetEntryView: View {
    let entry: CutbackWidgetEntry

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(backgroundGradient)

            Circle()
                .strokeBorder(.white.opacity(0.18), lineWidth: 5)
                .frame(width: 140, height: 140)
                .offset(x: -36, y: 48)

            Capsule()
                .fill(.white.opacity(0.10))
                .frame(width: 150, height: 28)
                .rotationEffect(.degrees(-18))
                .offset(x: 200, y: 14)

            Capsule()
                .fill(.white.opacity(0.08))
                .frame(width: 110, height: 22)
                .rotationEffect(.degrees(-18))
                .offset(x: 220, y: 46)

            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    Text(entry.metric.title)
                        .font(.system(size: 16, weight: .black))
                        .foregroundStyle(.white)

                    Spacer(minLength: 4)

                    HStack(alignment: .lastTextBaseline, spacing: 4) {
                        Text("\(entry.metric.count)")
                            .font(.system(size: 48, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                        Text("/\(entry.metric.goal)")
                            .font(.system(size: 18, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.8))
                            .monospacedDigit()
                    }

                    Text(statusText)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.92))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.white.opacity(0.15), in: Capsule())
                        .padding(.top, 4)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 0) {
                    HStack(spacing: 6) {
                        mediumStatChip(label: "Week", value: "\(entry.metric.weekTotal)")
                        mediumStatChip(
                            label: "Avg",
                            value: entry.metric.weekAverage.formatted(.number.precision(.fractionLength(1)))
                        )
                        mediumStatChip(label: "Total", value: "\(entry.metric.lifetimeTotal)")
                    }

                    Spacer(minLength: 0)

                    WidgetIncrementButton(metric: entry.metric)
                }
            }
            .padding(18)
        }
        .containerBackground(.clear, for: .widget)
    }

    private func mediumStatChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.system(size: 14, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }

    private var statusText: String {
        if entry.metric.count == 0 {
            return "Fresh start"
        }

        if entry.metric.count > entry.metric.goal {
            return "Over daily goal"
        }

        return "\(max(entry.metric.goal - entry.metric.count, 0)) left today"
    }

    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [entry.metric.accent.opacity(0.94), secondaryBackgroundColor],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private var secondaryBackgroundColor: Color {
        switch entry.metric.title {
        case "Cigarettes":
            return Color(red: 0.977, green: 0.709, blue: 0.522)
        default:
            return Color(red: 0.847, green: 0.655, blue: 0.447)
        }
    }
}

struct CutbackCigarettesWidget: Widget {
    let kind: String = CutbackWidgetMode.cigarettes.kind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CutbackWidgetProvider(mode: .cigarettes)) { entry in
            CutbackWidgetSizeRouter(entry: entry)
        }
        .configurationDisplayName("Cutback Habits - Cigarettes")
        .description("Track today's cigarette count from your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct CutbackCoffeeWidget: Widget {
    let kind: String = CutbackWidgetMode.coffee.kind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: CutbackWidgetProvider(mode: .coffee)) { entry in
            CutbackWidgetSizeRouter(entry: entry)
        }
        .configurationDisplayName("Cutback Habits - Coffee")
        .description("Track today's coffee count from your Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

private struct CutbackWidgetSizeRouter: View {
    @Environment(\.widgetFamily) var family
    let entry: CutbackWidgetEntry

    var body: some View {
        switch family {
        case .systemMedium:
            CutbackMediumWidgetEntryView(entry: entry)
        default:
            CutbackWidgetEntryView(entry: entry)
        }
    }
}

private struct WidgetIncrementButton: View {
    let metric: WidgetMetric

    var body: some View {
        Button(intent: IncrementHabitIntent(habit: metric.habitIntentValue)) {
            Image(systemName: "plus")
                .font(.system(size: 15, weight: .black))
                .foregroundStyle(.black.opacity(0.82))
                .frame(width: 36, height: 36)
                .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
        .buttonStyle(.plain)
    }
}

@main
struct CutbackWidgetBundle: WidgetBundle {
    var body: some Widget {
        CutbackCigarettesWidget()
        CutbackCoffeeWidget()
    }
}

private func cigaretteColor(count: Int, goal: Int) -> Color {
    let ratio = Double(count) / Double(max(goal, 1))
    switch ratio {
    case ..<0.5:
        return Color(red: 0.972, green: 0.443, blue: 0.443)
    case ..<0.75:
        return Color(red: 0.863, green: 0.149, blue: 0.149)
    case ..<1.0:
        return Color(red: 0.937, green: 0.267, blue: 0.267)
    case 1.0:
        return Color(red: 1.0, green: 0.122, blue: 0.122)
    default:
        return Color(red: 0.725, green: 0.11, blue: 0.11)
    }
}

private func coffeeColor(count: Int, goal: Int) -> Color {
    let ratio = Double(count) / Double(max(goal, 1))
    switch ratio {
    case ..<0.5:
        return Color(red: 0.906, green: 0.827, blue: 0.553)
    case ..<0.75:
        return Color(red: 0.839, green: 0.639, blue: 0.408)
    case ..<1.0:
        return Color(red: 0.714, green: 0.525, blue: 0.361)
    case 1.0:
        return Color(red: 0.518, green: 0.365, blue: 0.247)
    default:
        return Color(red: 0.392, green: 0.275, blue: 0.184)
    }
}

enum WidgetIntentHabit: String, AppEnum, CaseIterable {
    case cigarettes
    case coffee

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Habit")
    }

    static var caseDisplayRepresentations: [WidgetIntentHabit : DisplayRepresentation] {
        [
            .cigarettes: DisplayRepresentation(title: "Cigarettes"),
            .coffee: DisplayRepresentation(title: "Coffee"),
        ]
    }
}

enum WidgetShared {
    static let appGroupIdentifier = "group.com.shansan.cutback.shared"
    static let persistedStateKey = "cutback.persisted.state"
    static let syncEnvelopeKey = "cutback.sync.envelope"
    static let widgetSnapshotKey = "cutback.widget.snapshot"
    static let syncDeviceIDKey = "cutback.sync.device.id"
    static let iCloudEnvelopeKey = "cutback.icloud.envelope"
    static let appGroupUpdateNotification = "group.com.shansan.cutback.shared.update"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
    }
}

struct WidgetSyncEnvelope: Codable {
    let revision: Date
    let sourceDeviceID: String
    let stateData: Data
}

struct IncrementHabitIntent: AppIntent {
    static var title: LocalizedStringResource = "Increment Habit"
    static var description = IntentDescription("Adds one cigarette or coffee from the widget without opening the app.")
    static var openAppWhenRun = false

    @Parameter(title: "Habit")
    var habit: WidgetIntentHabit

    init() {}

    init(habit: WidgetIntentHabit) {
        self.habit = habit
    }

    func perform() async throws -> some IntentResult {
        let defaults = WidgetShared.sharedDefaults
        let envelope = loadEnvelope(from: defaults)
        var state = decodeState(from: envelope) ?? .defaultState
        let calendar = Calendar.current
        let currentDay = calendar.startOfDay(for: Date())

        state = refreshedStateForToday(state, calendar: calendar, currentDay: currentDay)

        switch habit {
        case .cigarettes:
            state.todayCigarettes += 1
            state.lifetimeCigarettes += 1
        case .coffee:
            state.todayCoffee += 1
            state.lifetimeCoffee += 1
        }

        let stateData = try JSONEncoder().encode(state)
        let sourceDeviceID = defaults.string(forKey: WidgetShared.syncDeviceIDKey) ?? UUID().uuidString
        defaults.set(sourceDeviceID, forKey: WidgetShared.syncDeviceIDKey)

        let updatedEnvelope = WidgetSyncEnvelope(
            revision: Date(),
            sourceDeviceID: sourceDeviceID,
            stateData: stateData
        )
        let envelopeData = try JSONEncoder().encode(updatedEnvelope)

        defaults.set(stateData, forKey: WidgetShared.persistedStateKey)
        defaults.set(envelopeData, forKey: WidgetShared.syncEnvelopeKey)
        defaults.synchronize()
        notifyAppGroupStateUpdated()

        let snapshotWeekRecords = weekRecords(from: state, calendar: calendar)
        let snapshot = CutbackWidgetSnapshot(
            userName: state.userName,
            trackCigarettes: state.trackCigarettes,
            trackCoffee: state.trackCoffee,
            cigaretteGoal: state.cigaretteGoal,
            coffeeGoal: state.coffeeGoal,
            todayCigarettes: state.todayCigarettes,
            todayCoffee: state.todayCoffee,
            updatedAt: state.lastEntryDate,
            weekCigarettes: snapshotWeekRecords.reduce(0) { $0 + $1.cigarettes },
            weekCoffee: snapshotWeekRecords.reduce(0) { $0 + $1.coffee },
            lifetimeCigarettes: state.lifetimeCigarettes,
            lifetimeCoffee: state.lifetimeCoffee,
            trackedDays: max(snapshotWeekRecords.count, 1)
        )
        defaults.set(try JSONEncoder().encode(snapshot), forKey: WidgetShared.widgetSnapshotKey)
        defaults.synchronize()

        let cloudStore = NSUbiquitousKeyValueStore.default
        cloudStore.set(envelopeData, forKey: WidgetShared.iCloudEnvelopeKey)
        cloudStore.synchronize()

        WidgetCenter.shared.reloadAllTimelines()
        return .result()
    }

    private func loadEnvelope(from defaults: UserDefaults) -> WidgetSyncEnvelope {
        if let data = defaults.data(forKey: WidgetShared.syncEnvelopeKey),
           let envelope = try? JSONDecoder().decode(WidgetSyncEnvelope.self, from: data) {
            return envelope
        }

        let state = PersistedWidgetState.defaultState
        let stateData = (try? JSONEncoder().encode(state)) ?? Data()
        return WidgetSyncEnvelope(
            revision: state.lastEntryDate,
            sourceDeviceID: defaults.string(forKey: WidgetShared.syncDeviceIDKey) ?? UUID().uuidString,
            stateData: stateData
        )
    }

    private func decodeState(from envelope: WidgetSyncEnvelope) -> PersistedWidgetState? {
        try? JSONDecoder().decode(PersistedWidgetState.self, from: envelope.stateData)
    }

    private func refreshedStateForToday(
        _ state: PersistedWidgetState,
        calendar: Calendar,
        currentDay: Date
    ) -> PersistedWidgetState {
        let storedDay = calendar.startOfDay(for: state.lastEntryDate)
        guard currentDay > storedDay else {
            var updated = state
            updated.lastEntryDate = currentDay
            return updated
        }

        let archivedToday = WidgetArchivedDay(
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
                    archive.append(WidgetArchivedDay(date: missingDate, coffee: 0, cigarettes: 0))
                }
            }
        }

        let oldestAllowed = calendar.date(byAdding: .day, value: -6, to: currentDay) ?? currentDay
        archive = archive
            .filter { calendar.startOfDay(for: $0.date) >= oldestAllowed }
            .sorted { $0.date < $1.date }

        var updated = state
        updated.archivedDays = archive
        updated.todayCoffee = 0
        updated.todayCigarettes = 0
        updated.lastEntryDate = currentDay
        return updated
    }

    private func weekRecords(from state: PersistedWidgetState, calendar: Calendar) -> [WidgetArchivedDay] {
        let startOfToday = calendar.startOfDay(for: state.lastEntryDate)
        let archiveByDate = Dictionary(uniqueKeysWithValues: state.archivedDays.map { (calendar.startOfDay(for: $0.date), $0) })

        return (0..<7).map { dayOffset in
            let date = calendar.date(byAdding: .day, value: dayOffset - 6, to: startOfToday) ?? startOfToday

            if calendar.isDate(date, inSameDayAs: startOfToday) {
                return WidgetArchivedDay(date: date, coffee: state.todayCoffee, cigarettes: state.todayCigarettes)
            }

            let archived = archiveByDate[calendar.startOfDay(for: date)]
            return WidgetArchivedDay(date: date, coffee: archived?.coffee ?? 0, cigarettes: archived?.cigarettes ?? 0)
        }
    }

    private func notifyAppGroupStateUpdated() {
        let name = WidgetShared.appGroupUpdateNotification as CFString
        CFNotificationCenterPostNotification(
            CFNotificationCenterGetDarwinNotifyCenter(),
            CFNotificationName(name),
            nil,
            nil,
            true
        )
    }
}

struct WidgetArchivedDay: Codable {
    let date: Date
    let coffee: Int
    let cigarettes: Int
}

struct PersistedWidgetState: Codable {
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
    var archivedDays: [WidgetArchivedDay]
    var cigaretteMindfulness: Bool
    var coffeeMindfulness: Bool
    var cigaretteBreatheDuration: Int
    var coffeeSipDuration: Int

    static var defaultState: PersistedWidgetState {
        let today = Calendar.current.startOfDay(for: Date())
        return PersistedWidgetState(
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
            archivedDays: [],
            cigaretteMindfulness: true,
            coffeeMindfulness: true,
            cigaretteBreatheDuration: 60,
            coffeeSipDuration: 20
        )
    }
}

extension WidgetMetric {
    var habitIntentValue: WidgetIntentHabit {
        title == "Cigarettes" ? .cigarettes : .coffee
    }
}
