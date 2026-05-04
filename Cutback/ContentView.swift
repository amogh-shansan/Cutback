import SwiftUI
import RevenueCat
import RevenueCatUI

struct ContentView: View {
    @StateObject private var store = CutbackStore()
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var remindersManager: RemindersManager
    @Environment(\.scenePhase) private var scenePhase
    @State private var navigationPath: [AppRoute] = []
    @State private var presentedPaywallOffering: Offering?
    @State private var paywallErrorMessage: String?
    @State private var showSettings = false
    @State private var initialSettingsSection: SettingsSection?
    @State private var showAbout = false
    @State private var showMindfulMoment = false
    @State private var showTriggerSheet = false
    @State private var triggerHabit: HabitKind = .coffee
    @State private var mindfulHabit: HabitKind = .coffee
    @State private var mindfulCount = 0
    @State private var mindfulDismissWorkItem: DispatchWorkItem?

    private let mindfulOverlayLeadInDuration = 3.7

    init(store: CutbackStore = CutbackStore()) {
        _store = StateObject(wrappedValue: store)
    }

    var body: some View {
        ZStack {
            AppBackground()
                .ignoresSafeArea()

            if store.hasCompletedOnboarding {
                mainAppContent
            } else {
                OnboardingFlow(
                    onComplete: { onboarding in
                        store.completeOnboarding(onboarding)
                    }
                )
            }

            if store.hasCompletedOnboarding {
                StatusBarBlurOverlay()
                    .zIndex(40)
            }

            if showMindfulMoment {
                Color.black.opacity(0.15)
                    .ignoresSafeArea()
                    .onTapGesture {
                        withAnimation(.easeOut(duration: 0.3)) {
                            showMindfulMoment = false
                        }
                    }

                MindfulMomentOverlay(
                    habit: mindfulHabit,
                    count: mindfulCount,
                    goal: mindfulHabit == .coffee ? store.coffeeGoal : store.cigaretteGoal,
                    cigaretteBreatheDuration: store.cigaretteBreatheDuration,
                    coffeeSipDuration: store.coffeeSipDuration,
                    onBreathingComplete: {
                        store.logMindfulMoment(for: .cigarettes)
                    },
                    onDismiss: {
                        withAnimation(.easeOut(duration: 0.3)) {
                            showMindfulMoment = false
                        }
                    }
                )
                .transition(.scale(scale: 0.9).combined(with: .opacity))
                .zIndex(100)
            }
        }
        .sheet(isPresented: $showSettings) {
            SettingsSheet(store: store, initialSection: initialSettingsSection)
                .environmentObject(subscriptionManager)
                .environmentObject(remindersManager)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showAbout) {
            AboutSheet()
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showTriggerSheet) {
            TriggerLoggingSheet(habit: triggerHabit) { triggers in
                store.addLogEntry(habit: triggerHabit, triggers: triggers)
            }
            .presentationDetents([.medium])
        }
        .presentPaywall(
            offering: $presentedPaywallOffering,
            purchaseCompleted: { customerInfo in
                subscriptionManager.handlePaywallCustomerInfo(customerInfo)
            },
            restoreCompleted: { customerInfo in
                subscriptionManager.handlePaywallCustomerInfo(customerInfo)
            },
            purchaseFailure: { error in
                subscriptionManager.setLastError(error.localizedDescription)
                paywallErrorMessage = error.localizedDescription
            },
            restoreFailure: { error in
                subscriptionManager.setLastError(error.localizedDescription)
                paywallErrorMessage = error.localizedDescription
            },
            onDismiss: {
                presentedPaywallOffering = nil
            }
        )
        .alert("Paywall Unavailable", isPresented: .init(
            get: { paywallErrorMessage != nil },
            set: { if !$0 { paywallErrorMessage = nil } }
        )) {
            Button("OK") { paywallErrorMessage = nil }
        } message: {
            Text(paywallErrorMessage ?? "")
        }
        .onOpenURL(perform: handleWidgetURL)
        .onAppear(perform: handlePendingWidgetRoute)
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            handlePendingWidgetRoute()
        }
    }

    private var mainAppContent: some View {
        NavigationStack(path: $navigationPath) {
            ScrollView(showsIndicators: false) {
                HomeScreen(
                    userName: store.userName,
                    todayCoffee: store.todayCoffee,
                    todayCigarettes: store.todayCigarettes,
                    lifetimeCoffee: store.lifetimeCoffee,
                    lifetimeCigarettes: store.lifetimeCigarettes,
                    weekRecords: store.weekRecords,
                    coffeeGoal: store.coffeeGoal,
                    cigaretteGoal: store.cigaretteGoal,
                    trackCoffee: store.trackCoffee,
                    trackCigarettes: store.trackCigarettes,
                    cigaretteBreatheDuration: store.cigaretteBreatheDuration,
                    coffeeSipDuration: store.coffeeSipDuration,
                    onAddCoffee: {
                        CounterTapFeedback.shared.play()
                        store.addCoffee()
                        if subscriptionManager.isPremium {
                            triggerHabit = .coffee
                            showTriggerSheet = true
                        }
                    },
                    onAddCigarette: {
                        CounterTapFeedback.shared.play()
                        store.addCigarette()
                        if subscriptionManager.isPremium {
                            triggerHabit = .cigarettes
                            showTriggerSheet = true
                        }
                    },
                    onOpenCigaretteMindfulMoment: {
                        presentMindfulMoment(habit: .cigarettes, count: store.todayCigarettes)
                    },
                    onOpenCoffeeMindfulMoment: {
                        presentMindfulMoment(habit: .coffee, count: store.todayCoffee)
                    },
                    onUpdateCigaretteMindfulDuration: { duration in
                        store.updateMindfulDuration(for: .cigarettes, duration: duration)
                    },
                    onUpdateCoffeeMindfulDuration: { duration in
                        store.updateMindfulDuration(for: .coffee, duration: duration)
                    },
                    onOpenHistory: { navigationPath.append(.history) },
                    onOpenMonthlyInsights: {
                        if subscriptionManager.isPremium {
                            navigationPath.append(.monthlyInsights)
                        } else {
                            presentPaywall()
                        }
                    },
                    onOpenProfile: { navigationPath.append(.profile) },
                    onOpenPremiumUpgrade: { presentPaywall() },
                    onOpenPremiumSettings: {
                        initialSettingsSection = nil
                        showSettings = true
                    },
                    onOpenPricingSettings: {
                        initialSettingsSection = .costTracking
                        showSettings = true
                    },
                    isPremium: subscriptionManager.isPremium,
                    cigaretteTaperGoal: store.activeTaperGoal(for: .cigarettes),
                    coffeeTaperGoal: store.activeTaperGoal(for: .coffee),
                    cigarettePrice: store.cigarettePrice,
                    coffeePrice: store.coffeePrice,
                    currencyCode: store.currencyCode
                )
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .profile:
                    ProfileSheet(
                        userName: store.userName,
                        onStats: { navigationPath.append(.weeklyStats) },
                        onSettings: {
                            initialSettingsSection = nil
                            showSettings = true
                        },
                        onAbout: { showAbout = true },
                        onMonthlyInsights: {
                            if subscriptionManager.isPremium {
                                navigationPath.append(.monthlyInsights)
                            } else {
                                presentPaywall()
                            }
                        },
                        onUpgrade: { presentPaywall() },
                        onUpdateName: store.updateName,
                        onBack: { _ = navigationPath.popLast() }
                    )
                    .environmentObject(subscriptionManager)
                    .toolbar(.hidden, for: .navigationBar)
                case .history:
                    InsightNavigationContainer {
                        HistoryScreen(records: store.weekRecords)
                    }
                case .weeklyStats:
                    InsightNavigationContainer {
                        WeeklyStatsScreen(
                            weekData: store.weekRecords,
                            todayCoffee: store.todayCoffee,
                            todayCigarettes: store.todayCigarettes
                        )
                    }
                case .monthlyInsights:
                    InsightNavigationContainer {
                        MonthlyHeatmapView(store: store)
                    }
                }
            }
        }
    }

    private func presentMindfulMoment(habit: HabitKind, count: Int) {
        mindfulDismissWorkItem?.cancel()
        mindfulHabit = habit
        mindfulCount = count
        withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
            showMindfulMoment = true
        }

        let duration: Double = habit == .cigarettes
            ? Double(store.cigaretteBreatheDuration) + mindfulOverlayLeadInDuration + 0.5
            : Double(store.coffeeSipDuration) + 10

        let workItem = DispatchWorkItem {
            withAnimation(.easeOut(duration: 0.3)) {
                showMindfulMoment = false
            }
        }
        mindfulDismissWorkItem = workItem
        DispatchQueue.main.asyncAfter(deadline: .now() + duration, execute: workItem)
    }

    private func handlePendingWidgetRoute() {
        let defaults = CutbackShared.sharedDefaults
        guard let route = defaults.string(forKey: CutbackShared.widgetPendingRouteKey) else { return }
        defaults.removeObject(forKey: CutbackShared.widgetPendingRouteKey)

        switch route {
        case "home":
            navigationPath = []
        case "paywall":
            navigationPath = []
            presentPaywall()
        case "monthly-insights":
            if subscriptionManager.isPremium {
                navigationPath = [.monthlyInsights]
            } else {
                presentPaywall()
            }
        default:
            break
        }
    }

    private func handleWidgetURL(_ url: URL) {
        guard url.scheme == "cutback" else { return }

        let route = url.host ?? url.pathComponents.dropFirst().first
        switch route {
        case "home":
            navigationPath = []
        case "paywall":
            navigationPath = []
            presentPaywall()
        case "monthly-insights":
            if subscriptionManager.isPremium {
                navigationPath = [.monthlyInsights]
            } else {
                presentPaywall()
            }
        default:
            break
        }
    }

    private func presentPaywall() {
        Task { @MainActor in
            await subscriptionManager.refreshOfferings()

            if let offering = subscriptionManager.currentOffering {
                presentedPaywallOffering = offering
            } else {
                paywallErrorMessage = subscriptionManager.lastError ?? "No current offering is available."
            }
        }
    }
}

