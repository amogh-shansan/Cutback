import SwiftUI

struct MindfulMomentOverlay: View {
    let habit: HabitKind
    let count: Int
    let goal: Int
    let cigaretteBreatheDuration: Int
    let coffeeSipDuration: Int
    let onBreathingComplete: () -> Void
    let onDismiss: () -> Void

    var body: some View {
        Group {
            switch habit {
            case .cigarettes:
                BreatheMomentView(
                    count: count,
                    goal: goal,
                    duration: cigaretteBreatheDuration,
                    onComplete: onBreathingComplete,
                    onDismiss: onDismiss
                )
            case .coffee:
                SavorMomentView(count: count, goal: goal, duration: coffeeSipDuration, onDismiss: onDismiss)
            }
        }
    }
}

// MARK: - Cigarettes: Breathing Exercise

private struct BreatheMomentView: View {
    let count: Int
    let goal: Int
    let duration: Int
    let onComplete: () -> Void
    let onDismiss: () -> Void

    @State private var isBreathing = false
    @State private var appearProgress: CGFloat = 0
    @State private var breathPhase: BreathPhase = .breatheIn
    @State private var secondsRemaining: Int = 0
    @State private var countdownValue = 3
    @State private var showStartCue = false
    @State private var experienceToken = UUID()
    @State private var breathTimer: Timer?
    @State private var countdownTimer: Timer?
    @State private var mindfulnessMessage = "Come back to your breath."
    @State private var didCompleteExercise = false

    private nonisolated enum BreathPhase: Sendable {
        case breatheIn, breatheOut
    }

    private let accentBlue = Color(hex: "4FC3F7")
    private let accentBlueLight = Color(hex: "81D4FA")
    private let textDark = Color(hex: "0D47A1")
    private let textMedium = Color(hex: "1565C0")

    var body: some View {
        VStack(spacing: 22) {
            dismissHeader(color: textMedium, onDismiss: { dismiss() })

            Text("Breathe")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(textMedium)
                .textCase(.uppercase)
                .tracking(2)

            ZStack {
                Circle()
                    .fill(accentBlue.opacity(0.15))
                    .frame(width: 150, height: 150)
                    .blur(radius: 24)
                    .scaleEffect(isBreathing ? 1.5 : 0.8)

                Circle()
                    .stroke(accentBlue.opacity(isBreathing ? 0.5 : 0.18), lineWidth: 2.5)
                    .frame(width: 110, height: 110)
                    .scaleEffect(isBreathing ? 1.3 : 0.9)

                Circle()
                    .fill(
                        RadialGradient(
                            colors: [
                                accentBlueLight.opacity(isBreathing ? 0.9 : 0.4),
                                accentBlue.opacity(isBreathing ? 0.55 : 0.18)
                            ],
                            center: .center,
                            startRadius: 0,
                            endRadius: 55
                        )
                    )
                    .frame(width: 90, height: 90)
                    .scaleEffect(isBreathing ? 1.2 : 0.75)

                Circle()
                    .fill(Color.white.opacity(isBreathing ? 0.45 : 0.15))
                    .frame(width: 34, height: 34)
                    .scaleEffect(isBreathing ? 1.1 : 0.8)

                if showStartCue {
                    Text("Start")
                        .font(.system(size: 24, weight: .bold, design: .rounded))
                        .foregroundStyle(textDark)
                        .transition(.opacity.combined(with: .scale(scale: 0.85)))
                } else if countdownValue > 0 {
                    Text("\(countdownValue)")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundStyle(textDark)
                        .monospacedDigit()
                        .transition(.opacity.combined(with: .scale(scale: 0.85)))
                }
            }
            .frame(height: 150)

            Text(showStartCue ? "Get ready..." : countdownValue > 0 ? "Starting in..." : (breathPhase == .breatheIn ? "Breathe in..." : "Breathe out..."))
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(textMedium)

            Text(countdownValue > 0 || showStartCue ? "Prepare to begin" : "\(secondsRemaining)s remaining")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(textMedium.opacity(0.5))
                .monospacedDigit()

            Text(mindfulnessMessage)
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(textDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Text("Tap anywhere to dismiss")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(textMedium.opacity(0.5))
                .padding(.top, 2)
        }
        .modifier(OverlayCardStyle(accent: accentBlue, appearProgress: appearProgress))
        .onAppear {
            let token = UUID()
            experienceToken = token
            didCompleteExercise = false
            mindfulnessMessage = Self.mindfulnessPrompts.randomElement() ?? "Come back to your breath."
            withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
                isBreathing = false
            }
            withAnimation(.spring(response: 0.6, dampingFraction: 0.78)) {
                appearProgress = 1
            }
            startCountIn(token: token)
        }
        .onDisappear { invalidateTimers() }
        .onTapGesture { dismiss() }
        .gesture(swipeDismissGesture { dismiss() })
    }

