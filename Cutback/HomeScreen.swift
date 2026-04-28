import Charts
import SwiftUI

struct HomeScreen: View {
    let userName: String
    let todayCoffee: Int
    let todayCigarettes: Int
    let lifetimeCoffee: Int
    let lifetimeCigarettes: Int
    let weekRecords: [DayRecord]
    let coffeeGoal: Int
    let cigaretteGoal: Int
    let trackCoffee: Bool
    let trackCigarettes: Bool
    let cigaretteBreatheDuration: Int
    let coffeeSipDuration: Int
    let onAddCoffee: () -> Void
    let onAddCigarette: () -> Void
    let onOpenCigaretteMindfulMoment: () -> Void
    let onOpenCoffeeMindfulMoment: () -> Void
    let onUpdateCigaretteMindfulDuration: (Int) -> Void
    let onUpdateCoffeeMindfulDuration: (Int) -> Void
    let onOpenHistory: () -> Void
    let onOpenProfile: () -> Void

    @State private var showAwardPopup = false
    @State private var presentedAwardKey: String?

    private let calendar = Calendar.current

    var body: some View {
        ReadableContent(maxWidth: 900) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(alignment: .center, spacing: 14) {
                    Text("Welcome back, \(userName)")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.black)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.white.opacity(0.72), in: Capsule())

                    Spacer()

