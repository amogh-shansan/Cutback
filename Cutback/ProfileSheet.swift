import SwiftUI

struct ProfileSheet: View {
    let userName: String
    let onStats: () -> Void
    let onSettings: () -> Void
    let onAbout: () -> Void
    let onUpdateName: (String) -> Void
    let onBack: () -> Void

    @FocusState private var isNameFieldFocused: Bool
    @State private var draftName = ""
    @State private var isEditingName = false
    @State private var showFeedback = false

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

                    VStack(spacing: 0) {
                        ProfileActionCard(
                            title: "Weekly Stats",
                            subtitle: "View your consumption patterns",
                            systemImage: "chart.bar.fill",
                            colors: [Color(hex: "D7E5F4"), Color(hex: "C4D8EF")],
                            pattern: .rings,
                            action: onStats
                        )

                        ProfileActionCard(
                            title: "Settings",
                            subtitle: "Goals, reminders, and tracking preferences",
                            systemImage: "slider.horizontal.3",
                            colors: [Color(hex: "E8DDD1"), Color(hex: "DCCCB9")],
                            pattern: .bars,
                            action: onSettings
                        )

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

                    Text("Cutback v1.0.0")
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(.tertiary)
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
