import SwiftUI
import RevenueCatUI

struct ProfileSheet: View {
    let userName: String
    let onStats: () -> Void
    let onSettings: () -> Void
    let onAbout: () -> Void
    var onMonthlyInsights: (() -> Void)? = nil
    var onUpgrade: (() -> Void)? = nil
    let onUpdateName: (String) -> Void
    let onBack: () -> Void

    @EnvironmentObject private var subscriptionManager: SubscriptionManager
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @FocusState private var isNameFieldFocused: Bool
    @State private var draftName = ""
    @State private var isEditingName = false
    @State private var isRestoringPurchases = false
    @State private var restoreErrorMessage: String?
    @State private var showFeedback = false
    @State private var showCustomerCenter = false

    var body: some View {
        ScrollView(showsIndicators: false) {
            ReadableContent(maxWidth: 760) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 14) {
                        SmallGlassButton(systemImage: "arrow.left", action: onBack)

                        Text("Profile")
                            .font(.system(size: 34, weight: .bold))
                            .foregroundStyle(.black)

                        Spacer()
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 20)
                    .padding(.top, 24)
                    .padding(.bottom, 18)
                    .background(Color.white)
                    .zIndex(1)

                    ProfileSummaryCard(
                        userName: userName,
                        draftName: $draftName,
                        isEditingName: $isEditingName,
                        isNameFieldFocused: _isNameFieldFocused,
                        onStartEditing: startEditingName,
                        onCommit: saveNameIfNeeded
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 10)
                    .padding(.bottom, 18)

                    if subscriptionManager.isPremium {
                        ProActiveBadge()
                            .padding(.horizontal, 20)
                            .padding(.bottom, 8)
                    } else if let onUpgrade {
                        PremiumPreviewStack(onUpgrade: onUpgrade)
                            .padding(.horizontal, 20)
                            .padding(.bottom, 12)
                    }

                    if horizontalSizeClass == .regular {
                        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 16), count: 2), spacing: 16) {
                            actionCards
                        }
                    } else {
                        VStack(spacing: 0) {
                            actionCards
                        }
                    }

                    VStack(spacing: 14) {
                        if !subscriptionManager.isPremium {
                            Button(action: restorePurchases) {
                                HStack(spacing: 6) {
                                    if isRestoringPurchases {
                                        ProgressView()
                                            .controlSize(.small)
                                    }
                                    Text(isRestoringPurchases ? "Restoring..." : "Restore purchases")
                                }
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .disabled(isRestoringPurchases)
                        }

                        Text("Cutback v1.0.0")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(.tertiary)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.top, 26)
                    .padding(.bottom, 38)
                }
            }
        }
        .sheet(isPresented: $showFeedback) {
            FeedbackSheet()
                .presentationDetents([.large])
        }
        .sheet(isPresented: $showCustomerCenter) {
            CustomerCenterView()
        }
        .alert("Restore Failed", isPresented: .init(
            get: { restoreErrorMessage != nil },
            set: { if !$0 { restoreErrorMessage = nil } }
        )) {
            Button("OK") { restoreErrorMessage = nil }
        } message: {
            Text(restoreErrorMessage ?? "")
        }
        .onAppear {
            draftName = userName
        }
        .onChange(of: userName) {
            guard !isEditingName else { return }
            draftName = userName
        }
        .onChange(of: isNameFieldFocused) {
            guard !isNameFieldFocused else { return }
            saveNameIfNeeded()
        }
        .onDisappear(perform: saveNameIfNeeded)
    }

    private var normalizedUserName: String {
        userName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var normalizedDraftName: String {
        draftName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func startEditingName() {
        withAnimation(.easeInOut(duration: 0.2)) {
            isEditingName = true
        }
        DispatchQueue.main.async {
            isNameFieldFocused = true
        }
    }

    private func saveNameIfNeeded() {
        guard isEditingName else { return }

        let resolvedName = normalizedDraftName.isEmpty ? "Guest" : normalizedDraftName
        if resolvedName != normalizedUserName {
            onUpdateName(resolvedName)
        }
        draftName = resolvedName
        isEditingName = false
        isNameFieldFocused = false
    }

    private func restorePurchases() {
        guard !isRestoringPurchases else { return }

        isRestoringPurchases = true
        restoreErrorMessage = nil

        Task {
            do {
                _ = try await subscriptionManager.restorePurchases()
            } catch {
                restoreErrorMessage = error.localizedDescription
            }

            isRestoringPurchases = false
        }
    }

    @ViewBuilder
    private var actionCards: some View {
        ProfileActionCard(
            title: "Weekly Stats",
            subtitle: "View your consumption patterns",
            systemImage: "chart.bar.fill",
            colors: [Color(hex: "D7E5F4"), Color(hex: "C4D8EF")],
            pattern: .rings,
            action: onStats
        )

        if let onMonthlyInsights {
            ProfileActionCard(
                title: "Monthly Insights",
                subtitle: "Calendar heatmap and trends",
                systemImage: "calendar",
                colors: [Color(hex: "FFF3E0"), Color(hex: "FFE0B2")],
                pattern: .dots,
                isPremium: !subscriptionManager.isPremium,
                action: onMonthlyInsights
            )
        }

        ProfileActionCard(
            title: "Settings",
            subtitle: "Goals, reminders, and tracking preferences",
            systemImage: "slider.horizontal.3",
            colors: [Color(hex: "E8DDD1"), Color(hex: "DCCCB9")],
            pattern: .bars,
            action: onSettings
        )

        if subscriptionManager.isPremium {
            ProfileActionCard(
                title: "Manage Subscription",
                subtitle: "View and manage your Pro plan",
                systemImage: "creditcard.fill",
                colors: [Color(hex: "E2EFE7"), Color(hex: "CFE2D7")],
                pattern: .bars,
                action: { showCustomerCenter = true }
            )
        }

        ProfileActionCard(
            title: "About",
            subtitle: "What Cutback tracks and how it helps",
            systemImage: "info.circle.fill",
            colors: [Color(hex: "E8E6DB"), Color(hex: "DAD7CA")],
            pattern: .dots,
            action: onAbout
        )

        ProfileActionCard(
            title: "Send Feedback",
            subtitle: "Report issues or suggest improvements",
            systemImage: "paperplane.fill",
            colors: [Color(hex: "D9E8E2"), Color(hex: "C6D9D1")],
            pattern: .capsules,
            action: { showFeedback = true }
        )
    }
}

private struct PremiumPreviewStack: View {
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass

    let onUpgrade: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("Included in Pro")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundStyle(.black)

                Spacer()

                PremiumBadge()
            }

            if horizontalSizeClass == .regular {
                LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 10), count: 2), spacing: 10) {
                    previewTiles
                }
            } else {
                VStack(spacing: 10) {
                    previewTiles
                }
            }

            Button(action: onUpgrade) {
                HStack(spacing: 8) {
                    Image(systemName: "crown.fill")
                    Text("Unlock Cutback Pro")
                        .font(.system(size: 15, weight: .bold))
                }
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 15)
                .background(
                    LinearGradient(
                        colors: [Color(hex: "C8A27A"), Color(hex: "A77A53")],
                        startPoint: .leading,
                        endPoint: .trailing
                    ),
                    in: RoundedRectangle(cornerRadius: 18, style: .continuous)
                )
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .background(
            LinearGradient(
                colors: [Color(hex: "FFF9EE"), Color.white],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ),
            in: RoundedRectangle(cornerRadius: 28, style: .continuous)
        )
        .overlay {
            RoundedRectangle(cornerRadius: 28, style: .continuous)
                .stroke(Color(hex: "D6C3A8").opacity(0.5), lineWidth: 1)
        }
    }

    private func previewTile(title: String, subtitle: String, icon: String, accent: Color) -> some View {
        HStack(spacing: 14) {
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(accent.opacity(0.14))
                .frame(width: 50, height: 50)
                .overlay {
                    Image(systemName: icon)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(accent)
                }

            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15, weight: .bold))
                    .foregroundStyle(.black)

                Text(subtitle)
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
                    .fixedSize(horizontal: false, vertical: true)
            }

            Spacer(minLength: 0)

            Image(systemName: "lock.fill")
                .font(.system(size: 12, weight: .bold))
                .foregroundStyle(.secondary)
        }
        .padding(14)
        .background(Color.white.opacity(0.92), in: RoundedRectangle(cornerRadius: 20, style: .continuous))
    }

    @ViewBuilder
    private var previewTiles: some View {
        previewTile(
            title: "Monthly Insights",
            subtitle: "See your full month at a glance, not just the last week.",
            icon: "calendar",
            accent: Color(hex: "6FA59A")
        )
        previewTile(
            title: "Taper Plans",
            subtitle: "Create guided step-down goals instead of relying on willpower alone.",
            icon: "chart.line.downtrend.xyaxis",
            accent: Color(hex: "A77A53")
        )
        previewTile(
            title: "Smart Reminders",
            subtitle: "Schedule check-ins that keep your reduction goals top of mind.",
            icon: "bell.badge.fill",
            accent: Color(hex: "D98A7B")
        )
        previewTile(
            title: "Trigger Logging",
            subtitle: "Understand when and why you reach for cigarettes or coffee.",
            icon: "tag.fill",
            accent: Color(hex: "7AA7B6")
        )
    }
}

