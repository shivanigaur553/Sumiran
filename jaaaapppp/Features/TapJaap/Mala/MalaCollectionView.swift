//
//  MalaCollectionView.swift
//  Sumiran
//  Owner: Harshita · Tap Jaap
//
//  Your malas: the ones unlocked by the tree, and choosing the one you chant with.
//

import SwiftUI

// MARK: - Your malas (opens when you tap the tree)

struct MalaCollectionView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject var store: JaapStore

    @AppStorage(MalaKind.storageKey) private var malaRaw = MalaKind.rudraksha.rawValue
    /// Not read here: it makes this view redraw when Developer mode unlocks every mala.
    @AppStorage(MalaKind.unlockAllKey) private var unlockAll = false

    private var days: Int { store.daysPracticed }
    private var current: MalaKind { MalaKind.usable(malaRaw, days: days) }

    private var nextLocked: MalaKind? {
        MalaKind.allCases.first { !$0.isUnlocked(days: days) }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    summary
                    LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)],
                              spacing: 12) {
                        ForEach(MalaKind.allCases) { kind in
                            malaCard(kind)
                        }
                    }
                }
                .padding(20)
            }
            .background(JaapTheme.backdrop.ignoresSafeArea())
            .navigationTitle("Your malas")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }
                        .font(.gotu(17))
                        .tint(JaapTheme.gold)
                }
            }
            .sensoryFeedback(.selection, trigger: malaRaw)
        }
        .preferredColorScheme(.light)
    }

    private var summary: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("\(min(days, RudrakshaTree.totalDays))")
                    .font(.gotu(34))
                    .foregroundStyle(JaapTheme.brown)
                Text(days == 1 ? "bead on your tree" : "beads on your tree")
                    .font(.gotu(15))
                    .foregroundStyle(JaapTheme.secondary)
            }
            if let next = nextLocked {
                Text("Next: \(next.name) in \(next.unlockDays - days) more day\(next.unlockDays - days == 1 ? "" : "s")")
                    .font(.gotu(15, relativeTo: .subheadline))
                    .foregroundStyle(JaapTheme.gold)
            } else {
                Text("You have every mala")
                    .font(.gotu(15, relativeTo: .subheadline))
                    .foregroundStyle(JaapTheme.gold)
            }
        }
    }

    private func malaCard(_ kind: MalaKind) -> some View {
        let unlocked: Bool = kind.isUnlocked(days: days)
        let inUse: Bool = unlocked && kind == current
        return VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                MalaPreviewString(kind: kind)
                    .frame(maxWidth: .infinity)
                    .opacity(unlocked ? 1 : 0.35)
                    .saturation(unlocked ? 1 : 0.2)
                if !unlocked {
                    Image(systemName: "lock.fill")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(JaapTheme.secondary)
                        .padding(6)
                        .background(JaapTheme.card, in: Circle())
                }
            }
            VStack(spacing: 2) {
                Text(kind.name)
                    .font(.gotu(15))
                    .foregroundStyle(JaapTheme.brown)
                Text(kind.hindi)
                    .font(.gotu(13))
                    .foregroundStyle(JaapTheme.secondary)
            }
            Text(kind.meaning)
                .font(.gotu(12, relativeTo: .caption))
                .foregroundStyle(JaapTheme.secondary)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxHeight: .infinity, alignment: .top)

            if inUse {
                Label("In use", systemImage: "checkmark.circle.fill")
                    .font(.gotu(13))
                    .foregroundStyle(JaapTheme.gold)
                    .frame(height: 34)
            } else if unlocked {
                Button {
                    malaRaw = kind.rawValue
                } label: {
                    Text("Use this mala")
                        .font(.gotu(13))
                        .foregroundStyle(JaapTheme.onAccent)
                        .frame(maxWidth: .infinity)
                        .frame(height: 34)
                        .background(JaapTheme.gold, in: Capsule())
                }
                .buttonStyle(.plain)
            } else {
                Text("\(kind.unlockDays) days · \(kind.unlockDays - days) to go")
                    .font(.gotu(12))
                    .foregroundStyle(JaapTheme.secondary)
                    .frame(height: 34)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity)
        .background(inUse ? JaapTheme.card : JaapTheme.card.opacity(0.55), in: RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20)
            .stroke(inUse ? JaapTheme.gold : JaapTheme.border, lineWidth: inUse ? 1.5 : 1))
    }
}
