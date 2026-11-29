import Foundation

enum PuzzleMode: String, Codable {
    case sequence, cycle, path, phase, memory, synthesis
}

struct PuzzleStage: Identifiable, Codable {
    let id: String
    let title: String
    let clue: String
    let mode: PuzzleMode
    let rows: Int
    let cols: Int
    let stateCount: Int
    let solution: [Int]
    let path: [Int]
    let hints: [String]
    let reveal: Double

    init(title: String, clue: String, mode: PuzzleMode, rows: Int, cols: Int,
         stateCount: Int, solution: [Int], path: [Int], hints: [String], reveal: Double = 1.4) {
        self.id = title
        self.title = title
        self.clue = clue
        self.mode = mode
        self.rows = rows
        self.cols = cols
        self.stateCount = max(2, stateCount)
        self.solution = solution
        self.path = path
        self.hints = hints
        self.reveal = reveal
    }
}

private func grid(_ rows: Int, _ cols: Int, _ f: (Int, Int) -> Int) -> [Int] {
    var out: [Int] = []
    for r in 0..<rows { for c in 0..<cols { out.append(f(r, c)) } }
    return out
}

private func hs(_ a: String, _ b: String, _ c: String) -> [String] { [a, b, c] }

private func seq(_ title: String, _ clue: String, _ rows: Int, _ cols: Int,
                 _ solution: [Int], _ hints: [String]) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .sequence, rows: rows, cols: cols,
                stateCount: 4, solution: solution, path: [], hints: hints)
}

private func cyc(_ title: String, _ clue: String, _ rows: Int, _ cols: Int, _ states: Int,
                 _ f: (Int, Int) -> Int, _ hints: [String]) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .cycle, rows: rows, cols: cols,
                stateCount: states, solution: grid(rows, cols, f), path: [], hints: hints)
}

private func pathStage(_ title: String, _ clue: String, _ rows: Int, _ cols: Int,
                       _ path: [Int], _ hints: [String]) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .path, rows: rows, cols: cols,
                stateCount: 4, solution: path, path: path, hints: hints)
}

private func phase(_ title: String, _ clue: String, _ rows: Int, _ cols: Int, _ states: Int,
                   _ f: (Int, Int) -> Int, _ hints: [String]) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .phase, rows: rows, cols: cols,
                stateCount: states, solution: grid(rows, cols, f), path: [], hints: hints)
}

private func memory(_ title: String, _ clue: String, _ rows: Int, _ cols: Int,
                    _ solution: [Int], _ hints: [String], _ reveal: Double = 1.4) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .memory, rows: rows, cols: cols,
                stateCount: 4, solution: solution, path: [], hints: hints, reveal: reveal)
}

private func synth(_ title: String, _ clue: String, _ rows: Int, _ cols: Int,
                   _ solution: [Int], _ hints: [String]) -> PuzzleStage {
    PuzzleStage(title: title, clue: clue, mode: .synthesis, rows: rows, cols: cols,
                stateCount: 4, solution: solution, path: [], hints: hints)
}

// MARK: - Deterministic generator for the extended campaign

private struct SeededRandom {
    var seed: UInt64

    mutating func next() -> UInt64 {
        seed = seed &* 6364136223846793005 &+ 1442695040888963407
        return seed >> 33
    }

    mutating func int(_ upper: Int) -> Int {
        guard upper > 0 else { return 0 }
        return Int(next() % UInt64(upper))
    }
}

private func listText(_ values: [Int]) -> String {
    values.map { String($0 + 1) }.joined(separator: ", ")
}

private func patternText(_ values: [Int], _ cols: Int) -> String {
    guard cols > 0 else { return "" }
    var rowsText: [String] = []
    var i = 0
    while i < values.count {
        let end = min(i + cols, values.count)
        rowsText.append(values[i..<end].map(String.init).joined(separator: ""))
        i = end
    }
    return rowsText.joined(separator: " / ")
}

private func distinctSequence(rows: Int, cols: Int, count: Int, seed: UInt64) -> [Int] {
    var rng = SeededRandom(seed: seed)
    let total = rows * cols
    var used = Set<Int>()
    var out: [Int] = []
    while out.count < min(count, total) {
        let i = rng.int(total)
        if used.insert(i).inserted { out.append(i) }
    }
    return out
}

private func rotatePhase(_ values: inout [Int], _ i: Int, _ rows: Int, _ cols: Int, _ states: Int) {
    let r = i / cols
    let c = i % cols
    values[i] = (values[i] + 1) % states
    if c + 1 < cols { values[i + 1] = (values[i + 1] + 1) % states }
    if r + 1 < rows { values[i + cols] = (values[i + cols] + 1) % states }
}

