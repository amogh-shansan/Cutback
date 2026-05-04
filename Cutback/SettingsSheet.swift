import SwiftUI
import RevenueCat
import RevenueCatUI

enum SettingsSection: Hashable {
    case costTracking
}

struct SettingsSheet: View {
    @ObservedObject var store: CutbackStore
    let initialSection: SettingsSection?
    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @EnvironmentObject private var remindersManager: RemindersManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var trackCigarettes = true
    @State private var trackCoffee = true
    @State private var cigaretteGoal = 5
    @State private var coffeeGoal = 3
    @State private var cigaretteBreatheDuration = 60
    @State private var coffeeSipDuration = 20
    @State private var hasLoadedState = false
    @State private var presentedPaywallOffering: Offering?
    @State private var paywallErrorMessage: String?
    @State private var showTaperSetup = false
    @State private var taperHabit: HabitKind = .cigarettes
    @State private var remindersEnabled = false
    @State private var reminderDate = Date()
    @State private var reminderTimes: [ReminderTime] = []
    @State private var cigarettePrice = ""
    @State private var coffeePrice = ""
    @State private var currencyCode = Locale.current.currency?.identifier ?? "USD"
    @State private var hasScrolledToInitialSection = false

    var body: some View {
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView(showsIndicators: false) {
                    ReadableContent(maxWidth: 760) {
                        VStack(spacing: 18) {
                            if horizontalSizeClass == .regular {
                                HStack(alignment: .top, spacing: 18) {
                                    profileCard
                                    trackingCard
                                }

                                if trackCigarettes && trackCoffee {
                                    HStack(alignment: .top, spacing: 18) {
                                        cigaretteGoalCard
                                        coffeeGoalCard
                                    }
                                } else {
                                    if trackCigarettes {
                                        cigaretteGoalCard
                                    }

                                    if trackCoffee {
                                        coffeeGoalCard
                                    }
                                }
                            } else {
                                profileCard
                                trackingCard

                                if trackCigarettes {
                                    cigaretteGoalCard
                                }

                                if trackCoffee {
                                    coffeeGoalCard
                                }
                            }

                            SurfaceCard {
                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Text("Cost Tracking")
                                            .font(.system(size: 20, weight: .bold))
                                        Spacer()
                                        if !subscriptionManager.isPremium {
                                            PremiumBadge()
                                        }
                                    }

                                    if subscriptionManager.isPremium {
                                        Text("Track how much you spend on each habit.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)

                                        HStack(spacing: 12) {
                                            Text("Currency")
                                                .font(.system(size: 15, weight: .semibold))
                                            Spacer()
                                            Picker("Currency", selection: $currencyCode) {
                                                ForEach(commonCurrencies, id: \.code) { currency in
                                                    Text("\(currency.symbol) \(currency.code)")
                                                        .tag(currency.code)
                                                }
                                            }
                                            .pickerStyle(.menu)
                                            .tint(.primary)
                                        }

                                        if trackCigarettes {
                                            priceField(
                                                label: "Price per cigarette",
                                                value: $cigarettePrice,
                                                accent: Color(hex: "EF5350")
                                            )
                                        }

                                        if trackCoffee {
                                            priceField(
                                                label: "Price per coffee",
                                                value: $coffeePrice,
                                                accent: Color(hex: "A0603A")
                                            )
                                        }
                                    } else {
                                        Text("See how much you spend weekly and in total on cigarettes and coffee.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)

                                        Button {
                                            presentPaywall()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "crown.fill")
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("Upgrade to unlock")
                                                    .font(.system(size: 14, weight: .bold))
                                            }
                                            .foregroundStyle(Color(hex: "A77A53"))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                            .id(SettingsSection.costTracking)

                            SurfaceCard {
                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Text("Reminders")
                                            .font(.system(size: 20, weight: .bold))
                                        Spacer()
                                        if !subscriptionManager.isPremium {
                                            PremiumBadge()
                                        }
                                    }

                                    if subscriptionManager.isPremium {
                                        Toggle("Daily reminders", isOn: $remindersEnabled)
                                            .font(.system(size: 16, weight: .semibold))
                                            .onChange(of: remindersEnabled) {
                                                if remindersEnabled {
                                                    Task {
                                                        let granted = await remindersManager.requestAuthorization()
                                                        if !granted { remindersEnabled = false }
                                                    }
                                                }
                                            }

                                        if remindersEnabled {
                                            ForEach(Array(reminderTimes.enumerated()), id: \.element.id) { index, time in
                                                HStack {
                                                    Image(systemName: "bell.fill")
                                                        .font(.system(size: 14, weight: .semibold))
                                                        .foregroundStyle(.secondary)
                                                    Text(time.displayString)
                                                        .font(.system(size: 16, weight: .semibold))
                                                    Spacer()
                                                    Button {
                                                        reminderTimes.remove(at: index)
                                                    } label: {
                                                        Image(systemName: "xmark.circle.fill")
                                                            .font(.system(size: 18))
                                                            .foregroundStyle(.secondary)
                                                    }
                                                    .buttonStyle(.plain)
                                                }
                                                .padding(.vertical, 4)
                                            }

                                            DatePicker("Add time", selection: $reminderDate, displayedComponents: .hourAndMinute)
                                                .font(.system(size: 15, weight: .semibold))

                                            Button {
                                                let components = Calendar.current.dateComponents([.hour, .minute], from: reminderDate)
                                                let newTime = ReminderTime(
                                                    hour: components.hour ?? 9,
                                                    minute: components.minute ?? 0
                                                )
                                                reminderTimes.append(newTime)
                                            } label: {
                                                HStack(spacing: 6) {
                                                    Image(systemName: "plus.circle.fill")
                                                    Text("Add Reminder")
                                                }
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(Color.cbBrandPurple)
                                            }
                                            .buttonStyle(.plain)
                                        }
                                    } else {
                                        Text("Get daily check-in notifications to stay on track.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)

                                        Button {
                                            presentPaywall()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "crown.fill")
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("Upgrade to unlock")
                                                    .font(.system(size: 14, weight: .bold))
                                            }
                                            .foregroundStyle(Color(hex: "A77A53"))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }

                            SurfaceCard {
                                VStack(alignment: .leading, spacing: 16) {
                                    HStack {
                                        Text("Taper Plans")
                                            .font(.system(size: 20, weight: .bold))
                                        Spacer()
                                        if !subscriptionManager.isPremium {
                                            PremiumBadge()
                                        }
                                    }

                                    if subscriptionManager.isPremium {
                                        Text("Gradually reduce your daily goals over time.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)

                                        if trackCigarettes {
                                            taperPlanRow(
                                                habit: .cigarettes,
                                                plan: store.cigaretteTaperPlan,
                                                currentGoal: cigaretteGoal
                                            )
                                        }

                                        if trackCoffee {
                                            taperPlanRow(
                                                habit: .coffee,
                                                plan: store.coffeeTaperPlan,
                                                currentGoal: coffeeGoal
                                            )
                                        }
                                    } else {
                                        Text("Set gradual reduction goals — taper from 5 cigarettes to 3 over 4 weeks.")
                                            .font(.system(size: 14, weight: .medium))
                                            .foregroundStyle(.secondary)

                                        Button {
                                            presentPaywall()
                                        } label: {
                                            HStack(spacing: 6) {
                                                Image(systemName: "crown.fill")
                                                    .font(.system(size: 12, weight: .bold))
                                                Text("Upgrade to unlock")
                                                    .font(.system(size: 14, weight: .bold))
                                            }
                                            .foregroundStyle(Color(hex: "A77A53"))
                                        }
                                        .buttonStyle(.plain)
                                    }
                                }
                            }
                        }
                        .padding(.horizontal, 20)
                        .padding(.vertical, 20)
                    }
                }
                .background(AppBackground().ignoresSafeArea())
                .navigationTitle("Settings")
                .navigationBarTitleDisplayMode(.inline)
                .sheet(isPresented: $showTaperSetup) {
                    TaperPlanSetupSheet(habit: taperHabit, currentGoal: taperHabit == .cigarettes ? cigaretteGoal : coffeeGoal) { plan in
                        switch taperHabit {
                        case .cigarettes: store.setCigaretteTaperPlan(plan)
                        case .coffee: store.setCoffeeTaperPlan(plan)
                        }
                    }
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
                .toolbar {
                    ToolbarItem(placement: .topBarLeading) {
                        Button("Close") {
                            dismiss()
                        }
                    }

                    ToolbarItem(placement: .topBarTrailing) {
                        Button("Save") {
                            store.updateSettings(
                                name: name,
                                trackCigarettes: trackCigarettes,
                                trackCoffee: trackCoffee,
                                cigaretteGoal: cigaretteGoal,
                                coffeeGoal: coffeeGoal,
                                cigaretteMindfulness: store.cigaretteMindfulness,
                                coffeeMindfulness: store.coffeeMindfulness,
                                cigaretteBreatheDuration: store.cigaretteBreatheDuration,
                                coffeeSipDuration: store.coffeeSipDuration
                            )
                            store.updatePricing(
                                cigarettePrice: Double(cigarettePrice) ?? 0,
                                coffeePrice: Double(coffeePrice) ?? 0,
                                currencyCode: currencyCode
                            )
                            store.setRemindersEnabled(remindersEnabled)
                            store.setReminderTimes(reminderTimes)

                            if remindersEnabled {
                                Task {
                                    await remindersManager.scheduleReminders(
                                        times: reminderTimes,
                                        trackCigarettes: trackCigarettes,
                                        trackCoffee: trackCoffee
                                    )
                                }
                            } else {
                                remindersManager.cancelAllReminders()
                            }

                            dismiss()
                        }
                        .fontWeight(.bold)
                    }
                }
                .onAppear {
                    guard !hasLoadedState else { return }
                    name = store.userName
                    trackCigarettes = store.trackCigarettes
                    trackCoffee = store.trackCoffee
                    cigaretteGoal = store.cigaretteGoal
                    coffeeGoal = store.coffeeGoal
                    remindersEnabled = store.remindersEnabled
                    reminderTimes = store.reminderTimes
                    cigarettePrice = store.cigarettePrice > 0 ? String(format: "%g", store.cigarettePrice) : ""
                    coffeePrice = store.coffeePrice > 0 ? String(format: "%g", store.coffeePrice) : ""
                    currencyCode = store.currencyCode
                    hasLoadedState = true
                }
                .onAppear {
                    scrollToInitialSectionIfNeeded(using: proxy)
                }
                .onChange(of: hasLoadedState) {
                    scrollToInitialSectionIfNeeded(using: proxy)
                }
            }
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

    private func scrollToInitialSectionIfNeeded(using proxy: ScrollViewProxy) {
        guard hasLoadedState, !hasScrolledToInitialSection, let initialSection else { return }

        hasScrolledToInitialSection = true
        DispatchQueue.main.async {
            withAnimation(.easeInOut(duration: 0.25)) {
                proxy.scrollTo(initialSection, anchor: .center)
            }
        }
    }

    private var cigaretteBinding: Binding<Bool> {
        Binding(
            get: { trackCigarettes },
            set: { newValue in
                if !newValue && !trackCoffee { return }
                trackCigarettes = newValue
            }
        )
    }

    private var coffeeBinding: Binding<Bool> {
        Binding(
            get: { trackCoffee },
            set: { newValue in
                if !newValue && !trackCigarettes { return }
                trackCoffee = newValue
            }
        )
    }

    private func priceField(label: String, value: Binding<String>, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                Text(currencySymbol)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundStyle(accent)
                    .frame(width: 28)

                TextField("0", text: value)
                    .keyboardType(.decimalPad)
                    .textFieldStyle(.plain)
                    .font(.system(size: 18, weight: .semibold))
                    .padding(.horizontal, 14)
                    .padding(.vertical, 12)
                    .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
            }
        }
    }

    private var currencySymbol: String {
        let locale = Locale(identifier: Locale.identifier(fromComponents: [NSLocale.Key.currencyCode.rawValue: currencyCode]))
        return locale.currencySymbol ?? currencyCode
    }

    private var commonCurrencies: [(code: String, symbol: String)] {
        let codes = ["USD", "EUR", "GBP", "INR", "JPY", "CAD", "AUD", "CNY", "KRW", "BRL", "MXN", "SGD", "AED", "CHF", "SEK", "NOK", "DKK", "NZD", "ZAR", "THB"]
        return codes.map { code in
            let locale = Locale(identifier: Locale.identifier(fromComponents: [NSLocale.Key.currencyCode.rawValue: code]))
            return (code: code, symbol: locale.currencySymbol ?? code)
        }
    }

    private func taperPlanRow(habit: HabitKind, plan: TaperPlanConfig?, currentGoal: Int) -> some View {
        let habitName = habit == .cigarettes ? "Cigarettes" : "Coffee"

        return VStack(alignment: .leading, spacing: 8) {
            if let plan, plan.isActive {
                HStack {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("\(habitName) taper active")
                            .font(.system(size: 15, weight: .bold))
                        Text("\(plan.startGoal) → \(plan.targetGoal) over \(plan.durationWeeks) weeks")
                            .font(.system(size: 13, weight: .medium))
                            .foregroundStyle(.secondary)
                        Text("This week: \(plan.goalForDate())/day")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(hex: "4CAF50"))
                    }

                    Spacer()

                    Button {
                        switch habit {
                        case .cigarettes: store.setCigaretteTaperPlan(nil)
                        case .coffee: store.setCoffeeTaperPlan(nil)
                        }
                    } label: {
                        Text("Stop")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(Color(hex: "EF5350"))
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(Color(hex: "EF5350").opacity(0.1), in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            } else {
                Button {
                    taperHabit = habit
                    showTaperSetup = true
                } label: {
                    HStack(spacing: 10) {
                        HabitIcon(kind: habit, foreground: .secondary, size: 18)
                        Text("Set up \(habitName.lowercased()) taper")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.primary)
                        Spacer()
                        Image(systemName: "plus.circle.fill")
                            .font(.system(size: 20))
                            .foregroundStyle(Color.cbBrandPurple)
                    }
                    .padding(.vertical, 4)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, 4)
    }

    private var profileCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Profile")
                    .font(.system(size: 20, weight: .bold))

                VStack(alignment: .leading, spacing: 8) {
                    Text("Name")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundStyle(.secondary)
                    TextField("Enter your name", text: $name)
                        .textFieldStyle(.plain)
                        .padding(.horizontal, 16)
                        .padding(.vertical, 14)
                        .background(Color.gray.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                }
            }
        }
    }

    private var trackingCard: some View {
        SurfaceCard {
            VStack(alignment: .leading, spacing: 16) {
                Text("Tracking")
                    .font(.system(size: 20, weight: .bold))

                Toggle("Track cigarettes", isOn: cigaretteBinding)
                    .font(.system(size: 16, weight: .semibold))
                Toggle("Track coffee", isOn: coffeeBinding)
                    .font(.system(size: 16, weight: .semibold))
            }
        }
    }

    private var cigaretteGoalCard: some View {
        GoalEditorCard(
            title: "Cigarettes per day",
            subtitle: "Adjust your daily limit",
            habit: .cigarettes,
            value: $cigaretteGoal,
            accent: Color(hex: "EF5350"),
            range: 1...20
        )
    }

    private var coffeeGoalCard: some View {
        GoalEditorCard(
            title: "Coffee cups per day",
            subtitle: "Adjust your daily limit",
            habit: .coffee,
            value: $coffeeGoal,
            accent: Color(hex: "A0603A"),
            range: 1...10
        )
    }
}

struct TaperPlanSetupSheet: View {
    let habit: HabitKind
    let currentGoal: Int
    let onSave: (TaperPlanConfig) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var targetGoal: Int = 1
    @State private var durationWeeks: Int = 4

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                ReadableContent(maxWidth: 760) {
                    VStack(spacing: 24) {
                        VStack(spacing: 8) {
                            Text("Set Up Taper Plan")
                                .font(.system(size: 28, weight: .bold))
                            Text("Gradually reduce your \(habit == .cigarettes ? "cigarette" : "coffee") intake")
                                .font(.system(size: 15, weight: .medium))
                                .foregroundStyle(.secondary)
                        }
                        .padding(.top, 8)

                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Current goal: \(currentGoal) per day")
                                    .font(.system(size: 16, weight: .bold))

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Target goal")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.secondary)

                                    HStack {
                                        Text("\(targetGoal)")
                                            .font(.system(size: 36, weight: .black))
                                            .foregroundStyle(habit == .cigarettes ? Color(hex: "EF5350") : Color(hex: "A0603A"))

                                        Text("per day")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(.secondary)

                                        Spacer()

                                        Stepper("", value: $targetGoal, in: 0...max(currentGoal - 1, 1))
                                            .labelsHidden()
                                    }
                                }

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Duration")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.secondary)

                                    Picker("Weeks", selection: $durationWeeks) {
                                        ForEach([2, 3, 4, 6, 8], id: \.self) { weeks in
                                            Text("\(weeks) weeks").tag(weeks)
                                        }
                                    }
                                    .pickerStyle(.segmented)
                                }

                                Divider()

                                VStack(alignment: .leading, spacing: 8) {
                                    Text("Your plan")
                                        .font(.system(size: 14, weight: .bold))
                                        .foregroundStyle(.secondary)

                                    let plan = TaperPlanConfig(
                                        habit: habit,
                                        startGoal: currentGoal,
                                        targetGoal: targetGoal,
                                        startDate: Date(),
                                        durationWeeks: durationWeeks
                                    )

                                    ForEach(0..<durationWeeks, id: \.self) { week in
                                        let weekDate = Calendar.current.date(byAdding: .weekOfYear, value: week, to: Date()) ?? Date()
                                        let weekGoal = plan.goalForDate(weekDate)
                                        HStack {
                                            Text("Week \(week + 1)")
                                                .font(.system(size: 14, weight: .semibold))
                                            Spacer()
                                            Text("\(weekGoal)/day")
                                                .font(.system(size: 14, weight: .bold))
                                                .foregroundStyle(habit == .cigarettes ? Color(hex: "EF5350") : Color(hex: "A0603A"))
                                        }
                                        .padding(.vertical, 4)
                                    }
                                }
                            }
                        }

