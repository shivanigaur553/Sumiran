//
//  JaapHubView.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  The Jaap tab: choose Tap Jaap, Auto Jaap or Pustika, the mantra and its count, then start.
//

import SwiftUI

struct JaapHubView: View {
    @ObservedObject var store: JaapStore

    @AppStorage(HapticStrength.storageKey) private var hapticStrength = HapticStrength.strong.rawValue
    @AppStorage("jaap.feature") private var featureRaw = JaapFeature.tap.rawValue
    @AppStorage("jaap.mantra") private var mantraName = MantraOption.all[0].name
    @AppStorage("jaap.useCustom") private var useCustom = false
    @AppStorage("jaap.customText") private var customText = ""
    @AppStorage("jaap.target") private var target = 108
    @AppStorage("pustika.goal") private var pustikaGoal = 108
    @AppStorage(MalaKind.storageKey) private var malaRaw = MalaKind.rudraksha.rawValue

    @State private var opened: JaapFeature?
    @State private var askCustom = false
    @State private var customCount = ""

    private var feature: JaapFeature { JaapFeature(rawValue: featureRaw) ?? .tap }

    private var activeMantra: MantraOption {
        let typed: String = customText.trimmingCharacters(in: .whitespacesAndNewlines)
        if useCustom && !typed.isEmpty {
            return MantraOption(name: typed, deity: "Custom mantra", devanagari: typed)
        }
        return MantraOption.all.first(where: { $0.name == mantraName }) ?? MantraOption.all[0]
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                header

                modePicker

                if feature == .tap {
                    VStack(alignment: .leading, spacing: 10) {
                        sectionTitle("Your mala")
                        MalaPickerRow(days: store.daysPracticed, malaRaw: $malaRaw)
                    }
                }
                mantraSection                    // the mantra and its count, in one card
                if feature == .tap {
                    feelSection                  // chosen here, so the chanting screen stays clean
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .safeAreaInset(edge: .bottom) {
            GoldButton(title: "Start Jaap") { start() }
                .padding(.horizontal, 20)
                .padding(.vertical, 10)
        }
        .background(JaapTheme.backdrop.ignoresSafeArea())
        .sensoryFeedback(.selection, trigger: featureRaw)
        .sensoryFeedback(.selection, trigger: target)
        .alert("Custom count", isPresented: $askCustom) {
            TextField("How many times", text: $customCount)
                .keyboardType(.numberPad)
            Button("Set") {
                if let value = Int(customCount), value > 0 { target = min(value, 10000) }
            }
            Button("Cancel", role: .cancel) {}
        }
        .fullScreenCover(item: $opened) { item in
            screen(for: item)
        }
    }

    // MARK: Header

    private var header: some View {
        VStack(spacing: 12) {
            MiniLotus(size: 46, color: JaapTheme.gold)
            Text("Choose Practice Mode")
                .font(.gotu(26))
                .foregroundStyle(JaapTheme.brown)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
        .padding(.top, 6)
    }

    // MARK: Mode

    /// The three ways of chanting as a native segmented control, with the chosen one described under it.
    private var modePicker: some View {
        VStack(spacing: 12) {
            Picker("Mode", selection: $featureRaw) {
                ForEach(JaapFeature.allCases) { item in
                    Text(item.title).tag(item.rawValue)
                }
            }
            .pickerStyle(.segmented)

            HStack(spacing: 14) {
                Image(systemName: feature.icon)
                    .font(.system(size: 20, weight: .medium))
                    .foregroundStyle(JaapTheme.gold)
                    .frame(width: 44, height: 44)
                    .background(JaapTheme.gold.opacity(0.12), in: Circle())
                    .contentTransition(.symbolEffect(.replace))
                VStack(alignment: .leading, spacing: 2) {
                    Text(feature.title)
                        .font(.gotu(17))
                        .foregroundStyle(JaapTheme.brown)
                    Text(feature.subtitle)
                        .font(.gotu(13))
                        .foregroundStyle(JaapTheme.secondary)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
            .background(JaapTheme.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
            .animation(.easeOut(duration: 0.2), value: featureRaw)
        }
    }

    // MARK: Mantra and count (one card)

    /// Counts offered: Pustika pages are drawn for 27, 54 or 108 names.
    private var counts: [Int] { feature == .likhit ? [27, 54, 108] : [11, 21, 27, 54, 108] }

    /// The mantra menu on top and how many times right inside the same card. Pustika is chanted with the
    /// god's name, chosen in the book, so there the card holds only the count.
    private var mantraSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle(feature == .likhit ? "Names on the page" : "Mantra")
            VStack(alignment: .leading, spacing: 14) {
                if feature != .likhit {
                    Menu {
                        Picker("Mantra", selection: $mantraName) {
                            ForEach(MantraOption.all) { item in
                                Text("\(item.name) · \(item.deity)").tag(item.name)
                            }
                        }
                        .pickerStyle(.inline)
                    } label: {
                        HStack(spacing: 12) {
                            VStack(alignment: .leading, spacing: 3) {
                                Text(activeMantra.devanagari)
                                    .font(.gotu(19))
                                    .foregroundStyle(JaapTheme.brown)
                                    .lineLimit(1)
                                Text(activeMantra.name)
                                    .font(.gotu(13))
                                    .foregroundStyle(JaapTheme.secondary)
                                    .lineLimit(1)
                            }
                            Spacer()
                            Image(systemName: "chevron.up.chevron.down")
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(JaapTheme.secondary)
                        }
                        .contentShape(Rectangle())
                    }
                    .onChange(of: mantraName) { _, _ in useCustom = false }

                    Divider().overlay(JaapTheme.border)
                }

                HStack(spacing: 10) {
                    Image(systemName: "repeat")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundStyle(JaapTheme.secondary)
                    Picker("Count", selection: countSelection) {
                        ForEach(counts, id: \.self) { value in
                            Text("\(value)").tag(value)
                        }
                        if feature != .likhit {
                            Text(counts.contains(target) ? "•••" : "\(target)").tag(-1)
                        }
                    }
                    .pickerStyle(.segmented)
                }
            }
            .padding(16)
            .background(JaapTheme.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        }
    }

    /// The segmented count: a usual count, or -1 for your own (asked for in an alert).
    private var countSelection: Binding<Int> {
        Binding(
            get: {
                if feature == .likhit { return counts.contains(target) ? target : 108 }
                return counts.contains(target) ? target : -1
            },
            set: { value in
                if value == -1 {
                    customCount = counts.contains(target) ? "" : "\(target)"
                    askCustom = true
                } else {
                    target = value
                }
            }
        )
    }

    /// Vibration and sound for the mala, in one native settings card.
    private var feelSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            sectionTitle("Feel")
            VStack(spacing: 12) {
                HStack {
                    Label("Vibration", systemImage: "iphone.radiowaves.left.and.right")
                        .font(.gotu(16))
                        .foregroundStyle(JaapTheme.brown)
                    Spacer()
                    Picker("Vibration", selection: $hapticStrength) {
                        ForEach(HapticStrength.allCases) { level in
                            Text(level.label).tag(level.rawValue)
                        }
                    }
                    .pickerStyle(.menu)
                    .tint(JaapTheme.gold)
                }
                .onChange(of: hapticStrength) { _, _ in MalaHaptics.shared.bead() }     // feel it as you choose

                Divider().overlay(JaapTheme.border)

                SoundToggleRow(plain: true)

                Divider().overlay(JaapTheme.border)

                MusicToggleRow(plain: true)
            }
            .padding(16)
            .background(JaapTheme.card.opacity(0.85), in: RoundedRectangle(cornerRadius: 18))
            .overlay(RoundedRectangle(cornerRadius: 18).stroke(JaapTheme.border, lineWidth: 1))
        }
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.gotu(18))
            .foregroundStyle(JaapTheme.brown)
    }

    // MARK: Start

    private func start() {
        if feature == .likhit {
            pustikaGoal = [27, 54, 108].contains(target) ? target : 108
        }
        opened = feature
    }

    @ViewBuilder
    private func screen(for item: JaapFeature) -> some View {
        switch item {
        case .tap:
            JaapView(store: store, onClose: { opened = nil })
        case .auto:
            AutoJaapView(store: store, mantra: activeMantra, target: target, onClose: { opened = nil })
        case .likhit:
            // inside the Pustika: your pages, and "Write a new page" for the pencil
            PustikaView(store: store)
                .overlay(alignment: .topTrailing) {
                    CloseCircleButton { opened = nil }
                        .padding(.trailing, 20)
                        .padding(.top, 8)
                }
        }
    }
}

#Preview {
    JaapHubView(store: JaapStore())
}