                    SmallGlassButton(systemImage: "person.crop.circle.fill", action: onOpenProfile)
                }
                .padding(.horizontal, 20)
                .padding(.top, 24)
                .padding(.bottom, 18)

                if let dashboardStatus {
                    DashboardRewardCard(status: dashboardStatus)
                        .overlay(alignment: .bottom) {
                            Rectangle()
                                .fill(Color.black.opacity(0.05))
                                .frame(height: 1)
                        }
                }

                if trackCigarettes {
                    HabitDashboardCard(
                        title: "Cigarettes",
                        habit: .cigarettes,
                        count: todayCigarettes,
                        goal: cigaretteGoal,
                        lifetimeTotal: lifetimeCigarettes,
                        weekTotal: weekCigaretteTotal,
                        weekAverage: cigaretteAverage,
                        gradient: cigaretteGradient(for: todayCigarettes, goal: cigaretteGoal),
                        textColor: todayCigarettes > cigaretteGoal ? .white : .black,
                        onAdd: onAddCigarette
                    )
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(.white.opacity(0.14))
                            .frame(height: 1)
                    }
                }

                if trackCoffee {
                    HabitDashboardCard(
                        title: "Coffee",
                        habit: .coffee,
                        count: todayCoffee,
                        goal: coffeeGoal,
                        lifetimeTotal: lifetimeCoffee,
                        weekTotal: weekCoffeeTotal,
                        weekAverage: coffeeAverage,
                        gradient: coffeeGradient(for: todayCoffee, goal: coffeeGoal),
                        textColor: todayCoffee > coffeeGoal ? .white : .black,
                        onAdd: onAddCoffee
                    )
                    .overlay(alignment: .bottom) {
                        Rectangle()
                            .fill(Color.black.opacity(0.06))
                            .frame(height: 1)
                    }
                }

                if trackCigarettes || trackCoffee {
                    MindfulMomentsSection(
                        trackCigarettes: trackCigarettes,
                        trackCoffee: trackCoffee,
                        cigaretteBreatheDuration: cigaretteBreatheDuration,
                        coffeeSipDuration: coffeeSipDuration,
                        onOpenCigaretteMindfulMoment: onOpenCigaretteMindfulMoment,
                        onOpenCoffeeMindfulMoment: onOpenCoffeeMindfulMoment,
                        onUpdateCigaretteMindfulDuration: onUpdateCigaretteMindfulDuration,
                        onUpdateCoffeeMindfulDuration: onUpdateCoffeeMindfulDuration
                    )
                }

                WeeklyTrendCard(
                    records: currentWeekRecords,
                    trackCoffee: trackCoffee,
                    trackCigarettes: trackCigarettes,
                    onOpenHistory: onOpenHistory
                )
            }
        }
        .overlay(alignment: .top) {
            if let activeAward, showAwardPopup {
                AwardCelebrationPopup(award: activeAward)
                    .padding(.top, 88)
                    .padding(.horizontal, 20)
                    .transition(.move(edge: .top).combined(with: .opacity).combined(with: .scale(scale: 0.92)))
                    .zIndex(20)
            }
        }
        .onAppear(perform: refreshAwardPopup)
        .onChange(of: awardKey) {
            refreshAwardPopup()
        }
    }

    private var dashboardStatus: DashboardRewardStatus? {
        activeAward.map(DashboardRewardStatus.award)
    }

    private var consistencyTargets: [ConsistencyTarget] {
        var targets: [ConsistencyTarget] = []

        if trackCigarettes {
            targets.append(
                ConsistencyTarget(
                    habit: .cigarettes,
                    targetDays: 5,
                    loggedDays: cigaretteLoggedDaysThisWeek,
                    qualifyingDays: cigaretteUnderLimitDaysThisWeek
                )
            )
        }

        if trackCoffee {
            targets.append(
                ConsistencyTarget(
                    habit: .coffee,
                    targetDays: 3,
                    loggedDays: coffeeLoggedDaysThisWeek,
                    qualifyingDays: coffeeUnderLimitDaysThisWeek
                )
            )
        }

        return targets
    }

    private var activeAward: ConsistencyAward? {
        let awards = consistencyTargets.compactMap { target -> HabitAward? in
            guard target.loggedDays >= target.targetDays else { return nil }
            guard target.loggedDays == target.qualifyingDays else { return nil }
            return HabitAward(habit: target.habit, loggedDays: target.loggedDays, targetDays: target.targetDays)
        }

        guard !awards.isEmpty else { return nil }
        return ConsistencyAward(habits: awards)
    }

    private var awardKey: String? {
        activeAward?.key
    }

    private var currentWeekRecords: [DayRecord] {
        let today = calendar.startOfDay(for: Date())
        return weekRecords.filter { calendar.isDate($0.date, equalTo: today, toGranularity: .weekOfYear) }
    }

    private var cigaretteLoggedDaysThisWeek: Int {
        currentWeekRecords.filter { $0.cigarettes > 0 }.count
    }

    private var cigaretteUnderLimitDaysThisWeek: Int {
        currentWeekRecords.filter { $0.cigarettes > 0 && $0.cigarettes <= cigaretteGoal }.count
    }

    private var coffeeLoggedDaysThisWeek: Int {
        currentWeekRecords.filter { $0.coffee > 0 }.count
    }

    private var coffeeUnderLimitDaysThisWeek: Int {
        currentWeekRecords.filter { $0.coffee > 0 && $0.coffee <= coffeeGoal }.count
    }

    private var weekCoffeeTotal: Int {
        weekRecords.reduce(0) { $0 + $1.coffee }
    }

    private var weekCigaretteTotal: Int {
        weekRecords.reduce(0) { $0 + $1.cigarettes }
    }

    private var trackedDays: Int {
        max(weekRecords.count, 1)
    }

    private var coffeeAverage: Double {
        Double(weekCoffeeTotal) / Double(trackedDays)
    }

    private var cigaretteAverage: Double {
        Double(weekCigaretteTotal) / Double(trackedDays)
    }

    private func refreshAwardPopup() {
        guard let awardKey else {
            withAnimation(.easeOut(duration: 0.2)) {
                showAwardPopup = false
            }
            return
        }

        guard presentedAwardKey != awardKey else { return }

        presentedAwardKey = awardKey

        withAnimation(.spring(response: 0.5, dampingFraction: 0.82)) {
            showAwardPopup = true
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.9) {
            guard presentedAwardKey == awardKey else { return }
            withAnimation(.easeOut(duration: 0.28)) {
                showAwardPopup = false
            }
        }
    }
}

private struct ConsistencyTarget {
    let habit: HabitKind
    let targetDays: Int
    let loggedDays: Int
    let qualifyingDays: Int
}

private struct HabitAward {
    let habit: HabitKind
    let loggedDays: Int
    let targetDays: Int

    var title: String {
        switch habit {
        case .cigarettes:
            return "Cigarette badge"
        case .coffee:
            return "Coffee badge"
        }
    }

    var message: String {
        switch habit {
        case .cigarettes:
            return "\(loggedDays) logged days this week, all within your cigarette limit."
        case .coffee:
            return "\(loggedDays) logged days this week, all within your coffee limit."
        }
    }

    var keyPart: String {
        switch habit {
        case .cigarettes:
            return "c\(loggedDays)"
        case .coffee:
            return "f\(loggedDays)"
        }
    }
}

private struct ConsistencyAward {
    let habits: [HabitAward]

    var key: String {
        habits.map(\.keyPart).sorted().joined(separator: "-")
    }

