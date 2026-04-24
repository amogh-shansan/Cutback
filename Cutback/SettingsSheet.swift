import SwiftUI

struct SettingsSheet: View {
    @ObservedObject var store: CutbackStore

    @Environment(\.dismiss) private var dismiss

    @State private var name = ""
    @State private var trackCigarettes = true
    @State private var trackCoffee = true
    @State private var cigaretteGoal = 5
    @State private var coffeeGoal = 3
    @State private var cigaretteMindfulness = true
    @State private var coffeeMindfulness = true
    @State private var cigaretteBreatheDuration = 60
    @State private var coffeeSipDuration = 20
    @State private var hasLoadedState = false

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                ReadableContent(maxWidth: 760) {
                    VStack(spacing: 18) {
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

                        if trackCigarettes {
                            GoalEditorCard(
                                title: "Cigarettes per day",
                                subtitle: "Adjust your daily limit",
                                habit: .cigarettes,
                                value: $cigaretteGoal,
                                accent: Color(hex: "EF5350"),
                                range: 1...20
                            )
                        }

                        if trackCoffee {
                            GoalEditorCard(
                                title: "Coffee cups per day",
                                subtitle: "Adjust your daily limit",
                                habit: .coffee,
                                value: $coffeeGoal,
                                accent: Color(hex: "A0603A"),
                                range: 1...10
                            )
                        }

                        SurfaceCard {
                            VStack(alignment: .leading, spacing: 16) {
                                Text("Mindfulness")
                                    .font(.system(size: 20, weight: .bold))

                                if trackCigarettes {
                                    VStack(alignment: .leading, spacing: 10) {
                                        Toggle("Cigarette", isOn: $cigaretteMindfulness)
                                            .font(.system(size: 16, weight: .semibold))
                                            .tint(Color(hex: "4FC3F7"))

                                        if cigaretteMindfulness {
                                            durationPicker(
                                                label: "Breathing duration",
                                                options: [30, 45, 60],
                                                selection: $cigaretteBreatheDuration,
                                                accent: Color(hex: "4FC3F7")
                                            )
                                        }
                                    }
                                }

                                if trackCigarettes && trackCoffee {
                                    Divider()
                                }

                                if trackCoffee {
                                    Toggle("Coffee", isOn: $coffeeMindfulness)
                                        .font(.system(size: 16, weight: .semibold))
                                        .tint(Color(hex: "A0603A"))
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
                            cigaretteMindfulness: cigaretteMindfulness,
                            coffeeMindfulness: coffeeMindfulness,
                            cigaretteBreatheDuration: cigaretteBreatheDuration,
                            coffeeSipDuration: coffeeSipDuration
                        )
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
                cigaretteMindfulness = store.cigaretteMindfulness
                coffeeMindfulness = store.coffeeMindfulness
                cigaretteBreatheDuration = store.cigaretteBreatheDuration
                coffeeSipDuration = store.coffeeSipDuration
                hasLoadedState = true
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

    private func durationPicker(label: String, options: [Int], selection: Binding<Int>, accent: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(label)
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(.secondary)

            HStack(spacing: 10) {
                ForEach(options, id: \.self) { seconds in
                    Button {
                        selection.wrappedValue = seconds
                    } label: {
                        Text("\(seconds)s")
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(selection.wrappedValue == seconds ? .white : .primary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(selection.wrappedValue == seconds ? accent : Color.gray.opacity(0.1))
                            )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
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

}

struct AboutSheet: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                ReadableContent(maxWidth: 760) {
                    VStack(spacing: 18) {
                        BrandHero(symbol: "brand.mark", title: "Cutback", subtitle: "Mindful habit tracking for cigarettes and coffee")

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

Cutback ("we", "our", or "the app") is committed to protecting your privacy.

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

By using Cutback ("the app"), you agree to the following terms.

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