                        PrimaryButton(title: "Start Taper Plan", systemImage: "chart.line.downtrend.xyaxis") {
                            let plan = TaperPlanConfig(
                                habit: habit,
                                startGoal: currentGoal,
                                targetGoal: targetGoal,
                                startDate: Date(),
                                durationWeeks: durationWeeks
                            )
                            onSave(plan)
                            dismiss()
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 20)
                }
            }
            .background(AppBackground().ignoresSafeArea())
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Cancel") { dismiss() }
                }
            }
            .onAppear {
                targetGoal = max(currentGoal - 2, 0)
            }
        }
    }
}

struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                ReadableContent(maxWidth: 760) {
                    VStack(spacing: 18) {
                        BrandHero(symbol: "brand.mark", title: "Cutback Habits", subtitle: "Mindful habit tracking for cigarettes and coffee")

                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("What it does")
                                    .font(.system(size: 20, weight: .bold))
                                Text("Cutback helps you track cigarette and coffee intake, set personal limits, and review your recent patterns over time.")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 12) {
                                Text("Current features")
                                    .font(.system(size: 20, weight: .bold))
                                Text("Onboarding, daily counters, adjustable goals, 7-day history, weekly summaries, and local persistence.")
                                    .font(.system(size: 16, weight: .medium))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Legal")
                                    .font(.system(size: 20, weight: .bold))

                                NavigationLink {
                                    LegalTextScreen(
                                        title: "Privacy Policy",
                                        text: privacyPolicyText
                                    )
                                } label: {
                                    HStack {
                                        Image(systemName: "lock.shield")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("Privacy Policy")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 4)
                                }

                                Divider()

                                NavigationLink {
                                    LegalTextScreen(
                                        title: "Terms & Conditions",
                                        text: termsAndConditionsText
                                    )
                                } label: {
                                    HStack {
                                        Image(systemName: "doc.text")
                                            .font(.system(size: 18, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Text("Terms & Conditions")
                                            .font(.system(size: 16, weight: .semibold))
                                            .foregroundStyle(.primary)
                                        Spacer()
                                        Image(systemName: "chevron.right")
                                            .font(.system(size: 13, weight: .semibold))
                                            .foregroundStyle(.secondary)
                                    }
                                    .padding(.vertical, 4)
                                }
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
                }
            }
            .background(AppBackground().ignoresSafeArea())
            .navigationTitle("About")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}

private struct LegalTextScreen: View {
    let title: String
    let text: String

    var body: some View {
        ScrollView(showsIndicators: false) {
            ReadableContent(maxWidth: 760) {
                Text(text)
                    .font(.system(size: 15, weight: .regular))
                    .foregroundStyle(.primary)
                    .lineSpacing(4)
                    .padding(.horizontal, 20)
                    .padding(.vertical, 24)
            }
        }
        .background(AppBackground().ignoresSafeArea())
        .navigationTitle(title)
        .navigationBarTitleDisplayMode(.inline)
    }
}

private let privacyPolicyText = """
Last updated: April 24, 2026

Cutback Habits ("we", "our", or "the app") is committed to protecting your privacy.

1. Data Collection
Cutback does not collect, transmit, or store any personal data on external servers. All tracking data, including daily counts, goals, and preferences, is stored locally on your device and optionally synced via your personal iCloud account.

2. iCloud Sync
If you use iCloud, your data is synced across your devices through Apple's iCloud infrastructure. This data is governed by Apple's privacy policy and is not accessible to us.

3. Analytics & Tracking
Cutback does not use any third-party analytics, advertising SDKs, or tracking frameworks. We do not track your behavior or usage patterns.

4. HealthKit
Cutback does not read from or write to Apple HealthKit.

5. Widgets & Watch App
The widget and Apple Watch companion app access the same locally stored data through a shared app group. No additional data is collected.

6. Children's Privacy
Cutback is not directed at children under 13. We do not knowingly collect information from children.

7. Changes to This Policy
We may update this policy from time to time. Any changes will be reflected within the app.

8. Contact
If you have questions about this privacy policy, please reach out via the App Store listing.
"""

private let termsAndConditionsText = """
Last updated: April 24, 2026

By using Cutback Habits ("the app"), you agree to the following terms.

1. Acceptance of Terms
By downloading, installing, or using Cutback, you agree to be bound by these Terms & Conditions. If you do not agree, do not use the app.

2. Purpose
Cutback is a personal habit-tracking tool designed to help you monitor cigarette and coffee consumption. It is not a medical device and does not provide health advice.

3. No Medical Advice
The app is for informational and self-tracking purposes only. It is not a substitute for professional medical advice, diagnosis, or treatment. Always consult a qualified healthcare provider for health-related decisions.

4. User Responsibility
You are responsible for the accuracy of the data you enter. Cutback does not verify or validate your inputs.

5. Availability
We strive to keep Cutback available and functional but do not guarantee uninterrupted access. The app may be updated, modified, or discontinued at any time.

6. Intellectual Property
All content, design, and code within Cutback are the property of the developer. You may not copy, modify, or distribute any part of the app without permission.

7. Limitation of Liability
Cutback is provided "as is" without warranties of any kind. To the maximum extent permitted by law, the developer is not liable for any damages arising from your use of the app.

8. Governing Law
These terms are governed by the laws of the jurisdiction in which the developer resides.

9. Changes to Terms
We reserve the right to update these terms. Continued use of the app after changes constitutes acceptance.

10. Contact
For questions about these terms, please reach out via the App Store listing.
"""
