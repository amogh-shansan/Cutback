import Charts
import SwiftUI
import WatchKit

struct ContentView: View {
    @StateObject private var store = WatchCutbackStore()
    @State private var selectedTrend: WatchTrendSelection = .total
    @State private var mindfulContext: WatchMindfulMomentContext?

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "F6F3EC"), Color(hex: "E7EFEA")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if store.hasCompletedOnboarding {
                TabView {
                    WatchDashboardScreen(
                        store: store,
                        onAdd: handleAdd(for:)
                    )
                    .tag(0)

                    WatchTrendsScreen(
                        store: store,
                        selectedTrend: $selectedTrend
                    )
                    .tag(1)
                }
                .tabViewStyle(.page(indexDisplayMode: .automatic))
            } else {
                WatchWaitingScreen()
            }
        }
        .onAppear {
            syncSelectedTrendToAvailableOptions()
        }
        .sheet(item: $mindfulContext) { context in
            WatchMindfulMomentView(context: context)
        }
    }

    private func handleAdd(for habit: WatchHabitKind) {
        WKInterfaceDevice.current().play(.click)

        withAnimation(.spring(response: 0.24, dampingFraction: 0.84)) {
            switch habit {
            case .cigarettes:
                store.addCigarette()
            case .coffee:
                store.addCoffee()
            }
        }

        guard store.isMindfulnessEnabled(for: habit) else { return }

        mindfulContext = WatchMindfulMomentContext(
            habit: habit,
            count: store.count(for: habit),
            goal: store.goal(for: habit),
            duration: store.mindfulnessDuration(for: habit)
        )
    }

    private func syncSelectedTrendToAvailableOptions() {
        let selections = store.availableTrendSelections()
        if let first = selections.first, !selections.contains(selectedTrend) {
            selectedTrend = first
        }
    }
}

private struct WatchWaitingScreen: View {
    var body: some View {
        VStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .fill(Color.white.opacity(0.72))
                    .frame(width: 58, height: 58)

                Image(systemName: "iphone.radiowaves.left.and.right")
                    .font(.system(size: 24, weight: .bold))
                    .foregroundStyle(Color(hex: "3F6E6A"))
            }

            Text("Finish setup on iPhone")
                .font(.system(size: 18, weight: .heavy))
                .multilineTextAlignment(.center)

            Text("Open Cutback on your phone first. The watch syncs in automatically.")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.black.opacity(0.58))
                .multilineTextAlignment(.center)
        }
        .padding(18)
    }
}

private struct WatchDashboardScreen: View {
    @ObservedObject var store: WatchCutbackStore
    let onAdd: (WatchHabitKind) -> Void

    private let calendar = Calendar.current

    private var currentWeekRecords: [WatchDayRecord] {
        let today = calendar.startOfDay(for: Date())
        return store.weekRecords.filter { calendar.isDate($0.date, equalTo: today, toGranularity: .weekOfYear) }
    }

    private var activeAward: WatchConsistencyAward? {
        let awards = consistencyTargets.compactMap { target -> WatchHabitAward? in
            guard target.loggedDays >= target.targetDays else { return nil }
            guard target.loggedDays == target.qualifyingDays else { return nil }
            return WatchHabitAward(habit: target.habit, loggedDays: target.loggedDays)
        }

        guard !awards.isEmpty else { return nil }
        return WatchConsistencyAward(habits: awards)
    }

