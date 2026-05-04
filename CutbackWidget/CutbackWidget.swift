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
    let isPremium: Bool
}

private enum WidgetRoute {
    case home
    case paywall
    case monthlyInsights

    var url: URL {
        switch self {
        case .home:
            return URL(string: "cutback://home")!
        case .paywall:
            return URL(string: "cutback://paywall")!
        case .monthlyInsights:
            return URL(string: "cutback://monthly-insights")!
        }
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
        trackedDays: 1,
        cigarettePrice: 0,
        coffeePrice: 0,
        currencyCode: "USD"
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

struct CutbackWidgetProvider: TimelineProvider {
    let mode: CutbackWidgetMode

    func placeholder(in context: Context) -> CutbackWidgetEntry {
        CutbackWidgetEntry(date: .now, metric: previewMetric, isPremium: false)
    }

    func getSnapshot(in context: Context, completion: @escaping (CutbackWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<CutbackWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = nextWidgetRefreshDate(intervalMinutes: 15)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private var previewMetric: WidgetMetric {
        switch mode {
        case .cigarettes:
            return WidgetMetric(
                title: mode.title,
                symbol: mode.symbol,
                count: 2,
                goal: 5,
                accent: cigaretteColor(count: 2, goal: 5),
                weekTotal: 11,
                lifetimeTotal: 48,
                trackedDays: 7
            )
        case .coffee:
            return WidgetMetric(
                title: mode.title,
                symbol: mode.symbol,
                count: 1,
                goal: 3,
                accent: coffeeColor(count: 1, goal: 3),
                weekTotal: 9,
                lifetimeTotal: 36,
                trackedDays: 7
            )
        }
    }

    private func loadEntry() -> CutbackWidgetEntry {
        let defaults = WidgetShared.sharedDefaults
        let isPremium = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)

        if isPremium {
            return CutbackWidgetEntry(date: .now, metric: mode.metric(from: loadSnapshot(defaults: defaults)), isPremium: true)
        }

        return CutbackWidgetEntry(date: .now, metric: previewMetric, isPremium: false)
    }

    private func loadSnapshot(defaults: UserDefaults) -> CutbackWidgetSnapshot {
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
                trackedDays: max(weekRecords.count, 1),
                cigarettePrice: state.cigarettePrice,
                coffeePrice: state.coffeePrice,
                currencyCode: state.currencyCode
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

struct PremiumInsightsEntry: TimelineEntry {
    let date: Date
    let snapshot: PremiumInsightsSnapshot
}

struct PremiumInsightsSnapshot {
    let isPremium: Bool
    let months: [WidgetMonthHeatmap]
    let bestStreak: Int
    let averageActiveDays: Int

    static let preview = PremiumInsightsSnapshot(
        isPremium: false,
        months: WidgetMonthHeatmap.previewMonths(),
        bestStreak: 6,
        averageActiveDays: 14
    )

    static let lockedPreview = PremiumInsightsSnapshot(
        isPremium: false,
        months: WidgetMonthHeatmap.previewMonths(),
        bestStreak: 0,
        averageActiveDays: 0
    )
}

struct WidgetMonthHeatmap: Hashable {
    let label: String
    let cells: [WidgetHeatmapCell]

    static func previewMonths(referenceDate: Date = .now) -> [WidgetMonthHeatmap] {
        let calendar = Calendar.current
        return (0..<3).compactMap { offset in
            let month = calendar.date(byAdding: .month, value: offset - 2, to: referenceDate) ?? referenceDate
            return buildMonth(for: month, calendar: calendar) { date in
                let day = calendar.component(.day, from: date)
                if calendar.isDate(date, inSameDayAs: referenceDate) {
                    return 0.85
                }
                return day.isMultiple(of: 5) ? 0.75 : (day.isMultiple(of: 3) ? 0.35 : 0.12)
            }
        }
    }
}

struct WidgetHeatmapCell: Hashable {
    let dayNumber: Int?
    let intensity: Double
    let isToday: Bool
    let isFuture: Bool
}

struct PremiumInsightsWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PremiumInsightsEntry {
        PremiumInsightsEntry(date: .now, snapshot: .preview)
    }

    func getSnapshot(in context: Context, completion: @escaping (PremiumInsightsEntry) -> Void) {
        completion(PremiumInsightsEntry(date: .now, snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PremiumInsightsEntry>) -> Void) {
        let entry = PremiumInsightsEntry(date: .now, snapshot: loadSnapshot())
        let nextRefresh = nextWidgetRefreshDate(intervalMinutes: 30)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> PremiumInsightsSnapshot {
        let defaults = WidgetShared.sharedDefaults
        let isPremium = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)

        guard isPremium else {
            return .lockedPreview
        }

        if let state = loadPersistedWidgetState(defaults: defaults) {
            return premiumInsightsSnapshot(from: state, isPremium: true)
        }

        return .lockedPreview
    }
}

struct CutbackWidgetEntryView: View {
    let entry: CutbackWidgetEntry

    var body: some View {
        let content = ZStack(alignment: .topLeading) {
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

                    if entry.isPremium {
                        WidgetIncrementButton(metric: entry.metric)
                    } else {
                        previewBadge(label: "PRO", systemImage: "lock.fill")
                    }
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

                if !entry.isPremium {
                    lockedFooter
                        .padding(.top, 10)
                }
            }
            .padding(18)
        }

        content
            .widgetURL(entry.isPremium ? WidgetRoute.home.url : WidgetRoute.paywall.url)
        .containerBackground(.clear, for: .widget)
    }

    private var statusText: String {
        if !entry.isPremium {
            return "Unlock live tracking"
        }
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

    private func previewBadge(label: String, systemImage: String) -> some View {
        Label(label, systemImage: systemImage)
            .font(.system(size: 9, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.16), in: Capsule())
    }

    private var lockedFooter: some View {
        HStack(spacing: 5) {
            Image(systemName: "crown.fill")
                .font(.system(size: 9, weight: .black))
            Text("Unlock Pro")
                .font(.system(size: 9, weight: .black, design: .rounded))
                .lineLimit(1)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(.white.opacity(0.92))
        .padding(.horizontal, 9)
        .padding(.vertical, 7)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

struct CutbackMediumWidgetEntryView: View {
    let entry: CutbackWidgetEntry

    var body: some View {
        let content = ZStack(alignment: .topLeading) {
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
                    HStack(spacing: 8) {
                        Text(entry.metric.title)
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(.white)

                        if !entry.isPremium {
                            previewBadge(label: "PREVIEW", systemImage: "lock.fill")
                        }
                    }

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

                    if entry.isPremium {
                        WidgetIncrementButton(metric: entry.metric)
                    } else {
                        lockedCallout
                    }
                }
            }
            .padding(18)
        }

        content
            .widgetURL(entry.isPremium ? WidgetRoute.home.url : WidgetRoute.paywall.url)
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
        if !entry.isPremium {
            return "Premium widget preview"
        }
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

    private func previewBadge(label: String, systemImage: String) -> some View {
        Label(label, systemImage: systemImage)
            .font(.system(size: 9, weight: .black, design: .rounded))
            .foregroundStyle(.white)
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .background(.white.opacity(0.16), in: Capsule())
    }

    private var lockedCallout: some View {
        VStack(alignment: .trailing, spacing: 6) {
            Text("Unlock live widgets")
                .font(.system(size: 11, weight: .black, design: .rounded))
                .foregroundStyle(.white)
            Text("Counts, quick log, and goal progress require Pro.")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.84))
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 122, alignment: .trailing)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

struct PremiumInsightsWidgetEntryView: View {
    let entry: PremiumInsightsEntry

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(backgroundGradient)

            Circle()
                .fill(Color.white.opacity(0.07))
                .frame(width: 150, height: 150)
                .offset(x: 160, y: -78)

            VStack(alignment: .leading, spacing: 8) {
                header(
                    title: "Monthly Patterns",
                    subtitle: entry.snapshot.isPremium ? "3-month heatmap" : "Preview"
                )

                HStack(alignment: .top, spacing: 6) {
                    ForEach(entry.snapshot.months, id: \.label) { month in
                        MiniMonthHeatmap(
                            month: month,
                            isPremium: entry.snapshot.isPremium,
                            cellHeight: 7,
                            spacing: 2
                        )
                    }
                }
                .frame(maxHeight: .infinity, alignment: .top)

                if !entry.snapshot.isPremium {
                    lockedFooter(title: "Unlock full heatmaps and streak patterns")
                }
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
        }
        .widgetURL(entry.snapshot.isPremium ? WidgetRoute.monthlyInsights.url : WidgetRoute.paywall.url)
        .containerBackground(.clear, for: .widget)
    }

    private var backgroundGradient: LinearGradient {
        LinearGradient(
            colors: [
                Color(red: 0.102, green: 0.180, blue: 0.255),
                Color(red: 0.149, green: 0.345, blue: 0.420),
                Color(red: 0.286, green: 0.620, blue: 0.580)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
    }

    private func header(title: String, subtitle: String) -> some View {
        HStack(alignment: .top) {
            VStack(alignment: .leading, spacing: 3) {
                Text(title)
                    .font(.system(size: 15, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.85)
                Text(subtitle)
                    .font(.system(size: 8, weight: .bold, design: .rounded))
                    .foregroundStyle(.white.opacity(0.74))
            }

            Spacer(minLength: 6)

            Label(entry.snapshot.isPremium ? "PRO" : "PREVIEW", systemImage: entry.snapshot.isPremium ? "sparkles" : "lock.fill")
                .font(.system(size: 8, weight: .black, design: .rounded))
                .foregroundStyle(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(.white.opacity(0.14), in: Capsule())
        }
    }

    private func lockedFooter(title: String) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "crown.fill")
                .font(.system(size: 10, weight: .black))
            Text(title)
                .font(.system(size: 10, weight: .black, design: .rounded))
                .lineLimit(2)
                .minimumScaleFactor(0.85)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 9)
        .padding(.vertical, 8)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

private struct MiniMonthHeatmap: View {
    let month: WidgetMonthHeatmap
    let isPremium: Bool
    var cellHeight: CGFloat = 10
    var spacing: CGFloat = 3

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(month.label)
                .font(.system(size: 8, weight: .black, design: .rounded))
                .foregroundStyle(.white.opacity(0.82))

            let columns = Array(repeating: GridItem(.flexible(), spacing: spacing), count: 7)
            LazyVGrid(columns: columns, spacing: spacing) {
                ForEach(Array(month.cells.enumerated()), id: \.offset) { _, cell in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(cellColor(for: cell))
                        .frame(height: cellHeight)
                        .overlay {
                            if cell.isToday {
                                RoundedRectangle(cornerRadius: 3, style: .continuous)
                                    .stroke(.white.opacity(0.9), lineWidth: 1)
                            }
                        }
                }
            }
            .opacity(isPremium ? 1 : 0.78)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func cellColor(for cell: WidgetHeatmapCell) -> Color {
        if cell.dayNumber == nil || cell.isFuture {
            return .white.opacity(0.06)
        }

        let baseOpacity = isPremium ? 1.0 : 0.7
        switch cell.intensity {
        case 0:
            return .white.opacity(0.12 * baseOpacity)
        case ..<0.25:
            return Color(red: 0.420, green: 0.773, blue: 0.500).opacity(baseOpacity)
        case ..<0.5:
            return Color(red: 0.965, green: 0.796, blue: 0.290).opacity(baseOpacity)
        case ..<0.75:
            return Color(red: 0.961, green: 0.620, blue: 0.243).opacity(baseOpacity)
        default:
            return Color(red: 0.929, green: 0.369, blue: 0.294).opacity(baseOpacity)
        }
    }
}

struct PremiumMomentumEntry: TimelineEntry {
    let date: Date
    let snapshot: PremiumMomentumSnapshot
}

struct PremiumMomentumSnapshot {
    let isPremium: Bool
    let currentStreak: Int
    let steadyDays: Int
    let headline: String
    let detail: String
    let strip: [MomentumDayState]

    static let lockedPreview = PremiumMomentumSnapshot(
        isPremium: false,
        currentStreak: 0,
        steadyDays: 0,
        headline: "Mindful Momentum",
        detail: "Subscribe to unlock recovery streaks and steady-day widgets.",
        strip: MomentumDayState.preview
    )
}

struct MomentumDayState: Hashable {
    let intensity: Double
    let isToday: Bool

    static let preview: [MomentumDayState] = (0..<14).map { index in
        MomentumDayState(
            intensity: index.isMultiple(of: 5) ? 0.2 : (index.isMultiple(of: 3) ? 0.65 : 0.95),
            isToday: index == 13
        )
    }
}

struct PremiumMomentumWidgetProvider: TimelineProvider {
    func placeholder(in context: Context) -> PremiumMomentumEntry {
        PremiumMomentumEntry(date: .now, snapshot: .lockedPreview)
    }

    func getSnapshot(in context: Context, completion: @escaping (PremiumMomentumEntry) -> Void) {
        completion(PremiumMomentumEntry(date: .now, snapshot: loadSnapshot()))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<PremiumMomentumEntry>) -> Void) {
        let entry = PremiumMomentumEntry(date: .now, snapshot: loadSnapshot())
        let nextRefresh = nextWidgetRefreshDate(intervalMinutes: 30)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private func loadSnapshot() -> PremiumMomentumSnapshot {
        let defaults = WidgetShared.sharedDefaults
        let isPremium = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)

        guard isPremium else {
            return .lockedPreview
        }

        if let state = loadPersistedWidgetState(defaults: defaults) {
            return premiumMomentumSnapshot(from: state)
        }

        return .lockedPreview
    }
}

struct PremiumMomentumWidgetEntryView: View {
    let entry: PremiumMomentumEntry

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.157, green: 0.220, blue: 0.196),
                            Color(red: 0.286, green: 0.486, blue: 0.427),
                            Color(red: 0.855, green: 0.721, blue: 0.471)
                        ],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(.white.opacity(0.07))
                .frame(width: 130, height: 130)
                .offset(x: -88, y: -58)

            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Mindful Momentum")
                            .font(.system(size: 16, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                        Text(entry.snapshot.isPremium ? "Motivation at a glance" : "Locked preview")
                            .font(.system(size: 9, weight: .bold, design: .rounded))
                            .foregroundStyle(.white.opacity(0.74))
                    }

                    Spacer(minLength: 8)

                    Label(entry.snapshot.isPremium ? "PRO" : "PREVIEW", systemImage: entry.snapshot.isPremium ? "heart.text.square.fill" : "lock.fill")
                        .font(.system(size: 9, weight: .black, design: .rounded))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(.white.opacity(0.14), in: Capsule())
                }

                if entry.snapshot.isPremium {
                    HStack(spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("\(entry.snapshot.currentStreak)")
                                .font(.system(size: 36, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .monospacedDigit()
                            Text("steady days")
                                .font(.system(size: 10, weight: .bold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.76))
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            MomentumStripView(strip: entry.snapshot.strip, isPremium: true)
                            Text(entry.snapshot.headline)
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            Text(entry.snapshot.detail)
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.82))
                                .lineLimit(2)
                        }
                    }
                } else {
                    VStack(alignment: .leading, spacing: 10) {
                        MomentumStripView(strip: entry.snapshot.strip, isPremium: false)

                        VStack(alignment: .leading, spacing: 3) {
                            Text("Unlock streaks and supportive momentum nudges.")
                                .font(.system(size: 12, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .lineLimit(2)
                            Text("A premium widget that keeps your progress visible without opening the app.")
                                .font(.system(size: 10, weight: .semibold, design: .rounded))
                                .foregroundStyle(.white.opacity(0.82))
                                .lineLimit(2)
                        }
                    }
                }

                Spacer(minLength: 0)

                HStack(spacing: 8) {
                    momentumFooter(label: "Current", value: entry.snapshot.isPremium ? "\(entry.snapshot.currentStreak)d" : "Locked")
                    momentumFooter(label: "Steady 14", value: entry.snapshot.isPremium ? "\(entry.snapshot.steadyDays)" : "Preview")
                }
            }
            .padding(14)
        }
        .widgetURL(entry.snapshot.isPremium ? WidgetRoute.home.url : WidgetRoute.paywall.url)
        .containerBackground(.clear, for: .widget)
    }

    private func momentumFooter(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(label)
                .font(.system(size: 9, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.system(size: 14, weight: .black, design: .rounded))
                .foregroundStyle(.white)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 10)
        .padding(.vertical, 8)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

private struct MomentumStripView: View {
    let strip: [MomentumDayState]
    let isPremium: Bool

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(strip.enumerated()), id: \.offset) { _, day in
                Capsule()
                    .fill(fill(for: day))
                    .frame(maxWidth: .infinity)
                    .frame(height: day.isToday ? 18 : 12)
                    .overlay {
                        if day.isToday {
                            Capsule()
                                .stroke(.white.opacity(0.9), lineWidth: 1)
                        }
                    }
            }
        }
    }

    private func fill(for day: MomentumDayState) -> Color {
        let opacity = isPremium ? 1.0 : 0.65
        switch day.intensity {
        case ..<0.3:
            return Color.white.opacity(0.18)
        case ..<0.7:
            return Color(red: 0.969, green: 0.760, blue: 0.427).opacity(opacity)
        default:
            return Color(red: 0.535, green: 0.859, blue: 0.667).opacity(opacity)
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

struct CutbackPremiumInsightsWidget: Widget {
    let kind = "CutbackPremiumInsightsWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PremiumInsightsWidgetProvider()) { entry in
            PremiumInsightsWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Cutback Habits - Insights")
        .description("Preview or unlock a premium three-month heatmap view from your Home Screen.")
        .supportedFamilies([.systemMedium])
        .contentMarginsDisabled()
    }
}

struct CutbackMindfulMomentumWidget: Widget {
    let kind = "CutbackMindfulMomentumWidget"

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: PremiumMomentumWidgetProvider()) { entry in
            PremiumMomentumWidgetEntryView(entry: entry)
        }
        .configurationDisplayName("Cutback Habits - Momentum")
        .description("A premium motivation widget showing steady-day streaks and mindful momentum.")
        .supportedFamilies([.systemMedium])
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

// MARK: - Spending Widgets

enum SpendingWidgetMode {
    case cigarettes
    case coffee

    var kind: String {
        switch self {
        case .cigarettes:
            return "CutbackCigaretteSpendingWidget"
        case .coffee:
            return "CutbackCoffeeSpendingWidget"
        }
    }

    var title: String {
        switch self {
        case .cigarettes:
            return "Cigarette Spending"
        case .coffee:
            return "Coffee Spending"
        }
    }

    var shortTitle: String {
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

    var colors: [Color] {
        switch self {
        case .cigarettes:
            return [
                Color(red: 0.80, green: 0.30, blue: 0.28),
                Color(red: 0.93, green: 0.44, blue: 0.27)
            ]
        case .coffee:
            return [
                Color(red: 0.54, green: 0.38, blue: 0.23),
                Color(red: 0.76, green: 0.57, blue: 0.35)
            ]
        }
    }

    func isTrackingEnabled(in snapshot: CutbackWidgetSnapshot) -> Bool {
        switch self {
        case .cigarettes:
            return snapshot.trackCigarettes
        case .coffee:
            return snapshot.trackCoffee
        }
    }

    func unitPrice(in snapshot: CutbackWidgetSnapshot) -> Double {
        switch self {
        case .cigarettes:
            return snapshot.cigarettePrice
        case .coffee:
            return snapshot.coffeePrice
        }
    }

    func weekCount(in snapshot: CutbackWidgetSnapshot) -> Int {
        switch self {
        case .cigarettes:
            return snapshot.weekCigarettes
        case .coffee:
            return snapshot.weekCoffee
        }
    }

    func lifetimeCount(in snapshot: CutbackWidgetSnapshot) -> Int {
        switch self {
        case .cigarettes:
            return snapshot.lifetimeCigarettes
        case .coffee:
            return snapshot.lifetimeCoffee
        }
    }

    func weekSpend(in snapshot: CutbackWidgetSnapshot) -> Double {
        Double(weekCount(in: snapshot)) * unitPrice(in: snapshot)
    }

    func lifetimeSpend(in snapshot: CutbackWidgetSnapshot) -> Double {
        Double(lifetimeCount(in: snapshot)) * unitPrice(in: snapshot)
    }
}

struct SpendingWidgetEntry: TimelineEntry {
    let date: Date
    let mode: SpendingWidgetMode
    let snapshot: CutbackWidgetSnapshot
    let isPremium: Bool
}

struct SpendingWidgetProvider: TimelineProvider {
    let mode: SpendingWidgetMode

    func placeholder(in context: Context) -> SpendingWidgetEntry {
        SpendingWidgetEntry(date: .now, mode: mode, snapshot: previewSnapshot, isPremium: true)
    }

    func getSnapshot(in context: Context, completion: @escaping (SpendingWidgetEntry) -> Void) {
        completion(loadEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SpendingWidgetEntry>) -> Void) {
        let entry = loadEntry()
        let nextRefresh = nextWidgetRefreshDate(intervalMinutes: 15)
        completion(Timeline(entries: [entry], policy: .after(nextRefresh)))
    }

    private var previewSnapshot: CutbackWidgetSnapshot {
        CutbackWidgetSnapshot(
            userName: "Guest",
            trackCigarettes: true,
            trackCoffee: true,
            cigaretteGoal: 5,
            coffeeGoal: 3,
            todayCigarettes: 2,
            todayCoffee: 1,
            updatedAt: .now,
            weekCigarettes: 12,
            weekCoffee: 8,
            lifetimeCigarettes: 94,
            lifetimeCoffee: 71,
            trackedDays: 7,
            cigarettePrice: 1.8,
            coffeePrice: 4.5,
            currencyCode: "USD"
        )
    }

    private func loadEntry() -> SpendingWidgetEntry {
        let defaults = WidgetShared.sharedDefaults
        let isPremium = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)

        if isPremium {
            return SpendingWidgetEntry(date: .now, mode: mode, snapshot: loadSnapshot(defaults: defaults), isPremium: true)
        }

        return SpendingWidgetEntry(date: .now, mode: mode, snapshot: previewSnapshot, isPremium: false)
    }

    private func loadSnapshot(defaults: UserDefaults) -> CutbackWidgetSnapshot {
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
                trackedDays: max(weekRecords.count, 1),
                cigarettePrice: state.cigarettePrice,
                coffeePrice: state.coffeePrice,
                currencyCode: state.currencyCode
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

struct CutbackSpendingSmallWidgetView: View {
    let entry: SpendingWidgetEntry

    private var weekSpend: Double { entry.mode.weekSpend(in: entry.snapshot) }
    private var totalSpend: Double { entry.mode.lifetimeSpend(in: entry.snapshot) }
    private var unitPrice: Double { entry.mode.unitPrice(in: entry.snapshot) }
    private var weekCount: Int { entry.mode.weekCount(in: entry.snapshot) }
    private var hasPrice: Bool { unitPrice > 0 && entry.mode.isTrackingEnabled(in: entry.snapshot) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: entry.mode.colors,
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(.white.opacity(0.08))
                .frame(width: 100, height: 100)
                .offset(x: 60, y: -30)

            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(entry.mode.shortTitle)
                            .font(.system(size: 15, weight: .black))
                            .foregroundStyle(.white)
                        Text("This week")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.72))
                    }
                    Spacer(minLength: 4)
                    if !entry.isPremium {
                        Label("PRO", systemImage: "lock.fill")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 5)
                            .background(.white.opacity(0.16), in: Capsule())
                    }
                }

                Spacer(minLength: 4)

                if entry.isPremium && hasPrice {
                    spendingSummary
                } else {
                    Text(entry.isPremium ? "Set a \(entry.mode.shortTitle.lowercased()) price in Settings to track spending." : "Unlock Pro to track spending.")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.82))
                        .lineLimit(3)
                }

                Spacer(minLength: 0)

                if !entry.isPremium {
                    HStack(spacing: 4) {
                        Image(systemName: "crown.fill")
                            .font(.system(size: 9, weight: .black))
                        Text("Unlock Pro")
                            .font(.system(size: 9, weight: .black, design: .rounded))
                    }
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                }
            }
            .padding(16)
        }
        .widgetURL(entry.isPremium ? WidgetRoute.home.url : WidgetRoute.paywall.url)
        .containerBackground(.clear, for: .widget)
    }

    private var spendingSummary: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label {
                Text(widgetFormatCurrency(weekSpend, currencyCode: entry.snapshot.currencyCode))
                    .font(.system(size: 24, weight: .black, design: .rounded))
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                    .monospacedDigit()
            } icon: {
                Image(systemName: entry.mode.symbol)
                    .font(.system(size: 14, weight: .black))
                    .foregroundStyle(.white.opacity(0.92))
            }

            Text("\(weekCount) this week")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.76))

            Text("Total: \(widgetFormatCurrency(totalSpend, currencyCode: entry.snapshot.currencyCode))")
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .foregroundStyle(.white.opacity(0.76))
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }
}

