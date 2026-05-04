import Foundation
import SwiftUI

enum AppScreen {
    case home
    case history
    case stats
    case profile
}

struct OnboardingData {
    var name = ""
    var trackCigarettes = true
    var trackCoffee = true
    var cigaretteGoal = 5
    var coffeeGoal = 3
}

struct DayRecord: Identifiable {
    let id = UUID()
    let date: Date
    let shortName: String
    let fullName: String
    let symbol: String
    let coffee: Int
    let cigarettes: Int
    let breathingResets: Int

    var total: Int {
        coffee + cigarettes
    }

    init(date: Date, coffee: Int, cigarettes: Int, breathingResets: Int = 0) {
        let weekday = Calendar.current.component(.weekday, from: date)
        let details = Self.weekdayDetails[weekday] ?? ("Sun", "Sunday", "🌅")

        self.date = date
        self.shortName = details.shortName
        self.fullName = details.fullName
        self.symbol = details.symbol
        self.coffee = coffee
        self.cigarettes = cigarettes
        self.breathingResets = breathingResets
    }

    private static let weekdayDetails: [Int: (shortName: String, fullName: String, symbol: String)] = [
        1: ("Sun", "Sunday", "🌅"),
        2: ("Mon", "Monday", "🌙"),
        3: ("Tue", "Tuesday", "⭐"),
        4: ("Wed", "Wednesday", "🌟"),
        5: ("Thu", "Thursday", "💫"),
        6: ("Fri", "Friday", "✨"),
        7: ("Sat", "Saturday", "🎉")
    ]
}

func coffeeGradient(for count: Int, goal: Int) -> [Color] {
    let ratio = Double(count) / Double(max(goal, 1))

    switch ratio {
    case ..<0.5:
        return [Color(hex: "F2E7D8"), Color(hex: "E7D3BC"), Color(hex: "DDBB99")]
    case ..<0.75:
        return [Color(hex: "E6D0B4"), Color(hex: "D6B38D"), Color(hex: "C09268")]
    case ..<1.0:
        return [Color(hex: "CCA37A"), Color(hex: "B6865C"), Color(hex: "946948")]
    case 1.0:
        return [Color(hex: "A27853"), Color(hex: "845D3F"), Color(hex: "684730")]
    default:
        return [Color(hex: "7F5A3D"), Color(hex: "64462F"), Color(hex: "4B3423")]
    }
}

func cigaretteGradient(for count: Int, goal: Int) -> [Color] {
    let ratio = Double(count) / Double(max(goal, 1))

    switch ratio {
    case ..<0.5:
        return [Color(hex: "FCA5A5"), Color(hex: "F87171"), Color(hex: "EF4444")]
    case ..<0.75:
        return [Color(hex: "EF4444"), Color(hex: "DC2626"), Color(hex: "B91C1C")]
    case ..<1.0:
        return [Color(hex: "F54949"), Color(hex: "EF4444"), Color(hex: "E83535")]
    case 1.0:
        return [Color(hex: "FF3333"), Color(hex: "FF1F1F"), Color(hex: "F00000")]
    default:
        return [Color(hex: "DC2626"), Color(hex: "B91C1C"), Color(hex: "991B1B")]
    }
}

// MARK: - Premium Feature Models

enum LogTrigger: String, Codable, CaseIterable, Identifiable {
    case stress = "Stress"
    case social = "Social"
    case afterMeal = "After meal"
    case work = "Work"
    case boredom = "Boredom"
    case morning = "Morning routine"
    case craving = "Craving"
    case habit = "Habit"
    case celebration = "Celebration"
    case anxiety = "Anxiety"

    var id: String { rawValue }

    var icon: String {
        switch self {
        case .stress: return "bolt.heart"
        case .social: return "person.2"
        case .afterMeal: return "fork.knife"
        case .work: return "briefcase"
        case .boredom: return "clock"
        case .morning: return "sunrise"
        case .craving: return "flame"
        case .habit: return "arrow.clockwise"
        case .celebration: return "party.popper"
        case .anxiety: return "brain.head.profile"
        }
    }
}

struct HabitLogEntry: Codable, Identifiable {
    let id: UUID
    let date: Date
    let habit: HabitKind
    let triggers: [LogTrigger]

    init(date: Date = Date(), habit: HabitKind, triggers: [LogTrigger]) {
        self.id = UUID()
        self.date = date
        self.habit = habit
        self.triggers = triggers
    }
}

struct TaperPlanConfig: Codable, Equatable {
    let habit: HabitKind
    let startGoal: Int
    let targetGoal: Int
    let startDate: Date
    let durationWeeks: Int

    var endDate: Date {
        Calendar.current.date(byAdding: .weekOfYear, value: durationWeeks, to: startDate) ?? startDate
    }

    func goalForDate(_ date: Date = Date()) -> Int {
        let calendar = Calendar.current
        let weeksPassed = calendar.dateComponents([.weekOfYear], from: startDate, to: date).weekOfYear ?? 0
        let clampedWeeks = min(max(weeksPassed, 0), durationWeeks)
        let reduction = Double(startGoal - targetGoal) * (Double(clampedWeeks) / Double(max(durationWeeks, 1)))
        return max(targetGoal, startGoal - Int(reduction.rounded()))
    }

    var isActive: Bool {
        Date() < endDate
    }

    static func == (lhs: TaperPlanConfig, rhs: TaperPlanConfig) -> Bool {
        lhs.habit == rhs.habit && lhs.startGoal == rhs.startGoal &&
        lhs.targetGoal == rhs.targetGoal && lhs.startDate == rhs.startDate &&
        lhs.durationWeeks == rhs.durationWeeks
    }
}

struct ReminderTime: Codable, Identifiable, Equatable {
    let id: UUID
    let hour: Int
    let minute: Int

    init(hour: Int, minute: Int) {
        self.id = UUID()
        self.hour = hour
        self.minute = minute
    }

    var displayString: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "h:mm a"
        var components = DateComponents()
        components.hour = hour
        components.minute = minute
        let date = Calendar.current.date(from: components) ?? Date()
        return formatter.string(from: date)
    }
}

func formatCurrency(_ amount: Double, currencyCode: String) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .currency
    formatter.currencyCode = currencyCode
    formatter.maximumFractionDigits = amount.truncatingRemainder(dividingBy: 1) == 0 ? 0 : 2
    return formatter.string(from: NSNumber(value: amount)) ?? String(format: "%.0f", amount)
}

extension Color {
    static let cbBrandPurple = Color(hex: "3F6E6A")
    static let cbBrandPink = Color(hex: "79A67F")
    static let cbBrandBlue = Color(hex: "7AA7B6")
    static let cbCigaretteCoral = Color(hex: "D98A7B")
    static let cbCigaretteRed = Color(hex: "C86B5A")
    static let cbCoffeeAmber = Color(hex: "C8A27A")
    static let cbCoffeeOrange = Color(hex: "A77A53")
    static let cbMindfulTeal = Color(hex: "6FA59A")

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
