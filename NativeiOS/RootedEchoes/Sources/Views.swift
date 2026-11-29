import SwiftUI
import UIKit

private let ink = Color(red: 0.035, green: 0.048, blue: 0.058)
private let paper = Color(red: 0.88, green: 0.91, blue: 0.87)
private let mutedPaper = Color(red: 0.66, green: 0.72, blue: 0.69)
private let gold = Color(red: 0.86, green: 0.72, blue: 0.42)

private func chapterColor(_ i: Int) -> Color {
    switch i {
    case 0: return Color(red: 0.16, green: 0.34, blue: 0.29)
    case 1: return Color(red: 0.13, green: 0.26, blue: 0.42)
    case 2: return Color(red: 0.34, green: 0.19, blue: 0.42)
    case 3: return Color(red: 0.42, green: 0.24, blue: 0.15)
    default: return Color(red: 0.14, green: 0.38, blue: 0.36)
    }
}

// MARK: - App root

struct ContentView: View {
    @StateObject private var game = GameState()

    var body: some View {
        ZStack {
            BackgroundView(chapter: game.paletteIndex)

            Group {
                switch game.screen {
                case .title: TitleView(game: game)
                case .main: MainMenuView(game: game)
                case .chapters: ChaptersView(game: game)
                case .settings: SettingsView(game: game)
                case .credits: CreditsView(game: game)
                case .puzzle: PuzzleView(game: game)
                }
            }
            .animation(.easeInOut(duration: 0.35), value: game.screen)

            if let overlay = game.overlay {
                OverlayView(kind: overlay, game: game)
                    .transition(.opacity)
            }

            if game.showHintPanel {
                HintPanelView(game: game)
                    .transition(.scale(scale: 0.94).combined(with: .opacity))
            }

            if !game.toast.isEmpty {
                VStack {
                    Spacer()
                    Text(game.toast)
                        .font(.footnote)
                        .foregroundColor(.black)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 10)
                        .background(Capsule().fill(mutedPaper.opacity(0.9)))
                        .padding(.bottom, 26)
                }
                .transition(.opacity)
            }
        }
        .statusBar(hidden: true)
    }
}

// MARK: - Background

struct BackgroundView: View {
    let chapter: Int

    var body: some View {
        ZStack {
            LinearGradient(
                colors: [chapterColor(chapter).opacity(0.55), ink, Color.black],
                startPoint: .top,
                endPoint: .bottom
            )
            .ignoresSafeArea()

            AmbientMotesView(tint: chapterColor(chapter))

            VStack {
                Spacer()
                LinearGradient(colors: [Color.clear, ink.opacity(0.75)], startPoint: .top, endPoint: .bottom)
                    .frame(height: 240)
            }
            .ignoresSafeArea()
        }
    }
}

struct AmbientMotesView: View {
    let tint: Color

    var body: some View {
        TimelineView(.animation) { context in
            let t = context.date.timeIntervalSinceReferenceDate
            GeometryReader { geo in
                ZStack {
                    ForEach(0..<22, id: \.self) { i in
                        let phase = Double(i) * 1.618
                        let x = geo.size.width / 2 + CGFloat(sin(t * 0.22 + phase) * cos(phase)) * geo.size.width * 0.42
                        let span = geo.size.height + 80
                        let raw = t * (7 + Double(i % 5) * 2) + phase * 31
                        let y = geo.size.height / 2 - CGFloat(raw.truncatingRemainder(dividingBy: Double(span))) + 40
                        let size: CGFloat = CGFloat(6 + i % 5 * 3)
                        Circle()
                            .fill(tint.opacity(0.22 + 0.12 * sin(t + phase)))
                            .frame(width: size, height: size)
                            .position(x: x, y: y)
                    }
                }
            }
        }
        .ignoresSafeArea()
        .allowsHitTesting(false)
    }
}

// MARK: - Title

struct TitleView: View {
    @ObservedObject var game: GameState