private func phaseSolution(rows: Int, cols: Int, states: Int, taps: Int, seed: UInt64) -> [Int] {
    var rng = SeededRandom(seed: seed)
    var values = [Int](repeating: 0, count: rows * cols)
    for _ in 0..<taps {
        rotatePhase(&values, rng.int(values.count), rows, cols, states)
    }
    if values.allSatisfy({ $0 == 0 }) {
        rotatePhase(&values, rng.int(values.count), rows, cols, states)
    }
    return values
}

private func walkPath(rows: Int, cols: Int, length: Int, seed: UInt64) -> [Int] {
    var rng = SeededRandom(seed: seed)
    let total = rows * cols
    let start = rng.int(total)
    var route = [start]
    var used = Set<Int>([start])

    while route.count < min(length, total) {
        let current = route[route.count - 1]
        let r = current / cols
        let c = current % cols
        var neighbours: [Int] = []
        if c > 0 { neighbours.append(current - 1) }
        if c + 1 < cols { neighbours.append(current + 1) }
        if r > 0 { neighbours.append(current - cols) }
        if r + 1 < rows { neighbours.append(current + cols) }
        let available = neighbours.filter { !used.contains($0) }
        if available.isEmpty { break }
        let next = available[rng.int(available.count)]
        route.append(next)
        used.insert(next)
    }
    return route
}

private let generatedNouns = [
    ["Root", "Echo", "Mirror", "Thread", "Gate", "Bark", "Seed", "Grove", "Ring", "Hollow", "Glow", "Bloom"],
    ["Tide", "Current", "Sluice", "Stone", "Resonance", "Chime", "Wave", "Pool", "Reed", "Basin", "Foam", "Harbor"],
    ["Twilight", "Glyph", "Shadow", "Seam", "Lattice", "Constellation", "Dial", "Mark", "Shade", "Silver", "Moon", "Star"],
    ["Branch", "Canopy", "Loom", "Season", "Temporal", "Fracture", "Weave", "Spindle", "Pattern", "Cycle", "Fiber", "Turn"],
    ["Sanctum", "Heart", "Final", "Synthesis", "Sanctuary", "Crown", "Rootway", "Halo", "Vault", "Beacon", "Garden", "Key"]
]

private let generatedFlavors = [
    ["morning root", "quiet beam", "old bark", "first light", "hidden seam"],
    ["slow tide", "deep current", "stone song", "low basin", "silver foam"],
    ["twilight mark", "astral glyph", "shadow seam", "moon dial", "quiet star"],
    ["fractured branch", "temporal loom", "woven season", "patient cycle", "living fiber"],
    ["final sanctuary", "temporal heart", "last rootway", "quiet halo", "grand key"]
]

