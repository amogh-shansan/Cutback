import SwiftUI

struct HistoryScreen: View {
    let records: [DayRecord]

    private var maxTotal: Int {
        records.map(\.total).max() ?? 1
    }

    private var displayRecords: [DayRecord] {
        records.reversed()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("7-Day History")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.black)

            Text("Your consumption journey this week")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)

            ForEach(Array(displayRecords.enumerated()), id: \.element.id) { index, record in
                HistoryDayCard(
                    record: record,
                    isToday: index == 0,
                    intensity: CGFloat(record.total) / CGFloat(max(maxTotal, 1))
                )
            }

            SurfaceCard(
                background: AnyShapeStyle(LinearGradient(colors: [Color(hex: "EAF4FF"), Color(hex: "DFF7FF")], startPoint: .topLeading, endPoint: .bottomTrailing)),
                borderColor: Color.blue.opacity(0.2)
            ) {
                VStack(alignment: .leading, spacing: 10) {
                    Label("Weekly Insight", systemImage: "lightbulb.fill")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.black)
                    Text("Tracking your habits helps identify patterns and make healthier choices.")
                        .font(.system(size: 16, weight: .medium))
                        .foregroundStyle(.black)
                    Text("Tip: Gradual reduction works best")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .background(Color.blue.opacity(0.12), in: Capsule())
                }
            }
        }
    }
}

struct WeeklyStatsScreen: View {
    let weekData: [DayRecord]
    let todayCoffee: Int
    let todayCigarettes: Int

    private var weekCoffeeTotal: Int {
        weekData.reduce(0) { $0 + $1.coffee }
    }

    private var weekCigaretteTotal: Int {
        weekData.reduce(0) { $0 + $1.cigarettes }
    }

    private var coffeeAverage: Double {
        Double(weekCoffeeTotal) / Double(max(weekData.count, 1))
    }

    private var cigaretteAverage: Double {
        Double(weekCigaretteTotal) / Double(max(weekData.count, 1))
    }

    private var totalTracked: Double {
        Double(max(weekCoffeeTotal + weekCigaretteTotal, 1))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            Text("Weekly Stats")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.black)

            Text("Your consumption patterns this week")
                .font(.system(size: 17, weight: .medium))
                .foregroundStyle(.secondary)

            HStack(spacing: 14) {
                StatsCard(
                    title: "Coffee",
                    subtitle: "Daily Avg",
                    value: coffeeAverage.formatted(.number.precision(.fractionLength(1))),
                    unit: "cups per day",
                    totalText: "Week Total: \(weekCoffeeTotal) cups",
                    habit: .coffee,
                    colors: [.cbCoffeeAmber, .cbCoffeeOrange]
                )
                StatsCard(
                    title: "Cigarettes",
                    subtitle: "Daily Avg",
                    value: cigaretteAverage.formatted(.number.precision(.fractionLength(1))),
                    unit: "per day",
                    totalText: "Week Total: \(weekCigaretteTotal)",
                    habit: .cigarettes,
                    colors: [.cbBrandPurple, .cbBrandPink]
                )
            }

            SurfaceCard {
                VStack(alignment: .leading, spacing: 18) {
                    Label("Distribution", systemImage: "chart.bar.fill")
                        .font(.system(size: 20, weight: .bold))

                    DistributionRow(
                        title: "Coffee",
                        habit: .coffee,
                        percentage: Double(weekCoffeeTotal) / totalTracked,
                        colors: [.cbCoffeeAmber, .cbCoffeeOrange]
                    )
                    DistributionRow(
                        title: "Cigarettes",
                        habit: .cigarettes,
                        percentage: Double(weekCigaretteTotal) / totalTracked,
                        colors: [.cbBrandPurple, .cbBrandPink]
                    )
                }
            }

            SurfaceCard(background: AnyShapeStyle(LinearGradient(colors: [Color.white, Color.white.opacity(0.92)], startPoint: .top, endPoint: .bottom))) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("Today Snapshot")
                        .font(.system(size: 20, weight: .bold))
                    Text("Coffee: \(todayCoffee) • Cigarettes: \(todayCigarettes)")
                        .font(.system(size: 16, weight: .semibold))
                        .foregroundStyle(.secondary)
                }
            }
        }
    }
}

struct HistoryDayCard: View {
    let record: DayRecord
    let isToday: Bool
    let intensity: CGFloat

