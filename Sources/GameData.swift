import Foundation
import AVFoundation

// MARK: - Save

final class SaveData: Codable {
    var gems: Int = 200
    var completed: [String: Bool] = [:]
    var stars: [String: Int] = [:]
    var inventory: [String: Int] = ["hint": 3, "skip": 1, "time": 2, "map": 1]
    var features: [String] = []
    var arabic: Bool = true
    var music: Bool = true
    var sfx: Bool = true
    var sensitivity: Double = 1.0
    var lastDaily: String = ""

    static func load() -> SaveData {
        let path = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0]
        let url = URL(fileURLWithPath: path).appendingPathComponent("shadow_escape_swift_save.json")
        if let data = try? Data(contentsOf: url), let d = try? JSONDecoder().decode(SaveData.self, from: data) {
            return d
        }
        return SaveData()
    }

    func save() {
        let path = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0]
        let url = URL(fileURLWithPath: path).appendingPathComponent("shadow_escape_swift_save.json")
        if let data = try? JSONEncoder().encode(self) {
            try? data.write(to: url, options: .atomic)
        }
    }

    func key(_ ch: Int, _ lv: Int) -> String { "\(ch)_\(lv)" }
    func isDone(_ ch: Int, _ lv: Int) -> Bool { completed[key(ch, lv)] ?? false }
    func starCount(_ ch: Int, _ lv: Int) -> Int { stars[key(ch, lv)] ?? 0 }
    func chapterOpen(_ ch: Int) -> Bool {
        if ch <= 0 { return true }
        var n = 0
        for lv in 1...50 where isDone(ch - 1, lv) { n += 1 }
        return n >= 8
    }
    func levelOpen(_ ch: Int, _ lv: Int) -> Bool {
        chapterOpen(ch) && (lv == 1 || isDone(ch, lv - 1))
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
        gems = 200
        completed = [:]
        stars = [:]
        inventory = ["hint": 3, "skip": 1, "time": 2, "map": 1]
        features = []
        arabic = true
        music = true
        sfx = true
        sensitivity = 1.0
        lastDaily = ""
        save()
    }
}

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

// MARK: - Store

struct GemPack {
    let id: String
    let ar: String
    let en: String
    let price: String
    let gems: Int
}

struct FeaturePack {
    let id: String
    let ar: String
    let en: String
    let price: String
    let descAr: String
    let descEn: String
}

let gemPacks = [
    GemPack(id: "g1", ar: "حزمة المبتدئ", en: "Starter pack", price: "$0.99", gems: 80),
    GemPack(id: "g2", ar: "حزمة القوة", en: "Power pack", price: "$2.99", gems: 260),
    GemPack(id: "g3", ar: "حزمة الأسطورة", en: "Legend pack", price: "$6.99", gems: 700),
    GemPack(id: "g4", ar: "حزمة الخزانة", en: "Vault pack", price: "$12.99", gems: 1500),
]

let featurePacks = [
    FeaturePack(id: "premium", ar: "المميزات الكاملة", en: "Full premium", price: "$4.99", descAr: "+10 تلميحات وخريطة دائمة", descEn: "+10 hints and permanent map"),
    FeaturePack(id: "map", ar: "خريطة الغرف", en: "Room map", price: "$1.99", descAr: "تلميح تلقائي في كل غرفة", descEn: "Auto hint in every room"),
    FeaturePack(id: "skins", ar: "ثيمات الأبواب", en: "Door skins", price: "$2.99", descAr: "ألوان وأشكال إضافية", descEn: "Extra colors and styles"),
]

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
            if let p = try? AVAudioPlayer(contentsOf: url) {
                p.prepareToPlay()
                if name == "ambient" {
                    p.numberOfLoops = -1
                    p.volume = 0.22
                    music = p
                } else {
                    players[name] = p
                }
            }
        }
        apply()
    }

    func apply() {
        music?.volume = GameState.shared.save.music ? 0.22 : 0
        if GameState.shared.save.music {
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

// MARK: - Levels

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
        if a.count < 2 { return }
        for i in 0..<a.count {
            let j = i + int(a.count - i)
            a.swapAt(i, j)
        }
    }
}

