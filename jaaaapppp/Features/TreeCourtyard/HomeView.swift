//
//  HomeView.swift
//  Sumiran
//  Owner: Shivani · Tree & Courtyard
//
//  Home: greeting, today's count, Mantra of the Day and My mantra, and the Rudraksha tree. One screen, no scrolling.
//

import SwiftUI

struct HomeView: View {
    @ObservedObject var store: JaapStore
    @Binding var selectedTab: AppTab

    @AppStorage("userName") private var userName = ""
    @AppStorage("jaap.mantra") private var mantraName = MantraOption.all[0].name
    @AppStorage("jaap.useCustom") private var useCustom = false
    @AppStorage("jaap.feature") private var featureRaw = 0
    @AppStorage("jaap.target") private var target = 108
    /// The mantra you keep for every day, chosen on the Mantra of the Day card ("" until you choose one).
    @AppStorage("home.myMantra") private var myMantra = ""
    @State private var chantingNow = false
    /// Developer mode: a number of completed sessions to show the tree at (-1 = your real sessions).
    @AppStorage("dev.treeSessions") private var devTreeSessions = -1
    /// The completed sessions the tree showed last time Home was open, so new beads can be seen appearing.
    @AppStorage("home.treeSessionsSeen") private var treeSessionsSeen = 0
    @State private var shownSessions: Int?
    @State private var harvestStart: Date?
    @State private var newMalaNote = false

    @State private var showProfile = false
    @State private var showPustika = false
    @State private var showMalas = false
    @State private var greetingTaps = 0
    @State private var appeared = false

    /// Beads on the tree: one for every completed session (or the number chosen in Developer mode).
    private var treeSessions: Int { devTreeSessions >= 0 ? devTreeSessions : store.completedSessions }

    /// Where the mantra card ends and the tree footer begins (screen points): the tree stands between them.
    @State private var treeTopY: CGFloat = 360
    @State private var treeBottomY: CGFloat = 700

    var body: some View {
        ZStack {
            courtyard
            page
        }
        .onAppear {
            withAnimation(.spring(response: 0.6, dampingFraction: 0.85)) { appeared = true }
            growSinceLastVisit()
        }
        .onChange(of: treeSessions) { _, now in
            withAnimation(.easeOut(duration: 1.2)) { shownSessions = now }
            if devTreeSessions < 0 { treeSessionsSeen = now }
        }
        .sheet(isPresented: $showProfile) {
            ProfileView(store: store, onOpenPustika: {
                showProfile = false
                Task {
                    try? await Task.sleep(for: .milliseconds(400))   // let Profile close first
                    showPustika = true
                }
            })
        }
        .fullScreenCover(isPresented: $chantingNow) {
            JaapView(store: store, onClose: { chantingNow = false })
        }
        .sheet(isPresented: $showMalas) {
            MalaCollectionView(store: store)
        }
        .sheet(isPresented: $showPustika) {
            PustikaView(store: store)
                .overlay(alignment: .topTrailing) {
                    CloseCircleButton { showPustika = false }
                        .padding(.trailing, 20)
                        .padding(.top, 8)
                }
        }
        .sensoryFeedback(.impact(weight: .light), trigger: greetingTaps)
        .sensoryFeedback(.success, trigger: newMalaNote) { _, now in now }
    }

