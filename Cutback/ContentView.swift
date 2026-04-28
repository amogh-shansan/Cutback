import SwiftUI

struct ContentView: View {
    @StateObject private var store = CutbackStore()
    @State private var navigationPath: [AppRoute] = []
    @State private var showSettings = false
    @State private var showAbout = false
    @State private var showHistory = false
    @State private var showStats = false
    @State private var showMindfulMoment = false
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
            SettingsSheet(store: store)
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showAbout) {
            AboutSheet()
                .presentationDetents([.medium, .large])
        }
        .sheet(isPresented: $showHistory) {
            PresentedInsightsSheet {
                HistoryScreen(records: store.weekRecords)
            }
        }
        .sheet(isPresented: $showStats) {
            PresentedInsightsSheet {
                WeeklyStatsScreen(
                    weekData: store.weekRecords,
                    todayCoffee: store.todayCoffee,
                    todayCigarettes: store.todayCigarettes
                )
            }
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
                    },
                    onAddCigarette: {
                        CounterTapFeedback.shared.play()
                        store.addCigarette()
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
                    onOpenHistory: { showHistory = true },
                    onOpenProfile: { navigationPath.append(.profile) }
                )
            }
            .toolbar(.hidden, for: .navigationBar)
            .navigationDestination(for: AppRoute.self) { route in
                switch route {
                case .profile:
                    ProfileSheet(
                        userName: store.userName,
                        onStats: { showStats = true },
                        onSettings: { showSettings = true },
                        onAbout: { showAbout = true },
                        onUpdateName: store.updateName,
                        onBack: { _ = navigationPath.popLast() }
                    )
                    .toolbar(.hidden, for: .navigationBar)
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
}

private enum AppRoute: Hashable {
    case profile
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

private struct PresentedInsightsSheet<Content: View>: View {
    @Environment(\.dismiss) private var dismiss

    @ViewBuilder let content: Content

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                ReadableContent(maxWidth: 760) {
                    content
                        .padding(.horizontal, 20)
                        .padding(.vertical, 24)
                }
            }
            .background(AppBackground().ignoresSafeArea())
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

#Preview("iPhone") {
    ContentView()
}

#if DEBUG
#Preview("iPhone Debug Data") {
    ContentView(store: CutbackStore(debugState: .debugSampleState))
        .previewDevice("iPhone 16 Pro")
}

#Preview("iPad Debug Data") {
    ContentView(store: CutbackStore(debugState: .debugSampleState))
        .previewDevice("iPad Pro 13-inch (M4)")
}
#endif
