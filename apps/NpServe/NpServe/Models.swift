import SwiftUI

// MARK: - 収録データ（phrases.json）

struct Phrase: Codable, Identifiable, Hashable {
    let n: Int          // 本・Web版と同じ通し番号
    let jp: String      // 日本語
    let furi: String    // ふりがな（表記どおり）
    let roma: String    // ローマ字（ヘボン式）
    let deva: String    // 発音をネパール文字で
    let np: String      // ネパール語の意味
    let say: String     // 読み上げ用（発音どおりのかな）
    let cat: Int
    var id: Int { n }
}

struct PhraseCategory: Codable, Identifiable, Hashable {
    let no: Int
    let jp: String
    let np: String
    let items: [Phrase]
    var id: Int { no }
}

struct SceneGroup: Codable, Identifiable {
    let name: String
    let np: String
    let color: String
    let cats: [PhraseCategory]
    var id: String { name }
}

private struct Book: Codable { let groups: [SceneGroup] }

final class PhraseStore: ObservableObject {
    let groups: [SceneGroup]
    let all: [Phrase]
    private let byNo: [Int: Phrase]
    private let catByNo: [Int: PhraseCategory]
    private let colorByCat: [Int: Color]
    private let folded: [Int: String]

    init() {
        let url = Bundle.main.url(forResource: "phrases_data", withExtension: "json")!
        let book = try! JSONDecoder().decode(Book.self, from: Data(contentsOf: url))
        groups = book.groups
        var all: [Phrase] = [], cats: [Int: PhraseCategory] = [:], colors: [Int: Color] = [:]
        for g in book.groups {
            for c in g.cats {
                cats[c.no] = c
                colors[c.no] = Color(hex: g.color)
                all += c.items
            }
        }
        self.all = all
        catByNo = cats
        colorByCat = colors
        byNo = Dictionary(uniqueKeysWithValues: all.map { ($0.n, $0) })
        folded = Dictionary(uniqueKeysWithValues: all.map {
            ($0.n, [$0.jp, $0.furi, $0.roma, $0.np].joined(separator: " ").folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil))
        })
    }

    func phrase(_ n: Int) -> Phrase? { byNo[n] }
    func category(_ no: Int) -> PhraseCategory? { catByNo[no] }
    func color(of cat: Int) -> Color { colorByCat[cat] ?? .accentColor }

    /// 番号（完全一致）・日本語・ふりがな・ローマ字・ネパール語で探す
    func search(_ q: String) -> [Phrase] {
        let t = q.trimmingCharacters(in: .whitespaces)
        if t.isEmpty { return [] }
        if let num = Int(t) { return byNo[num].map { [$0] } ?? [] }
        let f = t.folding(options: [.caseInsensitive, .diacriticInsensitive], locale: nil)
        return all.filter { folded[$0.n]?.contains(f) == true }
    }
}

// MARK: - 学習の記録（マイフレーズ・覚えた）

final class StudyRecord: ObservableObject {
    @Published private(set) var saved: Set<Int>
    @Published private(set) var learned: Set<Int>
    private let d = UserDefaults.standard

    init() {
        saved = Set(d.array(forKey: "saved") as? [Int] ?? [])
        learned = Set(d.array(forKey: "learned") as? [Int] ?? [])
    }

    func toggleSaved(_ n: Int) {
        if saved.contains(n) { saved.remove(n) } else { saved.insert(n) }
        d.set(Array(saved), forKey: "saved")
    }

    func setLearned(_ n: Int, _ on: Bool) {
        if on { learned.insert(n) } else { learned.remove(n) }
        d.set(Array(learned), forKey: "learned")
    }

    func resetLearned() { learned = []; d.set([Int](), forKey: "learned") }
    func resetSaved() { saved = []; d.set([Int](), forKey: "saved") }
}

// MARK: - 設定

enum Prefs {
    static let storeName = "storeName"     // 店名（表示用）
    static let storeYomi = "storeYomi"     // 店名のよみ（読み上げ用）
    static let showFuri = "showFuri"
    static let showRoma = "showRoma"
    static let showDeva = "showDeva"
    static let rate = "speechRate"
}

/// ○○（店名）を設定した店名に置き換える
func withStore(_ s: String, _ name: String) -> String {
    let t = name.trimmingCharacters(in: .whitespaces)
    return t.isEmpty ? s : s.replacingOccurrences(of: "○○", with: t)
}

extension Color {
    init(hex: String) {
        let v = Int(hex.dropFirst(), radix: 16) ?? 0
        self.init(red: Double((v >> 16) & 0xff) / 255, green: Double((v >> 8) & 0xff) / 255, blue: Double(v & 0xff) / 255)
    }
    static let brand = Color(red: 0.78, green: 0.06, blue: 0.18)     // 深紅
    static let navy = Color(red: 0.0, green: 0.22, blue: 0.58)
}

extension Int {
    var no3: String { String(format: "%03d", self) }
}

/// 日本語＋ネパール語の2段ラベル
struct DualLabel: View {
    let jp: String
    let np: String
    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(jp)
            Text(np).font(.caption).foregroundStyle(.secondary)
        }
    }
}
