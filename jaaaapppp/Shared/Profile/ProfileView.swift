//
//  ProfileView.swift
//  Sumiran
//  Owner: shared: the whole team (agree changes together)
//
//  Profile: your name, stats, history, Sound and Music, and developer mode.
//  Created by Shivani Gaur on 14/11/26.
//

import SwiftUI

// MARK: - Round profile button (shown at the top right of every tab)

struct ProfileButton: View {
    @AppStorage("userName") private var userName = ""
    var action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {

                if let initial = userName.trimmingCharacters(in: .whitespaces).first {
                    Text(String(initial).uppercased())
                        .font(.gotu(18))
                        .foregroundStyle(JaapTheme.gold)
                } else {
                    Image(systemName: "person.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(JaapTheme.gold)
                }
            }
            .frame(width: 42, height: 42)
            .glassEffect(.regular.tint(JaapTheme.card.opacity(0.5)).interactive(), in: .circle)
            .overlay(Circle().stroke(JaapTheme.border.opacity(0.7), lineWidth: 0.5))
        }
        .buttonStyle(.plain)
        .accessibilityLabel("Profile")
    }
}

// MARK: - Profile screen

struct ProfileView: View {
    @AppStorage("jaap.target") private var dailyGoal = 108
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: JaapStore
    /// Called when the Pustika card is tapped (the parent closes this sheet and switches tab).
    var onOpenPustika: () -> Void = {}

    @AppStorage("userName") private var userName = ""
    @FocusState private var nameFocused: Bool
    @State private var showAllHistory = false
    @State private var showDevMode = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    header
                    stats
                    pustikaCard
                    historySection
                    SoundToggleRow()
                    MusicToggleRow()
                    devModeButton
                }
                .padding(20)
            }
            .scrollDismissesKeyboard(.interactively)
            .background(JaapTheme.backdrop.ignoresSafeArea())
            .navigationTitle("Profile")
            .sheet(isPresented: $showDevMode) {
                DevModeView(store: store)
            }
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.gotu(17))
                        .tint(JaapTheme.gold)
                }
            }
        }
        .preferredColorScheme(.light)
    }

    // MARK: Developer mode

    private var devModeButton: some View {
        Button {
            showDevMode = true
        } label: {
            Label("Developer mode", systemImage: "hammer")
                .font(.gotu(15))
                .foregroundStyle(JaapTheme.secondary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(JaapTheme.card.opacity(0.6), in: Capsule())
                .overlay(Capsule().stroke(JaapTheme.border, lineWidth: 1))
        }
        .buttonStyle(.plain)
    }

    // MARK: Header

    private var initial: String {
        let trimmed = userName.trimmingCharacters(in: .whitespaces)
        return trimmed.first.map { String($0).uppercased() } ?? "ॐ"
    }

    private var header: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(JaapTheme.card).frame(width: 96, height: 96)
                Circle().stroke(JaapTheme.border, lineWidth: 1.5).frame(width: 96, height: 96)
                Text(initial)
                    .font(.gotu(42))
                    .foregroundStyle(JaapTheme.gold)
            }

            TextField("Your name", text: $userName)
                .focused($nameFocused)
                .textContentType(.givenName)
                .submitLabel(.done)
                .multilineTextAlignment(.center)
                .font(.gotu(22))
                .foregroundStyle(JaapTheme.brown)
                .padding(12)
                .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 14))
                .overlay(RoundedRectangle(cornerRadius: 14).stroke(JaapTheme.border, lineWidth: 1))
                .padding(.horizontal, 40)
                .onSubmit { nameFocused = false }

        }
        .padding(.top, 4)
    }

    // MARK: Stats

    /// Your jaap in numbers, each one saying what it counts and what it means in malas.
    private var stats: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 3) {
                Text("YOUR JAAP")
                    .font(.gotu(11))
                    .tracking(1.5)
                    .foregroundStyle(JaapTheme.secondary)
            }
            HStack(spacing: 10) {
                StatTile(symbol: "sun.horizon.fill", title: "Today", value: "\(store.todayCount)",
                         detail: "of \(dailyGoal) chants",
                         progress: Double(store.todayCount) / Double(max(dailyGoal, 1)))
                StatTile(symbol: "circle.dotted.circle", title: "All time", value: "\(store.totalCount)",
                         detail: Self.malasDone(store.totalCount))
                StatTile(symbol: nil, title: "Streak", value: "\(store.streak)",
                         detail: store.streak == 1 ? "day in a row" : "days in a row")
            }
        }
    }

    /// All chants said as whole malas of 108: "chants", "1 mala", "3 malas".
    static func malasDone(_ chants: Int) -> String {
        let malas: Int = chants / 108
        if malas == 0 { return chants == 1 ? "chant" : "chants" }
        return malas == 1 ? "chants · 1 mala" : "chants · \(malas) malas"
    }

    // MARK: Pustika

    private var pustikaCard: some View {
        Button {
            onOpenPustika()
        } label: {
            SoftCard {
                HStack {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Your Mantra Pustika")
                            .font(.gotu(17, relativeTo: .headline))
                            .foregroundStyle(JaapTheme.brown)
                        Text(store.pages.isEmpty
                             ? "Create your first page"
                             : "\(store.pages.count) saved \(store.pages.count == 1 ? "page" : "pages")")
                            .font(.gotu(15, relativeTo: .subheadline))
                            .foregroundStyle(JaapTheme.secondary)
                    }
                    Spacer()
                    Image(systemName: "book.closed")
                        .font(.system(size: 28))
                        .foregroundStyle(JaapTheme.gold)
                }
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: History

    private var historySection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("YOUR PRACTICE")
                    .font(.gotu(11))
                    .tracking(1.5)
                    .foregroundStyle(JaapTheme.secondary)
                Spacer()
                if store.history.count > 5 {
                    Button(showAllHistory ? "Show less" : "Show all (\(store.history.count))") {
                        withAnimation { showAllHistory.toggle() }
                    }
                    .font(.gotu(13))
                    .foregroundStyle(JaapTheme.gold)
                }
            }

            if store.history.isEmpty {
                SoftCard {
                    VStack(spacing: 8) {
                        Text("🪷").font(.gotu(36))
                        Text("No sessions yet")
                            .font(.gotu(15, relativeTo: .subheadline))
                            .foregroundStyle(JaapTheme.secondary)
                            .multilineTextAlignment(.center)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 8)
                }
            } else {
                let visible = showAllHistory ? store.history : Array(store.history.prefix(5))
                ForEach(visible) { session in
                    SessionRow(session: session)
                }
            }
        }
    }

    // MARK: Settings

}

