import AppIntents
import WidgetKit

enum CounterWidgetHabit: String, AppEnum, CaseIterable {
    case total
    case cigarettes
    case coffee

    static var typeDisplayRepresentation: TypeDisplayRepresentation {
        TypeDisplayRepresentation(name: "Habit")
    }

    static var caseDisplayRepresentations: [CounterWidgetHabit : DisplayRepresentation] {
        [
            .total: DisplayRepresentation(title: "Total"),
            .cigarettes: DisplayRepresentation(title: "Cigarettes"),
            .coffee: DisplayRepresentation(title: "Coffee")
        ]
    }

    var title: String {
        switch self {
        case .total:
            return "Total"
        case .cigarettes:
            return "Cigarettes"
        case .coffee:
            return "Coffee"
        }
    }

    var shortTitle: String {
        switch self {
        case .total:
            return "Today"
        case .cigarettes:
            return "Cigs"
        case .coffee:
            return "Coffee"
        }
    }
}

struct ConfigurationAppIntent: WidgetConfigurationIntent {
    static var title: LocalizedStringResource { "Counter" }
    static var description: IntentDescription { "See today’s Cutback numbers at a glance." }

    @Parameter(title: "Habit", default: .total)
    var habit: CounterWidgetHabit
}
