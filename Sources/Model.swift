import Foundation
import AVFoundation
import StoreKit

// MARK: - Save

final class SaveData: Codable {
    var gems: Int = 180
    var completed: [String: Bool] = [:]
    var stars: [String: Int] = [:]
    var inventory: [String: Int] = ["hint": 5, "skip": 2, "time": 3, "map": 2]
    var features: [String] = []
    var arabic: Bool = true
    var music: Bool = true
    var sfx: Bool = true
    var unlockAll: Bool = true
    var demoPayments: Bool = true
    var seenIntro: Bool = false

    private static var url: URL {
        let dir = NSSearchPathForDirectoriesInDomains(.documentDirectory, .userDomainMask, true)[0]
        return URL(fileURLWithPath: dir).appendingPathComponent("dream_escape_save_v5.json")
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
        if ch <= 0 || unlockAll { return true }
        var done = 0
        for lv in 1...50 where isDone(ch - 1, lv) { done += 1 }
        return done >= 3
    }

    func levelOpen(_ ch: Int, _ lv: Int) -> Bool {
        chapterOpen(ch) && unlockAll || (chapterOpen(ch) && (lv == 1 || isDone(ch, lv - 1)))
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
        inventory = ["hint": 5, "skip": 2, "time": 3, "map": 2]
        features = []
        arabic = true
        music = true
        sfx = true
        unlockAll = true
        demoPayments = true
        seenIntro = false
        save()
    }
}

// MARK: - Session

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

    func finish(_ stars: Int, reward: Int) {
        guard !finished else { return }
        finished = true
        lastStars = max(1, min(3, stars))
        lastReward = reward * (daily ? 2 : 1)
        save.completeLevel(chapter, level, stars: lastStars, reward: lastReward)
        Sound.shared.play("success")
        Sound.shared.play("door")
    }
}

