import UIKit
import SpriteKit

final class JoystickView: UIControl {
    var onDirection: ((CGVector) -> Void)?
    private let base = UIView()
    private let knob = UIView()
    private let radius: CGFloat = 48

    override init(frame: CGRect) {
        super.init(frame: frame)
        backgroundColor = .clear
        isUserInteractionEnabled = true
        isMultipleTouchEnabled = true

        base.frame = CGRect(x: 12, y: 12, width: 116, height: 116)
        base.layer.cornerRadius = 58
        base.backgroundColor = UIColor.black.withAlphaComponent(0.26)
        base.layer.borderWidth = 2
        base.layer.borderColor = Theme.line.cgColor
        base.isUserInteractionEnabled = false
        addSubview(base)

        knob.frame = CGRect(x: 46, y: 46, width: 48, height: 48)
        knob.layer.cornerRadius = 24
        knob.backgroundColor = Theme.mint.withAlphaComponent(0.72)
        knob.layer.borderWidth = 1
        knob.layer.borderColor = Theme.cream.cgColor
        knob.isUserInteractionEnabled = false
        addSubview(knob)
    }

    required init?(coder: NSCoder) { fatalError("init(coder:) has not been implemented") }

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = touches.first { apply(t) }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        if let t = touches.first { apply(t) }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) { reset() }
    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) { reset() }

    private func apply(_ touch: UITouch) {
        let p = touch.location(in: self)
        var dx = p.x - bounds.midX
        var dy = p.y - bounds.midY
        let mag = hypot(dx, dy)
        if mag > radius {
            dx = dx / mag * radius
            dy = dy / mag * radius
        }
        knob.transform = CGAffineTransform(translationX: dx, y: dy)
        onDirection?(CGVector(dx: dx / radius, dy: -dy / radius))
    }

    private func reset() {
        knob.transform = .identity
        onDirection?(.zero)
    }
}

final class GameViewController: UIViewController, DreamSceneDelegate {
    private let plan = LevelData.plan(GameState.shared.chapter, GameState.shared.level)
    private var scene: DreamScene!
    private var skView: SKView!

    private var inventory: [String] = []
    private var collectedDigits: [Int] = []
    private var selectedIndex: Int?
    private var solved = false
    private var paused = false
    private var hintsUsed = 0
    private var timeLeft: Float = 0
    private var lastTime: CFTimeInterval = 0
    private var displayLink: CADisplayLink?

    private let joystick = JoystickView(frame: CGRect(x: 0, y: 0, width: 140, height: 140))
    private var invStack = UIStackView()
    private var timeLabel = UILabel()
    private var messageLabel = UILabel()
    private var selectedLabel = UILabel()
    private var useButton = UIButton()
    private var overlay: UIView?
    private var keypadBuffer = ""

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.deep
        view.isMultipleTouchEnabled = true
        timeLeft = Float(plan.time)
        setupScene()
        setupHUD()
        setupInventory()
        setupJoystick()

        displayLink = CADisplayLink(target: self, selector: #selector(tick(_:)))
        displayLink?.add(to: .main, forMode: .common)
        showMessage(LevelData.clue(plan))
        Sound.shared.apply()
    }

    deinit { displayLink?.invalidate() }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var shouldAutorotate: Bool { true }

    // MARK: - Setup

    private func setupScene() {
        skView = SKView(frame: view.bounds)
        skView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        skView.ignoresSiblingOrder = true
        view.addSubview(skView)

        scene = DreamScene()
        scene.size = skView.bounds.size
        scene.viewSize = skView.bounds.size
        scene.plan = plan
        scene.scaleMode = .resizeFill
        scene.sceneDelegate = self
        skView.presentScene(scene)
    }

    private func setupHUD() {
        let top = makeCard()
        top.layer.shadowOpacity = 0.25
        top.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(top)
        NSLayoutConstraint.activate([
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            top.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -20),
            top.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            top.heightAnchor.constraint(equalToConstant: 56),
        ])