    /// Sessions completed since Home was last open: the new beads appear on the tree. If 108 were reached, the beads
    /// are strung into a mala one by one, then the tree shows the beads of the next mala.
    private func growSinceLastVisit() {
        let now: Int = treeSessions
        let before: Int = devTreeSessions >= 0 ? now : min(treeSessionsSeen, now)
        shownSessions = before
        guard now > before else {
            treeSessionsSeen = now
            return
        }
        let madeMala: Bool = BeadTree.malas(sessions: now) > BeadTree.malas(sessions: before)
        treeSessionsSeen = now
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            guard madeMala else {
                withAnimation(.easeOut(duration: 0.8)) { shownSessions = now }
                return
            }
            // the tree fills to 108, then the beads are strung into a mala
            withAnimation(.easeOut(duration: 0.8)) { shownSessions = (BeadTree.malas(sessions: before) + 1) * BeadTree.perMala - 1 }
            try? await Task.sleep(for: .milliseconds(900))
            harvestStart = Date()
            try? await Task.sleep(for: .seconds(BeadTreePainter.harvestDuration + 1.4))
            withAnimation(.spring(response: 0.5, dampingFraction: 0.8)) { newMalaNote = true }
            harvestStart = nil
            withAnimation(.easeOut(duration: 0.8)) { shownSessions = now }
            try? await Task.sleep(for: .seconds(3.0))
            withAnimation(.easeOut(duration: 0.4)) { newMalaNote = false }
        }
    }

    /// The courtyard fills the whole screen, edge to edge, behind everything. The tree stands in the open space
    /// between the mantra card and the footer; a soft cream veil at the top keeps the greeting easy to read.
    private var courtyard: some View {
        GeometryReader { geo in
            let minY: CGFloat = geo.frame(in: .global).minY
            let top: CGFloat = treeTopY - minY + 26          // clear space under the mantra card: the arch shows whole
            let bottom: CGFloat = treeBottomY - minY - 6
            let h: CGFloat = max(1, geo.size.height)
            ZStack {
                BeadTreeScene(beads: harvestStart != nil ? BeadTree.perMala : BeadTree.beads(sessions: shownSessions ?? treeSessions),
                              harvestStart: harvestStart, treeTop: top, treeBottom: bottom,
                              onTap: { showMalas = true })
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel("Your Rudraksha tree")
                    .accessibilityAddTraits(.isButton)
                LinearGradient(stops: [.init(color: JaapTheme.background.opacity(0.94), location: 0),
                                       .init(color: JaapTheme.background.opacity(0.80), location: min(0.9, max(0.05, (top - 150) / h))),
                                       .init(color: JaapTheme.background.opacity(0), location: min(0.95, max(0.1, top / h)))],
                               startPoint: .top, endPoint: .bottom)
                    .allowsHitTesting(false)
            }
        }
        .ignoresSafeArea()
    }

    /// One screen, no scrolling: greeting and today's count, the mantra of the day, the open courtyard with the
    /// tree, and the tree's footer just above the tab bar.
    private var page: some View {
            VStack(spacing: 10) {
                header
                    .entrance(appeared, delay: 0)
                statsRow
                    .entrance(appeared, delay: 0.08)
                mantraOfTheDay
                    .entrance(appeared, delay: 0.14)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).maxY } action: { treeTopY = $0 }
                Spacer(minLength: 0)                // the courtyard tree shows through here
                BeadTreeFooter(sessions: shownSessions ?? treeSessions, harvestStart: harvestStart)
                    .onGeometryChange(for: CGFloat.self) { $0.frame(in: .global).minY } action: { treeBottomY = $0 }
                    .overlay(alignment: .top) {
                        if newMalaNote {
                            Label("New mala ready", systemImage: "circle.dotted.circle")
                                .font(.gotu(13))
                                .foregroundStyle(JaapTheme.onAccent)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 8)
                                .background(JaapTheme.gold, in: Capsule())
                                .offset(y: -18)
                                .transition(.move(edge: .top).combined(with: .opacity))
                        }
                    }
                    .entrance(appeared, delay: 0.2)
            }
            .padding(.horizontal, 20)
            .padding(.top, 18)                  // breathing room below the Dynamic Island
            .padding(.bottom, 118)              // the small tree capsule sits clear of the floating tab bar
    }

    // MARK: Greeting with the profile button

    private var trimmedName: String {
        userName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var timeOfDay: (text: String, symbol: String) {
        let hour: Int = Calendar.current.component(.hour, from: Date())
        switch hour {
        case 4..<12: return ("Good morning", "sun.max.fill")
        case 12..<17: return ("Good afternoon", "sun.min.fill")
        case 17..<21: return ("Good evening", "sunset.fill")
        default: return ("Peaceful night", "moon.stars.fill")
        }
    }

    private var header: some View {
        HStack(alignment: .center, spacing: 12) {
            Button {
                greetingTaps += 1
            } label: {
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Image(systemName: timeOfDay.symbol)
                            .foregroundStyle(JaapTheme.gold)
                            .symbolEffect(.bounce, value: greetingTaps)
                        Text(timeOfDay.text)
                            .font(.gotu(13))
                            .foregroundStyle(JaapTheme.secondary)
                    }
                    Text(trimmedName.isEmpty ? "Namaste" : "Namaste, \(trimmedName)")
                        .font(.gotu(28))
                        .foregroundStyle(JaapTheme.brown)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .buttonStyle(.plain)

            ProfileButton { showProfile = true }
        }
    }

    // MARK: Today's count

    /// One plain fact, nothing to tap: how many mantras you have chanted today.
    private var statsRow: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text("\(store.todayCount)")
                .font(.gotu(34))
                .monospacedDigit()
                .foregroundStyle(JaapTheme.gold)
                .contentTransition(.numericText())
                .animation(.snappy, value: store.todayCount)
            Text("chanted today")
                .font(.gotu(15))
                .foregroundStyle(JaapTheme.brown)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(store.todayCount) chanted today")
    }
}

