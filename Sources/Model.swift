import Foundation
import AVFoundation
import StoreKit

// MARK: - Persistent save

final class SaveData: Codable {
    var gems: Int = 180
    var completed: [String: Bool] = [:]
    var stars: [String: Int] = [:]
    var inventory: [String: Int] = ["hint": 4, "skip": 2, "time": 3, "map": 2]
    var features: [String] = []
    var arabic: Bool = true
    var music: Bool = true
    var sfx: Bool = true
    var sensitivity: Double = 1.0
    var demoPayments: Bool = true
    var seenIntro: Bool = false

    private static var url: URL {
        let dir = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0]
        return URL(fileURLWithPath: dir).appendingPathComponent("shadow_escape_save_v3.json")
    }

    static func load() -> SaveData {
        if let data = try? Data(contentsOf: url), let d = try? JSONDecoder().decode(SaveData.self, from: data) {
            return d
        }
        return SaveData()
    }

    func save() {
        if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: SaveData.url, options: .atomic)
        }
    }

    func key(_ ch: Int, _ lv: Int) -> String { "\(ch)_\(lv)" }
    func isDone(_ ch: Int, _ lv: Int) -> Bool { completed[key(ch, lv)] ?? false }
    func starCount(_ ch: Int, _ lv: Int) -> Int { stars[key(ch, lv)] ?? 0 }

    func chapterOpen(_ ch: Int) -> Bool {
        if ch <= 0 { return true }
        var done = 0
        for lv in 1...50 where isDone(ch - 1, lv) { done += 1 }
        return done >= 8
    }

    func levelOpen(_ ch: Int, _ lv: Int) -> Bool {
        chapterOpen(ch) && (lv == 1 || isDone(ch, lv - 1))
    }

    func completedCount() -> Int {
        var n = 0
        for ch in 0..<6 { for lv in 1...50 where isDone(ch, lv) { n += 1 } }
        return n
    }

    func completeLevel(_ ch: Int, _ lv: Int, stars count: Int, reward: Int) {
        let k = key(ch, lv)
        let first = !(completed[k] ?? false)
        completed[k] = true
        if starCount(ch, lv) < count { stars[k] = count }
        if first { gems += reward }
        save()
    }

    func item(_ id: String) -> Int { inventory[id] ?? 0 }

    func spendItem(_ id: String) -> Bool {
        guard item(id) > 0 else { return false }
        inventory[id] = item(id) - 1
        save()
        return true
    }

    func buyItem(_ id: String, cost: Int) -> Bool {
        guard gems >= cost else { return false }
        gems -= cost
        inventory[id] = item(id) + 1
        save()
        return true
    }

    func addGems(_ n: Int) { gems = max(0, gems + n); save() }

    func spendGems(_ n: Int) -> Bool {
        guard gems >= n else { return false }
        gems -= n
        save()
        return true
    }

    func owns(_ feature: String) -> Bool { features.contains(feature) }

    func grant(_ feature: String) {
        if !owns(feature) {
            features.append(feature)
            inventory["hint"] = item("hint") + 10
            save()
        }
    }

    func reset() {
        gems = 180
        completed = [:]
        stars = [:]
        inventory = ["hint": 4, "skip": 2, "time": 3, "map": 2]
        features = []
        arabic = true
        music = true
        sfx = true
        sensitivity = 1.0
        demoPayments = true
        seenIntro = false
        save()
    }
}

// MARK: - Global game session

final class GameState {
    static let shared = GameState()
    var save = SaveData.load()
    var chapter = 0
    var level = 1
    var daily = false
    var finished = false
    var lastStars = 1
    var lastReward = 0

    var arabic: Bool { save.arabic }
    func txt(_ ar: String, _ en: String) -> String { arabic ? ar : en }

    func start(_ ch: Int, _ lv: Int, daily d: Bool = false) {
        chapter = max(0, min(5, ch))
        level = max(1, min(50, lv))
        daily = d
        finished = false
    }

    func finish(_ stars: Int) {
        guard !finished else { return }
        finished = true
        lastStars = max(1, min(3, stars))
        lastReward = LevelData.reward(chapter, level) * (daily ? 2 : 1)
        save.completeLevel(chapter, level, stars: lastStars, reward: lastReward)
        Sound.shared.play("success")
        Sound.shared.play("door")
    }
}

// MARK: - StoreKit catalogue

struct GemProduct {
    let id: String
    let ar: String
    let en: String
    let gems: Int
    let fallbackPrice: String
}

struct FeatureProduct {
    let id: String
    let ar: String
    let en: String
    let descAr: String
    let descEn: String
    let fallbackPrice: String
}

let gemProducts = [
    GemProduct(id: "com.nasser.shadowescape.gems80", ar: "حزمة البداية", en: "Starter Pack", gems: 80, fallbackPrice: "$0.99"),
    GemProduct(id: "com.nasser.shadowescape.gems260", ar: "حزمة القوة", en: "Power Pack", gems: 260, fallbackPrice: "$2.99"),
    GemProduct(id: "com.nasser.shadowescape.gems700", ar: "حزمة الأسطورة", en: "Legend Pack", gems: 700, fallbackPrice: "$6.99"),
    GemProduct(id: "com.nasser.shadowescape.gems1500", ar: "حزمة الخزانة", en: "Vault Pack", gems: 1500, fallbackPrice: "$12.99"),
]