struct CutbackSpendingMediumWidgetView: View {
    let entry: SpendingWidgetEntry

    private var weekSpend: Double { entry.mode.weekSpend(in: entry.snapshot) }
    private var totalSpend: Double { entry.mode.lifetimeSpend(in: entry.snapshot) }
    private var unitPrice: Double { entry.mode.unitPrice(in: entry.snapshot) }
    private var weekCount: Int { entry.mode.weekCount(in: entry.snapshot) }
    private var lifetimeCount: Int { entry.mode.lifetimeCount(in: entry.snapshot) }
    private var hasPrice: Bool { unitPrice > 0 && entry.mode.isTrackingEnabled(in: entry.snapshot) }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: entry.mode.colors + [entry.mode.colors.last ?? .white],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            Circle()
                .fill(.white.opacity(0.06))
                .frame(width: 140, height: 140)
                .offset(x: 200, y: -50)

            HStack(alignment: .top, spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 8) {
                        Text(entry.mode.title)
                            .font(.system(size: 16, weight: .black))
                            .foregroundStyle(.white)
                        if !entry.isPremium {
                            Label("PRO", systemImage: "lock.fill")
                                .font(.system(size: 9, weight: .black, design: .rounded))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 5)
                                .background(.white.opacity(0.16), in: Capsule())
                        }
                    }

                    Spacer(minLength: 4)

                    if entry.isPremium && hasPrice {
                        Text(widgetFormatCurrency(weekSpend, currencyCode: entry.snapshot.currencyCode))
                            .font(.system(size: 32, weight: .black, design: .rounded))
                            .foregroundStyle(.white)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.6)

                        Text("this week")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.white.opacity(0.76))
                            .padding(.top, 2)
                    } else {
                        Text(entry.isPremium ? "Set a \(entry.mode.shortTitle.lowercased()) price in Settings" : "Unlock spending insights")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.white.opacity(0.82))
                    }

                    Spacer(minLength: 0)
                }

                Spacer(minLength: 12)

                VStack(alignment: .trailing, spacing: 0) {
                    if entry.isPremium && hasPrice {
                        HStack(spacing: 6) {
                            mediumStatChip(label: "This week", value: "\(weekCount)")
                            mediumStatChip(label: "Unit price", value: widgetFormatCurrency(unitPrice, currencyCode: entry.snapshot.currencyCode))
                        }

                        Spacer(minLength: 0)

                        HStack(spacing: 6) {
                            mediumStatChip(label: "All time", value: widgetFormatCurrency(totalSpend, currencyCode: entry.snapshot.currencyCode))
                            mediumStatChip(label: "Total count", value: "\(lifetimeCount)")
                        }
                    } else if !entry.isPremium {
                        Spacer(minLength: 0)
                        HStack(spacing: 4) {
                            Image(systemName: "crown.fill")
                                .font(.system(size: 9, weight: .black))
                            Text("Unlock Pro")
                                .font(.system(size: 10, weight: .black, design: .rounded))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                }
            }
            .padding(18)
        }
        .widgetURL(entry.isPremium ? WidgetRoute.home.url : WidgetRoute.paywall.url)
        .containerBackground(.clear, for: .widget)
    }

    private func mediumStatChip(label: String, value: String) -> some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9, weight: .semibold, design: .rounded))
                .foregroundStyle(.white.opacity(0.72))
            Text(value)
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(.white)
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 6)
        .background(.white.opacity(0.12), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

private struct SpendingWidgetSizeRouter: View {
    @Environment(\.widgetFamily) var family
    let entry: SpendingWidgetEntry

    var body: some View {
        switch family {
        case .systemMedium:
            CutbackSpendingMediumWidgetView(entry: entry)
        default:
            CutbackSpendingSmallWidgetView(entry: entry)
        }
    }
}

struct CutbackCigaretteSpendingWidget: Widget {
    let kind = SpendingWidgetMode.cigarettes.kind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendingWidgetProvider(mode: .cigarettes)) { entry in
            SpendingWidgetSizeRouter(entry: entry)
        }
        .configurationDisplayName("Cutback - Cigarette Spending")
        .description("Track weekly and total cigarette spending.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

struct CutbackCoffeeSpendingWidget: Widget {
    let kind = SpendingWidgetMode.coffee.kind

    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: SpendingWidgetProvider(mode: .coffee)) { entry in
            SpendingWidgetSizeRouter(entry: entry)
        }
        .configurationDisplayName("Cutback - Coffee Spending")
        .description("Track weekly and total coffee spending.")
        .supportedFamilies([.systemSmall, .systemMedium])
        .contentMarginsDisabled()
    }
}

