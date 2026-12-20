import SwiftUI

/// マイフレーズ（★をつけたもの）。お店でよく使うものを集めておく
struct SavedView: View {
    @EnvironmentObject var store: PhraseStore
    @EnvironmentObject var record: StudyRecord
    @State private var practice = false

    var body: some View {
        NavigationStack {
            let list = store.all.filter { record.saved.contains($0.n) }
            Group {
                if list.isEmpty {
                    ContentUnavailableView {
                        Label("マイフレーズはまだありません", systemImage: "star")
                    } description: {
                        Text("フレーズの ☆ をタップすると、ここに集まります。\nवाक्यको ☆ थिच्नुहोस्, यहाँ जम्मा हुन्छ।")
                    }
                } else {
                    List {
                        ForEach(list) { p in
                            NavigationLink(value: DetailRoute(ids: list.map(\.n), start: p.n)) { PhraseRow(phrase: p) }
                        }
                        .onDelete { idx in idx.map { list[$0].n }.forEach(record.toggleSaved) }
                    }
                }
            }
            .navigationTitle("マイフレーズ")
            .navigationDestination(for: DetailRoute.self) { PhraseDetailView(route: $0) }
            .toolbar {
                if !list.isEmpty {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button { practice = true } label: { Label("練習", systemImage: "mic.fill") }
                    }
                }
            }
            .fullScreenCover(isPresented: $practice) {
                PracticeSession(title: "マイフレーズ", phrases: list, mode: .speak, limit: 30)
            }
        }
    }
}