// MARK: - StoreKit 2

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
    private var ids: [String] { gemProducts.map { $0.id } + featureProducts.map { $0.id } }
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
        for name in ["ambient", "tap", "pickup", "combine", "door", "hint", "success", "fail", "step"] {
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
        music?.volume = on ? 0.15 : 0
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

// MARK: - Items and recipes

struct ItemDef {
    let id: String
    let ar: String
    let en: String
    let icon: String
}

let itemDefs: [String: ItemDef] = [
    "twig": ItemDef(id: "twig", ar: "غصن", en: "Twig", icon: "twig"),
    "stone": ItemDef(id: "stone", ar: "حجر", en: "Stone", icon: "stone"),
    "leaf": ItemDef(id: "leaf", ar: "ورقة", en: "Leaf", icon: "leaf"),
    "gear": ItemDef(id: "gear", ar: "ترس", en: "Gear", icon: "gear"),
    "spring": ItemDef(id: "spring", ar: "زنبرك", en: "Spring", icon: "spring"),
    "battery": ItemDef(id: "battery", ar: "بطارية", en: "Battery", icon: "battery"),
    "wire": ItemDef(id: "wire", ar: "سلك", en: "Wire", icon: "wire"),
    "lens": ItemDef(id: "lens", ar: "عدسة", en: "Lens", icon: "lens"),
    "mirror": ItemDef(id: "mirror", ar: "مرآة", en: "Mirror", icon: "mirror"),
    "water": ItemDef(id: "water", ar: "ماء", en: "Water", icon: "water"),
    "seed": ItemDef(id: "seed", ar: "بذرة", en: "Seed", icon: "seed"),
    "moss": ItemDef(id: "moss", ar: "طحلب", en: "Moss", icon: "moss"),
    "crystal": ItemDef(id: "crystal", ar: "بلورة", en: "Crystal", icon: "crystal"),
    "handle": ItemDef(id: "handle", ar: "مقبض", en: "Handle", icon: "handle"),
    "rune": ItemDef(id: "rune", ar: "رمز", en: "Rune", icon: "rune"),
    "orb": ItemDef(id: "orb", ar: "ضوء", en: "Light", icon: "orb"),
    "weight": ItemDef(id: "weight", ar: "وزن", en: "Weight", icon: "weight"),
    "key": ItemDef(id: "key", ar: "مفتاح", en: "Key", icon: "key"),
    "sprout": ItemDef(id: "sprout", ar: "برعم", en: "Sprout", icon: "sprout"),
    "clockHand": ItemDef(id: "clockHand", ar: "عقرب ساعة", en: "Clock hand", icon: "clockHand"),
    "fuse": ItemDef(id: "fuse", ar: "فتيل", en: "Fuse", icon: "fuse"),
    "beam": ItemDef(id: "beam", ar: "شعاع", en: "Beam", icon: "beam"),
    "runeKey": ItemDef(id: "runeKey", ar: "مفتاح الرمز", en: "Rune key", icon: "runeKey"),
    "crank": ItemDef(id: "crank", ar: "كرانك", en: "Crank", icon: "crank"),
    "leafKey": ItemDef(id: "leafKey", ar: "مفتاح الورقة", en: "Leaf key", icon: "leafKey"),
    "heavyKey": ItemDef(id: "heavyKey", ar: "مفتاح ثقيل", en: "Heavy key", icon: "heavyKey"),
    "powerKey": ItemDef(id: "powerKey", ar: "مفتاح الطاقة", en: "Power key", icon: "powerKey"),
]

func itemName(_ id: String) -> String {
    guard let d = itemDefs[id] else { return id }
    return GameState.shared.arabic ? d.ar : d.en
}

func itemIcon(_ id: String) -> String { itemDefs[id]?.icon ?? id }

struct Recipe {
    let a: String
    let b: String
    let out: String
}

let recipes = [
    Recipe(a: "twig", b: "stone", out: "key"),
    Recipe(a: "gear", b: "spring", out: "clockHand"),
    Recipe(a: "battery", b: "wire", out: "fuse"),
    Recipe(a: "lens", b: "mirror", out: "beam"),
    Recipe(a: "water", b: "seed", out: "sprout"),
    Recipe(a: "moss", b: "crystal", out: "runeKey"),
    Recipe(a: "handle", b: "gear", out: "crank"),
    Recipe(a: "leaf", b: "twig", out: "leafKey"),
    Recipe(a: "weight", b: "stone", out: "heavyKey"),
    Recipe(a: "fuse", b: "handle", out: "powerKey"),
]

func crafted(from x: String, and y: String) -> String? {
    for r in recipes {
        if (r.a == x && r.b == y) || (r.a == y && r.b == x) { return r.out }
    }
    return nil
}

// MARK: - Levels

enum PuzzleKind: String, CaseIterable {
    case craft, plant, clock, circuit, mirror, crystal, keypad, hidden, sequence, memory
}

struct Collectible {
    let id: String
    let value: Int
}

struct LevelPlan {
    let chapter: Int
    let level: Int
    let kind: PuzzleKind
    let collectibles: [Collectible]
    let output: String
    let code: String
    let sequence: [Int]
    let hiddenIndex: Int
    let time: Int
    let reward: Int
    let clueAr: String
    let clueEn: String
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
        guard a.count > 1 else { return }
        for i in (1..<a.count).reversed() {
            let j = int(i + 1)
            a.swapAt(i, j)
        }
    }
}

let chapterNamesAr = ["حديقة الحلم", "البيت القديم", "برج الساعة", "مختبر الزجاج", "قبو القمر", "الغابة الصامتة"]
let chapterNamesEn = ["Dream Garden", "Old House", "Clock Tower", "Glass Lab", "Moon Vault", "Silent Forest"]
let chapterDescAr = ["أغصان وأحجار ومفاتيح", "أدراج و industrie منسية", "تروس وزنبركات", "عدسات وأسلاك", "بلورات ورموز", "أصعب الغرف"]
let chapterDescEn = ["Twigs, stones and keys", "Forgotten drawers", "Gears and springs", "Lenses and wires", "Crystals and runes", "The hardest rooms"]
let runeSymbols = ["◆", "●", "▲", "■", "★"]