private func widgetFormatCurrency(_ amount: Double, currencyCode: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = currencyCode
    formatter.maximumFractionDigits = amount.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
    return formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.0f", amount)
}

private func nextWidgetRefreshDate(intervalMinutes: Int, from referenceDate: Date = .now, calendar: Calendar = .current) -> Date {
    let intervalRefresh = calendar.date(byAdding: .minute, value: intervalMinutes, to: referenceDate) ?? referenceDate
    let startOfNextDay = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: referenceDate)) ?? intervalRefresh
    return min(intervalRefresh, startOfNextDay)
}

@main
struct CutbackWidgetBundle: WidgetBundle {
    var body: some Widget {
        CutbackCigarettesWidget()
        CutbackCoffeeWidget()
        CutbackPremiumInsightsWidget()
        CutbackMindfulMomentumWidget()
        CutbackCigaretteSpendingWidget()
        CutbackCoffeeSpendingWidget()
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
    static let widgetPremiumAccessKey = "cutback.widget.premium.access"
    static let widgetPendingRouteKey = "cutback.widget.pending.route"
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
            trackedDays: max(snapshotWeekRecords.count, 1),
            cigarettePrice: state.cigarettePrice,
            coffeePrice: state.coffeePrice,
            currencyCode: state.currencyCode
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
        var extended = state.extendedArchive
        extended.removeAll { calendar.isDate($0.date, inSameDayAs: storedDay) }
        extended.append(archivedToday)
        let oldestExtended = calendar.date(byAdding: .day, value: -90, to: currentDay) ?? currentDay
        extended = extended
            .filter { calendar.startOfDay(for: $0.date) >= oldestExtended }
            .sorted { $0.date < $1.date }
        updated.archivedDays = archive
        updated.extendedArchive = extended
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
    var extendedArchive: [WidgetArchivedDay]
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
        lifetimeCigarettes = try container.decodeIfPresent(Int.self, forKey: .lifetimeCigarettes) ?? todayCigarettes
        lifetimeCoffee = try container.decodeIfPresent(Int.self, forKey: .lifetimeCoffee) ?? todayCoffee
        trackingStartedAt = try container.decode(Date.self, forKey: .trackingStartedAt)
        lastEntryDate = try container.decode(Date.self, forKey: .lastEntryDate)
        archivedDays = try container.decodeIfPresent([WidgetArchivedDay].self, forKey: .archivedDays) ?? []
        cigaretteMindfulness = try container.decodeIfPresent(Bool.self, forKey: .cigaretteMindfulness) ?? true
        coffeeMindfulness = try container.decodeIfPresent(Bool.self, forKey: .coffeeMindfulness) ?? true
        cigaretteBreatheDuration = try container.decodeIfPresent(Int.self, forKey: .cigaretteBreatheDuration) ?? 60
        coffeeSipDuration = try container.decodeIfPresent(Int.self, forKey: .coffeeSipDuration) ?? 20
        extendedArchive = try container.decodeIfPresent([WidgetArchivedDay].self, forKey: .extendedArchive) ?? []
        cigarettePrice = try container.decodeIfPresent(Double.self, forKey: .cigarettePrice) ?? 0
        coffeePrice = try container.decodeIfPresent(Double.self, forKey: .coffeePrice) ?? 0
        currencyCode = try container.decodeIfPresent(String.self, forKey: .currencyCode) ?? "USD"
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
        archivedDays: [WidgetArchivedDay],
        cigaretteMindfulness: Bool,
        coffeeMindfulness: Bool,
        cigaretteBreatheDuration: Int,
        coffeeSipDuration: Int,
        extendedArchive: [WidgetArchivedDay],
        cigarettePrice: Double = 0,
        coffeePrice: Double = 0,
        currencyCode: String = "USD"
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
        self.extendedArchive = extendedArchive
        self.cigarettePrice = cigarettePrice
        self.coffeePrice = coffeePrice
        self.currencyCode = currencyCode
    }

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
            coffeeSipDuration: 20,
            extendedArchive: []
        )
    }
}