private struct ProfileSummaryCard: View {
    let userName: String
    @Binding var draftName: String
    @Binding var isEditingName: Bool
    @FocusState var isNameFieldFocused: Bool
    let onStartEditing: () -> Void
    let onCommit: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(alignment: .center, spacing: 14) {
                Text("NAME")
                    .font(.system(size: 11, weight: .bold))
                    .tracking(0.8)
                    .foregroundStyle(.black.opacity(0.42))

                Spacer(minLength: 0)

                Button(action: onStartEditing) {
                    Image(systemName: "square.and.pencil")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(.black)
                        .frame(width: 42, height: 42)
                        .background(Color(hex: "F2F3EF"), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
                }
                .buttonStyle(.plain)
                .opacity(isEditingName ? 0 : 1)
                .allowsHitTesting(!isEditingName)
            }

            if isEditingName {
                TextField("Enter your name", text: $draftName)
                    .font(.system(size: 30, weight: .bold))
                    .foregroundStyle(.black)
                    .textFieldStyle(.plain)
                    .focused($isNameFieldFocused)
                    .submitLabel(.done)
                    .onSubmit(onCommit)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 16)
                    .background(Color(hex: "F7F7F2"), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: 22, style: .continuous)
                            .stroke(Color.black.opacity(0.06), lineWidth: 1)
                    }
            } else {
                Text(userName)
                    .font(.system(size: 34, weight: .bold))
                    .foregroundStyle(.black)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(22)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 30, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 30, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.05), radius: 16, y: 8)
    }
}

