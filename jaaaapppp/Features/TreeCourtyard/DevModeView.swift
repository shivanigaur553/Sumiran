//
//  DevModeView.swift
//  Sumiran
//  Owner: Shivani · Tree & Courtyard
//
//  Developer mode: preview the tree at any size, unlock all malas, reset the app.
//

import SwiftUI

// MARK: - Developer mode screen

struct DevModeView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: JaapStore

    @AppStorage("hasCompletedOnboarding") private var hasCompletedOnboarding = true
    @AppStorage("dev.treeSessions") private var devTreeSessions = -1
    @AppStorage(MalaKind.unlockAllKey) private var unlockAllMalas = false

    @State private var confirmReset = false

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 28) {
                    treeSection
                    malaSection
                    resetSection
                }
                .padding(20)
            }
            .background(JaapTheme.backdrop.ignoresSafeArea())
            .navigationTitle("Developer mode")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.gotu(17))
                        .tint(JaapTheme.gold)
                }
            }
            .alert("Reset the whole app?", isPresented: $confirmReset) {
                Button("Reset everything", role: .destructive) { resetEverything() }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("This deletes your jaap history, Pustika pages, your name and all settings. The app starts again from the welcome screens.")
            }
        }
        .preferredColorScheme(.light)
    }

    private func sectionLabel(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.gotu(11))
            .tracking(1.5)
            .foregroundStyle(JaapTheme.secondary)
    }

    // MARK: Malas

    private var malaSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Malas")
            Toggle(isOn: $unlockAllMalas) {
                VStack(alignment: .leading, spacing: 3) {
                    Text("Unlock all malas")
                        .font(.gotu(16))
                        .foregroundStyle(JaapTheme.brown)
                    Text("Every mala can be chosen now, without waiting for days of jaap. Turn off to go back to normal.")
                        .font(.gotu(12, relativeTo: .caption))
                        .foregroundStyle(JaapTheme.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            .tint(JaapTheme.gold)
            .padding(16)
            .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        }
        .sensoryFeedback(.selection, trigger: unlockAllMalas)
    }

    // MARK: Tree preview

    private var previewing: Bool { devTreeSessions >= 0 }
    @State private var previewHarvest: Date?

    private var treeSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Rudraksha tree")
            VStack(alignment: .leading, spacing: 14) {
                Toggle(isOn: Binding(get: { previewing }, set: { devTreeSessions = $0 ? 54 : -1 })) {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Preview sessions on Home")
                            .font(.gotu(16))
                            .foregroundStyle(JaapTheme.brown)
                        Text("Shows the tree as it would look after that many completed sessions. Turn off to see your real ones.")
                            .font(.gotu(12, relativeTo: .caption))
                            .foregroundStyle(JaapTheme.secondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .tint(JaapTheme.gold)

                if previewing {
                    HStack {
                        Text("\(devTreeSessions) sessions")
                            .font(.gotu(22))
                            .foregroundStyle(JaapTheme.brown)
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Spacer()
                        Text("\(BeadTree.beads(sessions: devTreeSessions)) beads · \(BeadTree.malas(sessions: devTreeSessions)) malas")
                            .font(.gotu(14))
                            .foregroundStyle(JaapTheme.gold)
                    }
                    Slider(value: Binding(get: { Double(devTreeSessions) },
                                          set: { devTreeSessions = Int($0.rounded()) }),
                           in: 0...540, step: 1)
                        .tint(JaapTheme.gold)
                    // one stop for each stage: seed, sprout, sapling, growing, full
                    Picker("Stage", selection: Binding(
                        get: { devTreeSessions },
                        set: { value in withAnimation(.easeInOut(duration: 1.0)) { devTreeSessions = value } }
                    )) {
                        ForEach([0, 7, 21, 51, 107], id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                    }
                    .pickerStyle(.segmented)
                    Button {
                        previewHarvest = Date()
                        Task {
                            try? await Task.sleep(for: .seconds(BeadTreePainter.harvestDuration + 2.0))
                            previewHarvest = nil
                        }
                    } label: {
                        Label("Play the mala stringing", systemImage: "play.circle.fill")
                            .font(.gotu(15))
                            .foregroundStyle(JaapTheme.onAccent)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(JaapTheme.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(previewHarvest != nil)
                    // the whole courtyard and tree, fitted to the card
                    BeadTreeScene(beads: previewHarvest != nil ? BeadTree.perMala : BeadTree.beads(sessions: devTreeSessions),
                                  harvestStart: previewHarvest)
                        .aspectRatio(360.0 / 400.0, contentMode: .fit)
                        .frame(maxWidth: .infinity)
                        .clipShape(RoundedRectangle(cornerRadius: 16))
                        .overlay(RoundedRectangle(cornerRadius: 16).stroke(JaapTheme.border, lineWidth: 1))
                }
            }
            .padding(16)
            .background(JaapTheme.card, in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        }
        .sensoryFeedback(.selection, trigger: devTreeSessions)
    }

    // MARK: Reset

    private var resetSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionLabel("Reset")
            Button(role: .destructive) {
                confirmReset = true
            } label: {
                Label("Reset the app", systemImage: "arrow.counterclockwise")
                    .font(.gotu(16))
                    .foregroundStyle(JaapTheme.danger)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 15)
                    .overlay(Capsule().stroke(JaapTheme.danger.opacity(0.6), lineWidth: 1))
            }
            .buttonStyle(.plain)
            Text("Deletes your jaap history, Pustika pages, your name and all settings, then shows the welcome screens again.")
                .font(.gotu(12, relativeTo: .caption))
                .foregroundStyle(JaapTheme.secondary)
        }
    }

    private func resetEverything() {
        store.eraseEverything()
        if let id = Bundle.main.bundleIdentifier {
            UserDefaults.standard.removePersistentDomain(forName: id)
        }
        hasCompletedOnboarding = false          // ContentView switches back to the welcome screens
    }
}

#Preview("Developer mode") {
    DevModeView(store: JaapStore())
}