struct OpenPremiumInsightsIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Monthly Insights"
    static var description = IntentDescription("Opens Cutback to the monthly insights screen.")

    func perform() async throws -> some IntentResult {
        let defaults = WidgetShared.sharedDefaults
        let route = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)
            ? "monthly-insights"
            : "paywall"
        defaults.set(route, forKey: WidgetShared.widgetPendingRouteKey)
        defaults.synchronize()
        return .result(opensIntent: LaunchCutbackAppIntent())
    }
}

struct OpenMindfulMomentumIntent: AppIntent {
    static var title: LocalizedStringResource = "Open Cutback"
    static var description = IntentDescription("Opens Cutback to continue your momentum.")

    func perform() async throws -> some IntentResult {
        let defaults = WidgetShared.sharedDefaults
        let route = defaults.bool(forKey: WidgetShared.widgetPremiumAccessKey)
            ? "home"
            : "paywall"
        defaults.set(route, forKey: WidgetShared.widgetPendingRouteKey)
        defaults.synchronize()
        return .result(opensIntent: LaunchCutbackAppIntent())
    }
}

struct LaunchCutbackAppIntent: AppIntent {
    static var title: LocalizedStringResource = "Launch Cutback"
    static var openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        return .result()
    }
}

private func premiumInsightsSnapshot(from state: PersistedWidgetState, isPremium: Bool) -> PremiumInsightsSnapshot {
    let calendar = Calendar.current
    let months = (0..<3).compactMap { offset -> WidgetMonthHeatmap? in
        let month = calendar.date(byAdding: .month, value: offset - 2, to: state.lastEntryDate) ?? state.lastEntryDate
        return buildMonth(for: month, calendar: calendar) { date in
            let total = totalForDate(date, in: state, calendar: calendar)
            let maxTotal = maxMonthTotal(for: month, state: state, calendar: calendar)
            return maxTotal == 0 ? 0 : Double(total) / Double(maxTotal)
        }
    }

    return PremiumInsightsSnapshot(
        isPremium: isPremium,
        months: months,
        bestStreak: bestStreak(in: state, calendar: calendar),
        averageActiveDays: averageMonthlyActiveDays(in: state, calendar: calendar)
    )
}