enum LevelData {
    static func reward(_ ch: Int, _ lv: Int) -> Int { 18 + ch * 5 + lv / 2 }

    static func plan(_ ch: Int, _ lv: Int) -> LevelPlan {
        let c = max(0, min(5, ch))
        let l = max(1, min(50, lv))
        var r = RNG(s: UInt64(c * 99173 + l * 7919 + 20261129))
        let kinds = PuzzleKind.allCases
        let kind = kinds[(l - 1) % kinds.count]
        let decoys = ["twig", "stone", "leaf", "moss", "crystal", "weight", "gear", "wire"]
        var collectibles: [Collectible] = []
        var output = "key"
        var code = ""
        var sequence: [Int] = []
        var hidden = 0
        var clueAr = ""
        var clueEn = ""

        switch kind {
        case .craft:
            let recipe = recipes[(l + c) % recipes.count]
            output = recipe.out
            collectibles = [Collectible(id: recipe.a, value: 0), Collectible(id: recipe.b, value: 0)]
            var extra = decoys.shuffled(&r)
            for i in 0..<min(2 + c / 2, extra.count) {
                collectibles.append(Collectible(id: extra[i], value: 0))
            }
            r.shuffle(&collectibles)
            clueAr = "اجمع \(itemName(recipe.a)) + \(itemName(recipe.b)) وادمجهم، ثم استخدم الناتج على الباب."
            clueEn = "Collect \(itemName(recipe.a)) + \(itemName(recipe.b)), combine them, then use the result on the door."

        case .plant:
            collectibles = [Collectible(id: "water", value: 0), Collectible(id: "seed", value: 0), Collectible(id: "leaf", value: 0)]
            r.shuffle(&collectibles)
            output = "sprout"
            clueAr = "اجمع الماء والبذرة وادمجهم، ثم ضع البرعم على الباب."
            clueEn = "Collect water and seed, combine them, then place the sprout on the door."

        case .clock:
            collectibles = [Collectible(id: "gear", value: 0), Collectible(id: "spring", value: 0), Collectible(id: "stone", value: 0)]
            r.shuffle(&collectibles)
            output = "clockHand"
            clueAr = "اجمع الترس والزنبرك وادمجهم، ثم استخدم العقرب على الباب."
            clueEn = "Collect the gear and spring, combine them, then use the hand on the door."

        case .circuit:
            collectibles = [Collectible(id: "battery", value: 0), Collectible(id: "wire", value: 0), Collectible(id: "crystal", value: 0)]
            r.shuffle(&collectibles)
            output = "fuse"
            clueAr = "اجمع البطارية والسلك وادمجهم، ثم استخدم الفتيل على الباب."
            clueEn = "Collect the battery and wire, combine them, then use the fuse on the door."

        case .mirror:
            collectibles = [Collectible(id: "lens", value: 0), Collectible(id: "mirror", value: 0), Collectible(id: "leaf", value: 0)]
            r.shuffle(&collectibles)
            output = "beam"
            clueAr = "اجمع العدسة والمرآة وادمجهم، ثم وجّه الشعاع إلى الباب."
            clueEn = "Collect the lens and mirror, combine them, then aim the beam at the door."

        case .crystal:
            collectibles = [Collectible(id: "moss", value: 0), Collectible(id: "crystal", value: 0), Collectible(id: "stone", value: 0)]
            r.shuffle(&collectibles)
            output = "runeKey"
            clueAr = "اجمع الطحلب والبلورة وادمجهم، ثم استخدم مفتاح الرمز."
            clueEn = "Collect moss and crystal, combine them, then use the rune key."

        case .keypad:
            let len = min(5, 3 + c / 2)
            for _ in 0..<len { code += String(r.int(10)) }
            for (i, ch) in code.enumerated() {
                collectibles.append(Collectible(id: "digit", value: Int(String(ch)) ?? 0))
                _ = i
            }
            let extra = decoys.shuffled(&r)
            for i in 0..<min(2, extra.count) { collectibles.append(Collectible(id: extra[i], value: 0)) }
            r.shuffle(&collectibles)
            output = "key"
            clueAr = "اجمع الأرقام المبعثرة، ثم افتح لوحة الباب وأدخل: \(code)"
            clueEn = "Collect the scattered digits, then open the door keypad and enter: \(code)"

        case .hidden:
            let pool = decoys.shuffled(&r)
            for i in 0..<min(7, pool.count) { collectibles.append(Collectible(id: pool[i], value: 0)) }
            hidden = r.int(collectibles.count)
            collectibles.insert(Collectible(id: "key", value: 1), at: hidden)
            hidden = collectibles.firstIndex(where: { $0.id == "key" }) ?? 0
            output = "key"
            clueAr = "المفتاح مخفي بين الأشياء. ابحث عنه واستخدمه على الباب."
            clueEn = "The key is hidden among the objects. Find it and use it on the door."

        case .sequence:
            var order = [0, 1, 2, 3]
            for i in 0..<min(3 + c / 2, 4) { collectibles.append(Collectible(id: "rune", value: i)) }
            sequence = Array(order.prefix(collectibles.count))
            r.shuffle(&sequence)
            output = "key"
            clueAr = "اضغط الرموز بالترتيب: \(sequence.map { runeSymbols[$0] }.joined())"
            clueEn = "Press the runes in order: \(sequence.map { runeSymbols[$0] }.joined())"

        case .memory:
            for i in 0..<3 { collectibles.append(Collectible(id: "orb", value: i)) }
            sequence = [0, 1, 2]
            r.shuffle(&sequence)
            output = "key"
            clueAr = "تذكّر ترتيب الأضواء ثم أعده."
            clueEn = "Watch the lights, then repeat their order."

        @unknown default:
            clueAr = "افتح الباب."
            clueEn = "Open the door."
        }

        return LevelPlan(
            chapter: c,
            level: l,
            kind: kind,
            collectibles: collectibles,
            output: output,
            code: code,
            sequence: sequence,
            hiddenIndex: hidden,
            time: max(150, 320 - c * 12 - l * 8 / 5),
            reward: reward(c, l),
            clueAr: clueAr,
            clueEn: clueEn
        )
    }