let featureProducts = [
    FeatureProduct(id: "com.nasser.shadowescape.premium", ar: "الميزات الكاملة", en: "Full Premium", descAr: "+10 تلميحات وخريطة دائمة", descEn: "+10 hints and permanent map", fallbackPrice: "$4.99"),
    FeatureProduct(id: "com.nasser.shadowescape.map", ar: "خريطة الغرف", en: "Room Map", descAr: "تلميح تلقائي في كل غرفة", descEn: "Auto hint in every room", fallbackPrice: "$1.99"),
    FeatureProduct(id: "com.nasser.shadowescape.skins", ar: "ثيمات الأبواب", en: "Door Themes", descAr: "ألوان وأشكال إضافية", descEn: "Extra colors and styles", fallbackPrice: "$2.99"),
]

@MainActor
final class StoreManager {
    static let shared = StoreManager()
    private(set) var products: [Product] = []
    private var ids: [String] {
        gemProducts.map { $0.id } + featureProducts.map { $0.id }
    }

    private init() {}

    func load() async {
        products = (try? await Product.products(for: ids)) ?? []
    }

    func price(for id: String, fallback: String) -> String {
        products.first(where: { $0.id == id })?.displayPrice ?? fallback
    }

    func purchase(_ id: String) async -> Bool {
        guard let product = products.first(where: { $0.id == id }) else { return false }
        do {
            let result = try await product.purchase()
            switch result {
            case .success(let verification):
                if case .verified(let transaction) = verification {
                    await transaction.finish()
                    return true
                }
                return false
            case .pending, .userCancelled:
                return false
            @unknown default:
                return false
            }
        } catch {
            return false
        }
    }
}

// MARK: - Audio

final class Sound {
    static let shared = Sound()
    private var players: [String: AVAudioPlayer] = [:]
    private var music: AVAudioPlayer?

    init() {
        try? AVAudioSession.sharedInstance().setCategory(.ambient, mode: .default, options: [.mixWithOthers])
        try? AVAudioSession.sharedInstance().setActive(true)
        for name in ["ambient", "click", "success", "fail", "pickup", "door", "step", "keypad", "hint", "gem"] {
            guard let url = Bundle.main.url(forResource: name, withExtension: "wav", subdirectory: "audio") else { continue }
            guard let player = try? AVAudioPlayer(contentsOf: url) else { continue }
            player.prepareToPlay()
            if name == "ambient" {
                player.numberOfLoops = -1
                music = player
            } else {
                players[name] = player
            }
        }
        apply()
    }

    func apply() {
        let on = GameState.shared.save.music
        music?.volume = on ? 0.16 : 0
        if on {
            if music?.isPlaying == false { music?.play() }
        } else {
            music?.stop()
        }
    }

    func play(_ name: String) {
        guard GameState.shared.save.sfx else { return }
        players[name]?.stop()
        players[name]?.currentTime = 0
        players[name]?.play()
    }
}

// MARK: - Level generation

enum PuzzleKind: String, CaseIterable {
    case switches, keypad, hidden, crates, laser, memory, valves, wires, symbols, safe
}

struct LevelConfig {
    let chapter: Int
    let level: Int
    let kind: PuzzleKind
    let time: Int
    let reward: Int
    let code: String
    let switches: [Bool]
    let hiddenIndex: Int
    let crates: [Int]
    let mirrors: [Bool]
    let sequence: [Int]
    let valves: [Int]
    let wires: [Int]
    let symbols: [Int]
    let safeCode: [Int]
}

struct RNG {
    var s: UInt64
    mutating func next() -> UInt64 {
        s = s &* 6364136223846793005 &+ 1442695040888963407
        return s >> 33
    }
    mutating func int(_ n: Int) -> Int { Int(next() % UInt64(max(1, n))) }
    mutating func bool() -> Bool { int(2) == 1 }
    mutating func shuffle<T>(_ a: inout [T]) {
        for i in 0..<a.count {
            let j = i + int(max(1, a.count - i))
            a.swapAt(i, min(a.count - 1, j))
        }
    }
}

let chapterNamesAr = ["الظلال", "المختبر", "المخزن", "المتحف", "القبو", "البرج"]
let chapterNamesEn = ["Shadows", "The Lab", "Warehouse", "Museum", "The Vault", "Tower"]
let chapterDescAr = ["مفاتيح وأقفال مخفية", "أضواء ومرايا وأكواد", "صناديق وأطباق", "قطع أثرية وتسلسلات", "أقفال مختلطة", "أصعب الغرف"]
let chapterDescEn = ["Hidden keys and locks", "Lights, mirrors and codes", "Crates and plates", "Artifacts and sequences", "Mixed locks", "The hardest rooms"]
let spotNamesAr = ["اللوحة", "المزهرية", "الكتاب", "الساعة", "المصباح", "النبتة", "الدرج", "الصندوق الصغير"]
let spotNamesEn = ["Painting", "Vase", "Book", "Clock", "Lamp", "Plant", "Drawer", "Small box"]
let symbolSet = ["◆", "●", "▲", "■", "★"]