private func loadPersistedWidgetState(defaults: UserDefaults) -> PersistedWidgetState? {
    if
        let envelopeData = defaults.data(forKey: WidgetShared.syncEnvelopeKey),
        let envelope = try? JSONDecoder().decode(WidgetSyncEnvelope.self, from: envelopeData),
        let state = try? JSONDecoder().decode(PersistedWidgetState.self, from: envelope.stateData)
    {
        return state
    }

    if
        let persistedData = defaults.data(forKey: WidgetShared.persistedStateKey),
        let state = try? JSONDecoder().decode(PersistedWidgetState.self, from: persistedData)
    {
        return state
    }

    return nil
}

private func premiumMomentumSnapshot(from state: PersistedWidgetState) -> PremiumMomentumSnapshot {
    let calendar = Calendar.current
    let strip = recentMomentumStrip(from: state, calendar: calendar)
    let currentStreak = currentSteadyStreak(in: state, calendar: calendar)
    let steadyDays = strip.filter { $0.intensity >= 0.7 }.count
    let headline: String
    let detail: String

    if currentStreak >= 5 {
        headline = "You are building a stable rhythm."
        detail = "Keep protecting the habits and moments that are helping this streak hold."
    } else if currentStreak >= 2 {
        headline = "Momentum is forming."
        detail = "A couple more steady days will turn this into a strong pattern."
    } else {
        headline = "Today can reset the tone."
        detail = "One lighter day is enough to restart momentum and make tomorrow easier."
    }

    return PremiumMomentumSnapshot(
        isPremium: true,
        currentStreak: currentStreak,
        steadyDays: steadyDays,
        headline: headline,
        detail: detail,
        strip: strip
    )
}

