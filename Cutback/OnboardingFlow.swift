import SwiftUI

struct OnboardingFlow: View {
    let onComplete: (OnboardingData) -> Void

    @State private var step = 1
    @State private var data = OnboardingData()

    private let totalSteps = 3
    private let cigaretteTrackingColors = [Color(hex: "DFC9BD"), Color(hex: "B88A74")]

    var body: some View {
        Group {
            switch step {
            case 1:
                welcomeStep
            case 2:
                setupStep
            default:
                limitsStep
            }
        }
    }

    private var welcomeStep: some View {
        GeometryReader { proxy in
            ReadableContent(maxWidth: 820) {
                VStack(alignment: .leading, spacing: 0) {
                    StepProgressView(step: step, totalSteps: totalSteps)
                        .padding(.top, 6)

                    Spacer(minLength: 22)

                    VStack(alignment: .leading, spacing: 24) {
                        HStack(spacing: 12) {
                            CutbackLogoBadge(
                                size: 84,
                                backgroundColors: [Color(hex: "D7E8D8"), Color(hex: "C1D8C4")]
                            )

                            VStack(alignment: .leading, spacing: 8) {
                                Text("Cutback Habits")
                                    .font(.system(size: 34, weight: .bold))
                                    .foregroundStyle(.black)

                                Text("See what nicotine and caffeine are doing to your day.")
                                    .font(.system(size: 16, weight: .semibold))
                                    .foregroundStyle(.secondary)
                            }
                        }

                        Text("Cigarettes and coffee can shape your energy, focus, cravings, and sleep. Cutback helps you see the pattern clearly before it keeps running the day.")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.secondary)
                            .fixedSize(horizontal: false, vertical: true)

                        SurfaceCard(
                            background: AnyShapeStyle(
                                LinearGradient(
                                    colors: [Color.white, Color.white.opacity(0.96)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        ) {
                            VStack(spacing: 16) {
                                WelcomePointRow(
                                    systemImage: "chart.bar.fill",
                                    title: "See the pattern",
                                    subtitle: "Notice when smoking or caffeine starts driving the rhythm of the day."
                                )

                                WelcomePointRow(
                                    systemImage: "slider.horizontal.3",
                                    title: "Set a limit you can hold",
                                    subtitle: "Reduce the habit gradually instead of relying on willpower in the moment."
                                )

                                WelcomePointRow(
                                    systemImage: "brain.head.profile",
                                    title: "Open a guided pause",
                                    subtitle: "Use a quick breathing or slow-sip moment whenever you want space before acting."
                                )
                            }
                        }
                    }

                    Spacer(minLength: 20)

                    VStack(spacing: 12) {
                        PrimaryButton(title: "Continue", systemImage: "arrow.right") {
                            step = 2
                        }

                        Text("Everything can be changed later in Settings.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.secondary)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 20)
            .padding(.top, 28)
            .padding(.bottom, max(20, proxy.safeAreaInsets.bottom + 12))
        }
    }

    private var setupStep: some View {
        GeometryReader { proxy in
            let compact = proxy.size.height < 820

            ReadableContent(maxWidth: 720) {
                VStack(spacing: compact ? 18 : 22) {
                    StepProgressView(step: step, totalSteps: totalSteps)

                    onboardingHeader(
                        eyebrow: "Step 2",
                        title: "Personalize your setup.",
                        subtitle: "Add a name and choose what you want to track.",
                        titleSize: compact ? 30 : 34,
                        subtitleSize: compact ? 15 : 16,
                        spacing: compact ? 10 : 12
                    )

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: compact ? 8 : 10) {
                            VStack(alignment: .leading, spacing: compact ? 8 : 10) {
                                Text("Name")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundStyle(.secondary)

                                TextField("Enter your name", text: $data.name)
                                    .textFieldStyle(.plain)
                                    .font(.system(size: compact ? 16 : 17, weight: .medium))
                                    .padding(.horizontal, 16)
                                    .padding(.vertical, compact ? 12 : 14)
                                    .background(Color.black.opacity(0.05), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
                            }
                        }
                    }

                    SurfaceCard {
                        VStack(alignment: .leading, spacing: compact ? 14 : 16) {
                            Text("What do you want to track?")
                                .font(.system(size: compact ? 20 : 22, weight: .bold))
                                .foregroundStyle(.black)

                            Text("Pick one or both. The goal is a setup you’ll actually keep using.")
                                .font(.system(size: compact ? 14 : 15, weight: .medium))
                                .foregroundStyle(.secondary)

                            TrackingOptionCard(
                                title: "Cigarettes",
                                subtitle: "Track smoking habits",
                                habit: .cigarettes,
                                colors: cigaretteTrackingColors,
                                isSelected: data.trackCigarettes,
                                compact: compact
                            ) {
                                data.trackCigarettes.toggle()
                            }

                            TrackingOptionCard(
                                title: "Coffee",
                                subtitle: "Track caffeine intake",
                                habit: .coffee,
                                colors: [.cbCoffeeAmber, .cbCoffeeOrange],
                                isSelected: data.trackCoffee,
                                compact: compact
                            ) {
                                data.trackCoffee.toggle()
                            }
                        }
                    }

                    Spacer(minLength: 0)

                    PrimaryButton(
                        title: "Continue",
                        systemImage: "arrow.right",
                        isEnabled: data.trackCoffee || data.trackCigarettes
                    ) {
                        step = 3
                    }

                    SecondaryTextButton(title: "Back") {
                        step = 1
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .padding(.horizontal, 20)
            .padding(.top, compact ? 18 : 24)
            .padding(.bottom, max(16, proxy.safeAreaInsets.bottom + 8))
        }
    }

    private var limitsStep: some View {
        ScrollView(showsIndicators: false) {
            ReadableContent(maxWidth: 720) {
                VStack(spacing: 24) {
                    StepProgressView(step: step, totalSteps: totalSteps)

                    onboardingHeader(
                        eyebrow: "Final Step",
                        title: "Set your daily limits.",
                        subtitle: "Start with practical boundaries you can actually keep using."
                    )

                    VStack(spacing: 18) {
                        if data.trackCigarettes {
                            GoalEditorCard(
                                title: "Cigarettes per day",
                                subtitle: "Your starting limit",
                                habit: .cigarettes,
                                value: $data.cigaretteGoal,
                                accent: Color(hex: "B86F5C"),
                                range: 1...20
                            )
                        }

                        if data.trackCoffee {
                            GoalEditorCard(
                                title: "Coffee cups per day",
                                subtitle: "Your starting limit",
                                habit: .coffee,
                                value: $data.coffeeGoal,
                                accent: .cbCoffeeOrange,
                                range: 1...10
                            )
                        }
                    }

                    PrimaryButton(title: "Start Tracking", systemImage: "arrow.right") {
                        onComplete(data)
                    }

                    SecondaryTextButton(title: "Back") {
                        step = 2
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 28)
        }
    }

    private func onboardingHeader(
        eyebrow: String,
        title: String,
        subtitle: String,
        titleSize: CGFloat = 38,
        subtitleSize: CGFloat = 17,
        spacing: CGFloat = 12
    ) -> some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(eyebrow)
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.secondary)
                .textCase(.uppercase)
                .tracking(0.8)

            Text(title)
                .font(.system(size: titleSize, weight: .bold))
                .foregroundStyle(.black)
                .fixedSize(horizontal: false, vertical: true)

            Text(subtitle)
                .font(.system(size: subtitleSize, weight: .medium))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}

private struct StepProgressView: View {
    let step: Int
    let totalSteps: Int

    var body: some View {
        HStack(spacing: 8) {
            ForEach(1...totalSteps, id: \.self) { index in
                Capsule()
                    .fill(index <= step ? Color(hex: "202428") : Color.white.opacity(0.72))
                    .frame(width: index == step ? 34 : 12, height: 8)
                    .shadow(color: index <= step ? Color.black.opacity(0.08) : .clear, radius: 8, y: 4)
            }
        }
    }
}

private struct WelcomePointRow: View {
    let systemImage: String
    let title: String
    let subtitle: String

    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black.opacity(0.08))
                .frame(width: 44, height: 44)
                .overlay {
                    Image(systemName: systemImage)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.black)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundStyle(.black)

                Text(subtitle)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)
        }
    }
}