    private var consistencyTargets: [WatchConsistencyTarget] {
        var targets: [WatchConsistencyTarget] = []

        if store.trackCigarettes {
            let loggedDays = currentWeekRecords.filter { $0.cigarettes > 0 }.count
            let qualifyingDays = currentWeekRecords.filter { $0.cigarettes > 0 && $0.cigarettes <= store.cigaretteGoal }.count
            targets.append(
                WatchConsistencyTarget(
                    habit: .cigarettes,
                    targetDays: 5,
                    loggedDays: loggedDays,
                    qualifyingDays: qualifyingDays
                )
            )
        }

        if store.trackCoffee {
            let loggedDays = currentWeekRecords.filter { $0.coffee > 0 }.count
            let qualifyingDays = currentWeekRecords.filter { $0.coffee > 0 && $0.coffee <= store.coffeeGoal }.count
            targets.append(
                WatchConsistencyTarget(
                    habit: .coffee,
                    targetDays: 3,
                    loggedDays: loggedDays,
                    qualifyingDays: qualifyingDays
                )
            )
        }

        return targets
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                header

                if let activeAward {
                    WatchAchievementCard(award: activeAward)
                }

                if store.trackCigarettes {
                    WatchHabitCounterCard(
                        habit: .cigarettes,
                        count: store.todayCigarettes,
                        goal: store.cigaretteGoal,
                        progress: store.progress(for: .cigarettes),
                        detailText: store.remainingOrOverText(for: .cigarettes),
                        colors: watchCigaretteGradient(for: store.todayCigarettes, goal: store.cigaretteGoal),
                        onAdd: { onAdd(.cigarettes) }
                    )
                }

                if store.trackCoffee {
                    WatchHabitCounterCard(
                        habit: .coffee,
                        count: store.todayCoffee,
                        goal: store.coffeeGoal,
                        progress: store.progress(for: .coffee),
                        detailText: store.remainingOrOverText(for: .coffee),
                        colors: watchCoffeeGradient(for: store.todayCoffee, goal: store.coffeeGoal),
                        onAdd: { onAdd(.coffee) }
                    )
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
        }
    }

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Cutback Habits")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundStyle(.black)

                Text(store.userName)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(.black.opacity(0.54))
            }

            Spacer(minLength: 8)

            Text("Today")
                .font(.system(size: 10, weight: .heavy))
                .foregroundStyle(Color(hex: "3F6E6A"))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color.white.opacity(0.9), in: Capsule())
        }
        .padding(.horizontal, 4)
    }
}

private struct WatchConsistencyTarget {
    let habit: WatchHabitKind
    let targetDays: Int
    let loggedDays: Int
    let qualifyingDays: Int
}

private struct WatchHabitAward {
    let habit: WatchHabitKind
    let loggedDays: Int

    var title: String {
        switch habit {
        case .cigarettes:
            return "Cigarette badge"
        case .coffee:
            return "Coffee badge"
        }
    }
}

private struct WatchConsistencyAward {
    let habits: [WatchHabitAward]

    var title: String {
        habits.count == 1 ? "\(habits[0].title) unlocked" : "Two badges unlocked"
    }
}

private struct WatchAchievementCard: View {
    let award: WatchConsistencyAward

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [Color(hex: "FFE36A"), Color(hex: "FFBB2F")],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Capsule()
                .fill(Color.white.opacity(0.16))
                .frame(width: 112, height: 16)
                .rotationEffect(.degrees(-16))
                .offset(x: 88, y: -4)

            HStack(spacing: 12) {
                Text(award.title)
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundStyle(.black)
                    .lineLimit(2)
                    .minimumScaleFactor(0.72)

                Spacer(minLength: 0)

                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.white.opacity(0.34))
                    .frame(width: 48, height: 48)
                    .overlay {
                        Image(systemName: "rosette")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(Color(hex: "CC8400"))
                    }
            }
            .padding(16)
        }
        .frame(height: 94)
        .clipShape(RoundedRectangle(cornerRadius: 26, style: .continuous))
        .shadow(color: .black.opacity(0.06), radius: 10, y: 6)
    }
}

private struct WatchHabitCounterCard: View {
    let habit: WatchHabitKind
    let count: Int
    let goal: Int
    let progress: Double
    let detailText: String
    let colors: [Color]
    let onAdd: () -> Void

    private var textColor: Color {
        count > goal ? .white : .black
    }

    private var iconCount: Int {
        min(max(goal, 1), 6)
    }