private func buildMonth(
    for month: Date,
    calendar: Calendar,
    intensityForDate: (Date) -> Double
) -> WidgetMonthHeatmap {
    let monthLabel = month.formatted(.dateTime.month(.abbreviated))
    let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
    let numberOfDays = calendar.range(of: .day, in: .month, for: monthStart)?.count ?? 30
    let leadingPadding = max(calendar.component(.weekday, from: monthStart) - 1, 0)
    let today = Date()

    var cells = Array(repeating: WidgetHeatmapCell(dayNumber: nil, intensity: 0, isToday: false, isFuture: false), count: leadingPadding)

    for day in 1...numberOfDays {
        var components = calendar.dateComponents([.year, .month], from: monthStart)
        components.day = day
        let date = calendar.date(from: components) ?? monthStart
        cells.append(
            WidgetHeatmapCell(
                dayNumber: day,
                intensity: intensityForDate(date),
                isToday: calendar.isDateInToday(date),
                isFuture: date > today
            )
        )
    }

    while cells.count < 42 {
        cells.append(WidgetHeatmapCell(dayNumber: nil, intensity: 0, isToday: false, isFuture: false))
    }

    return WidgetMonthHeatmap(label: monthLabel, cells: cells)
}

private func totalForDate(_ date: Date, in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let dayStart = calendar.startOfDay(for: date)
    let todayStart = calendar.startOfDay(for: state.lastEntryDate)

    if calendar.isDate(dayStart, inSameDayAs: todayStart) {
        return state.todayCoffee + state.todayCigarettes
    }

    return state.extendedArchive.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) }).map { $0.coffee + $0.cigarettes } ?? 0
}