    private func startCountIn(token: UUID) {
        countdownValue = 3
        showStartCue = false
        playCountdownHaptic()

        for index in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index)) {
                guard experienceToken == token else { return }

                if index < 3 {
                    countdownValue = 3 - index
                    playCountdownHaptic()
                } else {
                    countdownValue = 0
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showStartCue = true
                    }
                    playCountdownStartHaptic()

                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                        guard experienceToken == token else { return }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showStartCue = false
                        }
                        beginExercise()
                    }
                }
            }
        }
    }

    private func beginExercise() {
        secondsRemaining = duration
        withAnimation(.easeInOut(duration: 4).repeatForever(autoreverses: true)) {
            isBreathing = true
        }
        startBreathCycle()
        startDurationCountdown()
    }

    private func startBreathCycle() {
        breathTimer?.invalidate()
        breathTimer = Timer.scheduledTimer(withTimeInterval: 4.0, repeats: true) { _ in
            if breathPhase == .breatheIn {
                breathPhase = .breatheOut
                UIImpactFeedbackGenerator(style: .soft).impactOccurred()
            } else {
                breathPhase = .breatheIn
            }
        }
    }

    private func startDurationCountdown() {
        countdownTimer?.invalidate()
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1.0, repeats: true) { timer in
            if secondsRemaining > 0 {
                secondsRemaining -= 1
            } else {
                timer.invalidate()
                completeExerciseIfNeeded()
            }
        }
    }

    private func completeExerciseIfNeeded() {
        guard !didCompleteExercise else { return }
        didCompleteExercise = true
        onComplete()
        UINotificationFeedbackGenerator().notificationOccurred(.success)
    }

    private func dismiss() {
        experienceToken = UUID()
        invalidateTimers()
        withAnimation(.easeIn(duration: 0.25)) { appearProgress = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { onDismiss() }
    }

    private func invalidateTimers() {
        breathTimer?.invalidate()
        breathTimer = nil
        countdownTimer?.invalidate()
        countdownTimer = nil
    }

    private static let mindfulnessPrompts = [
        "Come back to your breath.",
        "Pause. Notice what your body needs.",
        "A slower breath can soften the moment.",
        "Let this breath create a little space.",
        "You do not need to rush this moment.",
        "One calm breath is enough to begin again."
    ]
}

// MARK: - Coffee: Slow Sip Timer

private struct SavorMomentView: View {
    let count: Int
    let goal: Int
    let duration: Int
    let onDismiss: () -> Void

    @State private var appearProgress: CGFloat = 0
    @State private var fillProgress: CGFloat = 0
    @State private var sipComplete = false
    @State private var countdownValue = 3
    @State private var showStartCue = false
    @State private var experienceToken = UUID()

    private var sipDuration: Double { Double(duration) }

    private let warmAmber = Color(hex: "D4915E")
    private let warmBrown = Color(hex: "A0603A")
    private let creamLight = Color(hex: "F5E6D3")
    private let textDark = Color(hex: "4A2512")
    private let textMedium = Color(hex: "7A4B2E")

    var body: some View {
        VStack(spacing: 22) {
            dismissHeader(color: textMedium, onDismiss: { dismiss() })

            Text("Slow Sip")
                .font(.system(size: 13, weight: .bold, design: .rounded))
                .foregroundStyle(textMedium)
                .textCase(.uppercase)
                .tracking(2)

            ZStack {
                // Background track
                Circle()
                    .stroke(warmAmber.opacity(0.12), lineWidth: 8)
                    .frame(width: 120, height: 120)

                // Fill ring
                Circle()
                    .trim(from: 0, to: fillProgress)
                    .stroke(
                        AngularGradient(
                            colors: [creamLight, warmAmber, warmBrown],
                            center: .center
                        ),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))

                // Center content
                VStack(spacing: 4) {
                    if showStartCue {
                        Text("Start")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .foregroundStyle(warmBrown)
                    } else if countdownValue > 0 {
                        Text("\(countdownValue)")
                            .font(.system(size: 40, weight: .black, design: .rounded))
                            .foregroundStyle(warmBrown)
                            .monospacedDigit()
                    } else if sipComplete {
                        Image(systemName: "checkmark")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundStyle(warmBrown)
                    } else {
                        Image(systemName: "cup.and.saucer.fill")
                            .font(.system(size: 26, weight: .medium))
                            .foregroundStyle(warmBrown)

                        Text("\(Int((1 - fillProgress) * sipDuration))s")
                            .font(.system(size: 14, weight: .bold, design: .rounded))
                            .foregroundStyle(textMedium)
                            .monospacedDigit()
                    }
                }
            }
            .frame(height: 150)

            Text(showStartCue ? "Get ready..." : countdownValue > 0 ? "Starting in..." : (sipComplete ? "Well done. Enjoy your coffee." : "Take a slow, mindful sip..."))
                .font(.system(size: 16, weight: .medium, design: .rounded))
                .foregroundStyle(textMedium)

            Text(coffeeMessage(count: count, goal: goal))
                .font(.system(size: 17, weight: .semibold, design: .rounded))
                .foregroundStyle(textDark)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 4)