private struct ProActiveBadge: View {
    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: "crown.fill")
                .font(.system(size: 16, weight: .bold))
                .foregroundStyle(Color(hex: "A77A53"))

            VStack(alignment: .leading, spacing: 2) {
                Text("Cutback Pro")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.black)
                Text("All premium features unlocked")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)

            Text("ACTIVE")
                .font(.system(size: 11, weight: .heavy))
                .foregroundStyle(Color(hex: "196C3A"))
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Color(hex: "DDF5E5"), in: Capsule())
        }
        .padding(16)
        .background(Color.white, in: RoundedRectangle(cornerRadius: 20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: 20, style: .continuous)
                .stroke(Color.black.opacity(0.06), lineWidth: 1)
        }
    }
}

private struct ProfileActionCard: View {
    enum Pattern {
        case rings
        case bars
        case dots
        case capsules
    }

    let title: String
    let subtitle: String
    let systemImage: String
    let colors: [Color]
    let pattern: Pattern
    var isPremium: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack(alignment: .topLeading) {
                Rectangle()
                    .fill(colors.last ?? .clear)

                Rectangle()
                    .fill(
                        LinearGradient(
                            colors: [.white.opacity(0.14), .clear],
                            startPoint: .topLeading,
                            endPoint: .center
                        )
                    )

                patternView

                HStack(spacing: 16) {
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(Color.white.opacity(0.38))
                        .frame(width: 60, height: 60)
                        .overlay {
                            Image(systemName: systemImage)
                                .font(.system(size: 24, weight: .bold))
                                .foregroundStyle(.black)
                        }

                    VStack(alignment: .leading, spacing: 5) {
                        Text(title)
                            .font(.system(size: 21, weight: .bold))
                            .foregroundStyle(.black)

                        Text(subtitle)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(.black.opacity(0.62))
                            .fixedSize(horizontal: false, vertical: true)
                    }

                    Spacer(minLength: 0)

                    if isPremium {
                        PremiumBadge()
                    }

                    Image(systemName: "chevron.right.circle.fill")
                        .font(.system(size: 28, weight: .bold))
                        .foregroundStyle(.black.opacity(0.76))
                }
                .padding(24)
            }
            .frame(maxWidth: .infinity)
            .frame(height: 132)
            .overlay(alignment: .bottom) {
                Rectangle()
                    .fill(Color.black.opacity(0.05))
                    .frame(height: 1)
            }
        }
        .buttonStyle(.plain)
    }

    @ViewBuilder
    private var patternView: some View {
        switch pattern {
        case .rings:
            Circle()
                .strokeBorder(Color.black.opacity(0.08), lineWidth: 6)
                .frame(width: 138, height: 138)
                .offset(x: 248, y: 44)

        case .bars:
            VStack(spacing: 10) {
                Capsule().fill(Color.black.opacity(0.08)).frame(width: 138, height: 16)
                Capsule().fill(Color.black.opacity(0.06)).frame(width: 110, height: 16)
                Capsule().fill(Color.black.opacity(0.08)).frame(width: 124, height: 16)
            }
            .rotationEffect(.degrees(-16))
            .offset(x: 228, y: 22)

        case .dots:
            HStack(spacing: 10) {
                ForEach(0..<4, id: \.self) { _ in
                    Circle()
                        .fill(Color.black.opacity(0.07))
                        .frame(width: 18, height: 18)
                }
            }
            .offset(x: 232, y: 36)

        case .capsules:
            VStack(spacing: 10) {
                ForEach(0..<3, id: \.self) { index in
                    Capsule()
                        .fill(Color.black.opacity(index == 1 ? 0.08 : 0.06))
                        .frame(width: index == 1 ? 110 : 82, height: 22)
                }
            }
            .offset(x: 248, y: 34)
        }
    }
}