    var eyebrow: String {
        habits.count > 1 ? "Consistency Awards" : "Consistency Award"
    }

    var title: String {
        if habits.count == 1 {
            return "\(habits[0].title) unlocked"
        }

        return "Two badges unlocked"
    }

    var popupMessage: String {
        if habits.count == 1 {
            return habits[0].message
        }

        return "Cigarettes hit 5 under-limit logged days, and coffee hit 3."
    }
}

private enum DashboardRewardStatus {
    case award(ConsistencyAward)

    var eyebrow: String {
        switch self {
        case .award(let award):
            return award.eyebrow
        }
    }

    var badges: [HabitAward] {
        switch self {
        case .award(let award):
            return award.habits
        }
    }

    var backgroundColors: [Color] {
        switch self {
        case .award:
            return [Color(hex: "FFE36A"), Color(hex: "FFBB2F")]
        }
    }
}

private struct DashboardRewardCard: View {
    let status: DashboardRewardStatus

    var body: some View {
        ZStack(alignment: .topLeading) {
            LinearGradient(
                colors: status.backgroundColors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )

            Capsule()
                .fill(Color.white.opacity(0.16))
                .frame(width: 144, height: 18)
                .rotationEffect(.degrees(-16))
                .offset(x: 118, y: -10)

            VStack(alignment: .leading, spacing: 12) {
                Text(status.eyebrow.uppercased())
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .foregroundStyle(.black.opacity(0.44))
                    .tracking(0.8)

                HStack(spacing: 10) {
                    ForEach(status.badges, id: \.keyPart) { badge in
                        badgeChip(badge)
                    }
                }
            }
            .padding(20)
        }
        .frame(maxWidth: .infinity)
    }

    private func badgeChip(_ badge: HabitAward) -> some View {
        HStack(spacing: 10) {
            ZStack {
                Circle()
                    .fill(Color.white.opacity(0.38))
                    .frame(width: 42, height: 42)

                Image(systemName: "trophy.fill")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundStyle(Color(hex: "A26C1A"))
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(badge.title)
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(.black)

                Text("\(badge.loggedDays)/\(badge.targetDays) days on target")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.56))
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.28), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
    }
}

private struct MindfulMomentsSection: View {
    let trackCigarettes: Bool
    let trackCoffee: Bool
    let cigaretteBreatheDuration: Int
    let coffeeSipDuration: Int
    let onOpenCigaretteMindfulMoment: () -> Void
    let onOpenCoffeeMindfulMoment: () -> Void
    let onUpdateCigaretteMindfulDuration: (Int) -> Void
    let onUpdateCoffeeMindfulDuration: (Int) -> Void

    var body: some View {
        VStack(spacing: 0) {
            if trackCigarettes {
                MindfulMomentCard(
                    title: "Breathing reset",
                    duration: cigaretteBreatheDuration,
                    subtitle: "Guided breath",
                    durationOptions: [30, 45, 60],
                    decorativeKind: .breathing,
                    accent: Color(hex: "4FC3F7"),
                    background: [Color(hex: "EAF7FF"), Color(hex: "D8F0FF")],
                    actionTitle: "Start",
                    action: onOpenCigaretteMindfulMoment,
                    onSelectDuration: onUpdateCigaretteMindfulDuration
                ) {
                    BreathingResetGraphic()
                }
            }

            if trackCoffee {
                MindfulMomentCard(
                    title: "Coffee slow sip",
                    duration: coffeeSipDuration,
                    subtitle: "Savor break",
                    durationOptions: [10, 20, 30],
                    decorativeKind: .coffee,
                    accent: Color(hex: "A0603A"),
                    background: [Color(hex: "F6EADB"), Color(hex: "EAD8C0")],
                    actionTitle: "Start",
                    action: onOpenCoffeeMindfulMoment,
                    onSelectDuration: onUpdateCoffeeMindfulDuration
                ) {
                    CoffeeSlowSipGraphic()
                }
            }
        }
    }
}

private struct MindfulMomentCard<Graphic: View>: View {
    enum DecorativeKind {
        case breathing
        case coffee
    }

    let title: String
    let duration: Int
    let subtitle: String
    let durationOptions: [Int]
    let decorativeKind: DecorativeKind
    let accent: Color
    let background: [Color]
    let actionTitle: String
    let action: () -> Void
    let onSelectDuration: (Int) -> Void
    @ViewBuilder let graphic: Graphic

