import UIKit
import SceneKit

final class GameNode: SCNNode {
    var kind: String = ""
    var index: Int = 0
    var label: String = ""
    var value: Int = 0
    var payload: [Int] = []
    var baseColor: UIColor = .gray
}

final class GameViewController: UIViewController, UIGestureRecognizerDelegate {
    private let cfg = LevelData.config(GameState.shared.chapter, GameState.shared.level)
    private var scene: SCNScene!
    private var scnView: SCNView!
    private let cameraNode = SCNNode()
    private var player = SCNVector3(0, 0, 3.7)
    private var yaw: Float = 0
    private var pitch: Float = 0
    private var joy = CGVector.zero
    private var lastTS: CFTimeInterval = 0
    private var displayLink: CADisplayLink?

    private var lookPan: UIPanGestureRecognizer!
    private var joyPan: UIPanGestureRecognizer!
    private var centerTap: UITapGestureRecognizer!
    private let joystickBase = UIView()
    private let joystickKnob = UIView()

    private var timeLeft: Float = 0
    private var paused = false
    private var solved = false
    private var hasKey = false
    private var hintsUsed = 0
    private var focus: GameNode?
    private var interactables: [GameNode] = []
    private var beamNodes: [SCNNode] = []
    private var platePositions: [SCNVector3] = []
    private var memoryBusy = false
    private var memoryStep = 0
    private var wireFrom: GameNode?
    private var wireDone = Set<Int>()
    private var symbolStep = 0
    private var doorNode: GameNode!
    private var keypadBuffer = ""

    private var timeLabel = UILabel()
    private var messageLabel = UILabel()
    private var focusLabel = UILabel()
    private var keyLabel = UILabel()
    private var interactButton = UIButton()
    private var overlay: UIView?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = Theme.deep
        timeLeft = Float(cfg.time)
        setupScene()
        setupRoom()
        setupPuzzle()
        setupHUD()
        setupGestures()
        displayLink = CADisplayLink(target: self, selector: #selector(tick(_:)))
        displayLink?.add(to: .main, forMode: .common)
        showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
        Sound.shared.apply()
    }

    deinit { displayLink?.invalidate() }

    override var prefersStatusBarHidden: Bool { true }
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask { .landscape }
    override var shouldAutorotate: Bool { true }

    // MARK: - Scene setup

    private func bundledImage(_ name: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: "textures") else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    private func setupScene() {
        scnView = SCNView(frame: view.bounds)
        scnView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scnView.backgroundColor = Theme.deep
        scnView.allowsCameraControl = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        view.addSubview(scnView)

        scene = SCNScene()
        scene.background.contents = Theme.deep
        scnView.scene = scene

        let camera = SCNCamera()
        camera.fieldOfView = 72
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(player.x, 1.6, player.z)
        scene.rootNode.addChildNode(cameraNode)

        let ambient = SCNLight()
        ambient.type = .ambient
        ambient.color = UIColor(white: 0.72, alpha: 1)
        ambient.intensity = 620
        let ambientNode = SCNNode()
        ambientNode.light = ambient
        scene.rootNode.addChildNode(ambientNode)

        let omni = SCNLight()
        omni.type = .omni
        omni.color = UIColor(red: 0.78, green: 0.90, blue: 1.0, alpha: 1)
        omni.intensity = 780
        let omniNode = SCNNode()
        omniNode.light = omni
        omniNode.position = SCNVector3(0, 3.7, 0)
        scene.rootNode.addChildNode(omniNode)

        addSpot(SCNVector3(-3.2, 3.9, -2.0), UIColor(red: 0.70, green: 0.90, blue: 1.0, alpha: 1), 420)
        addSpot(SCNVector3(3.2, 3.9, 1.2), UIColor(red: 1.0, green: 0.84, blue: 0.62, alpha: 1), 360)
    }

    private func addSpot(_ pos: SCNVector3, _ color: UIColor, _ intensity: CGFloat) {
        let light = SCNLight()
        light.type = .spot
        light.color = color
        light.intensity = intensity
        light.spotOuterAngle = 78
        light.castsShadow = true
        light.shadowMapSize = CGSize(width: 1024, height: 1024)
        let node = SCNNode()
        node.light = light
        node.position = pos
        node.eulerAngles = SCNVector3(-CGFloat.pi / 2, 0, 0)
        scene.rootNode.addChildNode(node)
    }