// MARK: - Small pieces

/// One number with what it is: a symbol and a title on top, the number, and a short line under it.
/// Today also shows a thin bar toward the daily goal.
private struct StatTile: View {
    /// An SF Symbol, or nil for the diya (the streak: a lamp kept lit day after day).
    let symbol: String?
    let title: String
    let value: String
    let detail: String
    var progress: Double? = nil

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(spacing: 5) {
                if let symbol {
                    Image(systemName: symbol)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(JaapTheme.accent)
                } else {
                    DiyaIcon(size: 13, lamp: JaapTheme.accent)
                }
                Text(title)
                    .font(.gotu(12))
                    .foregroundStyle(JaapTheme.secondary)
                    .lineLimit(1)
            }
            Text(value)
                .font(.gotu(26))
                .foregroundStyle(JaapTheme.brown)
                .monospacedDigit()
                .minimumScaleFactor(0.6)
                .lineLimit(1)
            Text(detail)
                .font(.gotu(11))
                .foregroundStyle(JaapTheme.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
            if let progress {
                ProgressView(value: min(1, max(0, progress)))
                    .tint(JaapTheme.gold)
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 12)
        .padding(.vertical, 12)
        .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(title): \(value) \(detail)")
    }
}

struct SessionRow: View {
    let session: JaapSession

    var body: some View {
        SoftCard {
            VStack(alignment: .leading, spacing: 9) {
                Text(session.mantra)
                    .font(.gotu(17, relativeTo: .headline))
                    .foregroundStyle(JaapTheme.brown)

                HStack {
                    Label("\(session.count) repetitions", systemImage: "circle.dotted")
                    Spacer()
                    Text(session.date.formatted(date: .abbreviated, time: .shortened))
                }
                .font(.gotu(12, relativeTo: .caption))
                .foregroundStyle(JaapTheme.secondary)

                HStack {
                    Text(session.mode.contains("Flower") ? "Tap Jaap" : session.mode)
                    Spacer()
                    Text("Target \(session.target) · \(session.duration / 60)m \(session.duration % 60)s")
                }
                .font(.gotu(12, relativeTo: .caption))
                .foregroundStyle(JaapTheme.secondary)
            }
        }
    }
}

#Preview {
    ProfileView(store: JaapStore())
}
