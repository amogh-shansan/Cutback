//
//  CutbackApp.swift
//  Cutback
//
//  Created by amogh js on 08/04/26.
//

import SwiftUI
import RevenueCat

@main
struct CutbackApp: App {
    @Environment(\.scenePhase) private var scenePhase
    @StateObject private var subscriptionManager = SubscriptionManager()
    @StateObject private var remindersManager = RemindersManager()

    init() {
        SubscriptionManager.configureRevenueCat()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(subscriptionManager)
                .environmentObject(remindersManager)
                .task {
                    await subscriptionManager.configure()
                    await remindersManager.checkAuthorization()
                }
                .onChange(of: scenePhase) {
                    guard scenePhase == .active else { return }
                    Task {
                        await subscriptionManager.refreshSubscriptionStatus()
                    }
                }
        }
    }
}
