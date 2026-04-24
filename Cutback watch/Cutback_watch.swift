import SwiftUI
import WidgetKit

private enum WatchWidgetShared {
    static let appGroupIdentifier = "group.com.shansan.cutback.shared"
    static let widgetSnapshotKey = "cutback.watch.widget.snapshot"

    static var sharedDefaults: UserDefaults {
        UserDefaults(suiteName: appGroupIdentifier) ?? .standard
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

    static let placeholder = WatchWidgetSnapshot(
        updatedAt: .now,
        userName: "Guest",
        trackCigarettes: true,
        trackCoffee: true,
        cigaretteGoal: 5,
        coffeeGoal: 3,
        todayCigarettes: 2,
        todayCoffee: 1
    )
}

struct CounterEntry: TimelineEntry {
    let date: Date
    let configuration: ConfigurationAppIntent
    let snapshot: WatchWidgetSnapshot
}

struct Provider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> CounterEntry {
        CounterEntry(date: .now, configuration: .preview, snapshot: .placeholder)
    }

    func snapshot(for configuration: ConfigurationAppIntent, in context: Context) async -> CounterEntry {
        CounterEntry(date: .now, configuration: configuration, snapshot: Self.loadSnapshot())
    }

    func timeline(for configuration: ConfigurationAppIntent, in context: Context) async -> Timeline<CounterEntry> {
        let entry = CounterEntry(date: .now, configuration: configuration, snapshot: Self.loadSnapshot())
        let refreshDate = Calendar.current.date(byAdding: .minute, value: 15, to: .now) ?? .now.addingTimeInterval(900)
        return Timeline(entries: [entry], policy: .after(refreshDate))
    }

    func recommendations() -> [AppIntentRecommendation<ConfigurationAppIntent>] {
        let snapshot = Self.loadSnapshot()
        var recommendations: [AppIntentRecommendation<ConfigurationAppIntent>] = []

        if snapshot.trackCigarettes && snapshot.trackCoffee {
            recommendations.append(AppIntentRecommendation(intent: .total, description: "Combined daily total"))
        }
        if snapshot.trackCigarettes {
            recommendations.append(AppIntentRecommendation(intent: .cigarettes, description: "Today’s cigarette count"))
        }
        if snapshot.trackCoffee {
            recommendations.append(AppIntentRecommendation(intent: .coffee, description: "Today’s coffee count"))
        }

        return recommendations.isEmpty
            ? [AppIntentRecommendation(intent: .total, description: "Today’s total")]
            : recommendations
    }

    private static func loadSnapshot() -> WatchWidgetSnapshot {
        guard
            let data = WatchWidgetShared.sharedDefaults.data(forKey: WatchWidgetShared.widgetSnapshotKey),
            let snapshot = try? JSONDecoder().decode(WatchWidgetSnapshot.self, from: data)
        else {
            return .placeholder
        }

        return snapshot
    }
}

struct Cutback_watchEntryView: View {
    @Environment(\.widgetFamily) private var family

    let entry: CounterEntry

    private var value: Int {
        switch entry.configuration.habit {
        case .total:
            return entry.snapshot.todayCigarettes + entry.snapshot.todayCoffee
        case .cigarettes:
            return entry.snapshot.todayCigarettes
        case .coffee:
            return entry.snapshot.todayCoffee
        }
    }

    private var goal: Int {
        switch entry.configuration.habit {
        case .total:
            return (entry.snapshot.trackCigarettes ? entry.snapshot.cigaretteGoal : 0)
                + (entry.snapshot.trackCoffee ? entry.snapshot.coffeeGoal : 0)
        case .cigarettes:
            return entry.snapshot.cigaretteGoal
        case .coffee:
            return entry.snapshot.coffeeGoal
        }
    }

    private var tintColor: Color {
        switch entry.configuration.habit {
        case .total:
            return Color(hex: "3F6E6A")
        case .cigarettes:
            return Color(hex: "FF5A5F")
        case .coffee:
            return Color(hex: "A77A53")
        }
    }

    private var progressValue: Double {
        Double(value) / Double(max(goal, 1))
    }

    private var statusText: String {
        if value == 0 {
            return "Fresh start"
        }

        return value <= goal ? "Inside today’s limit" : "Past today’s limit"
    }

    private var meterCount: Int {
        min(max(goal, 1), 6)
    }

    var body: some View {
        switch family {
        case .accessoryCircular:
            circularView
        case .accessoryInline:
            inlineView
        default:
            rectangularView
        }
    }

    private var circularView: some View {
        Gauge(value: Double(value), in: 0...Double(max(goal, 1))) {
            Image(systemName: symbolName)
        } currentValueLabel: {
            Text("\(value)")
                .font(.system(size: 15, weight: .heavy, design: .rounded))
        }
        .gaugeStyle(.accessoryCircular)
        .tint(tintColor)
        .widgetAccentable()
    }

    private var inlineView: some View {
        HStack(spacing: 4) {
            Image(systemName: symbolName)
            Text("\(entry.configuration.habit.shortTitle) \(value)/\(goal)")
        }
        .widgetAccentable()
    }

    private var rectangularView: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Label(entry.configuration.habit.shortTitle, systemImage: symbolName)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(.secondary)

                Spacer(minLength: 4)

                Text(entry.date.formatted(.dateTime.weekday(.abbreviated)))
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(.secondary)
            }

            HStack(alignment: .firstTextBaseline, spacing: 3) {
                Text("\(value)")
                    .font(.system(size: 26, weight: .heavy, design: .rounded))

                Text("/\(goal)")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 4) {
                ForEach(0..<meterCount, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(index < value ? tintColor : Color.primary.opacity(0.12))
                        .frame(width: 12, height: 6)
                }

                if goal > meterCount {
                    Text("+\(goal - meterCount)")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(.secondary)
                }
            }

            ZStack(alignment: .leading) {
                Capsule()
                    .fill(Color.primary.opacity(0.08))

                Capsule()
                    .fill(tintColor)
                    .frame(width: 80 * min(max(progressValue, 0), 1), alignment: .leading)
            }
            .frame(height: 6)

            Text(statusText)
                .font(.system(size: 10, weight: .bold))
                .foregroundStyle(value <= goal || value == 0 ? tintColor : .secondary)
        }
        .containerBackground(.fill.tertiary, for: .widget)
    }

    private var symbolName: String {
        switch entry.configuration.habit {
        case .total:
            return "chart.bar.fill"
        case .cigarettes:
            return "cigarette"
        case .coffee:
            return "cup.and.saucer.fill"
        }
    }
}

struct Cutback_watch: Widget {
    let kind: String = "Cutback_watch"

    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: kind,
            intent: ConfigurationAppIntent.self,
            provider: Provider()
        ) { entry in
            Cutback_watchEntryView(entry: entry)
        }
        .configurationDisplayName("Cutback Counter")
        .description("See today’s cigarettes, coffee, or combined total on your watch.")
        .supportedFamilies([.accessoryRectangular, .accessoryCircular, .accessoryInline])
    }
}

private extension ConfigurationAppIntent {
    static var preview: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.habit = .total
        return intent
    }

    static var total: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.habit = .total
        return intent
    }

    static var cigarettes: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.habit = .cigarettes
        return intent
    }

    static var coffee: ConfigurationAppIntent {
        let intent = ConfigurationAppIntent()
        intent.habit = .coffee
        return intent
    }
}

private extension Color {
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

#Preview(as: .accessoryRectangular) {
    Cutback_watch()
} timeline: {
    CounterEntry(date: .now, configuration: .total, snapshot: .placeholder)
}