    var body: some View {
        VStack(spacing: 18) {
            Spacer()
            Text("ROOTED ECHOES")
                .font(.system(size: 42, weight: .bold, design: .serif))
                .minimumScaleFactor(0.6)
                .foregroundColor(paper)
                .multilineTextAlignment(.center)

            Text("a quiet puzzle dream")
                .font(.title3.weight(.light))
                .foregroundColor(gold)

            Text("© Nasser")
                .font(.footnote)
                .foregroundColor(mutedPaper)

            Spacer()

            MenuButton(title: "Touch to begin", color: gold.opacity(0.88)) {
                game.go(.main)
            }
            .padding(.bottom, 34)
        }
        .padding(.horizontal, 32)
        .onAppear {
            DispatchQueue.main.asyncAfter(deadline: .now() + 2.8) { [weak game] in
                guard let game = game, game.screen == .title else { return }
                game.go(.main)
            }
        }
    }
}

// MARK: - Main menu

struct MainMenuView: View {
    @ObservedObject var game: GameState

    var body: some View {
        VStack(spacing: 14) {
            Spacer(minLength: 20)

            VStack(spacing: 6) {
                Text("ROOTED ECHOES")
                    .font(.system(size: 38, weight: .bold, design: .serif))
                    .foregroundColor(paper)
                Text("A PUZZLE DREAM")
                    .font(.subheadline)
                    .foregroundColor(gold)
                Text("© Nasser")
                    .font(.caption)
                    .foregroundColor(mutedPaper)
            }

            Spacer(minLength: 10)

            MenuButton(title: "Continue Journey", color: gold.opacity(0.9), enabled: game.hasJourney()) {
                game.continueJourney()
            }
            MenuButton(title: "New Journey", color: Color(red: 0.24, green: 0.38, blue: 0.34)) {
                game.newJourney()
            }
            MenuButton(title: "Chapters  1 - 5", color: Color(red: 0.20, green: 0.29, blue: 0.34)) {
                game.go(.chapters)
            }
            MenuButton(title: "Settings", color: Color(red: 0.22, green: 0.24, blue: 0.30)) {
                game.go(.settings)
            }
            MenuButton(title: "Credits  (© Nasser)", color: Color(red: 0.30, green: 0.24, blue: 0.28)) {
                game.go(.credits)
            }

            Spacer(minLength: 6)

            Text("Saved journey: \(game.progressLabel)")
                .font(.footnote)
                .foregroundColor(mutedPaper)

            Text(CampaignData.credits1)
                .font(.caption2)
                .foregroundColor(mutedPaper.opacity(0.8))
                .padding(.bottom, 12)
        }
        .padding(.horizontal, 34)
    }
}

struct MenuButton: View {
    let title: String
    let color: Color
    var enabled: Bool = true
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.headline)
                .foregroundColor(enabled ? ink : mutedPaper)
                .frame(maxWidth: .infinity, minHeight: 54)
                .background(RoundedRectangle(cornerRadius: 16).fill(color.opacity(enabled ? 1 : 0.45)))
                .overlay(RoundedRectangle(cornerRadius: 16).stroke(paper.opacity(0.08), lineWidth: 1))
        }
        .buttonStyle(.plain)
        .disabled(!enabled)
        .simultaneousGesture(TapGesture().onEnded { _ in UIImpactFeedbackGenerator(style: .light).impactOccurred() })
    }
}

// MARK: - Chapters

struct ChaptersView: View {
    @ObservedObject var game: GameState

    var body: some View {
        VStack(spacing: 16) {
            Text("CHAPTERS")
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundColor(gold)
                .padding(.top, 28)

            ScrollView {
                VStack(spacing: 14) {
                    ForEach(0..<5, id: \.self) { c in
                        let unlocked = game.isChapterUnlocked(c)
                        let count = CampaignData.stagesPerChapter
                        let done = (0..<count).filter { game.profile.stageCompleted[c * count + $0] }.count
                        MenuButton(title: "0\(c + 1)  \(CampaignData.chapterTitles[c])\n\(unlocked ? (done == count ? "Complete" : "\(done) / \(count)") : "Locked")",
                                   color: chapterColor(c), enabled: unlocked) {
                            game.startChapter(c)
                        }
                    }
                }
                .padding(.horizontal, 28)
            }

            MenuButton(title: "Back", color: Color(red: 0.28, green: 0.38, blue: 0.35)) {
                game.go(.main)
            }
            .padding(.horizontal, 40)
            .padding(.bottom, 24)
        }
    }
}