    var body: some View {
        ZStack {
            patternOverlay
            decorativeOverlay

            Button(action: action) {
                HStack(alignment: .center, spacing: 20) {
                    ZStack {
                        Circle()
                            .fill(Color.white.opacity(0.22))
                            .frame(width: 128, height: 128)

                        Circle()
                            .stroke(Color.white.opacity(0.4), lineWidth: 1)
                            .frame(width: 128, height: 128)

                        graphic
                            .frame(width: 108, height: 108)
                    }

                    VStack(alignment: .leading, spacing: 10) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text(title)
                                .font(.system(size: 17, weight: .bold))
                                .foregroundStyle(.black)
                                .multilineTextAlignment(.leading)
                                .fixedSize(horizontal: false, vertical: true)

                            Text(subtitle)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(accent.opacity(0.82))

                            Text(descriptionText)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(.black.opacity(0.58))
                                .padding(.top, 4)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)

                        Spacer(minLength: 36)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.trailing, 24)
                }
                .frame(maxWidth: .infinity, minHeight: 172, alignment: .leading)
                .padding(.leading, 16)
                .padding(.trailing, 18)
                .padding(.vertical, 16)
                .background(
                    LinearGradient(colors: background, startPoint: .topLeading, endPoint: .bottomTrailing)
                )
                .overlay {
                    Rectangle()
                        .stroke(Color.black.opacity(0.05), lineWidth: 1)
                }
                }
                .buttonStyle(.plain)

            HStack(alignment: .bottom, spacing: 16) {
                Spacer(minLength: 0)

                Menu {
                    ForEach(durationOptions, id: \.self) { seconds in
                        Button {
                            onSelectDuration(seconds)
                        } label: {
                            Text("\(seconds) seconds")
                        }
                    }
                } label: {
                    timerButton
                }
                .buttonStyle(.plain)

                Text(actionTitle)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(.white)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(accent, in: Capsule())
                    .contentShape(Capsule())
                    .onTapGesture(perform: action)
            }
            .padding(.leading, 18)
            .padding(.trailing, 28)
            .padding(.bottom, 16)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
        }
    }

    @ViewBuilder
    private var decorativeOverlay: some View {
        switch decorativeKind {
        case .breathing:
            HStack(spacing: 12) {
                ForEach(0..<3, id: \.self) { index in
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(accent.opacity(0.1 - Double(index) * 0.02))
                        .frame(width: 44 - CGFloat(index * 8), height: 8)
                        .rotationEffect(.degrees(-18))
                }
            }
            .frame(maxWidth: .infinity, alignment: .topTrailing)
            .padding(.top, 24)
            .padding(.trailing, 20)

        case .coffee:
            HStack(spacing: 10) {
                Capsule()
                    .fill(Color.white.opacity(0.42))
                    .frame(width: 8, height: 26)
                Capsule()
                    .fill(accent.opacity(0.14))
                    .frame(width: 8, height: 34)
                Capsule()
                    .fill(Color.white.opacity(0.34))
                    .frame(width: 8, height: 22)
            }
            .rotationEffect(.degrees(-10))
            .frame(maxWidth: .infinity, alignment: .topTrailing)
            .padding(.top, 22)
            .padding(.trailing, 22)
        }
    }

    @ViewBuilder
    private var patternOverlay: some View {
        switch decorativeKind {
        case .breathing:
            VStack(spacing: 16) {
                ForEach(0..<6, id: \.self) { _ in
                    RoundedRectangle(cornerRadius: 999, style: .continuous)
                        .fill(Color.white.opacity(0.22))
                        .frame(height: 2)
                }
            }
            .padding(.leading, 18)
            .padding(.trailing, 150)
            .rotationEffect(.degrees(-8))
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .blendMode(.softLight)

        case .coffee:
            HStack(spacing: 14) {
                ForEach(0..<5, id: \.self) { _ in
                    Circle()
                        .stroke(Color.white.opacity(0.18), lineWidth: 1.25)
                        .frame(width: 42, height: 42)
                }
            }
            .padding(.leading, 12)
            .padding(.trailing, 150)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            .blendMode(.softLight)
        }
    }

    private var descriptionText: String {
        switch decorativeKind {
        case .breathing:
            return "Use a short guided breathing reset to slow the moment down."
        case .coffee:
            return "Take a slower sip and pause before your next cup."
        }
    }

    private var timerButton: some View {
        HStack(spacing: 8) {
            Text("\(duration)s")
                .font(.system(size: 14, weight: .bold, design: .rounded))
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 10, weight: .bold))
        }
        .foregroundStyle(accent)
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.9), in: Capsule())
        .overlay {
            Capsule()
                .stroke(accent.opacity(0.14), lineWidth: 1)
        }
    }
}

