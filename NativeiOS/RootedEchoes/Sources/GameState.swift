import Foundation
import SwiftUI

struct SettingsData: Codable {
    var music: Double = 0.55
    var sfx: Double = 0.80
    var ambience: Double = 0.45
    var hintMode: Bool = true
    var muted: Bool = false
}

struct Profile: Codable {
    var lastChapter: Int = 0
    var lastStage: Int = 0
    var completedAll: Bool = false
    var chapterCompleted: [Bool] = [Bool](repeating: false, count: 5)
    var stageCompleted: [Bool] = [Bool](repeating: false, count: CampaignData.totalPuzzles)
    var stageStates: [String] = [String](repeating: "", count: CampaignData.totalPuzzles)
    var hintLevels: [Int] = [Int](repeating: 0, count: CampaignData.totalPuzzles)
    var moves: Int = 0
    var hintCount: Int = 0
    var settings: SettingsData = SettingsData()

    mutating func normalize() {
        if chapterCompleted.count != 5 { chapterCompleted = [Bool](repeating: false, count: 5) }
        if stageCompleted.count != CampaignData.totalPuzzles { stageCompleted = [Bool](repeating: false, count: CampaignData.totalPuzzles) }
        if stageStates.count != CampaignData.totalPuzzles { stageStates = [String](repeating: "", count: CampaignData.totalPuzzles) }
        if hintLevels.count != CampaignData.totalPuzzles { hintLevels = [Int](repeating: 0, count: CampaignData.totalPuzzles) }
        lastChapter = min(max(lastChapter, 0), 4)
        lastStage = min(max(lastStage, 0), CampaignData.stagesPerChapter - 1)
    }
}

enum AppScreen: String {
    case title, main, chapters, settings, credits, puzzle
}

enum OverlayKind: Identifiable {
    case pause
    case stage(Int)
    case chapter(Int)
    case finale

    var id: String {
        switch self {
        case .pause: return "pause"
        case .stage(let s): return "stage-\(s)"
        case .chapter(let c): return "chapter-\(c)"
        case .finale: return "finale"
        }
    }
}

struct RuntimeState {
    var progress: Int = 0
    var states: [Int] = []
    var path: [Int] = []
    var reveal: Bool = false
    var solved: Bool = false
}

final class GameState: ObservableObject {
    private let saveKey = "RootedEchoes.Profile.v4"

    @Published var screen: AppScreen = .title
    @Published var chapter: Int = 0
    @Published var stage: Int = 0
    @Published var runtime = RuntimeState()
    @Published var overlay: OverlayKind?
    @Published var hintText: String = ""
    @Published var showHintPanel: Bool = false
    @Published var toast: String = ""
    @Published var profile: Profile = Profile()

    init() {
        load()
    }

    private func index(_ c: Int, _ s: Int) -> Int { c * CampaignData.stagesPerChapter + s }

    var currentStage: PuzzleStage {
        CampaignData.chapters[min(max(chapter, 0), 4)][min(max(stage, 0), CampaignData.stagesPerChapter - 1)]
    }

    var paletteIndex: Int { chapter }

    var progressLabel: String {
        "\(profile.stageCompleted.filter { $0 }.count) / \(CampaignData.totalPuzzles) puzzles"
    }

    func hasJourney() -> Bool {
        profile.completedAll || profile.moves > 0 || profile.stageStates.first(where: { !$0.isEmpty }) != nil
    }

    private func load() {
        if let data = UserDefaults.standard.data(forKey: saveKey),
           let decoded = try? JSONDecoder().decode(Profile.self, from: data) {
            profile = decoded
        }
        profile.normalize()
    }

    func save() {
        profile.normalize()
        if let data = try? JSONEncoder().encode(profile) {
            UserDefaults.standard.set(data, forKey: saveKey)
        }
    }

    func go(_ screen: AppScreen) {
        withAnimation(.easeInOut(duration: 0.32)) { self.screen = screen }
    }

    func newJourney() {
        profile = Profile()
        chapter = 0
        stage = 0
        save()
        go(.main)
    }

    func continueJourney() {
        startStage(profile.lastChapter, profile.lastStage)
    }