private func generatedStage(chapter c: Int, stage s: Int) -> PuzzleStage {
    var rng = SeededRandom(seed: UInt64(c + 1) * 1_000_003 + UInt64(s + 1) * 97)
    let nouns = generatedNouns[c]
    let title = "\(nouns[s % nouns.count]) \(c + 1).\(s + 1)"
    let flavor = generatedFlavors[c][s % generatedFlavors[c].count]
    let modeOrder: [PuzzleMode] = [.sequence, .cycle, .path, .phase, .memory, .synthesis]
    let mode: PuzzleMode = (s == 59) ? .synthesis : modeOrder[(s + c) % modeOrder.count]

    var rows = 4
    var cols = 4
    if s % 7 == 0 {
        rows = 3
        cols = 3
    } else if s % 5 == 0 {
        rows = 3
        cols = 4
    } else if s > 45 {
        rows = 5
        cols = 5
    }
    let total = rows * cols
    let states = [3, 4, 5][(s + c) % 3]

    switch mode {
    case .sequence:
        let count = min(4 + (s % 6), total)
        let answer = distinctSequence(rows: rows, cols: cols, count: count, seed: rng.next())
        return seq(title, "The \(flavor) rings its stones in a remembered order.", rows, cols, answer,
                   hs("Read the clue from the first stone it names.",
                      "The answer touches \(count) stones; the first is \(answer[0] + 1).",
                      "Trace \(listText(answer))."))

    case .cycle:
        let base = rng.int(states)
        let rowStep = 1 + rng.int(states - 1)
        let colStep = rng.int(states)
        let target = grid(rows, cols) { (r, cc) in (base + r * rowStep + cc * colStep) % states }
        return cyc(title, "Each stone rests in one of \(states) quiet positions.", rows, cols, states,
                   { (r, cc) in (base + r * rowStep + cc * colStep) % states },
                   hs("Every stone has \(states) resting positions.",
                      "Rows advance by \(rowStep); columns advance by \(colStep).",
                      "Target rows: \(patternText(target, cols))."))

    case .path:
        let wanted = min(5 + (s % 6), total)
        let route = walkPath(rows: rows, cols: cols, length: wanted, seed: rng.next())
        return pathStage(title, "Follow the \(flavor) from the first stone to the last.", rows, cols, route,
                         hs("Neighbours only; there are no diagonal steps.",
                            "The route has \(route.count) stones and begins at \(route[0] + 1).",
                            "Route: \(listText(route))."))

    case .phase:
        let taps = 3 + (s % 5)
        let target = phaseSolution(rows: rows, cols: cols, states: states, taps: taps, seed: rng.next())
        return phase(title, "A touch turns this stone and the ones right and below it.", rows, cols, states,
                     { (r, cc) in target[r * cols + cc] },
                     hs("A touch also turns the right and lower neighbours.",
                        "Work backwards from the final pattern, one tap at a time.",
                        "Final pattern rows: \(patternText(target, cols))."))

    case .memory:
        let count = min(4 + (s % 5), total)
        let answer = distinctSequence(rows: rows, cols: cols, count: count, seed: rng.next())
        let revealTime = 1.25 + Double(s % 5) * 0.12
        return memory(title, "The \(flavor) flashes a short order. Hold it, then repeat it.", rows, cols, answer,
                      hs("Watch the reveal before touching anything.",
                         "It begins at stone \(answer[0] + 1) and uses \(count) steps.",
                         "Order: \(listText(answer))."), revealTime)

    case .synthesis:
        let count = min(7 + (s % 6), total)
        let answer = distinctSequence(rows: rows, cols: cols, count: count, seed: rng.next())
        return synth(title, "Earlier echoes gather at the \(flavor) into one long key.", rows, cols, answer,
                     hs("The long key uses every kind of echo you have learned.",
                        "It touches \(count) stones; the first is \(answer[0] + 1).",
                        "Trace \(listText(answer))."))
    }
}

enum CampaignData {
    static let stagesPerChapter = 60
    static let totalPuzzles = 300

    static let chapterTitles = [
        "Awakening & Rooted Echoes",
        "Shifting Tides & Harmonic Stones",
        "Mirror of Twilight & Astral Glyphs",
        "Fractured Canopy & Temporal Loom",
        "The Final Sanctuary & Grand Synthesis"
    ]

    static let credits1 = "All rights reserved by Nasser"
    static let credits2 = "Designed & developed by Nasser"
    static let notice = "All puzzles, layouts, silhouettes, emblems, names and UI are original works by Nasser. No assets or exact designs from existing games are copied or reused."

