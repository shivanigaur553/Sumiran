//
//  MainTabView.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  The two tabs: Home and Jaap (Profile opens from Home, Pustika from the Jaap tab).
//

import SwiftUI

// MARK: - Root tabs

/// Two tabs in one capsule: Home (greeting, today, Rudraksha tree) and Jaap (every way of chanting,
/// in JaapHubView.swift).
struct MainTabView: View {
    @StateObject private var store = JaapStore()
    @State private var selectedTab: AppTab = .home

    var body: some View {
        TabView(selection: $selectedTab) {
            HomeView(store: store, selectedTab: $selectedTab)
                .tabItem { Label("Home", systemImage: "house") }
                .tag(AppTab.home)

            JaapHubView(store: store)
                .tabItem { Label("Jaap", systemImage: "hand.tap") }
                .tag(AppTab.jaap)
        }
            .tint(JaapTheme.gold)
            .preferredColorScheme(.light)       // the profile button lives on Home (HomeView.swift)
    }
}

#Preview { MainTabView() }
