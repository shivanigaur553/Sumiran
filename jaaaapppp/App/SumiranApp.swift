//
//  SumiranApp.swift
//  Sumiran
//  Owner: shared: the whole team
//
//  The app's entry point: registers the Gotu font, starts the background music and shows ContentView.
//

import SwiftUI

@main
struct jaaaappppApp: App {
    @Environment(\.scenePhase) private var scenePhase

    init() {
        AppFont.register()           // Sumiran's typeface, Gotu
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
                .font(.gotu(17))     // any text without its own font uses Gotu too
                .onAppear { AmbientMusic.shared.refresh() }
        }
        .onChange(of: scenePhase) { _, phase in
            AmbientMusic.shared.inForeground = phase == .active     // background music rests while away
        }
    }
}