    private static let authoredChapters: [[PuzzleStage]] = [
        // Chapter 1 — hand-authored opening six
        [
            seq("The First Echo", "Four roots answer in the order the light touches them.", 3, 3,
                [0, 1, 5, 8],
                hs("Begin where the morning enters.", "Read the upper-left root, then follow the glow downward.", "Trace 1, 2, 6, 9.")),
            cyc("Mirror Angle", "Turn each mirror until the beam rests on its quiet mark.", 3, 3, 3,
                { (r, c) in (r + c) % 3 },
                hs("Every mirror has three rests, not four.", "The mark number rises diagonally from the top-left.", "Target pattern is 0-1-2 / 1-2-0 / 2-0-1.")),
            pathStage("Root Thread", "Connect the seed to the deep root without crossing empty soil.", 4, 4,
                [0, 1, 2, 6, 10, 11, 15],
                hs("Stay on neighbouring stones.", "Travel right twice, then descend twice, then right, then descend.", "Route: 1, 2, 3, 7, 11, 12, 16.")),
            seq("Layered Gate", "The gate opens to the colors remembered by three old rings.", 3, 4,
                [2, 6, 7, 11, 10],
                hs("The gate reads from the top ring outward.", "Two upper echoes, then two lower, then one returning.", "Trace 3, 7, 8, 12, 11.")),
            cyc("Rooted Lock", "Four layers of bark hold four different counts.", 4, 4, 4,
                { (r, c) in (r * 2 + c) % 4 },
                hs("A layer's count depends on its row.", "Double the row, add the column, then wrap at four.", "Target rows: 0123 / 2301 / 0123 / 2301.")),
            synth("Awakening Gate", "Echo, mirror and root must agree before the first door remembers you.", 4, 4,
                [0, 5, 10, 15, 11, 7, 2],
                hs("One long diagonal, then a shorter return.", "Down the diagonal, back up the neighbour diagonal.", "Trace 1, 6, 11, 16, 12, 8, 3."))
        ],
        // Chapter 2 — hand-authored opening six
        [
            memory("Tidal Recall", "The tide flashes a melody. Hold it, then ring the stones again.", 3, 3,
                [4, 0, 8, 2],
                hs("Watch the centre first.", "Centre, top-left, bottom-right, top-right.", "Order: 5, 1, 9, 3."), 1.7),
            cyc("Water Locks", "Each sluice rests in one of four positions.", 3, 3, 4,
                { (r, c) in (r + c * 2) % 4 },
                hs("Columns matter more than rows here.", "Double the column, add the row, then wrap at four.", "Target rows: 0242 / 1313 / 2420.")),
            pathStage("Current Thread", "Guide the current from the spring to the basin.", 4, 4,
                [0, 4, 5, 9, 13, 14, 15],
                hs("The water prefers shadows on the left first.", "Down, right, down, down, right, right.", "Route: 1, 5, 6, 10, 14, 15, 16.")),
            phase("Harmonic Stones", "Touching a stone also turns the stones linked beside and below it.", 3, 3, 3,
                { (r, c) in (r * 2 + c + 1) % 3 },
                hs("A tap is never solitary.", "Each tap advances its own stone, the one to its right and the one below.", "Final pattern rows: 120 / 012 / 201.")),
            seq("Long Resonance", "Six stones must answer in the order the tide whispers.", 4, 4,
                [3, 7, 6, 10, 14, 15],
                hs("Start at the right edge of the first row.", "Right edge, down, left, down-right, down, right.", "Trace 4, 8, 7, 11, 15, 16.")),
            synth("Shifting Sanctum", "Recall, current and harmony combine in one long tide.", 4, 4,
                [1, 2, 6, 5, 9, 13, 14, 10, 11],
                hs("The tide walks a small square, then descends.", "Right, right, down-left, then down twice and climb.", "Trace 2, 3, 7, 6, 10, 14, 15, 11, 12."))
        ],
        // Chapter 3 — hand-authored opening six
        [
            seq("Twilight Marks", "Read the emblems from the darkest corner toward the light.", 3, 3,
                [8, 4, 0, 1, 5],
                hs("Twilight begins low and right.", "Bottom-right, centre, top-left, then down one and right one.", "Trace 9, 5, 1, 2, 6.")),
            cyc("Astral Dial", "Four glyph positions hold a repeating but shifted answer.", 3, 3, 4,
                { (r, c) in (r * 3 + c + 2) % 4 },
                hs("The dial shifts by three each row.", "Triple the row, add the column, add two, then wrap.", "Target rows: 230 / 123 / 012.")),
            pathStage("Shadow Seam", "Walk only where twilight touches the seam.", 4, 4,
                [3, 2, 1, 5, 9, 10, 14, 15],
                hs("Begin on the right of the top row.", "Go left twice, drop once, drop twice, then right, drop, right.", "Route: 4, 3, 2, 6, 10, 11, 15, 16.")),
            phase("Mirror Lattice", "Each alignment turns the stone and its right and lower neighbours.", 4, 4, 4,
                { (r, c) in (r + c) % 4 },
                hs("Light travels right and down from every touch.", "A tap advances this node, its right neighbour and its lower neighbour.", "Final pattern rows: 0123 / 1230 / 2301 / 3012.")),
            memory("Glyph Recall", "Twilight shows a short constellation. Remember its order.", 3, 4,
                [2, 7, 4, 9, 10],
                hs("The constellation starts in the top row.", "Third, eighth, fifth, tenth, eleventh.", "Order: 3, 8, 5, 10, 11."), 1.6),
            synth("Twilight Lock", "Mark, dial, seam and recall become one long key.", 4, 4,
                [15, 11, 7, 6, 2, 1, 5, 9, 13, 14, 10],
                hs("The key rises, crosses, then returns.", "Start bottom-right, climb, cross left, then descend and finish inward.", "Trace 16, 12, 8, 7, 3, 2, 6, 10, 14, 15, 11."))
        ],
        // Chapter 4 — hand-authored opening six
        [
            phase("Cyclic Seed", "Every turn changes this stone, the one beside it and the one below it.", 3, 3, 4,
                { (r, c) in (r + c * 3) % 4 },
                hs("Look for the smallest cycle first.", "Columns advance three steps; rows advance one.", "Final pattern rows: 0321 / 1032 / 2103.")),
            pathStage("Fractured Branch", "Cross the break by stepping only to neighbouring limbs.", 4, 4,
                [0, 1, 5, 9, 8, 12, 13, 14, 15],
                hs("A short detour returns left before the final climb.", "Right, down twice, left, down, then right to the end.", "Route: 1, 2, 6, 10, 9, 13, 14, 15, 16.")),
            cyc("Five Seasons", "The loom holds five phases, not four.", 4, 4, 5,
                { (r, c) in (r * 3 + c) % 5 },
                hs("There are five resting places.", "Triple the row, then count across.", "Target rows: 0123 / 3401 / 1234 / 4012.")),
            seq("Loom Thread", "The thread crosses the loom in seven patient moves.", 4, 4,
                [0, 4, 5, 9, 10, 14, 15],
                hs("The thread begins at the first stone.", "Down, right, down, right, down, right.", "Trace 1, 5, 6, 10, 11, 15, 16.")),
            phase("Temporal Grid", "Three phases repeat; touching one stone nudges its neighbours.", 4, 4, 3,
                { (r, c) in (r * 2 + c) % 3 },
                hs("Rows advance twice as fast as columns.", "A tap also advances right and down neighbours.", "Final pattern rows: 0120 / 2012 / 1201 / 0120.")),
            synth("Canopy Loom", "The whole canopy answers only to a long, woven route.", 5, 5,
                [0, 1, 2, 7, 12, 11, 16, 17, 18, 23, 24],
                hs("The weave crosses itself once.", "Across the top, down the middle, left, down, then across the base.", "Trace 1, 2, 3, 8, 13, 12, 17, 18, 19, 24, 25."))
        ],
        // Chapter 5 — hand-authored opening six
        [
            seq("First Light", "The sanctuary repeats the oldest echo before it will open.", 4, 4,
                [3, 2, 1, 0, 4, 8, 12],
                hs("The oldest echo walks left.", "Across the top row, then down the left column.", "Trace 4, 3, 2, 1, 5, 9, 13.")),
            cyc("Sanctum Dials", "Four dials hold the four earlier seasons in shifted order.", 4, 4, 4,
                { (r, c) in (r + c * 3) % 4 },
                hs("Columns move three places at a time.", "Add three per column, then add the row.", "Target rows: 0321 / 1032 / 2103 / 3210.")),
            memory("Constellation", "Six stars appear briefly above the final gate.", 4, 4,
                [5, 10, 6, 9, 14, 11],
                hs("The constellation starts near the middle.", "Sixth, eleventh, seventh, tenth, fifteenth, twelfth.", "Order: 6, 11, 7, 10, 15, 12."), 1.8),
            pathStage("Final Rootway", "Every earlier path meets here. Follow the living network.", 5, 5,
                [0, 1, 2, 3, 8, 13, 18, 19, 20, 21, 22, 23, 24],
                hs("The route circles the canopy once.", "Across the top, down the right side, then across the bottom.", "Route: 1, 2, 3, 4, 9, 14, 19, 20, 21, 22, 23, 24, 25.")),
            phase("Temporal Heart", "The last heart turns itself, its right neighbour and its lower neighbour.", 4, 4, 4,
                { (r, c) in (r + c) % 4 },
                hs("The heart uses four phases.", "Each touch advances right and down as well as the centre.", "Final pattern rows: 0123 / 1230 / 2301 / 3012.")),
            synth("Grand Synthesis", "Echo, tide, glyph, loom and memory become one final key.", 5, 5,
                [0, 6, 12, 18, 24, 19, 14, 9, 4, 3, 2, 7, 8, 13, 17, 22, 23],
                hs("The final key is a spiral with one short return.", "Down the diagonal, climb the next diagonal, then cross the base.", "Trace 1, 7, 13, 19, 25, 20, 15, 10, 5, 4, 3, 8, 9, 14, 18, 23, 24."))
        ]
    ]

    static let chapters: [[PuzzleStage]] = authoredChapters.enumerated().map { chapter, first in
        first + (6..<stagesPerChapter).map { stage in
            generatedStage(chapter: chapter, stage: stage)
        }
    }
}