let chapterNamesAr = ["الظلال", "المختبر", "المخزن", "المتحف", "القبو", "البرج"]
let chapterNamesEn = ["Shadows", "Lab", "Warehouse", "Museum", "Vault", "Tower"]
let chapterDescAr = ["مفاتيح وأقفال مخفية", "أضواء ومرايا وأكواد", "صناديق وأطباق", "قطع أثرية وتسلسلات", "أقفال مختلطة", "أصعب الغرف"]
let chapterDescEn = ["Hidden keys and locks", "Lights, mirrors, codes", "Crates and plates", "Artifacts and sequences", "Mixed locks", "Hardest rooms"]
let spotNamesAr = ["اللوحة", "المزهرية", "الكتاب", "الساعة", "المصباح", "النبتة", "الدرج", "الصندوق الصغير"]
let spotNamesEn = ["painting", "vase", "book", "clock", "lamp", "plant", "drawer", "small box"]
let symbolSet = ["◆", "●", "▲", "■", "★"]

enum LevelData {
    static func reward(_ ch: Int, _ lv: Int) -> Int { 16 + ch * 4 + lv / 2 }

    static func config(_ ch: Int, _ lv: Int) -> LevelConfig {
        let c = max(0, min(5, ch))
        let l = max(1, min(50, lv))
        var r = RNG(s: UInt64(c * 99173 + l * 7919 + 31))
        let kind = PuzzleKind.allCases[(l - 1) % PuzzleKind.allCases.count]
        let codeLen = min(5, 3 + c / 2 + l / 30)
        var code = ""
        for _ in 0..<codeLen { code += String(r.int(10)) }
        let swCount = min(6, 3 + c + l / 15)
        var switches: [Bool] = []
        for _ in 0..<swCount { switches.append(r.bool()) }
        let hidden = r.int(8)
        var crates = Array(0..<min(5, 3 + c / 2))
        r.shuffle(&crates)
        let mirrorCount = min(5, 3 + c % 3)
        var mirrors: [Bool] = []
        for _ in 0..<mirrorCount { mirrors.append(r.bool()) }
        let orbCount = min(6, 3 + c + l / 18)
        var seq: [Int] = []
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
            time: max(110, 260 - c * 12 - l * 7 / 4),
            reward: reward(c, l), code: code, switches: switches, hiddenIndex: hidden,
            crates: crates, mirrors: mirrors, sequence: seq, valves: valves,
            wires: wires, symbols: syms, safeCode: safe
        )
    }

    static func clue(_ cfg: LevelConfig, ar: Bool) -> String {
        switch cfg.kind {
        case .switches:
            let s = cfg.switches.map { $0 ? "1" : "0" }.joined()
            return ar ? "اضبط المفاتيح حسب الرمز: \(s)  (1 = مضاء)" : "Set switches to \(s) (1 = on)"
        case .keypad:
            return ar ? "الرمز: \(cfg.code)" : "Code: \(cfg.code)"
        case .hidden:
            let n = ar ? spotNamesAr[cfg.hiddenIndex] : spotNamesEn[cfg.hiddenIndex]
            return ar ? "المفتاح مخفي في: \(n)" : "Key hidden in: \(n)"
        case .crates:
            return ar ? "ضع كل صندوق على الطبق الذي يحمل رقمه" : "Put each crate on the plate with its number"
        case .laser:
            return ar ? "دوّر المرايا حتى يصل الشعاع أخضر إلى الباب" : "Rotate mirrors until the green beam reaches the door"
        case .memory:
            return ar ? "تذكّر ترتيب الأضواء ثم اضغطها" : "Remember the light order, then press them"
        case .valves:
            let s = cfg.valves.map(String.init).joined()
            return ar ? "اضبط الصمامات على الأرقام: \(s)" : "Set valves to \(s)"
        case .wires:
            return ar ? "اربط كل لون بالطرف الذي يحمل نفس اللون" : "Connect each color to the matching end"
        case .symbols:
            let s = cfg.symbols.map { symbolSet[$0] }.joined()
            return ar ? "اضغط الرموز بالترتيب: \(s)" : "Press symbols in order: \(s)"
        case .safe:
            let s = cfg.safeCode.map(String.init).joined()
            return ar ? "أدر الأقراص حتى الرقم: \(s)" : "Turn dials to \(s)"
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
        let n = ar ? chapterNamesAr[ch] : chapterNamesEn[ch]
        let k = kindName(config(ch, lv).kind, ar: ar)
        return "\(n) • \(lv) • \(k)"
    }
}