private struct BreathingResetGraphic: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.22))
                .frame(width: 92, height: 92)
                .blur(radius: 6)

            Circle()
                .stroke(Color.white.opacity(0.58), lineWidth: 10)
                .frame(width: 96, height: 96)

            Circle()
                .fill(
                    RadialGradient(
                        colors: [Color.white.opacity(0.88), Color(hex: "4FC3F7").opacity(0.42)],
                        center: .center,
                        startRadius: 8,
                        endRadius: 54
                    )
                )
                .frame(width: 66, height: 66)

            Image(systemName: "wind")
                .font(.system(size: 30, weight: .bold))
                .foregroundStyle(Color(hex: "1E88E5"))
        }
    }
}

private struct CoffeeSlowSipGraphic: View {
    var body: some View {
        ZStack {
            Circle()
                .fill(Color.white.opacity(0.24))
                .frame(width: 92, height: 92)
                .blur(radius: 6)

            Circle()
                .stroke(Color.white.opacity(0.5), lineWidth: 10)
                .frame(width: 96, height: 96)

            ZStack {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(Color(hex: "A0603A"))

                HStack(spacing: 6) {
                    Capsule()
                        .fill(Color.white.opacity(0.82))
                        .frame(width: 5, height: 18)
                        .offset(x: -10, y: -24)

                    Capsule()
                        .fill(Color.white.opacity(0.92))
                        .frame(width: 5, height: 22)
                        .offset(x: -2, y: -28)
                }
            }
        }
    }
}

private struct WeeklyTrendCard: View {
    let records: [DayRecord]
    let trackCoffee: Bool
    let trackCigarettes: Bool
    let onOpenHistory: () -> Void

    private var maxValue: Int {
        max(
            records
                .flatMap { [
                    trackCoffee ? $0.coffee : 0,
                    trackCigarettes ? $0.cigarettes : 0,
                    trackCigarettes ? $0.breathingResets : 0
                ] }
                .max() ?? 0,
            1
        )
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

    private var displayRecords: [DayRecord] {
        records
    }

    private var plotSeries: [TrendSeries] {
        var series: [TrendSeries] = []

        if trackCigarettes {
            series.append(
                TrendSeries(
                    id: "cigarettes",
                    title: "Cigarettes",
                    points: displayRecords.enumerated().map { index, record in
                        TrendPoint(id: record.id, dayLabel: record.shortName, dayIndex: index, value: record.cigarettes)
                    },
                    strokeColor: Color(hex: "FF5A5F")
                )
            )
        }

        if trackCigarettes {
            series.append(
                TrendSeries(
                    id: "breathing",
                    title: "Breathing",
                    points: displayRecords.enumerated().map { index, record in
                        TrendPoint(id: record.id, dayLabel: record.shortName, dayIndex: index, value: record.breathingResets)
                    },
                    strokeColor: Color(hex: "81D4FA")
                )
            )
        }

        if trackCoffee {
            series.append(
                TrendSeries(
                    id: "coffee",
                    title: "Coffee",
                    points: displayRecords.enumerated().map { index, record in
                        TrendPoint(id: record.id, dayLabel: record.shortName, dayIndex: index, value: record.coffee)
                    },
                    strokeColor: Color(hex: "8B5E3C")
                )
            )
        }

        return series
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(alignment: .center, spacing: 12) {
                Text("This Week")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.black)

                Spacer(minLength: 0)

                Button(action: onOpenHistory) {
                    Image(systemName: "list.bullet")
                        .font(.system(size: 18, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 42, height: 42)
                        .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
                .buttonStyle(.plain)
            }

            HStack(spacing: 12) {
                ForEach(plotSeries) { series in
                    HStack(spacing: 8) {
                        Circle()
                            .fill(series.strokeColor)
                            .frame(width: 10, height: 10)

                        Text(series.title)
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.black.opacity(0.72))
                    }
                }
            }

            Chart {
                chartContent
            }
            .chartXScale(domain: 0...Double(max(displayRecords.count, 1)))
            .chartYScale(domain: 0...chartUpperBound)
            .chartXAxis(.hidden)
            .chartYAxis {
                AxisMarks(position: .leading, values: yAxisValues) { value in
                    AxisGridLine(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Color.black.opacity(0.08))
                    AxisTick(stroke: StrokeStyle(lineWidth: 1))
                        .foregroundStyle(Color.black.opacity(0.12))
                    AxisValueLabel {
                        if let amount = value.as(Int.self) {
                            Text("\(amount)")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(.black.opacity(0.56))
                        }
                    }
                }
            }
            .chartPlotStyle { plot in
                plot
                    .padding(.vertical, 10)
                    .padding(.horizontal, 2)
                    .background(Color(hex: "F8F9FB"), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 20, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 1)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
            }
            .frame(height: 190)

            dayAxisRow
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(hex: "EEF4FA"))
        .overlay(alignment: .top) {
            Rectangle()
                .fill(Color.black.opacity(0.06))
                .frame(height: 1)
        }
    }

