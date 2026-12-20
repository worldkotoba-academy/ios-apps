import SwiftUI

@main
struct NpServeApp: App {
    @StateObject private var store = PhraseStore()
    @StateObject private var record = StudyRecord()
    @StateObject private var speaker = Speaker()

    var body: some Scene {
        WindowGroup {
            RootView()
                .environmentObject(store)
                .environmentObject(record)
                .environmentObject(speaker)
                .tint(.brand)
        }
    }
}

enum Tab: Hashable { case scenes, practice, saved, settings }

struct RootView: View {
    @State private var tab: Tab = .scenes
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord

    var body: some View {
        TabView(selection: $tab) {
            HomeView()
                .tabItem { Label("場面", systemImage: "fork.knife") }.tag(Tab.scenes)
            PracticeHome()
                .tabItem { Label("練習", systemImage: "mic.fill") }.tag(Tab.practice)
            SavedView()
                .tabItem { Label("マイフレーズ", systemImage: "star.fill") }.tag(Tab.saved)
            SettingsView()
                .tabItem { Label("設定", systemImage: "gearshape.fill") }.tag(Tab.settings)
        }
        .onAppear(perform: applyShot)
    }

    /// ストア用スクリーンショットの撮影モード（Debug のみ。環境変数 SHOT=home|cat:N|detail:N|show:N|practice:N|saved|settings）
    private func applyShot() {
        #if DEBUG
        guard let shot = ProcessInfo.processInfo.environment["SHOT"] else { return }
        let parts = shot.split(separator: ":").map(String.init)
        UserDefaults.standard.set("ナマステ", forKey: Prefs.storeName)
        UserDefaults.standard.set("なますて", forKey: Prefs.storeYomi)
        for n in [1, 5, 7, 58, 66, 120, 301, 412] { if !record.saved.contains(n) { record.toggleSaved(n) } }
        for n in 1...140 where n % 3 != 0 { record.setLearned(n, true) }
        switch parts.first {
        case "practice": tab = .practice
        case "saved": tab = .saved
        case "settings": tab = .settings
        default: tab = .scenes
        }
        ShotRouter.shared.request = parts
        #endif
    }
}

/// 撮影モードで開く画面の指定（HomeView / PracticeHome が読む）
final class ShotRouter {
    static let shared = ShotRouter()
    var request: [String] = []
    func number(_ i: Int = 1) -> Int? { request.count > i ? Int(request[i]) : nil }
}