private func maxMonthTotal(for month: Date, state: PersistedWidgetState, calendar: Calendar) -> Int {
    let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
    let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
    let totals = state.extendedArchive
        .filter { $0.date >= monthStart && $0.date < monthEnd }
        .map { $0.coffee + $0.cigarettes }
    let todayTotal = calendar.isDate(state.lastEntryDate, equalTo: monthStart, toGranularity: .month)
        ? state.todayCoffee + state.todayCigarettes
        : 0
    return max((totals + [todayTotal]).max() ?? 0, 0)
}

private func bestStreak(in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let today = calendar.startOfDay(for: state.lastEntryDate)
    let oldestDate = calendar.date(byAdding: .day, value: -89, to: today) ?? today

    var streak = 0
    var best = 0
    var cursor = oldestDate

    while cursor <= today {
        let total = totalForDate(cursor, in: state, calendar: calendar)
        if total == 0 {
            streak += 1
            best = max(best, streak)
        } else {
            streak = 0
        }

        cursor = calendar.date(byAdding: .day, value: 1, to: cursor) ?? today.addingTimeInterval(1)
    }

    return best
}

private func averageMonthlyActiveDays(in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let referenceMonth = calendar.date(from: calendar.dateComponents([.year, .month], from: state.lastEntryDate)) ?? state.lastEntryDate
    let months = (0..<3).compactMap { calendar.date(byAdding: .month, value: $0 - 2, to: referenceMonth) }
    let counts = months.map { month -> Int in
        let monthStart = calendar.date(from: calendar.dateComponents([.year, .month], from: month)) ?? month
        let monthEnd = calendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
        var activeDates = Set(state.extendedArchive.filter { $0.date >= monthStart && $0.date < monthEnd && ($0.coffee + $0.cigarettes) > 0 }.map { calendar.startOfDay(for: $0.date) })

        if calendar.isDate(state.lastEntryDate, equalTo: monthStart, toGranularity: .month),
           state.todayCoffee + state.todayCigarettes > 0 {
            activeDates.insert(calendar.startOfDay(for: state.lastEntryDate))
        }

        return activeDates.count
    }

    guard !counts.isEmpty else { return 0 }
    return Int((Double(counts.reduce(0, +)) / Double(counts.count)).rounded())
}