// MARK: - Settings

struct SettingsView: View {
    @ObservedObject var game: GameState

    var body: some View {
        VStack(spacing: 22) {
            Text("SETTINGS")
                .font(.system(size: 30, weight: .bold, design: .serif))
                .foregroundColor(gold)
                .padding(.top, 30)

            VStack(spacing: 24) {
                SettingSlider(title: "Music", value: Binding(
                    get: { game.profile.settings.music },
                    set: { game.profile.settings.music = $0; game.save() }
                ), color: gold)

                SettingSlider(title: "SFX", value: Binding(
                    get: { game.profile.settings.sfx },
                    set: { game.profile.settings.sfx = $0; game.save() }
                ), color: Color(red: 0.55, green: 0.74, blue: 0.68))

                SettingSlider(title: "Ambience", value: Binding(
                    get: { game.profile.settings.ambience },
                    set: { game.profile.settings.ambience = $0; game.save() }
                ), color: Color(red: 0.52, green: 0.62, blue: 0.82))

                Toggle("Hint Mode", isOn: Binding(
                    get: { game.profile.settings.hintMode },
                    set: { game.profile.settings.hintMode = $0; game.save() }
                ))
                .foregroundColor(paper)
                .tint(gold)
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 24).fill(ink.opacity(0.82)))
            .padding(.horizontal, 28)

            Spacer()

            MenuButton(title: "Back", color: Color(red: 0.28, green: 0.38, blue: 0.35)) {
                game.go(.main)
            }
            .padding(.horizontal, 50)
            .padding(.bottom, 28)
        }
    }
}

struct SettingSlider: View {
    let title: String
    @Binding var value: Double
    let color: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text(title).foregroundColor(paper)
                Spacer()
                Text("\(Int(value * 100))").foregroundColor(mutedPaper).font(.caption)
            }
            Slider(value: $value).tint(color)
        }
    }
}

// MARK: - Credits

struct CreditsView: View {
    @ObservedObject var game: GameState

    var body: some View {
        VStack(spacing: 18) {
            Text("CREDITS")
                .font(.system(size: 32, weight: .bold, design: .serif))
                .foregroundColor(gold)
                .padding(.top, 30)

            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("Developer: Nasser\nCreator: Nasser\nDesigner: Nasser")
                        .foregroundColor(paper)
                    Divider().background(mutedPaper.opacity(0.3))
                    Text(CampaignData.credits1 + "\n" + CampaignData.credits2)
                        .foregroundColor(gold)
                    Divider().background(mutedPaper.opacity(0.3))
                    Text("ORIGINALITY NOTICE\n" + CampaignData.notice)
                        .font(.footnote)
                        .foregroundColor(mutedPaper)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(24)
                .background(RoundedRectangle(cornerRadius: 22).fill(ink.opacity(0.85)))
                .padding(.horizontal, 26)
            }

            MenuButton(title: "Back", color: Color(red: 0.28, green: 0.38, blue: 0.35)) {
                game.go(.main)
            }
            .padding(.horizontal, 50)
            .padding(.bottom, 28)
        }
    }
}

// MARK: - Puzzle

struct PuzzleView: View {
    @ObservedObject var game: GameState

    private var puzzle: PuzzleStage { game.currentStage }

    var body: some View {
        VStack(spacing: 10) {
            HUDView(game: game)

            VStack(alignment: .leading, spacing: 4) {
                Text("Puzzle \(game.stage + 1) / \(CampaignData.stagesPerChapter)  ·  \(puzzle.title)")
                    .font(.headline)
                    .foregroundColor(gold)
                Text(puzzle.clue)
                    .font(.subheadline)
                    .foregroundColor(paper)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.horizontal, 26)

            GeometryReader { geo in
                let available = min(geo.size.width - 48, geo.size.height - 24)
                let cell = min(available / CGFloat(puzzle.cols), 130)
                LazyVGrid(
                    columns: Array(repeating: GridItem(.fixed(cell), spacing: 10), count: puzzle.cols),
                    spacing: 10
                ) {
                    ForEach(0..<(puzzle.rows * puzzle.cols), id: \.self) { i in
                        NodeView(index: i, game: game, size: cell)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .center)
            }
            .padding(.horizontal, 24)

            Text(game.statusText())
                .font(.footnote)
                .foregroundColor(mutedPaper)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 30)
                .padding(.bottom, 18)
        }
    }
}