    private var statusText: String {
        if count == 0 {
            return "Fresh start"
        }
        return count <= goal ? "Within limit" : "Over limit"
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(LinearGradient(colors: colors, startPoint: .topLeading, endPoint: .bottomTrailing))

            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.16), .clear],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )

            decoration

            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 8) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .fill(textColor.opacity(0.12))
                            .frame(width: 30, height: 30)

                        Image(systemName: habit.iconName)
                            .font(.system(size: habit == .cigarettes ? 14 : 13, weight: .bold))
                            .foregroundStyle(textColor.opacity(0.9))
                    }

                    VStack(alignment: .leading, spacing: 2) {
                        Text(habit.title)
                            .font(.system(size: 15, weight: .heavy))
                            .foregroundStyle(textColor)
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)

                        Text(detailText)
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(textColor.opacity(0.68))
                            .lineLimit(1)
                    }

                    Spacer(minLength: 8)

                    Button(action: onAdd) {
                        Image(systemName: "plus")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundStyle(.black)
                            .frame(width: 34, height: 34)
                            .background(Color.white, in: RoundedRectangle(cornerRadius: 13, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(count)")
                        .font(.system(size: 34, weight: .heavy, design: .rounded))
                        .foregroundStyle(textColor)

                    Text("/\(goal)")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundStyle(textColor.opacity(0.72))
                }

                VStack(alignment: .leading, spacing: 8) {
                    GeometryReader { geometry in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(textColor.opacity(0.12))

                            Capsule()
                                .fill(textColor.opacity(0.9))
                                .frame(width: geometry.size.width * min(max(progress, 0), 1))
                        }
                    }
                    .frame(height: 8)

                    HStack(alignment: .bottom, spacing: 10) {
                        Text(statusText)
                            .font(.system(size: 11, weight: .bold))
                            .foregroundStyle(textColor.opacity(0.8))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(textColor.opacity(0.12), in: Capsule())

                        Spacer(minLength: 0)

                        LazyVGrid(
                            columns: Array(repeating: GridItem(.fixed(20), spacing: 6), count: 3),
                            spacing: 6
                        ) {
                            ForEach(0..<iconCount, id: \.self) { index in
                                ZStack {
                                    RoundedRectangle(cornerRadius: 8, style: .continuous)
                                        .fill(textColor.opacity(index < count ? 0.15 : 0.08))
                                        .frame(width: 20, height: 20)

                                    Image(systemName: habit.iconName)
                                        .font(.system(size: habit == .cigarettes ? 10 : 9, weight: .bold))
                                        .foregroundStyle(textColor.opacity(index < count ? 0.94 : 0.42))
                                }
                            }

                            if goal > iconCount {
                                Text("+\(goal - iconCount)")
                                    .font(.system(size: 9, weight: .heavy))
                                    .foregroundStyle(textColor.opacity(0.72))
                                    .frame(width: 20, height: 20)
                            }
                        }
                    }
                }
            }
            .padding(16)
        }
        .frame(maxWidth: .infinity)
        .frame(height: 176)
        .shadow(color: .black.opacity(0.08), radius: 12, y: 8)
    }

    @ViewBuilder
    private var decoration: some View {
        switch habit {
        case .cigarettes:
            ZStack {
                Capsule()
                    .fill(textColor.opacity(0.1))
                    .frame(width: 88, height: 18)
                    .rotationEffect(.degrees(-18))
                    .offset(x: 102, y: 24)

                Capsule()
                    .fill(textColor.opacity(0.08))
                    .frame(width: 74, height: 16)
                    .rotationEffect(.degrees(-18))
                    .offset(x: 118, y: 50)

                VStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { row in
                        HStack(spacing: 8) {
                            Capsule()
                                .fill(textColor.opacity(0.12 - Double(row) * 0.02))
                                .frame(width: 28 + CGFloat(row * 4), height: 10)
                                .rotationEffect(.degrees(-14))

                            Capsule()
                                .fill(textColor.opacity(0.08))
                                .frame(width: 22, height: 9)
                                .rotationEffect(.degrees(-14))
                        }
                    }
                }
                .offset(x: 112, y: 92)
            }
        case .coffee:
            ZStack {
                VStack(spacing: 7) {
                    ForEach(0..<3, id: \.self) { _ in
                        Capsule()
                            .fill(textColor.opacity(0.1))
                            .frame(width: 40, height: 9)
                            .rotationEffect(.degrees(-20))
                    }
                }
                .offset(x: 104, y: 32)

                RoundedRectangle(cornerRadius: 20, style: .continuous)
                    .fill(textColor.opacity(0.08))
                    .frame(width: 66, height: 34)
                    .offset(x: 102, y: 92)

                HStack(spacing: 8) {
                    ForEach(0..<3, id: \.self) { index in
                        Circle()
                            .fill(textColor.opacity(index == 1 ? 0.14 : 0.08))
                            .frame(width: index == 1 ? 16 : 12, height: index == 1 ? 16 : 12)
                    }
                }
                .offset(x: 120, y: 98)
            }
        }
    }
}