// MARK: - Mantra of the day

extension HomeView {
    /// Deep kumkum card: today's mantra, ready to chant straight away, and your own daily mantra under it.
    var mantraOfTheDay: some View {
        let daily: DailyMantra = DailyMantra.forDate()
        let mine: MantraOption? = MantraOption.all.first { $0.name == myMantra }
        let cream: Color = JaapTheme.onAccent
        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("MANTRA OF THE DAY")
                    .font(.gotu(11))
                    .tracking(1.5)
                    .foregroundStyle(cream.opacity(0.7))
                Spacer()
                Text(daily.weekday)
                    .font(.gotu(12))
                    .foregroundStyle(cream.opacity(0.8))
            }
            HStack(alignment: .center, spacing: 12) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(daily.mantra.devanagari)
                        .font(.gotu(22))
                        .foregroundStyle(cream)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(daily.mantra.name)
                        .font(.gotu(13))
                        .foregroundStyle(cream.opacity(0.75))
                }
                Spacer(minLength: 6)
                chantButton(daily.mantra)
            }

            Rectangle().fill(cream.opacity(0.18)).frame(height: 1)

            // your own mantra for every day
            HStack(spacing: 10) {
                if let mine {
                    Button { startChant(mine) } label: {
                        HStack(spacing: 10) {
                            VStack(alignment: .leading, spacing: 1) {
                                Text("MY MANTRA")
                                    .font(.gotu(10))
                                    .tracking(1.4)
                                    .foregroundStyle(cream.opacity(0.65))
                                Text(mine.devanagari)
                                    .font(.gotu(16))
                                    .foregroundStyle(cream)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: "play.fill")
                                .font(.system(size: 12))
                                .foregroundStyle(cream.opacity(0.85))
                        }
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Chant my mantra, \(mine.name)")
                }
                Menu {
                    Picker("My mantra", selection: $myMantra) {
                        ForEach(MantraOption.all) { option in
                            Text(option.name).tag(option.name)
                        }
                    }
                    .pickerStyle(.inline)
                    Picker("Count", selection: $target) {
                        ForEach([11, 21, 27, 54, 108], id: \.self) { value in
                            Text("\(value) times").tag(value)
                        }
                    }
                    .pickerStyle(.menu)
                } label: {
                    if mine == nil {
                        Label("Choose my mantra", systemImage: "plus")
                            .font(.gotu(14))
                            .foregroundStyle(cream.opacity(0.9))
                    } else {
                        Image(systemName: "pencil")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(cream.opacity(0.85))
                            .frame(width: 32, height: 32)
                            .background(cream.opacity(0.12), in: Circle())
                    }
                }
                .accessibilityLabel(mine == nil ? "Choose my mantra" : "Change my mantra")
                if mine == nil { Spacer(minLength: 0) }
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(LinearGradient(colors: [Color(hex: 0x7A2C44), Color(hex: 0x5A1F31)], startPoint: .topLeading, endPoint: .bottomTrailing),
                    in: RoundedRectangle(cornerRadius: 20))
        .sensoryFeedback(.selection, trigger: myMantra)
    }

    private func chantButton(_ mantra: MantraOption) -> some View {
        Button { startChant(mantra) } label: {
            Label("Chant · \(target)", systemImage: "play.fill")
                .font(.gotu(14))
                .monospacedDigit()
                .foregroundStyle(JaapTheme.gold)
        }
        .buttonStyle(.borderedProminent)
        .buttonBorderShape(.capsule)
        .tint(JaapTheme.onAccent)
        .accessibilityLabel("Chant \(mantra.name)")
    }

    /// Straight into chanting this mantra on the mala, with the goal and vibration already chosen.
    private func startChant(_ mantra: MantraOption) {
        mantraName = mantra.name
        useCustom = false
        featureRaw = JaapFeature.tap.rawValue
        chantingNow = true
    }
}

// MARK: - Entrance animation

private extension View {
    /// Slides and fades a section in when Home first appears.
    func entrance(_ shown: Bool, delay: Double) -> some View {
        self
            .opacity(shown ? 1 : 0)
            .offset(y: shown ? 0 : 14)
            .animation(.spring(response: 0.6, dampingFraction: 0.85).delay(delay), value: shown)
    }
}

#Preview {
    HomeView(store: JaapStore(), selectedTab: .constant(.home))
}