    func isChapterUnlocked(_ c: Int) -> Bool {
        c == 0 || profile.chapterCompleted[c - 1]
    }

    func startChapter(_ c: Int) {
        guard isChapterUnlocked(c) else { return }
        startStage(c, 0)
    }

    func startStage(_ c: Int, _ s: Int) {
        guard isChapterUnlocked(c) else { return }
        chapter = c
        stage = s
        profile.lastChapter = c
        profile.lastStage = s

        let count = currentStage.rows * currentStage.cols
        runtime = RuntimeState(states: [Int](repeating: 0, count: count))
        loadRuntimeState()
        if currentStage.mode == .memory && currentSavedState.isEmpty { revealSequence() }
        save()
        showHintPanel = false
        overlay = nil
        go(.puzzle)
    }

    private var currentSavedState: String {
        profile.stageStates[index(chapter, stage)]
    }

    private func loadRuntimeState() {
        let raw = currentSavedState
        guard !raw.isEmpty else { return }
        let parts = raw.split(separator: ":", maxSplits: 1, omittingEmptySubsequences: false)
        guard parts.count == 2 else { return }
        let payload = String(parts[1])

        if parts[0] == "p" {
            if payload.contains(",") {
                runtime.path = payload.split(separator: ",").compactMap { Int($0) }
            } else {
                runtime.progress = Int(payload) ?? 0
            }
        } else if parts[0] == "s" {
            let parsed = payload.split(separator: ",").compactMap { Int($0) }
            for i in 0..<runtime.states.count where i < parsed.count {
                runtime.states[i] = min(max(parsed[i], 0), currentStage.stateCount - 1)
            }
        }
    }

    private func saveRuntimeState() {
        let raw: String
        switch currentStage.mode {
        case .cycle, .phase:
            raw = "s:" + runtime.states.map { String($0) }.joined(separator: ",")
        case .path:
            raw = "p:" + runtime.path.map { String($0) }.joined(separator: ",")
        default:
            raw = "p:" + String(runtime.progress)
        }
        profile.stageStates[index(chapter, stage)] = raw
        profile.moves += 1
        save()
    }

    func tapNode(_ i: Int) {
        guard !runtime.solved else { return }
        let puzzle = currentStage

        switch puzzle.mode {
        case .sequence, .memory, .synthesis:
            guard runtime.progress < puzzle.solution.count else { return }
            if i == puzzle.solution[runtime.progress] {
                runtime.progress += 1
                saveRuntimeState()
                if runtime.progress >= puzzle.solution.count { solve() }
            } else {
                runtime.progress = 0
                saveRuntimeState()
                flash("The echo fades. Try the clue again.")
            }

        case .cycle:
            runtime.states[i] = (runtime.states[i] + 1) % puzzle.stateCount
            saveRuntimeState()
            checkCycle()

        case .phase:
            let row = i / puzzle.cols
            let col = i % puzzle.cols
            rotate(i, puzzle)
            if col + 1 < puzzle.cols { rotate(row * puzzle.cols + col + 1, puzzle) }
            if row + 1 < puzzle.rows { rotate((row + 1) * puzzle.cols + col, puzzle) }
            saveRuntimeState()
            checkCycle()

        case .path:
            guard runtime.path.count < puzzle.path.count else { return }
            if i == puzzle.path[runtime.path.count] {
                runtime.path.append(i)
                saveRuntimeState()
                if runtime.path.count >= puzzle.path.count { solve() }
            } else {
                runtime.path.removeAll()
                if !puzzle.path.isEmpty && i == puzzle.path[0] { runtime.path.append(i) }
                saveRuntimeState()
                if !runtime.path.contains(i) { flash("The route breaks. Begin again.") }
            }
        }
    }

    private func rotate(_ i: Int, _ puzzle: PuzzleStage) {
        runtime.states[i] = (runtime.states[i] + 1) % puzzle.stateCount
    }

    private func checkCycle() {
        let puzzle = currentStage
        guard puzzle.solution.count == runtime.states.count else { return }
        if runtime.states == puzzle.solution { solve() }
    }