private struct WatchTrendsScreen: View {
    @ObservedObject var store: WatchCutbackStore
    @Binding var selectedTrend: WatchTrendSelection

    private var selections: [WatchTrendSelection] {
        store.availableTrendSelections()
    }

    private var metricColor: Color {
        switch selectedTrend {
        case .cigarettes:
            return Color(hex: "F46C67")
        case .coffee:
            return Color(hex: "8B5E3C")
        case .total:
            return Color(hex: "3F6E6A")
        }
    }

    private var chartRecords: [WatchDayRecord] {
        let records = store.weekRecords
        if let firstNonEmpty = records.firstIndex(where: { $0.total > 0 }) {
            return Array(records[firstNonEmpty...])
        }
        if let last = records.last {
            return [last]
        }
        return records
    }

    private var plotSeries: [WatchTrendSeries] {
        switch selectedTrend {
        case .cigarettes:
            return [
                WatchTrendSeries(
                    id: "cigarettes",
                    title: "Cigs",
                    points: chartRecords.enumerated().map { index, record in
                        WatchTrendPoint(dayIndex: index, date: record.date, dayLabel: record.shortName, value: record.cigarettes)
                    },
                    color: Color(hex: "F46C67")
                )
            ]
        case .coffee:
            return [
                WatchTrendSeries(
                    id: "coffee",
                    title: "Coffee",
                    points: chartRecords.enumerated().map { index, record in
                        WatchTrendPoint(dayIndex: index, date: record.date, dayLabel: record.shortName, value: record.coffee)
                    },
                    color: Color(hex: "8B5E3C")
                )
            ]
        case .total:
            var series: [WatchTrendSeries] = []

            if store.trackCigarettes {
                series.append(
                    WatchTrendSeries(
                        id: "cigarettes",
                        title: "Cigs",
                        points: chartRecords.enumerated().map { index, record in
                            WatchTrendPoint(dayIndex: index, date: record.date, dayLabel: record.shortName, value: record.cigarettes)
                        },
                        color: Color(hex: "F46C67")
                    )
                )
            }

            if store.trackCoffee {
                series.append(
                    WatchTrendSeries(
                        id: "coffee",
                        title: "Coffee",
                        points: chartRecords.enumerated().map { index, record in
                            WatchTrendPoint(dayIndex: index, date: record.date, dayLabel: record.shortName, value: record.coffee)
                        },
                        color: Color(hex: "8B5E3C")
                    )
                )
            }

            return series
        }
    }

    private var maxValue: Int {
        max(plotSeries.flatMap(\.points).map(\.value).max() ?? 0, 1)
    }

    private var axisStep: Int {
        let roughStep = max(1, Int(ceil(Double(maxValue) / 4.0)))

        switch roughStep {
        case 0...1:
            return 1
        case 2...3:
            return 2
        case 4...6:
            return 5
        default:
            return Int(ceil(Double(roughStep) / 5.0)) * 5
        }
    }

    private var chartUpperBound: Int {
        max(axisStep, Int(ceil(Double(maxValue) / Double(axisStep))) * axisStep)
    }

    private var yAxisValues: [Int] {
        Array(stride(from: 0, through: chartUpperBound, by: axisStep))
    }

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                Text("This Week")
                    .font(.system(size: 21, weight: .heavy))
                    .foregroundStyle(.black)
                    .padding(.horizontal, 4)