struct HUDView: View {
    @ObservedObject var game: GameState

    var body: some View {
        HStack {
            HUDButton(symbol: "II") { game.overlay = .pause }
            Spacer()
            HUDButton(symbol: "M") { game.toggleMute() }
            HUDButton(symbol: "R") { game.resetPuzzle() }
            HUDButton(symbol: "?") { game.showHint() }
        }
        .padding(.horizontal, 26)
        .padding(.top, 12)
    }
}

struct HUDButton: View {
    let symbol: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(symbol)
                .font(.headline)
                .foregroundColor(paper)
                .frame(width: 46, height: 46)
                .background(Circle().fill(ink.opacity(0.82)))
                .overlay(Circle().stroke(gold.opacity(0.35), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}

struct NodeView: View {
    let index: Int
    @ObservedObject var game: GameState
    let size: CGFloat

    private var puzzle: PuzzleStage { game.currentStage }

    private var isActive: Bool {
        switch puzzle.mode {
        case .cycle, .phase:
            return false
        case .path:
            return game.runtime.path.contains(index)
        case .memory:
            if game.runtime.reveal { return puzzle.solution.contains(index) }
            return index < game.runtime.progress
        default:
            return index < game.runtime.progress
        }
    }

    private var color: Color {
        let base = chapterColor(game.chapter)
        switch puzzle.mode {
        case .cycle, .phase:
            let state = game.runtime.states[index]
            return base.opacity(0.35 + Double(state) / Double(puzzle.stateCount) * 0.55)
        case .path:
            return game.runtime.path.contains(index) ? gold : base.opacity(0.38)
        case .memory:
            return game.runtime.reveal
                ? (puzzle.solution.contains(index) ? gold : base.opacity(0.3))
                : (index < game.runtime.progress ? gold : base.opacity(0.45))
        default:
            return index < game.runtime.progress ? gold : base.opacity(0.5)
        }
    }

    var body: some View {
        Button { game.tapNode(index) } label: {
            ZStack {
                Group {
                    if puzzle.mode == .path {
                        LeafShape().fill(color)
                    } else if puzzle.mode == .cycle || puzzle.mode == .phase {
                        if index % 2 == 0 { Circle().fill(color) } else { DiamondShape().fill(color) }
                    } else {
                        RoundedRectangle(cornerRadius: 14).fill(color)
                    }
                }
                .overlay(
                    Group {
                        if puzzle.mode == .cycle || puzzle.mode == .phase {
                            if index % 2 == 0 { Circle().stroke(paper.opacity(0.12), lineWidth: 1) }
                            else { DiamondShape().stroke(paper.opacity(0.12), lineWidth: 1) }
                        }
                    }
                )

                Text(game.nodeLabel(index))
                    .font(.system(size: 22, weight: .semibold, design: .rounded))
                    .minimumScaleFactor(0.6)
                    .foregroundColor(isActive ? ink : paper)
            }
            .frame(width: size, height: size)
        }
        .buttonStyle(.plain)
        .disabled(game.runtime.solved)
        .simultaneousGesture(TapGesture().onEnded { _ in UIImpactFeedbackGenerator(style: .light).impactOccurred() })
    }
}

struct LeafShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addCurve(to: CGPoint(x: rect.maxX, y: rect.midY),
                   control1: CGPoint(x: rect.maxX, y: rect.minY + rect.height * 0.22),
                   control2: CGPoint(x: rect.maxX, y: rect.midY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.maxY),
                   control1: CGPoint(x: rect.maxX, y: rect.maxY - rect.height * 0.22),
                   control2: CGPoint(x: rect.midX, y: rect.maxY))
        p.addCurve(to: CGPoint(x: rect.minX, y: rect.midY),
                   control1: CGPoint(x: rect.minX, y: rect.maxY),
                   control2: CGPoint(x: rect.minX, y: rect.midY))
        p.addCurve(to: CGPoint(x: rect.midX, y: rect.minY),
                   control1: CGPoint(x: rect.minX, y: rect.minY + rect.height * 0.22),
                   control2: CGPoint(x: rect.midX, y: rect.minY))
        return p
    }
}