            Text("Tap anywhere to dismiss")
                .font(.system(size: 12, weight: .medium, design: .rounded))
                .foregroundStyle(textMedium.opacity(0.5))
                .padding(.top, 2)
        }
        .modifier(OverlayCardStyle(accent: warmAmber, appearProgress: appearProgress))
        .onAppear {
            let token = UUID()
            experienceToken = token
            withAnimation(.spring(response: 0.6, dampingFraction: 0.78)) {
                appearProgress = 1
            }
            startCountIn(token: token)
        }
        .onTapGesture { dismiss() }
        .gesture(swipeDismissGesture { dismiss() })
    }

    private func startCountIn(token: UUID) {
        countdownValue = 3
        showStartCue = false
        playCountdownHaptic()

        for index in 1...3 {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(index)) {
                guard experienceToken == token else { return }

                if index < 3 {
                    countdownValue = 3 - index
                    playCountdownHaptic()
                } else {
                    countdownValue = 0
                    withAnimation(.easeInOut(duration: 0.2)) {
                        showStartCue = true
                    }
                    playCountdownStartHaptic()

                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.7) {
                        guard experienceToken == token else { return }
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showStartCue = false
                        }
                        beginSavorMoment(token: token)
                    }
                }
            }
        }
    }

    private func beginSavorMoment(token: UUID) {
        withAnimation(.linear(duration: sipDuration)) {
            fillProgress = 1
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + sipDuration) {
            guard experienceToken == token else { return }
            withAnimation(.easeInOut(duration: 0.4)) {
                sipComplete = true
            }
            UINotificationFeedbackGenerator().notificationOccurred(.success)
        }
    }

    private func dismiss() {
        experienceToken = UUID()
        withAnimation(.easeIn(duration: 0.25)) { appearProgress = 0 }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) { onDismiss() }
    }
}

// MARK: - Shared Components

private struct OverlayCardStyle: ViewModifier {
    let accent: Color
    let appearProgress: CGFloat

    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 28)
            .padding(.vertical, 24)
            .frame(maxWidth: .infinity)
            .background(
                RoundedRectangle(cornerRadius: 28, style: .continuous)
                    .fill(.ultraThinMaterial)
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .fill(accent.opacity(0.06))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 28, style: .continuous)
                            .stroke(accent.opacity(0.3), lineWidth: 1.5)
                    )
                    .shadow(color: accent.opacity(0.2), radius: 30, y: 0)
            )
            .padding(.horizontal, 16)
            .scaleEffect(appearProgress == 1 ? 1 : 0.9)
            .opacity(appearProgress)
    }
}

private func dismissHeader(color: Color, onDismiss: @escaping () -> Void) -> some View {
    HStack {
        Spacer()
        Button(action: onDismiss) {
            Image(systemName: "xmark")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(color)
                .frame(width: 32, height: 32)
                .background(Color.black.opacity(0.06), in: Circle())
        }
        .buttonStyle(.plain)
    }
}

private func swipeDismissGesture(dismiss: @escaping () -> Void) -> some Gesture {
    DragGesture(minimumDistance: 20)
        .onEnded { value in
            if abs(value.translation.height) > 30 {
                dismiss()
            }
        }
}

private func playCountdownHaptic() {
    UIImpactFeedbackGenerator(style: .rigid).impactOccurred(intensity: 0.9)
}

private func playCountdownStartHaptic() {
    UINotificationFeedbackGenerator().notificationOccurred(.success)
}

// MARK: - Messages

private func coffeeMessage(count: Int, goal: Int) -> String {
    let ratio = Double(count) / Double(max(goal, 1))
    switch (count, ratio) {
    case (1, _):
        return "First cup today. Make it count."
    case (_, ..<0.5):
        return "Cup \(count). Slow down and enjoy it."
    case (_, ..<1.0):
        return "Cup \(count). Notice how your body feels."
    case (_, 1.0):
        return "That's your daily goal. Savor this last one."
    default:
        return "Cup \(count). No judgment, just awareness."
    }
}