private func recentMomentumStrip(from state: PersistedWidgetState, calendar: Calendar) -> [MomentumDayState] {
    let today = calendar.startOfDay(for: state.lastEntryDate)

    return (0..<14).map { offset in
        let date = calendar.date(byAdding: .day, value: offset - 13, to: today) ?? today
        let isToday = calendar.isDate(date, inSameDayAs: today)
        return MomentumDayState(
            intensity: adherenceIntensity(for: date, in: state, calendar: calendar),
            isToday: isToday
        )
    }
}

private func currentSteadyStreak(in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let today = calendar.startOfDay(for: state.lastEntryDate)
    var streak = 0
    var cursor = today

    while adherenceIntensity(for: cursor, in: state, calendar: calendar) >= 0.7 {
        streak += 1
        guard let previous = calendar.date(byAdding: .day, value: -1, to: cursor) else { break }
        cursor = previous
    }

    return streak
}

private func adherenceIntensity(for date: Date, in state: PersistedWidgetState, calendar: Calendar) -> Double {
    let coffee = coffeeForDate(date, in: state, calendar: calendar)
    let cigarettes = cigarettesForDate(date, in: state, calendar: calendar)
    let total = coffee + cigarettes

    if total == 0 {
        return 1.0
    }

    let goal = max(combinedGoal(in: state), 1)
    if total <= goal {
        return 0.82
    }

    if total <= goal + 2 {
        return 0.52
    }

    return 0.18
}

private func combinedGoal(in state: PersistedWidgetState) -> Int {
    var goal = 0
    if state.trackCoffee {
        goal += state.coffeeGoal
    }
    if state.trackCigarettes {
        goal += state.cigaretteGoal
    }
    return max(goal, 1)
}

private func coffeeForDate(_ date: Date, in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let dayStart = calendar.startOfDay(for: date)
    let todayStart = calendar.startOfDay(for: state.lastEntryDate)

    if calendar.isDate(dayStart, inSameDayAs: todayStart) {
        return state.todayCoffee
    }

    return state.extendedArchive.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) })?.coffee ?? 0
}

private func cigarettesForDate(_ date: Date, in state: PersistedWidgetState, calendar: Calendar) -> Int {
    let dayStart = calendar.startOfDay(for: date)
    let todayStart = calendar.startOfDay(for: state.lastEntryDate)

    if calendar.isDate(dayStart, inSameDayAs: todayStart) {
        return state.todayCigarettes
    }

    return state.extendedArchive.first(where: { calendar.isDate($0.date, inSameDayAs: dayStart) })?.cigarettes ?? 0
}

extension WidgetMetric {
    var habitIntentValue: WidgetIntentHabit {
        title == "Cigarettes" ? .cigarettes : .coffee
    }
}
