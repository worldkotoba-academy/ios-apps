import SwiftUI

struct SettingsView: View {
    @EnvironmentObject var record: StudyRecord
    @EnvironmentObject var store: PhraseStore
    @AppStorage(Prefs.storeName) private var storeName = ""
    @AppStorage(Prefs.storeYomi) private var storeYomi = ""
    @AppStorage(Prefs.showFuri) private var showFuri = true
    @AppStorage(Prefs.showRoma) private var showRoma = true
    @AppStorage(Prefs.showDeva) private var showDeva = true
    @AppStorage(Prefs.rate) private var rate = 0.48
    @State private var confirmLearned = false
    @State private var confirmSaved = false

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("店名（例：ナマステ）", text: $storeName)
                    TextField("店名のよみ（ひらがな）", text: $storeYomi)
                        .textInputAutocapitalization(.never)
                } header: {
                    Text("お店の名前 · पसलको नाम").textCase(nil)
                } footer: {
                    Text("「○○店でございます」などの ○○ が、あなたのお店の名前になります。読み上げには「よみ」を使います。\n\"○○\" को ठाउँमा तपाईंको पसलको नाम देखिन्छ।")
                }

                Section {
                    Toggle(isOn: $showFuri) { DualLabel(jp: "ふりがな", np: "हिरागाना") }
                    Toggle(isOn: $showRoma) { DualLabel(jp: "ローマ字", np: "रोमन अक्षर") }
                    Toggle(isOn: $showDeva) { DualLabel(jp: "ネパール文字の発音", np: "देवनागरीमा उच्चारण") }
                } header: { Text("表示 · देखाउने").textCase(nil) }

                Section {
                    Picker(selection: $rate) {
                        Text("ゆっくり · बिस्तारै").tag(0.40)
                        Text("ふつう · सामान्य").tag(0.48)
                        Text("はやめ · छिटो").tag(0.54)
                    } label: { DualLabel(jp: "読み上げの速さ", np: "पढ्ने गति") }
                } header: { Text("音声 · आवाज").textCase(nil) } footer: {
                    Text("iPhone の日本語の音声で読み上げます。設定アプリ ＞ アクセシビリティ ＞ 読み上げコンテンツ ＞ 声 で、日本語の高品質な声を追加すると、より自然になります。")
                }

                Section {
                    Button("覚えた記録をリセット（\(record.learned.count)）", role: .destructive) { confirmLearned = true }
                        .disabled(record.learned.isEmpty)
                    Button("マイフレーズを空にする（\(record.saved.count)）", role: .destructive) { confirmSaved = true }
                        .disabled(record.saved.isEmpty)
                } header: { Text("記録 · रेकर्ड").textCase(nil) }

                Section {
                    LabeledContent("収録", value: "31場面・\(store.all.count)フレーズ")
                    LabeledContent("バージョン", value: Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "")
                    Link("サポート・お問い合わせ", destination: URL(string: "https://worldkotoba-academy.github.io/nepali-restaurant-phrases-1000/app.html")!)
                    Text("番号は書籍『日本の飲食店 接客フレーズ集1000』と同じです。")
                        .font(.footnote).foregroundStyle(.secondary)
                } header: { Text("このアプリについて").textCase(nil) }
            }
            .navigationTitle("設定 · सेटिङ")
            .confirmationDialog("覚えた記録をすべて消しますか？", isPresented: $confirmLearned, titleVisibility: .visible) {
                Button("リセット", role: .destructive) { record.resetLearned() }
            }
            .confirmationDialog("マイフレーズをすべて外しますか？", isPresented: $confirmSaved, titleVisibility: .visible) {
                Button("空にする", role: .destructive) { record.resetSaved() }
            }
        }
    }
}