private enum AppRoute: Hashable {
    case profile
    case history
    case weeklyStats
    case monthlyInsights
}

private struct StatusBarBlurOverlay: View {
    var body: some View {
        GeometryReader { proxy in
            Rectangle()
                .fill(.ultraThinMaterial)
                .frame(height: proxy.safeAreaInsets.top + 12)
                .frame(maxHeight: .infinity, alignment: .top)
                .ignoresSafeArea(edges: .top)
        }
        .allowsHitTesting(false)
    }
}

private struct InsightNavigationContainer<Content: View>: View {
    @Environment(\.dismiss) private var dismiss
    @ViewBuilder let content: Content

    var body: some View {
        ScrollView(showsIndicators: false) {
            VStack(alignment: .leading, spacing: 0) {
                HStack {
                    SmallGlassButton(systemImage: "arrow.left") {
                        dismiss()
                    }

                    Spacer(minLength: 0)
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 12)

                content
                    .padding(.bottom, 24)
            }
        }
        .background(AppBackground().ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}

// MARK: - Trigger Logging Sheet

struct TriggerLoggingSheet: View {
    let habit: HabitKind
    let onSave: ([LogTrigger]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var selectedTriggers: Set<LogTrigger> = []

    var body: some View {
        NavigationStack {
            VStack(spacing: 20) {
                VStack(spacing: 8) {
                    Text("What triggered this?")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundStyle(.black)

                    Text("Select any that apply")
                        .font(.system(size: 15, weight: .medium))
                        .foregroundStyle(.secondary)
                }
                .padding(.top, 8)

                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 10) {
                    ForEach(LogTrigger.allCases) { trigger in
                        triggerPill(trigger)
                    }
                }
                .padding(.horizontal, 20)

                Spacer()

                HStack(spacing: 12) {
                    Button("Skip") {
                        dismiss()
                    }
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 16)
                    .background(Color.gray.opacity(0.1), in: RoundedRectangle(cornerRadius: 18, style: .continuous))

                    Button {
                        onSave(Array(selectedTriggers))
                        dismiss()
                    } label: {
                        Text("Save")
                            .font(.system(size: 16, weight: .bold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 16)
                            .background(
                                habit == .cigarettes
                                    ? Color(hex: "EF5350")
                                    : Color(hex: "A0603A"),
                                in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                            )
                    }
                    .disabled(selectedTriggers.isEmpty)
                    .opacity(selectedTriggers.isEmpty ? 0.5 : 1)
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 8)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }

    private func triggerPill(_ trigger: LogTrigger) -> some View {
        let isSelected = selectedTriggers.contains(trigger)

        return Button {
            if isSelected {
                selectedTriggers.remove(trigger)
            } else {
                selectedTriggers.insert(trigger)
            }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: trigger.icon)
                    .font(.system(size: 14, weight: .semibold))
                Text(trigger.rawValue)
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundStyle(isSelected ? .white : .primary)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(
                isSelected
                    ? AnyShapeStyle(
                        habit == .cigarettes
                            ? LinearGradient(colors: [Color(hex: "EF5350"), Color(hex: "D32F2F")], startPoint: .topLeading, endPoint: .bottomTrailing)
                            : LinearGradient(colors: [Color(hex: "A0603A"), Color(hex: "8B5E3C")], startPoint: .topLeading, endPoint: .bottomTrailing)
                      )
                    : AnyShapeStyle(Color.gray.opacity(0.08)),
                in: RoundedRectangle(cornerRadius: 16, style: .continuous)
            )
            .overlay {
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isSelected ? Color.clear : Color.gray.opacity(0.12), lineWidth: 1)
            }
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Monthly Heatmap View

struct MonthlyHeatmapView: View {
    @ObservedObject var store: CutbackStore

    @State private var displayMonth = Date()

    private let calendar = Calendar.current
    private let columns = Array(repeating: GridItem(.flexible(), spacing: 4), count: 7)
    private let weekdaySymbols = Calendar.current.veryShortWeekdaySymbols

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            monthlyInsightsHeader

            monthNavigator

            EdgeSection(
                background: AnyShapeStyle(
                    LinearGradient(
                        colors: [Color.white, Color(hex: "FBFAF7")],
                        startPoint: .topLeading,
                        endPoint: .bottomTrailing
                    )
                ),
                dividerColor: Color.black.opacity(0.04)
            ) {
                VStack(spacing: 16) {
                    HStack {
                        Text("Consumption Heatmap")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundStyle(.black)

                        Spacer()

                        Text("Lower to higher")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(.secondary)
                    }

                    HStack(spacing: 0) {
                        ForEach(weekdaySymbols, id: \.self) { symbol in
                            Text(symbol)
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(.secondary)
                                .frame(maxWidth: .infinity)
                        }
                    }

                    LazyVGrid(columns: columns, spacing: 4) {
                        ForEach(0..<leadingEmptyCells, id: \.self) { _ in
                            Color.clear.frame(height: 40)
                        }

                        ForEach(daysInMonth, id: \.date) { day in
                            heatmapCell(day)
                        }
                    }

                    heatLegend
                }
            }

            monthlySummary

            monthlyInsightHighlights

            if !habitPerformanceRows.isEmpty {
                habitPerformanceSection
            }

            if !recentTriggerEntries.isEmpty {
                recentTriggerMoments
            }

            if !topTriggers.isEmpty {
                triggerBreakdown
            }
        }
    }

    private var monthNavigator: some View {
        HStack {
            Button {
                withAnimation {
                    displayMonth = calendar.date(byAdding: .month, value: -1, to: displayMonth) ?? displayMonth
                }
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.9), in: Circle())
            }
            .buttonStyle(.plain)

            Spacer()

            Text(displayMonth.formatted(.dateTime.month(.wide).year()))
                .font(.system(size: 19, weight: .bold))
                .foregroundStyle(.black)
                .padding(.horizontal, 20)
                .padding(.vertical, 12)
                .background(Color.white.opacity(0.78), in: Capsule())

            Spacer()

            Button {
                withAnimation {
                    displayMonth = calendar.date(byAdding: .month, value: 1, to: displayMonth) ?? displayMonth
                }
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                    .frame(width: 42, height: 42)
                    .background(Color.white.opacity(0.9), in: Circle())
            }
            .buttonStyle(.plain)
            .disabled(calendar.isDate(displayMonth, equalTo: Date(), toGranularity: .month))
            .opacity(calendar.isDate(displayMonth, equalTo: Date(), toGranularity: .month) ? 0.3 : 1)
        }
    }

    private struct HeatmapDay {
        let date: Date
        let coffee: Int
        let cigarettes: Int
        let total: Int
    }

    private var daysInMonth: [HeatmapDay] {
        let records = store.extendedRecords(for: displayMonth)
        let recordsByDate = Dictionary(
            uniqueKeysWithValues: records.map { (calendar.startOfDay(for: $0.date), $0) }
        )

        let range = calendar.range(of: .day, in: .month, for: displayMonth) ?? 1..<2
        let year = calendar.component(.year, from: displayMonth)
        let month = calendar.component(.month, from: displayMonth)

        return range.compactMap { day -> HeatmapDay? in
            var components = DateComponents()
            components.year = year
            components.month = month
            components.day = day
            guard let date = calendar.date(from: components) else { return nil }
            let dayStart = calendar.startOfDay(for: date)

            if let record = recordsByDate[dayStart] {
                return HeatmapDay(
                    date: dayStart,
                    coffee: record.coffee,
                    cigarettes: record.cigarettes,
                    total: record.coffee + record.cigarettes
                )
            }

            return HeatmapDay(date: dayStart, coffee: 0, cigarettes: 0, total: 0)
        }
    }

    private var leadingEmptyCells: Int {
        let year = calendar.component(.year, from: displayMonth)
        let month = calendar.component(.month, from: displayMonth)
        var components = DateComponents()
        components.year = year
        components.month = month
        components.day = 1
        guard let firstDay = calendar.date(from: components) else { return 0 }
        let weekday = calendar.component(.weekday, from: firstDay)
        return weekday - calendar.firstWeekday
    }

    private func heatmapCell(_ day: HeatmapDay) -> some View {
        let dayNumber = calendar.component(.day, from: day.date)
        let isToday = calendar.isDateInToday(day.date)
        let isFuture = day.date > Date()
        let maxTotal = max(daysInMonth.map(\.total).max() ?? 1, 1)
        let intensity = isFuture ? 0.0 : Double(day.total) / Double(maxTotal)

        return VStack(spacing: 2) {
            Text("\(dayNumber)")
                .font(.system(size: 11, weight: isToday ? .bold : .medium))
                .foregroundStyle(isFuture ? Color.secondary.opacity(0.45) : (intensity > 0.62 ? Color.white : Color.primary))

            if !isFuture && day.total > 0 {
                Text("\(day.total)")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(intensity > 0.62 ? Color.white.opacity(0.9) : heatColor(intensity: intensity))
            }
        }
        .frame(maxWidth: .infinity)
        .frame(height: 42)
        .background(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .fill(isFuture ? Color.clear : heatColor(intensity: intensity).opacity(day.total == 0 ? 0.08 : 0.9))
        )
        .overlay {
            if isToday {
                RoundedRectangle(cornerRadius: 8, style: .continuous)
                    .stroke(Color.cbBrandPurple, lineWidth: 2.2)
            }
        }
    }

    private func heatColor(intensity: Double) -> Color {
        switch intensity {
        case 0: return Color.gray
        case ..<0.25: return Color(hex: "4CAF50")
        case ..<0.5: return Color(hex: "FFC107")
        case ..<0.75: return Color(hex: "FF9800")
        default: return Color(hex: "F44336")
        }
    }

    private var monthlySummary: some View {
        let records = store.extendedRecords(for: displayMonth)
        let totalCoffee = records.reduce(0) { $0 + $1.coffee }
        let totalCigarettes = records.reduce(0) { $0 + $1.cigarettes }
        let activeDays = records.filter { $0.coffee + $0.cigarettes > 0 }.count

        return HStack(spacing: 0) {
            if store.trackCigarettes {
                summaryChip(
                    label: "Cigarettes",
                    value: "\(totalCigarettes)",
                    color: Color(hex: "EF5350")
                )
            }
            if store.trackCoffee {
                summaryChip(
                    label: "Coffee",
                    value: "\(totalCoffee)",
                    color: Color(hex: "A0603A")
                )
            }
            summaryChip(
                label: "Active Days",
                value: "\(activeDays)",
                color: .cbBrandPurple
            )
        }
    }

    private func summaryChip(label: String, value: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(label.uppercased())
                .font(.system(size: 10, weight: .heavy))
                .tracking(0.7)
                .foregroundStyle(.secondary)

            Text(value)
                .font(.system(size: 28, weight: .black))
                .foregroundStyle(color)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 16)
        .padding(.vertical, 16)
        .background(Color.white.opacity(0.92), in: Rectangle())
        .overlay {
            Rectangle()
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        }
    }