    var body: some View {
        SurfaceCard(
            background: AnyShapeStyle(Color.white),
            borderColor: isToday ? Color.purple.opacity(0.24) : Color.gray.opacity(0.08),
            shadowColor: .purple.opacity(0.12)
        ) {
            HStack(alignment: .top, spacing: 14) {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(dayBadgeFill)
                    .frame(width: 70, height: 70)
                    .overlay {
                        VStack(spacing: 4) {
                            Text(record.symbol)
                                .font(.system(size: 24))
                            Text(record.shortName)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(isToday ? .white : .primary)
                        }
                    }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Text(record.fullName)
                            .font(.system(size: 18, weight: .bold))
                        Spacer()
                        if isToday {
                            Text("TODAY")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundStyle(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(
                                    LinearGradient(
                                        colors: [.cbBrandPurple, .cbBrandPink],
                                        startPoint: .leading,
                                        endPoint: .trailing
                                    ),
                                    in: Capsule()
                                )
                        }
                    }

                    HStack(spacing: 14) {
                        metricDots(count: record.coffee, tint: [Color(hex: "FF9D1A"), Color(hex: "FF7A00")], habit: .coffee)

                        Rectangle()
                            .fill(Color.gray.opacity(0.18))
                            .frame(width: 1, height: 24)

                        metricDots(count: record.cigarettes, tint: [.cbBrandPurple, .cbBrandPink], habit: .cigarettes)
                    }

                    HStack(spacing: 10) {
                        Text("\(record.total) total")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(statusColor)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(statusColor.opacity(0.12), in: Capsule())

                        Text(statusText)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(statusColor)
                    }
                }
            }
            .background(alignment: .leading) {
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .fill(statusColor.opacity(0.08))
                    .frame(maxWidth: .infinity)
                    .scaleEffect(x: intensity, y: 1, anchor: .leading)
            }
        }
    }

    private var dayBadgeFill: some ShapeStyle {
        if isToday {
            return AnyShapeStyle(LinearGradient(colors: [.cbBrandPurple, .cbBrandPink], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else if record.total > 8 {
            return AnyShapeStyle(LinearGradient(colors: [Color(hex: "FFE5E7"), Color(hex: "FFD6DE")], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else if record.total > 5 {
            return AnyShapeStyle(LinearGradient(colors: [Color(hex: "FFF4C9"), Color(hex: "FFE89A")], startPoint: .topLeading, endPoint: .bottomTrailing))
        } else {
            return AnyShapeStyle(LinearGradient(colors: [Color(hex: "E0F8E6"), Color(hex: "CFF1D6")], startPoint: .topLeading, endPoint: .bottomTrailing))
        }
    }

    private var statusText: String {
        if record.total > 8 { return "⚠ High intake" }
        if record.total > 5 { return "⚡ Moderate" }
        if record.total == 0 { return "🎯 Perfect day!" }
        return "✓ Good control"
    }

    private var statusColor: Color {
        if record.total > 8 { return Color(hex: "D84F5A") }
        if record.total > 5 { return Color(hex: "D39B00") }
        return Color(hex: "35A85B")
    }

    private func metricDots(count: Int, tint: [Color], habit: HabitKind) -> some View {
        HStack(spacing: 6) {
            HStack(spacing: 4) {
                ForEach(0..<min(count, 5), id: \.self) { _ in
                    Circle()
                        .fill(LinearGradient(colors: tint, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 11, height: 11)
                }
                if count > 5 {
                    Text("+\(count - 5)")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(tint.first ?? .primary)
                }
            }

            Text("\(count)")
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(tint.first ?? .primary)
            HabitIcon(kind: habit, foreground: tint.first ?? .secondary, size: 12)
        }
    }
}

struct StatsCard: View {
    let title: String
    let subtitle: String
    let value: String
    let unit: String
    let totalText: String
    let habit: HabitKind
    let colors: [Color]

    var body: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 10) {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))
                        .frame(width: 42, height: 42)
                        .overlay {
                            HabitIcon(kind: habit, size: 22)
                        }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(title)
                            .font(.system(size: 12, weight: .bold))
                        Text(subtitle)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(colors.first ?? .secondary)
                    }
                }

                Text(value)
                    .font(.system(size: 42, weight: .black))
                    .foregroundStyle(colors.first ?? .primary)

                Text(unit)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.secondary)

                Text(totalText)
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(colors.first ?? .primary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 8)
                    .background((colors.first ?? .blue).opacity(0.1), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }
}

struct DistributionRow: View {
    let title: String
    let habit: HabitKind
    let percentage: Double
    let colors: [Color]

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    HabitIcon(kind: habit, foreground: colors.first ?? .primary, size: 14)
                    Text(title)
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(colors.first ?? .primary)
                }
                Spacer()
                Text("\((percentage * 100).rounded(.toNearestOrAwayFromZero), format: .number.precision(.fractionLength(0)))%")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundStyle(colors.first ?? .primary)
            }

            GeometryReader { geometry in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Color.gray.opacity(0.12))
                    Capsule()
                        .fill(LinearGradient(colors: colors, startPoint: .leading, endPoint: .trailing))
                        .frame(width: geometry.size.width * percentage)
                }
            }
            .frame(height: 12)
        }
    }
}