                if selections.count > 1 {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(selections) { selection in
                                WatchTrendChip(
                                    title: selection.title,
                                    isSelected: selectedTrend == selection
                                ) {
                                    withAnimation(.spring(response: 0.26, dampingFraction: 0.86)) {
                                        selectedTrend = selection
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 2)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(selectedTrend.title.uppercased())
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(metricColor)

                            Text("\(store.totalThisWeek(for: selectedTrend))")
                                .font(.system(size: 28, weight: .heavy, design: .rounded))
                                .foregroundStyle(.black)
                        }

                        Spacer(minLength: 8)

                        Text("\(store.averageThisWeek(for: selectedTrend).formatted(.number.precision(.fractionLength(1)))) avg/day")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundStyle(.black.opacity(0.54))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 6)
                            .background(Color(hex: "F4F1EA"), in: Capsule())
                    }

                    if plotSeries.count > 1 {
                        HStack(spacing: 10) {
                            ForEach(plotSeries) { series in
                                HStack(spacing: 4) {
                                    Circle()
                                        .fill(series.color)
                                        .frame(width: 7, height: 7)

                                    Text(series.title)
                                        .font(.system(size: 9, weight: .bold))
                                        .foregroundStyle(.black.opacity(0.66))
                                }
                            }
                        }
                    }

                    VStack(spacing: 4) {
                        Chart {
                            chartContent
                        }
                        .chartYScale(domain: 0...chartUpperBound)
                        .chartXAxis(.hidden)
                        .chartYAxis {
                            AxisMarks(position: .leading, values: yAxisValues) { value in
                                AxisGridLine(stroke: StrokeStyle(lineWidth: 0.8, dash: [2, 4]))
                                    .foregroundStyle(Color.black.opacity(0.08))
                                AxisTick().foregroundStyle(.clear)
                                AxisValueLabel {
                                    if let number = value.as(Int.self) {
                                        Text("\(number)")
                                            .font(.system(size: 8, weight: .bold))
                                            .foregroundStyle(.black.opacity(0.44))
                                    }
                                }
                            }
                        }
                        .chartPlotStyle { plotArea in
                            plotArea
                                .padding(.top, 8)
                                .padding(.bottom, 4)
                                .padding(.horizontal, 4)
                                .background(Color(hex: "FBF8F2"))
                                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                        }
                        .frame(height: 136)

                        HStack(spacing: 0) {
                            ForEach(chartRecords) { record in
                                Text(String(record.shortName.prefix(1)))
                                    .font(.system(size: 8, weight: .heavy))
                                    .foregroundStyle(.black.opacity(0.56))
                                    .frame(maxWidth: .infinity)
                            }
                        }
                        .padding(.leading, 18)
                        .padding(.trailing, 4)
                    }
                }
                .padding(14)
                .background(Color.white, in: RoundedRectangle(cornerRadius: 24, style: .continuous))
                .overlay {
                    RoundedRectangle(cornerRadius: 24, style: .continuous)
                        .stroke(Color.black.opacity(0.06), lineWidth: 1)
                }
                .shadow(color: .black.opacity(0.04), radius: 10, y: 6)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 10)
        }
        .onAppear {
            if let first = selections.first, !selections.contains(selectedTrend) {
                selectedTrend = first
            }
        }
    }

    @ChartContentBuilder
    private var chartContent: some ChartContent {
        ForEach(plotSeries) { series in
            ForEach(series.points) { point in
                BarMark(
                    x: .value("Day", point.dayLabel),
                    y: .value("Count", point.value)
                )
                .foregroundStyle(series.color)
                .cornerRadius(4)
                .position(by: .value("Type", series.id))
            }
        }
    }
}

private struct WatchTrendSeries: Identifiable {
    let id: String
    let title: String
    let points: [WatchTrendPoint]
    let color: Color
}

private struct WatchTrendPoint: Identifiable {
    let id = UUID()
    let dayIndex: Int
    let date: Date
    let dayLabel: String
    let value: Int
}

private struct WatchTrendChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(isSelected ? .white : .black.opacity(0.64))
                .padding(.horizontal, 12)
                .padding(.vertical, 7)
                .background(
                    isSelected
                        ? Color(hex: "3F6E6A")
                        : Color.white.opacity(0.76),
                    in: Capsule()
                )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    ContentView()
}