    private var monthlyInsightHighlights: some View {
        let summary = monthlyAnalyticsSummary

        return EdgeSection(
            background: AnyShapeStyle(
                LinearGradient(
                    colors: [Color(hex: "F4F9F6"), Color(hex: "EEF5F1")],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            ),
            dividerColor: Color.cbMindfulTeal.opacity(0.18)
        ) {
            VStack(alignment: .leading, spacing: 16) {
                Label("Monthly Readout", systemImage: "waveform.path.ecg")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(.black.opacity(0.82))

                Text(summary.headline)
                    .font(.system(size: 26, weight: .bold))
                    .foregroundStyle(.black)

                Text(summary.detail)
                    .font(.system(size: 15, weight: .medium))
                    .foregroundStyle(.secondary)

                HStack(spacing: 10) {
                    analyticsChip(
                        title: "Avg / Active Day",
                        value: summary.averagePerActiveDay.formatted(.number.precision(.fractionLength(1))),
                        tint: .cbMindfulTeal
                    )

                    if let reductionText = summary.reductionText {
                        analyticsChip(
                            title: "Month Change",
                            value: reductionText,
                            tint: summary.reductionTint
                        )
                    }
                }
            }
        }
    }

    private var habitPerformanceSection: some View {
        EdgeSection {
            VStack(alignment: .leading, spacing: 14) {
                Label("Goal Adherence", systemImage: "checkmark.seal.fill")
                    .font(.system(size: 18, weight: .bold))

                ForEach(habitPerformanceRows, id: \.title) { row in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack {
                            HStack(spacing: 8) {
                                HabitIcon(kind: row.habit, foreground: row.tint, size: 16)
                                Text(row.title)
                                    .font(.system(size: 15, weight: .bold))
                            }

                            Spacer()

                            Text("\(row.daysWithinGoal)/\(row.loggedDays) days")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(row.tint)
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.black.opacity(0.06))

                                Capsule()
                                    .fill(row.tint)
                                    .frame(width: proxy.size.width * row.progress)
                            }
                        }
                        .frame(height: 10)

                        Text(row.caption)
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.92), in: Rectangle())
                }
            }
        }
    }

    private var recentTriggerMoments: some View {
        EdgeSection {
            VStack(alignment: .leading, spacing: 14) {
                Label("Recent Trigger Moments", systemImage: "clock.arrow.circlepath")
                    .font(.system(size: 18, weight: .bold))

                ForEach(recentTriggerEntries) { entry in
                    HStack(alignment: .top, spacing: 12) {
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(entry.habit == .cigarettes ? Color.cbCigaretteCoral.opacity(0.18) : Color.cbCoffeeAmber.opacity(0.18))
                            .frame(width: 42, height: 42)
                            .overlay {
                                HabitIcon(
                                    kind: entry.habit,
                                    foreground: entry.habit == .cigarettes ? .cbCigaretteRed : .cbCoffeeOrange,
                                    size: 18
                                )
                            }

                        VStack(alignment: .leading, spacing: 4) {
                            Text(entry.date.formatted(.dateTime.month(.abbreviated).day().hour().minute()))
                                .font(.system(size: 13, weight: .bold))
                                .foregroundStyle(.black)

                            Text(entry.triggers.map(\.rawValue).joined(separator: " • "))
                                .font(.system(size: 14, weight: .medium))
                                .foregroundStyle(.secondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }

                        Spacer(minLength: 0)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.92), in: Rectangle())
                }
            }
        }
    }

    private func analyticsChip(title: String, value: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(title)
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(tint)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color.white.opacity(0.88), in: Rectangle())
    }

    private var monthStart: Date {
        calendar.date(from: calendar.dateComponents([.year, .month], from: displayMonth)) ?? displayMonth
    }

    private var monthEnd: Date {
        calendar.date(byAdding: .month, value: 1, to: monthStart) ?? monthStart
    }

    private var monthlyRecords: [ArchivedDay] {
        store.extendedRecords(for: displayMonth)
    }

    private var previousMonthRecords: [ArchivedDay] {
        guard let previousMonth = calendar.date(byAdding: .month, value: -1, to: displayMonth) else { return [] }
        return store.extendedRecords(for: previousMonth)
    }

    private var activeMonthlyRecords: [ArchivedDay] {
        monthlyRecords.filter { $0.coffee + $0.cigarettes > 0 }
    }

    private var monthlyAnalyticsSummary: (headline: String, detail: String, averagePerActiveDay: Double, reductionText: String?, reductionTint: Color) {
        let total = activeMonthlyRecords.reduce(0) { $0 + $1.coffee + $1.cigarettes }
        let activeDays = max(activeMonthlyRecords.count, 1)
        let average = Double(total) / Double(activeDays)

        let highestDay = activeMonthlyRecords.max { ($0.coffee + $0.cigarettes) < ($1.coffee + $1.cigarettes) }
        let calmestDay = activeMonthlyRecords.min { ($0.coffee + $0.cigarettes) < ($1.coffee + $1.cigarettes) }

        let previousTotal = previousMonthRecords.reduce(0) { $0 + $1.coffee + $1.cigarettes }
        let change = total - previousTotal

        let headline: String
        let detail: String

        if let highestDay, let calmestDay {
            headline = average <= 4 ? "You kept this month controlled." : "This month had a few heavier swings."
            detail = "Highest day: \(highestDay.date.formatted(.dateTime.month(.abbreviated).day())) with \(highestDay.coffee + highestDay.cigarettes). Calmest logged day: \(calmestDay.date.formatted(.dateTime.month(.abbreviated).day()))."
        } else {
            headline = "Start logging to unlock deeper monthly patterns."
            detail = "Once you build up a few entries, this section will call out heavy days, averages, and trend changes."
        }

        let reductionText: String?
        let reductionTint: Color
        if previousTotal > 0 {
            let direction = change <= 0 ? "↓" : "↑"
            reductionText = "\(direction) \(abs(change)) vs last month"
            reductionTint = change <= 0 ? Color(hex: "35A85B") : Color(hex: "D84F5A")
        } else {
            reductionText = nil
            reductionTint = .cbMindfulTeal
        }

        return (headline, detail, average, reductionText, reductionTint)
    }

    private var habitPerformanceRows: [HabitPerformanceRow] {
        var rows: [HabitPerformanceRow] = []

        if store.trackCigarettes {
            let logged = monthlyRecords.filter { $0.cigarettes > 0 }.count
            let withinGoal = monthlyRecords.filter { $0.cigarettes > 0 && $0.cigarettes <= store.cigaretteGoal }.count
            rows.append(
                HabitPerformanceRow(
                    habit: .cigarettes,
                    title: "Cigarettes",
                    daysWithinGoal: withinGoal,
                    loggedDays: max(logged, 1),
                    progress: logged == 0 ? 0 : Double(withinGoal) / Double(logged),
                    tint: .cbCigaretteRed,
                    caption: logged == 0 ? "No cigarette logs yet this month." : "\(withinGoal) of \(logged) logged days stayed within your daily cigarette goal."
                )
            )
        }

        if store.trackCoffee {
            let logged = monthlyRecords.filter { $0.coffee > 0 }.count
            let withinGoal = monthlyRecords.filter { $0.coffee > 0 && $0.coffee <= store.coffeeGoal }.count
            rows.append(
                HabitPerformanceRow(
                    habit: .coffee,
                    title: "Coffee",
                    daysWithinGoal: withinGoal,
                    loggedDays: max(logged, 1),
                    progress: logged == 0 ? 0 : Double(withinGoal) / Double(logged),
                    tint: .cbCoffeeOrange,
                    caption: logged == 0 ? "No coffee logs yet this month." : "\(withinGoal) of \(logged) logged days stayed within your daily coffee goal."
                )
            )
        }

        return rows
    }

    private var topTriggers: [(LogTrigger, Int)] {
        let entries = store.logEntries.filter { $0.date >= monthStart && $0.date < monthEnd }
        var counts: [LogTrigger: Int] = [:]
        for entry in entries {
            for trigger in entry.triggers {
                counts[trigger, default: 0] += 1
            }
        }
        return counts.sorted { $0.value > $1.value }.prefix(5).map { ($0.key, $0.value) }
    }

    private var recentTriggerEntries: [HabitLogEntry] {
        store.logEntries
            .filter { $0.date >= monthStart && $0.date < monthEnd }
            .sorted { $0.date > $1.date }
            .prefix(4)
            .map { $0 }
    }

    private var triggerBreakdown: some View {
        EdgeSection {
            VStack(alignment: .leading, spacing: 14) {
                Label("Top Triggers", systemImage: "tag.fill")
                    .font(.system(size: 18, weight: .bold))

                ForEach(topTriggers, id: \.0) { trigger, count in
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 12) {
                            Image(systemName: trigger.icon)
                                .font(.system(size: 16, weight: .semibold))
                                .foregroundStyle(.secondary)
                                .frame(width: 28)

                            Text(trigger.rawValue)
                                .font(.system(size: 15, weight: .semibold))

                            Spacer()

                            VStack(alignment: .trailing, spacing: 3) {
                                Text("\(count)")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(.secondary)

                                Text(triggerShareText(for: count))
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(.tertiary)
                            }
                        }

                        GeometryReader { proxy in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.black.opacity(0.06))

                                Capsule()
                                    .fill(
                                        LinearGradient(
                                            colors: [.cbMindfulTeal, .cbBrandBlue],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: proxy.size.width * triggerShare(for: count))
                            }
                        }
                        .frame(height: 8)
                    }
                    .padding(14)
                    .background(Color.white.opacity(0.92), in: Rectangle())
                }
            }
        }
    }

    private var monthlyInsightsHeader: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("PREMIUM ANALYTICS")
                .font(.system(size: 11, weight: .heavy))
                .tracking(1.1)
                .foregroundStyle(Color.cbMindfulTeal)

            Text("Monthly Insights")
                .font(.system(size: 36, weight: .bold))
                .foregroundStyle(.black)

            Text("Patterns, goal adherence, and trigger behavior across the month.")
                .font(.system(size: 16, weight: .medium))
                .foregroundStyle(.secondary)
        }
        .padding(.horizontal, 20)
        .padding(.bottom, 20)
    }

    private func triggerShareText(for count: Int) -> String {
        let total = max(topTriggers.reduce(0) { $0 + $1.1 }, 1)
        let share = Int((Double(count) / Double(total) * 100).rounded())
        return "\(share)% of logged triggers"
    }

    private func triggerShare(for count: Int) -> Double {
        let total = max(topTriggers.reduce(0) { $0 + $1.1 }, 1)
        return Double(count) / Double(total)
    }

    private var heatLegend: some View {
        HStack(spacing: 8) {
            Text("Light")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)

            ForEach([0.12, 0.32, 0.58, 0.86], id: \.self) { stop in
                RoundedRectangle(cornerRadius: 4, style: .continuous)
                    .fill(heatColor(intensity: stop))
                    .frame(width: 18, height: 8)
            }

            Text("Heavy")
                .font(.system(size: 11, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .trailing)
    }
}

private struct HabitPerformanceRow {
    let habit: HabitKind
    let title: String
    let daysWithinGoal: Int
    let loggedDays: Int
    let progress: Double
    let tint: Color
    let caption: String
}

#Preview("iPhone") {
    ContentView()
        .environmentObject(SubscriptionManager())
        .environmentObject(RemindersManager())
}

#if DEBUG
#Preview("iPhone Debug Data") {
    ContentView(store: CutbackStore(debugState: .debugSampleState))
        .environmentObject(SubscriptionManager())
        .environmentObject(RemindersManager())
        .previewDevice("iPhone 16 Pro")
}

#Preview("iPad Debug Data") {
    ContentView(store: CutbackStore(debugState: .debugSampleState))
        .environmentObject(SubscriptionManager())
        .environmentObject(RemindersManager())
        .previewDevice("iPad Pro 13-inch (M4)")
}
#endif