    static func clue(_ plan: LevelPlan) -> String {
        GameState.shared.arabic ? plan.clueAr : plan.clueEn
    }

    static func kindName(_ kind: PuzzleKind) -> String {
        switch kind {
        case .craft: return GameState.shared.txt("تركيب", "Craft")
        case .plant: return GameState.shared.txt("زراعة", "Grow")
        case .clock: return GameState.shared.txt("ساعة", "Clock")
        case .circuit: return GameState.shared.txt("كهرباء", "Circuit")
        case .mirror: return GameState.shared.txt("مرايا", "Mirror")
        case .crystal: return GameState.shared.txt("بلورات", "Crystal")
        case .keypad: return GameState.shared.txt("رقمي", "Keypad")
        case .hidden: return GameState.shared.txt("مخفي", "Hidden")
        case .sequence: return GameState.shared.txt("تسلسل", "Sequence")
        case .memory: return GameState.shared.txt("ذاكرة", "Memory")
        }
    }

    static func title(_ ch: Int, _ lv: Int) -> String {
        let name = GameState.shared.arabic ? chapterNamesAr[ch] : chapterNamesEn[ch]
        return "\(name)  •  \(lv)  •  \(kindName(plan(ch, lv).kind))"
    }
}

extension Array {
    func shuffled(_ rng: inout RNG) -> [Element] {
        var copy = self
        rng.shuffle(&copy)
        return copy
    }
}
