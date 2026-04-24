import SwiftUI
import WatchKit

struct WatchMindfulMomentContext: Identifiable {
    let id = UUID()
    let habit: WatchHabitKind
    let count: Int
    let goal: Int
    let duration: Int
}

struct WatchMindfulMomentView: View {
    let context: WatchMindfulMomentContext

    @Environment(\.dismiss) private var dismiss

    @State private var countdownValue = 3
    @State private var showStartCue = false
    @State private var isRunning = false
    @State private var remainingSeconds = 0
    @State private var motionPhase = false

    var body: some View {
        ZStack {
            LinearGradient(
                colors: colors,
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            .ignoresSafeArea()

            if isRunning {
                VStack(spacing: 8) {
                    ZStack {
                        Circle()
                            .stroke(Color.white.opacity(0.22), lineWidth: 10)
                            .frame(width: 94, height: 94)

                        Circle()
                            .trim(from: 0, to: progressValue)
                            .stroke(
                                Color.white,
                                style: StrokeStyle(lineWidth: 10, lineCap: .round)
                            )
                            .rotationEffect(.degrees(-90))
                            .frame(width: 94, height: 94)

                        Circle()
                            .fill(Color.white.opacity(0.18))
                            .frame(width: 72, height: 72)
                            .scaleEffect(motionPhase ? 1.02 : 0.9)

                        animatedSymbol
                    }

                    Text(title)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundStyle(.white)
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.75)

                    Text(runCue)
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.72))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(Color.white.opacity(0.14), in: Capsule())

                    Text(message)
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.white.opacity(0.84))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                        .minimumScaleFactor(0.72)
                        .padding(.horizontal, 10)

                    Text("\(remainingSeconds)s")
                        .font(.system(size: 22, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)
                }
                .padding(.horizontal, 14)
            } else {
                VStack(spacing: 8) {
                    Text(showStartCue ? "Start" : "\(countdownValue)")
                        .font(.system(size: 42, weight: .heavy, design: .rounded))
                        .foregroundStyle(.white)

                    Text(title)
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white.opacity(0.92))
                        .multilineTextAlignment(.center)
                        .lineLimit(2)
                }
            }
        }
        .task {
            await runSequence()
        }
    }

    private var title: String {
        switch context.habit {
        case .cigarettes:
            return "One breath first"
        case .coffee:
            return "Pause before sip"
        }
    }

    private var message: String {
        "\(context.count) of \(context.goal) today"
    }

    private var colors: [Color] {
        switch context.habit {
        case .cigarettes:
            return watchCigaretteGradient(for: context.count, goal: context.goal)
        case .coffee:
            return watchCoffeeGradient(for: context.count, goal: context.goal)
        }
    }

    private var progressValue: CGFloat {
        CGFloat(Double(remainingSeconds) / Double(max(context.duration, 1)))
    }

    private var runCue: String {
        switch context.habit {
        case .cigarettes:
            return "Inhale. Exhale."
        case .coffee:
            return "Hold. Notice. Sip."
        }
    }

    @ViewBuilder
    private var animatedSymbol: some View {
        switch context.habit {
        case .cigarettes:
            VStack(spacing: 4) {
                ForEach(0..<3, id: \.self) { row in
                    Capsule()
                        .fill(Color.white.opacity(row == 1 ? 0.96 : 0.78))
                        .frame(width: 26 - CGFloat(row * 5), height: 5)
                        .offset(
                            x: motionPhase ? CGFloat(7 - row * 2) : CGFloat(-7 + row * 2),
                            y: motionPhase ? CGFloat(-row * 2) : CGFloat(row * 2)
                        )
                }
            }
            .padding(.top, 2)
        case .coffee:
            ZStack {
                Image(systemName: "cup.and.saucer.fill")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.white)
                    .offset(y: motionPhase ? 1 : 4)

                HStack(spacing: 5) {
                    Capsule()
                        .fill(Color.white.opacity(0.76))
                        .frame(width: 5, height: 16)
                        .offset(x: motionPhase ? -3 : -1, y: motionPhase ? -16 : -11)

                    Capsule()
                        .fill(Color.white.opacity(0.9))
                        .frame(width: 5, height: 18)
                        .offset(x: motionPhase ? 3 : 1, y: motionPhase ? -18 : -12)
                }
            }
        }
    }

    private func runSequence() async {
        for value in stride(from: 3, through: 1, by: -1) {
            await MainActor.run {
                countdownValue = value
                showStartCue = false
            }
            WKInterfaceDevice.current().play(.directionUp)
            try? await Task.sleep(nanoseconds: 1_000_000_000)
        }

        await MainActor.run {
            showStartCue = true
        }
        WKInterfaceDevice.current().play(.success)
        try? await Task.sleep(nanoseconds: 700_000_000)

        await MainActor.run {
            remainingSeconds = max(context.duration, 1)
            isRunning = true
            startMotionAnimation()
        }

        for value in stride(from: max(context.duration, 1), through: 1, by: -1) {
            await MainActor.run {
                remainingSeconds = value
            }
            if value > 1 {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
            }
        }

        WKInterfaceDevice.current().play(.success)
        await MainActor.run {
            dismiss()
        }
    }

    private func startMotionAnimation() {
        motionPhase = false
        withAnimation(
            context.habit == .cigarettes
                ? .easeInOut(duration: 1.5).repeatForever(autoreverses: true)
                : .easeInOut(duration: 1.1).repeatForever(autoreverses: true)
        ) {
            motionPhase = true
        }
    }
}