    func resetPuzzle() {
        runtime = RuntimeState(states: [Int](repeating: 0, count: currentStage.rows * currentStage.cols))
        profile.stageStates[index(chapter, stage)] = ""
        profile.hintLevels[index(chapter, stage)] = 0
        showHintPanel = false
        save()
        if currentStage.mode == .memory { revealSequence() }
        flash("Puzzle reset.")
    }

    func revealSequence() {
        let puzzle = currentStage
        guard puzzle.mode == .memory else { return }
        runtime.reveal = true
        DispatchQueue.main.asyncAfter(deadline: .now() + puzzle.reveal) { [weak self] in
            self?.runtime.reveal = false
        }
    }

    func showHint() {
        guard !currentStage.hints.isEmpty else { return }
        if !profile.settings.hintMode {
            hintText = "Hint Mode is off. Enable it in Settings to receive gentle nudges."
        } else {
            let idx = index(chapter, stage)
            let level = min(profile.hintLevels[idx], 2)
            hintText = "Hint \(level + 1) of 3\n\n\(currentStage.hints[level])"
            profile.hintLevels[idx] = min(2, level + 1)
            profile.hintCount += 1
            save()
        }
        showHintPanel = true
    }

    func toggleMute() {
        profile.settings.muted.toggle()
        save()
    }

    func solve() {
        guard !runtime.solved else { return }
        runtime.solved = true
        completeStage()
    }

    private func completeStage() {
        let solvedChapter = chapter
        let solvedStage = stage
        profile.stageCompleted[index(solvedChapter, solvedStage)] = true
        let finished = solvedStage == CampaignData.stagesPerChapter - 1

        if finished {
            profile.chapterCompleted[solvedChapter] = true
            if solvedChapter < 4 {
                profile.lastChapter = solvedChapter + 1
                profile.lastStage = 0
            } else {
                profile.lastChapter = solvedChapter
                profile.lastStage = solvedStage
            }
        } else {
            stage += 1
            profile.lastChapter = solvedChapter
            profile.lastStage = stage
        }

        profile.completedAll = profile.chapterCompleted.allSatisfy { $0 }
        save()

        if finished && solvedChapter == 4 {
            overlay = .finale
        } else if finished {
            overlay = .chapter(solvedChapter)
        } else {
            overlay = .stage(solvedStage)
        }
    }

    func advanceAfterOverlay() {
        switch overlay {
        case .stage(_):
            overlay = nil
            startStage(chapter, stage)
        case .chapter(_):
            let next = min(chapter + 1, 4)
            overlay = nil
            startChapter(next)
        case .finale:
            overlay = nil
            go(.main)
        case .pause:
            overlay = nil
        case .none:
            break
        }
    }

    func flash(_ message: String) {
        toast = message
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.6) { [weak self] in
            if self?.toast == message { self?.toast = "" }
        }
    }

    func nodeLabel(_ i: Int) -> String {
        let puzzle = currentStage
        switch puzzle.mode {
        case .cycle, .phase:
            return String(i < runtime.states.count ? runtime.states[i] : 0)
        case .path:
            if let order = runtime.path.firstIndex(of: i) { return String(order + 1) }
            return "·"
        case .memory:
            if runtime.reveal {
                if let order = puzzle.solution.firstIndex(of: i) { return String(order + 1) }
                return "·"
            }
            return i < runtime.progress ? "*" : String(i + 1)
        default:
            return i < runtime.progress ? "*" : String(i + 1)
        }
    }

    func statusText() -> String {
        let puzzle = currentStage
        if runtime.solved { return "The echo settles…" }
        switch puzzle.mode {
        case .cycle, .phase:
            let aligned = zip(runtime.states, puzzle.solution).filter { $0 == $1 }.count
            return "Aligned \(aligned) / \(runtime.states.count)   ·   Progress saves automatically"
        case .path:
            return "Route \(runtime.path.count) / \(puzzle.path.count)   ·   Progress saves automatically"
        default:
            return "Echoes \(runtime.progress) / \(puzzle.solution.count)   ·   Progress saves automatically"
        }
    }
}