struct DiamondShape: Shape {
    func path(in rect: CGRect) -> Path {
        var p = Path()
        p.move(to: CGPoint(x: rect.midX, y: rect.minY))
        p.addLine(to: CGPoint(x: rect.maxX, y: rect.midY))
        p.addLine(to: CGPoint(x: rect.midX, y: rect.maxY))
        p.addLine(to: CGPoint(x: rect.minX, y: rect.midY))
        p.closeSubpath()
        return p
    }
}

// MARK: - Overlays

struct OverlayView: View {
    let kind: OverlayKind
    @ObservedObject var game: GameState

    private var title: String {
        switch kind {
        case .pause: return "PAUSED"
        case .stage(_): return "ECHO SETTLED"
        case .chapter(let c): return "CHAPTER \(c + 1) COMPLETE"
        case .finale: return "GRAND SYNTHESIS"
        }
    }

    private var bodyText: String {
        switch kind {
        case .pause:
            return "Your journey is saved automatically.\n\n\(game.progressLabel)"
        case .stage(let s):
            return "Puzzle \(s + 1) solved. The path ahead is clearer.\n\n\(game.progressLabel)"
        case .chapter(let c):
            return "\(CampaignData.chapterTitles[c])\n\nThe sanctuary remembers your patience.\n\n\(game.progressLabel)"
        case .finale:
            return "All five echoes answer. The garden is awake.\n\nThank you for walking slowly.\n\n\(game.progressLabel)"
        }
    }

    private var nextLabel: String {
        switch kind {
        case .stage(_): return "Next Puzzle"
        case .chapter(_): return "Enter Next Chapter"
        case .finale: return "Return to Menu"
        case .pause: return ""
        }
    }

    var body: some View {
        ZStack {
            Color.black.opacity(0.82).ignoresSafeArea()
            VStack(spacing: 16) {
                Text(title)
                    .font(.system(size: 26, weight: .bold, design: .serif))
                    .foregroundColor(gold)
                    .multilineTextAlignment(.center)

                Text(bodyText + "\n\n" + CampaignData.credits2 + "\n© Nasser")
                    .font(.body)
                    .foregroundColor(paper)
                    .multilineTextAlignment(.center)

                if case .pause = kind {
                    MenuButton(title: "Resume", color: Color(red: 0.24, green: 0.36, blue: 0.32)) {
                        game.overlay = nil
                    }
                    MenuButton(title: "Menu", color: Color(red: 0.26, green: 0.28, blue: 0.32)) {
                        game.overlay = nil
                        game.go(.main)
                    }
                } else {
                    MenuButton(title: nextLabel, color: gold.opacity(0.9)) {
                        game.advanceAfterOverlay()
                    }
                    MenuButton(title: "Menu", color: Color(red: 0.26, green: 0.28, blue: 0.32)) {
                        game.overlay = nil
                        game.go(.main)
                    }
                }
            }
            .padding(28)
            .background(RoundedRectangle(cornerRadius: 24).fill(Color(red: 0.08, green: 0.12, blue: 0.13)))
            .padding(.horizontal, 28)
        }
    }
}

struct HintPanelView: View {
    @ObservedObject var game: GameState

    var body: some View {
        ZStack {
            Color.black.opacity(0.72).ignoresSafeArea()
                .onTapGesture { game.showHintPanel = false }
            VStack(spacing: 18) {
                Text(game.hintText)
                    .font(.body)
                    .foregroundColor(paper)
                    .multilineTextAlignment(.center)
                    .padding()
                MenuButton(title: "Understood", color: Color(red: 0.28, green: 0.38, blue: 0.35)) {
                    game.showHintPanel = false
                }
            }
            .padding(24)
            .background(RoundedRectangle(cornerRadius: 22).fill(Color(red: 0.06, green: 0.10, blue: 0.11)))
            .padding(.horizontal, 34)
        }
    }
}