    @discardableResult
    private func box(_ size: SCNVector3, _ pos: SCNVector3, _ color: UIColor, emissive: UIColor? = nil) -> SCNNode {
        let geo = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.015)
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = 0.76
        if let e = emissive {
            mat.emission.contents = e
            mat.emission.intensity = 1.0
        }
        let node = SCNNode(geometry: geo)
        node.geometry?.materials = [mat]
        node.position = pos
        scene.rootNode.addChildNode(node)
        return node
    }

    @discardableResult
    private func texturedBox(_ size: SCNVector3, _ pos: SCNVector3, _ texture: UIImage?, _ fallback: UIColor, repeat r: CGFloat) -> SCNNode {
        let geo = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.01)
        let mat = SCNMaterial()
        if let texture = texture {
            mat.diffuse.contents = texture
            mat.diffuse.contentsTransform = SCNMatrix4MakeScale(Float(r), Float(r), 1)
        } else {
            mat.diffuse.contents = fallback
        }
        mat.roughness.contents = 0.88
        let node = SCNNode(geometry: geo)
        node.geometry?.materials = [mat]
        node.position = pos
        scene.rootNode.addChildNode(node)
        return node
    }

    @discardableResult
    private func interactable(_ kind: String, _ index: Int, _ label: String, _ size: SCNVector3, _ pos: SCNVector3, _ color: UIColor, sphere: Bool = false) -> GameNode {
        let geo: SCNGeometry
        if sphere {
            geo = SCNSphere(radius: CGFloat(max(size.x, size.y, size.z) / 2))
        } else {
            geo = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.03)
        }
        let mat = SCNMaterial()
        mat.diffuse.contents = color
        mat.roughness.contents = 0.52
        mat.emission.contents = UIColor.black
        geo.materials = [mat]
        let node = GameNode()
        node.geometry = geo
        node.position = pos
        node.kind = kind
        node.index = index
        node.label = label
        node.baseColor = color
        scene.rootNode.addChildNode(node)
        interactables.append(node)
        return node
    }

    private func setColor(_ node: GameNode, _ color: UIColor, emission: UIColor? = nil) {
        node.baseColor = color
        tint(node, color, emission: emission)
    }

    private func tint(_ node: SCNNode, _ color: UIColor, emission: UIColor? = nil) {
        guard let mat = node.geometry?.firstMaterial else { return }
        mat.diffuse.contents = color
        if let e = emission {
            mat.emission.contents = e
            mat.emission.intensity = 1.2
        } else {
            mat.emission.contents = UIColor.black
            mat.emission.intensity = 0
        }
    }

    private func setupRoom() {
        let floor = bundledImage("floor")
        let wall = bundledImage("wall")
        texturedBox(SCNVector3(14, 0.2, 12), SCNVector3(0, -0.1, 0), floor, Theme.deep, repeat: 5)
        texturedBox(SCNVector3(14, 0.2, 12), SCNVector3(0, 4.3, 0), floor, Theme.deep, repeat: 5)
        texturedBox(SCNVector3(14, 4.2, 0.2), SCNVector3(0, 2.0, -6), wall, Theme.panel, repeat: 3)
        texturedBox(SCNVector3(14, 4.2, 0.2), SCNVector3(0, 2.0, 6), wall, Theme.panel, repeat: 3)
        texturedBox(SCNVector3(0.2, 4.2, 12), SCNVector3(-7, 2, 0), wall, Theme.panel, repeat: 3)
        texturedBox(SCNVector3(0.2, 4.2, 12), SCNVector3(7, 2, 0), wall, Theme.panel, repeat: 3)

        box(SCNVector3(2.5, 3.4, 0.35), SCNVector3(0, 1.7, -5.86), UIColor(red: 0.14, green: 0.18, blue: 0.20, alpha: 1))
        doorNode = interactable("door", 0, GameState.shared.txt("الباب", "Door"), SCNVector3(2.1, 3.0, 0.3), SCNVector3(0, 1.55, -5.62), UIColor(red: 0.35, green: 0.18, blue: 0.11, alpha: 1))
        box(SCNVector3(0.16, 0.16, 0.18), SCNVector3(0.74, 1.45, -5.40), Theme.gold, emissive: Theme.gold)
        box(SCNVector3(1.8, 0.06, 0.5), SCNVector3(-3.2, 4.16, -2.0), UIColor(red: 0.70, green: 0.90, blue: 1.0, alpha: 1), emissive: UIColor(red: 0.30, green: 0.60, blue: 0.90, alpha: 1))
        box(SCNVector3(1.8, 0.06, 0.5), SCNVector3(3.2, 4.16, 1.2), UIColor(red: 1.0, green: 0.84, blue: 0.62, alpha: 1), emissive: UIColor(red: 0.60, green: 0.40, blue: 0.16, alpha: 1))

        box(SCNVector3(2.5, 0.16, 1.15), SCNVector3(0, 0.85, 2.3), UIColor(red: 0.34, green: 0.24, blue: 0.16, alpha: 1))
        box(SCNVector3(2.8, 2.2, 0.3), SCNVector3(-4.7, 1.4, 5.4), UIColor(red: 0.14, green: 0.20, blue: 0.22, alpha: 1))
        box(SCNVector3(1.5, 1.5, 0.8), SCNVector3(4.8, 0.75, 4.9), UIColor(red: 0.20, green: 0.17, blue: 0.21, alpha: 1))
        box(SCNVector3(1.8, 1.2, 0.1), SCNVector3(-2.6, 2.2, -5.75), UIColor(red: 0.38, green: 0.24, blue: 0.30, alpha: 1))
    }

    // MARK: - Puzzles

    private func setupPuzzle() {
        switch cfg.kind {
        case .switches: setupSwitches()
        case .keypad: setupKeypad()
        case .hidden: setupHidden()
        case .crates: setupCrates()
        case .laser: setupLaser()
        case .memory: setupMemory()
        case .valves: setupValves()
        case .wires: setupWires()
        case .symbols: setupSymbols()
        case .safe: setupSafe()
        }
    }

    private func setupSwitches() {
        let count = cfg.switches.count
        for i in 0..<count {
            let x = -3.3 + Float(i) * (6.6 / Float(max(1, count - 1)))
            let target = cfg.switches[i]
            let value = target ? 0 : 1
            let color = value == 1 ? Theme.mint : UIColor(red: 0.24, green: 0.08, blue: 0.08, alpha: 1)
            let node = interactable("switch", i, "\(GameState.shared.txt("مفتاح", "Switch")) \(i + 1)", SCNVector3(0.62, 0.62, 0.22), SCNVector3(x, 1.85, -5.34), color)
            node.value = value
        }
    }

    private func setupKeypad() {
        let node = interactable("keypad", 0, GameState.shared.txt("لوحة الأرقام", "Keypad"), SCNVector3(0.95, 1.25, 0.2), SCNVector3(3.8, 1.7, -5.34), UIColor(red: 0.06, green: 0.27, blue: 0.38, alpha: 1))
        setColor(node, UIColor(red: 0.06, green: 0.27, blue: 0.38, alpha: 1), emission: UIColor(red: 0.02, green: 0.14, blue: 0.24, alpha: 1))
    }

    private func setupHidden() {
        let positions = [
            SCNVector3(-5.4, 1.7, -4.4), SCNVector3(-3.4, 1.2, -5.34), SCNVector3(-1.2, 2.3, -5.34),
            SCNVector3(1.2, 1.6, -5.34), SCNVector3(3.4, 1.2, -5.34), SCNVector3(5.4, 2.0, -4.4),
            SCNVector3(-5.6, 1.4, 1.0), SCNVector3(5.6, 1.5, 1.2),
        ]
        let names = GameState.shared.arabic ? spotNamesAr : spotNamesEn
        for i in 0..<8 {
            _ = interactable("spot", i, names[i], SCNVector3(0.62, 0.62, 0.62), positions[i], UIColor(red: 0.24, green: 0.28, blue: 0.33, alpha: 1), sphere: true)
        }
    }

    private func setupCrates() {
        let count = cfg.crates.count
        for i in 0..<count {
            let x = -3.6 + Float(i) * (7.2 / Float(max(1, count - 1)))
            platePositions.append(SCNVector3(x, 0.10, 0.9))
            box(SCNVector3(1.15, 0.08, 1.15), platePositions[i], palette(i).withAlphaComponent(0.62))
        }
        for (crateIndex, plate) in cfg.crates.enumerated() {
            let p = platePositions[plate]
            let node = interactable("crate", crateIndex, "\(GameState.shared.txt("صندوق", "Crate")) \(crateIndex + 1)", SCNVector3(0.86, 0.86, 0.86), SCNVector3(p.x, 0.55, p.z), palette(crateIndex))
            node.value = plate
        }
    }

    private func setupLaser() {
        let count = cfg.mirrors.count
        for i in 0..<count {
            let x = -3.5 + Float(i) * (7.0 / Float(max(1, count - 1)))
            let target = cfg.mirrors[i]
            let value = target ? 0 : 1
            let color = value == 1 ? UIColor(red: 0.95, green: 0.45, blue: 0.10, alpha: 1) : UIColor(red: 0.10, green: 0.75, blue: 0.35, alpha: 1)
            let node = interactable("mirror", i, "\(GameState.shared.txt("مرآة", "Mirror")) \(i + 1)", SCNVector3(0.5, 0.8, 0.4), SCNVector3(x, 2.15, -3.8), color)
            node.value = value
        }
        box(SCNVector3(0.5, 0.5, 0.5), SCNVector3(-5.6, 2.15, -3.8), UIColor(red: 0.85, green: 0.18, blue: 0.10, alpha: 1), emissive: UIColor(red: 0.5, green: 0.05, blue: 0.02, alpha: 1))
        updateBeam()
    }

    private func setupMemory() {
        let count = cfg.sequence.count
        for i in 0..<count {
            let angle = 2 * Float.pi * Float(i) / Float(count)
            let point = SCNVector3(cos(angle) * 2.3, 1.45 + sin(angle * 2) * 0.25, 0.5 + sin(angle) * 1.4)
            let node = interactable("orb", i, "\(GameState.shared.txt("ضوء", "Light")) \(i + 1)", SCNVector3(0.72, 0.72, 0.72), point, palette(i), sphere: true)
            setColor(node, palette(i), emission: UIColor(red: 0.02, green: 0.08, blue: 0.16, alpha: 1))
        }
        playMemory()
    }

    private func setupValves() {
        for i in 0..<4 {
            let x = -2.7 + Float(i) * 1.8
            let node = interactable("valve", i, "\(GameState.shared.txt("صمام", "Valve")) \(i + 1)", SCNVector3(0.72, 0.72, 0.36), SCNVector3(x, 1.7, -5.34), palette(i))
            node.value = (cfg.valves[i] + 3) % 10
        }
    }

    private func setupWires() {
        for i in 0..<4 {
            let y = 2.5 - Float(i) * 0.65
            let left = interactable("wireL", i, "\(GameState.shared.txt("طرف", "End")) \(i + 1)", SCNVector3(0.45, 0.45, 0.36), SCNVector3(-4.5, y, -5.34), palette(i), sphere: true)
            left.payload = [i]
            let right = interactable("wireR", i, "\(GameState.shared.txt("طرف", "End")) \(i + 1)", SCNVector3(0.45, 0.45, 0.36), SCNVector3(4.5, y, -5.34), palette(cfg.wires[i]), sphere: true)
            right.payload = [i]
        }
    }

    private func setupSymbols() {
        for i in 0..<5 {
            let x = -3.2 + Float(i) * 1.6
            let node = interactable("symbol", i, symbolSet[i], SCNVector3(0.8, 0.8, 0.32), SCNVector3(x, 1.9, -5.34), palette(i))
            node.payload = [i]
        }
    }

    private func setupSafe() {
        for i in 0..<3 {
            let x = -1.8 + Float(i) * 1.8
            let node = interactable("safe", i, "\(GameState.shared.txt("قرص", "Dial")) \(i + 1)", SCNVector3(1.0, 1.0, 0.42), SCNVector3(x, 1.8, -5.30), UIColor(red: 0.22, green: 0.25, blue: 0.29, alpha: 1), sphere: true)
            node.value = (cfg.safeCode[i] + 5) % 10
        }
    }

    private func palette(_ i: Int) -> UIColor {
        let colors = [
            UIColor(red: 0.88, green: 0.28, blue: 0.30, alpha: 1),
            UIColor(red: 0.24, green: 0.64, blue: 0.95, alpha: 1),
            UIColor(red: 0.95, green: 0.78, blue: 0.22, alpha: 1),
            UIColor(red: 0.28, green: 0.84, blue: 0.48, alpha: 1),
            UIColor(red: 0.70, green: 0.40, blue: 0.92, alpha: 1),
        ]
        return colors[i % colors.count]
    }

    // MARK: - HUD and input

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

        let title = makeLabel(LevelData.title(GameState.shared.chapter, GameState.shared.level, ar: GameState.shared.arabic), size: 18, color: Theme.mint, weight: .bold)
        title.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(title)
        timeLabel = makeLabel("⏱ \(cfg.time)", size: 23, color: Theme.gold, weight: .bold)
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(timeLabel)
        keyLabel = makeLabel("🔒", size: 22, color: Theme.cream)
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(keyLabel)
        let pause = makeButton(GameState.shared.txt("إيقاف", "Pause"), { [weak self] in self?.showPause() }, height: 38, style: .secondary)
        pause.titleLabel?.font = UIFont.systemFont(ofSize: 14, weight: .bold)
        pause.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(pause)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: top.leadingAnchor, constant: 16),
            title.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            timeLabel.centerXAnchor.constraint(equalTo: top.centerXAnchor),
            timeLabel.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            keyLabel.trailingAnchor.constraint(equalTo: pause.leadingAnchor, constant: -16),
            keyLabel.centerYAnchor.constraint(equalTo: top.centerYAnchor),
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

        interactButton = makeButton(GameState.shared.txt("تفاعل", "INTERACT"), { [weak self] in self?.interact() }, height: 82)
        interactButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        interactButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(interactButton)
        NSLayoutConstraint.activate([
            interactButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -26),
            interactButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            interactButton.widthAnchor.constraint(equalToConstant: 220),
        ])

        messageLabel = makeLabel("", size: 18, color: Theme.cream)
        messageLabel.textAlignment = .center
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 170),
            messageLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -260),
            messageLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -28),
        ])

        focusLabel = makeLabel("", size: 16, color: Theme.mint)
        focusLabel.textAlignment = .center
        focusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(focusLabel)
        NSLayoutConstraint.activate([
            focusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            focusLabel.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 12),
        ])

        let cross = makeLabel("✛", size: 38, color: UIColor.white.withAlphaComponent(0.72))
        cross.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cross)
        NSLayoutConstraint.activate([
            cross.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cross.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])

        joystickBase.backgroundColor = UIColor.black.withAlphaComponent(0.22)
        joystickBase.layer.cornerRadius = 64
        joystickBase.layer.borderWidth = 2
        joystickBase.layer.borderColor = Theme.line.cgColor
        joystickBase.isUserInteractionEnabled = false
        joystickBase.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(joystickBase)
        NSLayoutConstraint.activate([
            joystickBase.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            joystickBase.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            joystickBase.widthAnchor.constraint(equalToConstant: 128),
            joystickBase.heightAnchor.constraint(equalToConstant: 128),
        ])
        joystickKnob.backgroundColor = Theme.mint.withAlphaComponent(0.62)
        joystickKnob.layer.cornerRadius = 27
        joystickKnob.isUserInteractionEnabled = false
        joystickKnob.translatesAutoresizingMaskIntoConstraints = false
        joystickBase.addSubview(joystickKnob)
        NSLayoutConstraint.activate([
            joystickKnob.centerXAnchor.constraint(equalTo: joystickBase.centerXAnchor),
            joystickKnob.centerYAnchor.constraint(equalTo: joystickBase.centerYAnchor),
            joystickKnob.widthAnchor.constraint(equalToConstant: 54),
            joystickKnob.heightAnchor.constraint(equalToConstant: 54),
        ])
    }

    private func setupGestures() {
        view.isUserInteractionEnabled = true
        lookPan = UIPanGestureRecognizer(target: self, action: #selector(handleLook(_:)))
        lookPan.delegate = self
        view.addGestureRecognizer(lookPan)

        joyPan = UIPanGestureRecognizer(target: self, action: #selector(handleMove(_:)))
        joyPan.delegate = self
        view.addGestureRecognizer(joyPan)

        centerTap = UITapGestureRecognizer(target: self, action: #selector(centerTapped(_:)))
        centerTap.delegate = self
        view.addGestureRecognizer(centerTap)
    }

    func gestureRecognizer(_ recognizer: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.view is UIButton { return false }
        let point = touch.location(in: view)
        let split = view.bounds.width * 0.40
        if recognizer === joyPan { return point.x < split }
        if recognizer === lookPan {
            if point.x < split { return false }
            if interactButton.frame.contains(point) { return false }
            return true
        }
        if recognizer === centerTap {
            let c = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            return abs(point.x - c.x) < 110 && abs(point.y - c.y) < 110
        }
        return true
    }

    @objc private func handleLook(_ gesture: UIPanGestureRecognizer) {
        guard !paused, overlay == nil else { return }
        let t = gesture.translation(in: view)
        gesture.setTranslation(.zero, in: view)
        let sensitivity = Float(GameState.shared.save.sensitivity)
        yaw -= Float(t.x) * 0.0034 * sensitivity
        pitch = max(-1.1, min(1.1, pitch - Float(t.y) * 0.0034 * sensitivity))
    }

    @objc private func handleMove(_ gesture: UIPanGestureRecognizer) {
        guard !paused, overlay == nil else { return }
        let t = gesture.translation(in: view)
        let radius: CGFloat = 64
        let rawX = max(-radius, min(radius, t.x))
        let rawY = max(-radius, min(radius, t.y))
        let magnitude = sqrt(rawX * rawX + rawY * rawY)
        let scale = magnitude > radius ? radius / magnitude : 1
        let x = rawX * scale
        let y = rawY * scale
        joy = CGVector(dx: x / radius, dy: -y / radius)
        joystickKnob.transform = CGAffineTransform(translationX: x, y: y)
        if gesture.state == .ended || gesture.state == .cancelled {
            joy = .zero
            joystickKnob.transform = .identity
        }
    }

    @objc private func centerTapped(_ gesture: UITapGestureRecognizer) { interact() }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = lastTS == 0 ? 0 : Float(min(0.05, now - lastTS))
        lastTS = now
        guard !paused, overlay == nil, !solved else { updateFocus(); return }
        timeLeft -= dt
        if timeLeft <= 0 { failLevel(); return }
        timeLabel.text = "⏱ \(max(0, Int(timeLeft)))"

        let forward = SCNVector3(sin(yaw), 0, -cos(yaw))
        let right = SCNVector3(cos(yaw), 0, sin(yaw))
        let speed: Float = 3.3 * dt
        let jx = Float(joy.dx)
        let jy = Float(joy.dy)
        let dx = (forward.x * jy + right.x * jx) * speed
        let dz = (forward.z * jy + right.z * jx) * speed
        player.x = max(-5.4, min(5.4, player.x + dx))
        player.z = max(-4.7, min(4.7, player.z + dz))
        let mag = min(1.0, sqrt(jx * jx + jy * jy))
        let bob = Float(sin(now * 9.0)) * 0.018 * mag
        cameraNode.position = SCNVector3(player.x, 1.6 + bob, player.z)
        cameraNode.eulerAngles = SCNVector3(pitch, yaw, 0)
        updateFocus()
    }

    private func updateFocus() {
        let point = CGPoint(x: scnView.bounds.midX, y: scnView.bounds.midY)
        let hits = scnView.hitTest(point, options: [SCNHitTestOption.searchMode: 1, SCNHitTestOption.boundingBoxOnly: false])
        var found: GameNode?
        for hit in hits {
            var node: SCNNode? = hit.node
            while let current = node {
                if let gameNode = current as? GameNode { found = gameNode; break }
                node = current.parent
            }
            if found != nil { break }
        }
        if focus !== found {
            if let old = focus { tint(old, old.baseColor) }
            focus = found
            if let current = focus {
                tint(current, current.baseColor, emission: Theme.mint)
            }
        }
        focusLabel.text = found?.label ?? ""
        interactButton.setTitle(found?.label ?? GameState.shared.txt("تفاعل", "INTERACT"), for: .normal)
    }

    private func showMessage(_ text: String) { messageLabel.text = text }

    // MARK: - Interaction

    private func interact() {
        guard !paused, overlay == nil, !solved else { return }
        guard let node = focus else { return }
        Sound.shared.play("click")
        switch node.kind {
        case "door": tryDoor()
        case "switch": toggleSwitch(node)
        case "keypad": showKeypad()
        case "spot": checkSpot(node)
        case "crate": pushCrate(node)
        case "mirror": rotateMirror(node)
        case "orb": pressOrb(node)
        case "valve": rotateValve(node)
        case "wireL", "wireR": tapWire(node)
        case "symbol": pressSymbol(node)
        case "safe": rotateSafe(node)
        default: break
        }
    }

    private func tryDoor() {
        if cfg.kind == .hidden && !hasKey {
            showMessage(GameState.shared.txt("الباب مقفل، ابحث عن المفتاح", "Locked, find the key"))
            Sound.shared.play("fail")
            return
        }
        guard solved else {
            showMessage("\(GameState.shared.txt("الباب مقفل", "Door locked")): \(LevelData.clue(cfg, ar: GameState.shared.arabic))")
            Sound.shared.play("fail")
            return
        }
        finishLevel()
    }

    private func toggleSwitch(_ node: GameNode) {
        node.value = 1 - node.value
        setColor(node, node.value == 1 ? Theme.mint : UIColor(red: 0.24, green: 0.08, blue: 0.08, alpha: 1), emission: node.value == 1 ? Theme.mint : nil)
        Sound.shared.play("keypad")
        let ok = interactables.filter { $0.kind == "switch" }.allSatisfy { $0.value == (cfg.switches[$0.index] ? 1 : 0) }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func checkSpot(_ node: GameNode) {
        if hasKey {
            showMessage(GameState.shared.txt("المفتاح معك، افتح الباب", "You have the key, open the door"))
            return
        }
        if node.index == cfg.hiddenIndex {
            hasKey = true
            keyLabel.text = "🔑"
            setColor(node, Theme.gold, emission: Theme.gold)
            Sound.shared.play("pickup")
            showMessage(GameState.shared.txt("وجدت المفتاح! افتح الباب", "Key found! Open the door"))
            unlock()
        } else {
            showMessage(GameState.shared.txt("لا يوجد شيء هنا", "Nothing here"))
        }
    }

    private func pushCrate(_ node: GameNode) {
        guard !platePositions.isEmpty else { return }
        node.value = (node.value + 1) % platePositions.count
        let p = platePositions[node.value]
        node.position = SCNVector3(p.x, 0.55, p.z)
        Sound.shared.play("step")
        let ok = interactables.filter { $0.kind == "crate" }.allSatisfy { $0.value == $0.index }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func rotateMirror(_ node: GameNode) {
        node.value = 1 - node.value
        setColor(node, node.value == 1 ? UIColor(red: 0.95, green: 0.45, blue: 0.10, alpha: 1) : UIColor(red: 0.10, green: 0.75, blue: 0.35, alpha: 1))
        Sound.shared.play("keypad")
        updateBeam()
        let ok = interactables.filter { $0.kind == "mirror" }.allSatisfy { $0.value == (cfg.mirrors[$0.index] ? 1 : 0) }
        if ok { unlock() } else { showMessage(GameState.shared.txt("دوّر المرايا حتى يصبح الشعاع أخضر", "Rotate mirrors until the beam is green")) }
    }

    private func updateBeam() {
        for node in beamNodes { node.removeFromParentNode() }
        beamNodes.removeAll()
        var points = [SCNVector3(-5.6, 2.15, -3.8)]
        for mirror in interactables where mirror.kind == "mirror" { points.append(mirror.position) }
        points.append(SCNVector3(0, 2.15, -5.55))
        let color: UIColor = solved
            ? UIColor(red: 0.22, green: 1.0, blue: 0.40, alpha: 1)
            : UIColor(red: 1.0, green: 0.42, blue: 0.08, alpha: 1)
        if points.count > 1 {
            for i in 0..<(points.count - 1) {
                let a = points[i]
                let b = points[i + 1]
                let dx = b.x - a.x
                let dz = b.z - a.z
                let length = sqrt(dx * dx + dz * dz)
                if length < 0.05 { continue }
                let node = box(SCNVector3(0.05, 0.05, length), SCNVector3((a.x + b.x) / 2, (a.y + b.y) / 2, (a.z + b.z) / 2), color, emissive: color)
                node.eulerAngles.y = atan2(dx, dz)
                beamNodes.append(node)
            }
        }
    }

    private func playMemory() {
        memoryBusy = true
        memoryStep = 0
        showMessage(GameState.shared.txt("تذكّر ترتيب الأضواء", "Remember the light order"))
        for i in 0..<cfg.sequence.count {
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.72 + 0.4) { [weak self] in
                guard let self = self else { return }
                if let node = self.interactables.first(where: { $0.kind == "orb" && $0.index == self.cfg.sequence[i] }) {
                    self.setColor(node, UIColor(red: 0.22, green: 0.95, blue: 1.0, alpha: 1), emission: UIColor(red: 0.15, green: 0.8, blue: 1.0, alpha: 1))
                    Sound.shared.play("keypad")
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.72 + 0.82) { [weak self] in
                guard let self = self else { return }
                if let node = self.interactables.first(where: { $0.kind == "orb" && $0.index == self.cfg.sequence[i] }) {
                    self.setColor(node, self.palette(i), emission: UIColor(red: 0.02, green: 0.08, blue: 0.16, alpha: 1))
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(cfg.sequence.count) * 0.72 + 1.0) { [weak self] in
            guard let self = self else { return }
            self.memoryBusy = false
            self.showMessage(GameState.shared.txt("الآن اضغط بالترتيب", "Now press in order"))
        }
    }

    private func pressOrb(_ node: GameNode) {
        guard !memoryBusy, !solved else { return }
        if node.index == cfg.sequence[memoryStep] {
            setColor(node, UIColor(red: 0.22, green: 1.0, blue: 0.42, alpha: 1), emission: UIColor(red: 0.1, green: 0.8, blue: 0.25, alpha: 1))
            Sound.shared.play("click")
            memoryStep += 1
            if memoryStep == cfg.sequence.count { unlock() }
        } else {
            Sound.shared.play("fail")
            showMessage(GameState.shared.txt("خطأ، إعادة العرض", "Wrong, replaying"))
            memoryStep = 0
            memoryBusy = true
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.8) { [weak self] in self?.playMemory() }
        }
    }

    private func rotateValve(_ node: GameNode) {
        node.value = (node.value + 1) % 10
        Sound.shared.play("keypad")
        let ok = interactables.filter { $0.kind == "valve" }.allSatisfy { $0.value == cfg.valves[$0.index] }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func tapWire(_ node: GameNode) {
        if node.kind == "wireL" {
            wireFrom = node
            showMessage(GameState.shared.txt("اختر الطرف المقابل", "Choose the matching end"))
            return
        }
        guard let from = wireFrom else {
            showMessage(GameState.shared.txt("اختر طرفاً أولاً", "Choose a left end first"))
            return
        }
        if let source = from.payload.first, source == cfg.wires[node.index], !wireDone.contains(node.index) {
            wireDone.insert(node.index)
            setColor(from, palette(node.index), emission: Theme.mint)
            setColor(node, palette(node.index), emission: Theme.mint)
            Sound.shared.play("pickup")
            wireFrom = nil
            if wireDone.count == 4 { unlock() }
        } else {
            Sound.shared.play("fail")
            showMessage(GameState.shared.txt("لون غير مطابق", "Wrong color"))
            wireFrom = nil
        }
    }

    private func pressSymbol(_ node: GameNode) {
        guard !solved else { return }
        if node.payload.first == cfg.symbols[symbolStep] {
            setColor(node, palette(node.index), emission: Theme.mint)
            Sound.shared.play("click")
            symbolStep += 1
            if symbolStep == cfg.symbols.count { unlock() }
        } else {
            Sound.shared.play("fail")
            symbolStep = 0
            showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
        }
    }

    private func rotateSafe(_ node: GameNode) {
        node.value = (node.value + 1) % 10
        Sound.shared.play("keypad")
        let ok = interactables.filter { $0.kind == "safe" }.allSatisfy { $0.value == cfg.safeCode[$0.index] }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func unlock() {
        guard !solved else { return }
        solved = true
        setColor(doorNode, UIColor(red: 0.10, green: 0.66, blue: 0.32, alpha: 1), emission: Theme.mint)
        if cfg.kind == .laser { updateBeam() }
        keyLabel.text = "🔓"
        Sound.shared.play("door")
        showMessage(GameState.shared.txt("الباب مفتوح! اضغط عليه للهروب", "Door open! Press it to escape"))
    }

    // MARK: - Tools and overlays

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
        showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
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
        showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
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
        finishLevel()
    }

    private func showKeypad() {
        guard overlay == nil else { return }
        paused = true
        keypadBuffer = ""
        let shade = UIView(frame: view.bounds)
        shade.backgroundColor = UIColor.black.withAlphaComponent(0.76)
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
        let display = makeLabel(String(repeating: "_", count: cfg.code.count), size: 42, color: Theme.mint, weight: .bold)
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
                        if self.keypadBuffer == self.cfg.code {
                            Sound.shared.play("success")
                            self.closeOverlay()
                            self.unlock()
                        } else {
                            Sound.shared.play("fail")
                            self.keypadBuffer = ""
                            display.text = GameState.shared.txt("رمز خاطئ", "Wrong code")
                            return
                        }
                    } else if self.keypadBuffer.count < self.cfg.code.count {
                        self.keypadBuffer += key
                        Sound.shared.play("keypad")
                    }
                    var text = self.keypadBuffer
                    while text.count < self.cfg.code.count { text += "_" }
                    display.text = text
                }, height: 56, style: key == "OK" ? .primary : .secondary))
            }
            grid.addArrangedSubview(line)
        }
        grid.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(grid)
        let close = makeButton(GameState.shared.txt("إغلاق", "Close"), { [weak self] in self?.closeOverlay() }, height: 46, style: .secondary)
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
    }

    private func finishLevel() {
        guard !GameState.shared.finished else { return }
        displayLink?.invalidate()
        let ratio = timeLeft / Float(cfg.time)
        let stars = hintsUsed == 0 && ratio > 0.6 ? 3 : (ratio > 0.25 ? 2 : 1)
        GameState.shared.finish(stars)
        navigationController?.pushViewController(WinViewController(), animated: true)
    }

    private func failLevel() {
        displayLink?.invalidate()
        Sound.shared.play("fail")
        navigationController?.pushViewController(FailViewController(), animated: true)
    }
}