    @ChartContentBuilder
    private var chartContent: some ChartContent {
        ForEach(plotSeries) { series in
            ForEach(series.points) { point in
                RectangleMark(
                    xStart: .value("Day Start", barBounds(for: series.id, dayIndex: point.dayIndex).lowerBound),
                    xEnd: .value("Day End", barBounds(for: series.id, dayIndex: point.dayIndex).upperBound),
                    yStart: .value("Base", 0),
                    yEnd: .value("Amount", point.value)
                )
                .foregroundStyle(series.strokeColor)
                .cornerRadius(6)
            }
        }
    }

    private func barBounds(for seriesID: String, dayIndex: Int) -> ClosedRange<Double> {
        let start = Double(dayIndex)

        guard plotSeries.count > 1 else {
            return (start + 0.18)...(start + 0.82)
        }

        if plotSeries.count == 2 {
            if seriesID == "cigarettes" {
                return (start + 0.12)...(start + 0.50)
            }

            return (start + 0.50)...(start + 0.88)
        }

        switch seriesID {
        case "cigarettes":
            return (start + 0.08)...(start + 0.34)
        case "breathing":
            return (start + 0.38)...(start + 0.62)
        default:
            return (start + 0.66)...(start + 0.92)
        }
    }

    private var dayAxisRow: some View {
        Group {
            if displayRecords.count <= 1, let record = displayRecords.first {
                HStack {
                    Text(record.shortName)
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(.black.opacity(0.58))
                    Spacer()
                }
            } else {
                HStack(spacing: 0) {
                    ForEach(displayRecords) { record in
                        Text(record.shortName)
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(.black.opacity(0.58))
                            .frame(maxWidth: .infinity)
                    }
                }
            }
        }
        .padding(.horizontal, 4)
    }
}

private struct TrendSeries: Identifiable {
    let id: String
    let title: String
    let points: [TrendPoint]
    let strokeColor: Color
}

private struct TrendPoint: Identifiable {
    let id: UUID
    let dayLabel: String
    let dayIndex: Int
    let value: Int
}

private struct AwardCelebrationPopup: View {
    let award: ConsistencyAward

    @State private var animateBadge = false
    @State private var pulseGlow = false

    var body: some View {
        HStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(Color(hex: "F5E6C8").opacity(pulseGlow ? 0.98 : 0.84))
                    .frame(width: 68, height: 68)
                    .scaleEffect(pulseGlow ? 1.06 : 0.92)

                Circle()
                    .strokeBorder(Color(hex: "C28B34").opacity(0.22), lineWidth: 10)
                    .frame(width: 84, height: 84)
                    .scaleEffect(pulseGlow ? 1.02 : 0.9)

                Image(systemName: "trophy.fill")
                    .font(.system(size: 28, weight: .bold))
                    .foregroundStyle(Color(hex: "A26C1A"))
                    .scaleEffect(animateBadge ? 1 : 0.65)
                    .rotationEffect(.degrees(animateBadge ? 0 : -14))
                    .offset(y: animateBadge ? 0 : 6)
            }

            VStack(alignment: .leading, spacing: 4) {
                Text("Badge unlocked")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)

                Text(award.popupMessage)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(.black.opacity(0.66))
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: "F5E9D6"), Color(hex: "E7D1AF")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                )
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [.white.opacity(0.12), .clear],
                        startPoint: .topLeading,
                        endPoint: .center
                    )
                )
        }
        .shadow(color: .black.opacity(0.16), radius: 24, y: 12)
        .onAppear {
            withAnimation(.spring(response: 0.45, dampingFraction: 0.62)) {
                animateBadge = true
            }

            withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                pulseGlow = true
            }
        }
    }
}