        let title = makeLabel(LevelData.title(plan.chapter, plan.level), size: 18, color: Theme.mint, weight: .bold)
        title.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(title)
        timeLabel = makeLabel("⏱ \(plan.time)", size: 23, color: Theme.gold, weight: .bold)
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(timeLabel)
        let pause = makeButton(GameState.shared.txt("إيقاف", "Pause"), { [weak self] in self?.showPause() }, height: 38, style: .secondary)
        pause.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        pause.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(pause)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: top.leadingAnchor, constant: 16),
            title.trailingAnchor.constraint(lessThanOrEqualTo: timeLabel.leadingAnchor, constant: -12),
            title.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            timeLabel.centerXAnchor.constraint(equalTo: top.centerXAnchor),
            timeLabel.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            pause.trailingAnchor.constraint(equalTo: top.trailingAnchor, constant: -8),
            pause.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            pause.widthAnchor.constraint(equalToConstant: 104),
        ])

        let tools = UIStackView()
        tools.axis = .horizontal
        tools.spacing = 7
        tools.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tools)
        NSLayoutConstraint.activate([
            tools.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 20),
            tools.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 8),
        ])
        tools.addArrangedSubview(makeButton(GameState.shared.txt("تلميح", "Hint"), { [weak self] in self?.useHint() }, height: 42, style: .secondary))
        tools.addArrangedSubview(makeButton("+60s", { [weak self] in self?.useTime() }, height: 42, style: .secondary))
        tools.addArrangedSubview(makeButton(GameState.shared.txt("خريطة", "Map"), { [weak self] in self?.useMap() }, height: 42, style: .secondary))
        tools.addArrangedSubview(makeButton(GameState.shared.txt("تخطي", "Skip"), { [weak self] in self?.skipLevel() }, height: 42, style: .danger))

        useButton = makeButton(GameState.shared.txt("استخدم", "USE"), { [weak self] in self?.useSelectedOnDoor() }, height: 86)
        useButton.titleLabel?.font = UIFont.systemFont(ofSize: 22, weight: .bold)
        useButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(useButton)
        NSLayoutConstraint.activate([
            useButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -24),
            useButton.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -18),
            useButton.widthAnchor.constraint(equalToConstant: 190),
        ])

        messageLabel = makeLabel("", size: 17, color: Theme.cream)
        messageLabel.textAlignment = .center
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 180),
            messageLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -230),
            messageLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -128),
        ])

        selectedLabel = makeLabel("", size: 15, color: Theme.gold, weight: .bold)
        selectedLabel.textAlignment = .center
        selectedLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(selectedLabel)
        NSLayoutConstraint.activate([
            selectedLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 180),
            selectedLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -230),
            selectedLabel.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -104),
        ])
    }

    private func setupJoystick() {
        joystick.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(joystick)
        NSLayoutConstraint.activate([
            joystick.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 18),
            joystick.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),
            joystick.widthAnchor.constraint(equalToConstant: 140),
            joystick.heightAnchor.constraint(equalToConstant: 140),
        ])
        joystick.onDirection = { [weak self] vector in
            self?.scene.panVector = vector
        }
    }

    private func setupInventory() {
        let scroll = UIScrollView()
        scroll.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(scroll)
        NSLayoutConstraint.activate([
            scroll.leadingAnchor.constraint(equalTo: joystick.trailingAnchor, constant: 12),
            scroll.trailingAnchor.constraint(equalTo: useButton.leadingAnchor, constant: -14),
            scroll.bottomAnchor.constraint(equalTo: view.safeAreaLayoutGuide.bottomAnchor, constant: -14),
            scroll.heightAnchor.constraint(equalToConstant: 96),
        ])
        invStack = UIStackView()
        invStack.axis = .horizontal
        invStack.spacing = 7
        invStack.translatesAutoresizingMaskIntoConstraints = false
        scroll.addSubview(invStack)
        NSLayoutConstraint.activate([
            invStack.leadingAnchor.constraint(equalTo: scroll.leadingAnchor),
            invStack.trailingAnchor.constraint(equalTo: scroll.trailingAnchor),
            invStack.topAnchor.constraint(equalTo: scroll.topAnchor),
            invStack.bottomAnchor.constraint(equalTo: scroll.bottomAnchor),
            invStack.heightAnchor.constraint(equalToConstant: 96),
        ])
        rebuildInventory()
    }

    // MARK: - Inventory

    private func rebuildInventory() {
        for v in invStack.arrangedSubviews {
            invStack.removeArrangedSubview(v)
            v.removeFromSuperview()
        }
        if inventory.isEmpty {
            let empty = makeLabel(GameState.shared.txt("اسحب/اضغط لتجميع الأشياء", "Tap or drag objects to collect"), size: 16, color: Theme.cream)
            empty.textAlignment = .center
            empty.widthAnchor.constraint(equalToConstant: 320).isActive = true
            invStack.addArrangedSubview(empty)
        } else {
            for (i, id) in inventory.enumerated() {
                let title = selectedIndex == i ? "✓ \(itemName(id))" : itemName(id)
                let b = makeButton(title, { [weak self] in self?.selectInventory(i) }, height: 88,
                                   style: selectedIndex == i ? .primary : .secondary)
                b.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
                b.widthAnchor.constraint(equalToConstant: 112).isActive = true
                invStack.addArrangedSubview(b)
            }
        }
        if let i = selectedIndex, i < inventory.count {
            selectedLabel.text = "\(GameState.shared.txt("المحدد", "Selected")): \(itemName(inventory[i]))"
        } else {
            selectedLabel.text = GameState.shared.txt("اختر شيئاً من الجرد", "Choose an item from inventory")
        }
    }

    private func selectInventory(_ index: Int) {
        guard index < inventory.count else { return }
        Sound.shared.play("tap")
        if selectedIndex == index {
            selectedIndex = nil
        } else if let prev = selectedIndex, prev < inventory.count, prev != index {
            if let output = crafted(from: inventory[prev], and: inventory[index]) {
                inventory.remove(at: max(prev, index))
                inventory.remove(at: min(prev, index))
                inventory.append(output)
                selectedIndex = inventory.count - 1
                Sound.shared.play("combine")
                showMessage("\(GameState.shared.txt("صُنع:", "Crafted:")) \(itemName(output))")
            } else {
                selectedIndex = index
                showMessage(GameState.shared.txt("لا يمكن دمج هذين", "These do not combine"))
            }
        } else {
            selectedIndex = index
        }
        rebuildInventory()
    }

    // MARK: - Scene delegate

    func dreamScene(_ scene: DreamScene, collected item: String, value: Int, index: Int) {
        if item == "digit" { collectedDigits.append(value) }
        inventory.append(item)
        selectedIndex = inventory.count - 1
        rebuildInventory()
        showMessage("\(GameState.shared.txt("تم أخذ", "Collected")): \(item == "digit" ? String(value) : itemName(item))")
        if plan.kind == .keypad && collectedDigits.count == plan.code.count {
            showMessage(GameState.shared.txt("الأرقام جاهزة • اضغط الباب", "Digits ready • tap the door"))
        }
    }

    func dreamScene(_ scene: DreamScene, combined output: String) {
        inventory.append(output)
        selectedIndex = inventory.count - 1
        rebuildInventory()
        showMessage("\(GameState.shared.txt("صُنع:", "Crafted:")) \(itemName(output))")
    }

    func dreamSceneDidSolve(_ scene: DreamScene) {
        solved = true
        showMessage(GameState.shared.txt("الباب مفتوح! اضغطه أو استخدم المفتاح", "Door open! Tap it or use the item"))
    }

    func dreamSceneDidTapDoor(_ scene: DreamScene) {
        guard !paused, overlay == nil else { return }
        if solved {
            finishAfterDoor()
            return
        }
        if plan.kind == .keypad && collectedDigits.count == plan.code.count {
            showKeypad()
            return
        }
        if let idx = inventory.firstIndex(where: { isUsable($0) }) {
            selectedIndex = idx
            useSelectedOnDoor()
            return
        }
        showMessage(LevelData.clue(plan))
        Sound.shared.play("fail")
    }

    func dreamScene(_ scene: DreamScene, message: String) {
        showMessage(message)
    }

    private func isUsable(_ id: String) -> Bool {
        if id == plan.output { return true }
        return ["key", "runeKey", "leafKey", "heavyKey", "powerKey", "sprout", "clockHand", "fuse", "beam", "crank"].contains(id)
    }

    private func useSelectedOnDoor() {
        guard !paused, overlay == nil, !solved else { return }
        guard let idx = selectedIndex, idx < inventory.count else {
            showMessage(GameState.shared.txt("اختر شيئاً أولاً", "Choose an item first"))
            return
        }
        let id = inventory[idx]
        guard isUsable(id) else {
            showMessage(GameState.shared.txt("هذا الشيء لا يفتح الباب", "This does not open the door"))
            Sound.shared.play("fail")
            return
        }
        inventory.remove(at: idx)
        selectedIndex = nil
        rebuildInventory()
        scene.useKeyOnDoor()
        finishAfterDoor()
    }

    private func finishAfterDoor() {
        guard !GameState.shared.finished else { return }
        Sound.shared.play("door")
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.45) { [weak self] in
            self?.finishLevel()
        }
    }

    // MARK: - Tools

    private func useHint() {
        guard !solved else { return }
        if !GameState.shared.save.spendItem("hint") {
            guard GameState.shared.save.spendGems(30) else {
                showMessage(GameState.shared.txt("تحتاج تلميحاً أو ٣٠ جوهرة", "Need a hint or 30 gems"))
                return
            }
        }
        hintsUsed += 1
        Sound.shared.play("hint")
        showMessage(LevelData.clue(plan))
    }

    private func useTime() {
        guard !solved else { return }
        if !GameState.shared.save.spendItem("time") {
            guard GameState.shared.save.spendGems(45) else {
                showMessage(GameState.shared.txt("تحتاج ٤٥ جوهرة", "Need 45 gems"))
                return
            }
        }
        timeLeft += 60
        showMessage(GameState.shared.txt("أُضيف ٦٠ ثانية", "+60 seconds"))
    }

    private func useMap() {
        guard !solved else { return }
        if !GameState.shared.save.owns("map") {
            if !GameState.shared.save.spendItem("map") {
                guard GameState.shared.save.spendGems(60) else {
                    showMessage(GameState.shared.txt("تحتاج خريطة أو ٦٠ جوهرة", "Need a map or 60 gems"))
                    return
                }
            }
        }
        Sound.shared.play("hint")
        showMessage(LevelData.clue(plan))
    }

    private func skipLevel() {
        guard !solved else { return }
        if !GameState.shared.save.spendItem("skip") {
            guard GameState.shared.save.spendGems(90) else {
                showMessage(GameState.shared.txt("تحتاج ٩٠ جوهرة", "Need 90 gems"))
                return
            }
        }
        solved = true
        scene.solvePuzzle()
        finishLevel()
    }

    private func showMessage(_ text: String) { messageLabel.text = text }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = lastTime == 0 ? 0 : Float(min(0.05, now - lastTime))
        lastTime = now
        guard !paused, overlay == nil, !solved else { return }
        timeLeft -= dt
        timeLabel.text = "⏱ \(max(0, Int(timeLeft)))"
        if timeLeft <= 0 { failLevel() }
    }

    // MARK: - Overlays

    private func showKeypad() {
        guard overlay == nil else { return }
        paused = true
        skView.isPaused = true
        keypadBuffer = ""
        let shade = UIView(frame: view.bounds)
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        view.addSubview(shade)
        overlay = shade

        let panel = makeCard()
        panel.translatesAutoresizingMaskIntoConstraints = false
        shade.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: shade.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: shade.centerYAnchor),
            panel.widthAnchor.constraint(equalToConstant: 420),
        ])

        let display = makeLabel(String(repeating: "_", count: plan.code.count), size: 40, color: Theme.mint, weight: .bold)
        display.textAlignment = .center
        display.tag = 91
        panel.addSubview(display)

        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 8
        for row in [["1", "2", "3"], ["4", "5", "6"], ["7", "8", "9"], ["C", "0", "OK"]] {
            let line = UIStackView()
            line.axis = .horizontal
            line.distribution = .fillEqually
            line.spacing = 8
            for key in row {
                line.addArrangedSubview(makeButton(key, { [weak self] in
                    guard let self = self else { return }
                    if key == "C" {
                        self.keypadBuffer = ""
                    } else if key == "OK" {
                        if self.keypadBuffer == self.plan.code {
                            Sound.shared.play("combine")
                            self.closeOverlay()
                            self.scene.solvePuzzle()
                            self.finishAfterDoor()
                        } else {
                            Sound.shared.play("fail")
                            self.keypadBuffer = ""
                            display.text = GameState.shared.txt("رمز خاطئ", "Wrong code")
                            return
                        }
                    } else if self.keypadBuffer.count < self.plan.code.count {
                        self.keypadBuffer += key
                        Sound.shared.play("tap")
                    }
                    var text = self.keypadBuffer
                    while text.count < self.plan.code.count { text += "_" }
                    display.text = text
                }, height: 54, style: key == "OK" ? .primary : .secondary))
            }
            grid.addArrangedSubview(line)
        }
        grid.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(grid)

        let close = makeButton(GameState.shared.txt("إغلاق", "Close"), { [weak self] in self?.closeOverlay() }, height: 44, style: .secondary)
        close.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(close)
        NSLayoutConstraint.activate([
            display.topAnchor.constraint(equalTo: panel.topAnchor, constant: 18),
            display.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            display.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            grid.topAnchor.constraint(equalTo: display.bottomAnchor, constant: 14),
            grid.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            grid.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            close.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: 12),
            close.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            close.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            close.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -18),
        ])
    }

    private func showPause() {
        guard overlay == nil else { return }
        paused = true
        skView.isPaused = true
        let shade = UIView(frame: view.bounds)
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.78)
        view.addSubview(shade)
        overlay = shade

        let card = makeCard()
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.translatesAutoresizingMaskIntoConstraints = false
        card.addSubview(stack)
        stack.addArrangedSubview(makeLabel(GameState.shared.txt("إيقاف مؤقت", "PAUSED"), size: 40, color: Theme.mint, weight: .bold))
        stack.addArrangedSubview(makeButton(GameState.shared.txt("متابعة", "Resume"), { [weak self] in self?.closeOverlay() }, height: 56))
        stack.addArrangedSubview(makeButton(GameState.shared.txt("إعادة الغرفة", "Restart"), { [weak self] in
            guard let self = self else { return }
            GameState.shared.finished = false
            self.replaceTop(with: GameViewController(), animated: false)
        }, height: 56, style: .secondary))
        stack.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "Chapters"), { [weak self] in
            guard let self = self else { return }
            let root = self.navigationController?.viewControllers.first ?? MainMenuViewController()
            self.navigationController?.setViewControllers([root, ChapterViewController()], animated: true)
        }, height: 56, style: .secondary))
        card.translatesAutoresizingMaskIntoConstraints = false
        shade.addSubview(card)
        NSLayoutConstraint.activate([
            card.centerXAnchor.constraint(equalTo: shade.centerXAnchor),
            card.centerYAnchor.constraint(equalTo: shade.centerYAnchor),
            card.widthAnchor.constraint(equalToConstant: 440),
            stack.leadingAnchor.constraint(equalTo: card.leadingAnchor, constant: 24),
            stack.trailingAnchor.constraint(equalTo: card.trailingAnchor, constant: -24),
            stack.topAnchor.constraint(equalTo: card.topAnchor, constant: 24),
            stack.bottomAnchor.constraint(equalTo: card.bottomAnchor, constant: -24),
        ])
    }

    private func closeOverlay() {
        overlay?.removeFromSuperview()
        overlay = nil
        paused = false
        skView.isPaused = false
    }

    private func finishLevel() {
        guard !GameState.shared.finished else { return }
        displayLink?.invalidate()
        let ratio = timeLeft / Float(plan.time)
        let stars = hintsUsed == 0 && ratio > 0.6 ? 3 : (ratio > 0.25 ? 2 : 1)
        GameState.shared.finish(stars, reward: plan.reward)
        navigationController?.pushViewController(WinViewController(), animated: true)
    }

    private func failLevel() {
        displayLink?.invalidate()
        Sound.shared.play("fail")
        navigationController?.pushViewController(FailViewController(), animated: true)
    }
}