enum LevelData {
    static func reward(_ ch: Int, _ lv: Int) -> Int { 18 + ch * 5 + lv / 2 }

    static func config(_ ch: Int, _ lv: Int) -> LevelConfig {
        let c = max(0, min(5, ch))
        let l = max(1, min(50, lv))
        var r = RNG(s: UInt64(c * 99173 + l * 7919 + 2026))
        let kind = PuzzleKind.allCases[(l - 1) % PuzzleKind.allCases.count]
        let codeLen = min(5, 3 + c / 2 + l / 30)
        var code = ""
        for _ in 0..<codeLen { code += String(r.int(10)) }
        var switches: [Bool] = []
        for _ in 0..<min(6, 3 + c + l / 15) { switches.append(r.bool()) }
        let hidden = r.int(8)
        var crates = Array(0..<min(5, 3 + c / 2))
        r.shuffle(&crates)
        var mirrors: [Bool] = []
        for _ in 0..<min(5, 3 + c % 3) { mirrors.append(r.bool()) }
        var seq: [Int] = []
        let orbCount = min(6, 3 + c + l / 18)
        for _ in 0..<orbCount { seq.append(r.int(orbCount)) }
        var valves: [Int] = []
        for _ in 0..<4 { valves.append(r.int(10)) }
        var wires = Array(0..<4)
        r.shuffle(&wires)
        var syms = Array(0..<5)
        r.shuffle(&syms)
        var safe: [Int] = []
        for _ in 0..<3 { safe.append(r.int(10)) }
        return LevelConfig(
            chapter: c, level: l, kind: kind,
            time: max(120, 280 - c * 12 - l * 7 / 4),
            reward: reward(c, l), code: code, switches: switches, hiddenIndex: hidden,
            crates: crates, mirrors: mirrors, sequence: seq, valves: valves,
            wires: wires, symbols: syms, safeCode: safe
        )
    }

    static func clue(_ cfg: LevelConfig, ar: Bool) -> String {
        switch cfg.kind {
        case .switches:
            let s = cfg.switches.map { $0 ? "1" : "0" }.joined()
            return ar ? "اضبط المفاتيح: \(s)  (١ = مضاء)" : "Set switches: \(s) (1 = ON)"
        case .keypad:
            return ar ? "الرمز: \(cfg.code)" : "Code: \(cfg.code)"
        case .hidden:
            let n = ar ? spotNamesAr[cfg.hiddenIndex] : spotNamesEn[cfg.hiddenIndex]
            return ar ? "المفتاح مخفي في: \(n)" : "Key hidden in: \(n)"
        case .crates:
            return ar ? "ضع كل صندوق على الطبق الذي يحمل رقمه" : "Put each crate on the plate with its number"
        case .laser:
            return ar ? "دوّر المرايا حتى يصل الشعاع أخضر إلى الباب" : "Rotate mirrors until the beam turns green"
        case .memory:
            return ar ? "تذكّر ترتيب الأضواء ثم أعده" : "Watch the light order, then repeat it"
        case .valves:
            return ar ? "اضبط الصمامات: \(cfg.valves.map(String.init).joined())" : "Set valves: \(cfg.valves.map(String.init).joined())"
        case .wires:
            return ar ? "اربط كل لون بالطرف الذي يحمل نفس اللون" : "Connect each color to the matching end"
        case .symbols:
            return ar ? "اضغط الرموز بالترتيب: \(cfg.symbols.map { symbolSet[$0] }.joined())" : "Press symbols in order: \(cfg.symbols.map { symbolSet[$0] }.joined())"
        case .safe:
            return ar ? "أدر الأقراص: \(cfg.safeCode.map(String.init).joined())" : "Turn dials to: \(cfg.safeCode.map(String.init).joined())"
        }
    }

    static func kindName(_ k: PuzzleKind, ar: Bool) -> String {
        switch k {
        case .switches: return ar ? "مفاتيح" : "Switches"
        case .keypad: return ar ? "رقمي" : "Keypad"
        case .hidden: return ar ? "مفتاح مخفي" : "Hidden key"
        case .crates: return ar ? "صناديق" : "Crates"
        case .laser: return ar ? "مرايا" : "Mirrors"
        case .memory: return ar ? "ذاكرة" : "Memory"
        case .valves: return ar ? "صمامات" : "Valves"
        case .wires: return ar ? "أسلاك" : "Wires"
        case .symbols: return ar ? "رموز" : "Symbols"
        case .safe: return ar ? "خزنة" : "Safe"
        }
    }

    static func title(_ ch: Int, _ lv: Int, ar: Bool) -> String {
        let name = ar ? chapterNamesAr[ch] : chapterNamesEn[ch]
        return "\(name)  •  \(lv)  •  \(kindName(config(ch, lv).kind, ar: ar))"
    }
}
