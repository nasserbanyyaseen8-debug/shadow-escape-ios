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
    private var player = SCNVector3(0, 0, 3.6)
    private var yaw: Float = 0
    private var pitch: Float = 0
    private var joy = CGVector(dx: 0, dy: 0)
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

    private var timeLabel = UILabel()
    private var messageLabel = UILabel()
    private var focusLabel = UILabel()
    private var keyLabel = UILabel()
    private var interactButton = UIButton()
    private var overlay: UIView?
    private var keypadBuffer = ""

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .black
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

    // MARK: Scene

    private func setupScene() {
        scnView = SCNView(frame: view.bounds)
        scnView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        scnView.backgroundColor = UIColor(red: 0.01, green: 0.02, blue: 0.05, alpha: 1)
        scnView.allowsCameraControl = false
        scnView.antialiasingMode = .multisampling4X
        scnView.preferredFramesPerSecond = 60
        view.addSubview(scnView)
        scene = SCNScene()
        scene.background.contents = UIColor(red: 0.01, green: 0.02, blue: 0.05, alpha: 1)
        scnView.scene = scene
        let camera = SCNCamera()
        camera.fieldOfView = 74
        cameraNode.camera = camera
        cameraNode.position = SCNVector3(player.x, 1.6, player.z)
        scene.rootNode.addChildNode(cameraNode)
        let amb = SCNLight()
        amb.type = .ambient
        amb.color = UIColor(white: 0.65, alpha: 1)
        amb.intensity = 700
        let ambNode = SCNNode()
        ambNode.light = amb
        scene.rootNode.addChildNode(ambNode)
        let omni = SCNLight()
        omni.type = .omni
        omni.color = UIColor(red: 0.75, green: 0.88, blue: 1, alpha: 1)
        omni.intensity = 900
        let omniNode = SCNNode()
        omniNode.light = omni
        omniNode.position = SCNVector3(0, 3.6, 0)
        scene.rootNode.addChildNode(omniNode)
        addSpot(SCNVector3(-3.2, 3.9, -2.0), UIColor(red: 0.70, green: 0.86, blue: 1.0, alpha: 1), 420)
        addSpot(SCNVector3(3.2, 3.9, 1.2), UIColor(red: 1.0, green: 0.82, blue: 0.62, alpha: 1), 360)
    }

    private func addSpot(_ pos: SCNVector3, _ color: UIColor, _ intensity: CGFloat) {
        let light = SCNLight()
        light.type = .spot
        light.color = color
        light.intensity = intensity
        light.spotOuterAngle = 75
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
        let g = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.015)
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.roughness.contents = 0.78
        if let e = emissive {
            m.emission.contents = e
            m.emission.intensity = 1.0
        }
        let n = SCNNode(geometry: g)
        n.geometry?.materials = [m]
        n.position = pos
        scene.rootNode.addChildNode(n)
        return n
    }

    private func checkerTexture(_ a: UIColor, _ b: UIColor, squares: Int = 8) -> UIImage {
        let side: CGFloat = 256
        return UIGraphicsImageRenderer(size: CGSize(width: side, height: side)).image { ctx in
            a.setFill()
            ctx.fill(CGRect(x: 0, y: 0, width: side, height: side))
            b.setFill()
            let s = side / CGFloat(squares)
            for row in 0..<squares {
                for col in 0..<squares where (row + col) % 2 == 0 {
                    ctx.fill(CGRect(x: CGFloat(col) * s, y: CGFloat(row) * s, width: s, height: s))
                }
            }
        }
    }

    @discardableResult
    private func texturedBox(_ size: SCNVector3, _ pos: SCNVector3, _ texture: UIImage, repeat r: CGFloat) -> SCNNode {
        let g = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.01)
        let m = SCNMaterial()
        m.diffuse.contents = texture
        m.diffuse.contentsTransform = SCNMatrix4MakeScale(Float(r), Float(r), 1)
        m.roughness.contents = 0.86
        let n = SCNNode(geometry: g)
        n.geometry?.materials = [m]
        n.position = pos
        scene.rootNode.addChildNode(n)
        return n
    }

    @discardableResult
    private func interactable(_ kind: String, _ index: Int, _ label: String, _ size: SCNVector3, _ pos: SCNVector3, _ color: UIColor, sphere: Bool = false) -> GameNode {
        let g: SCNGeometry
        if sphere {
            g = SCNSphere(radius: CGFloat(max(size.x, size.y, size.z) / 2))
        } else {
            g = SCNBox(width: CGFloat(size.x), height: CGFloat(size.y), length: CGFloat(size.z), chamferRadius: 0.03)
        }
        let m = SCNMaterial()
        m.diffuse.contents = color
        m.roughness.contents = 0.55
        m.emission.contents = UIColor.black
        g.materials = [m]
        let n = GameNode()
        n.geometry = g
        n.position = pos
        n.kind = kind
        n.index = index
        n.label = label
        n.baseColor = color
        scene.rootNode.addChildNode(n)
        interactables.append(n)
        return n
    }

    private func setColor(_ n: GameNode, _ color: UIColor, emission: UIColor? = nil) {
        n.baseColor = color
        tint(n, color, emission: emission)
    }

    private func tint(_ n: SCNNode, _ color: UIColor, emission: UIColor? = nil) {
        guard let m = n.geometry?.firstMaterial else { return }
        m.diffuse.contents = color
        if let e = emission {
            m.emission.contents = e
            m.emission.intensity = 1.2
        } else {
            m.emission.contents = UIColor.black
            m.emission.intensity = 0
        }
    }

    private func setupRoom() {
        let floorTex = checkerTexture(UIColor(red: 0.09, green: 0.10, blue: 0.13, alpha: 1), UIColor(red: 0.14, green: 0.16, blue: 0.20, alpha: 1), squares: 8)
        let wallTex = checkerTexture(UIColor(red: 0.08, green: 0.11, blue: 0.18, alpha: 1), UIColor(red: 0.12, green: 0.16, blue: 0.25, alpha: 1), squares: 6)
        texturedBox(SCNVector3(14, 0.2, 12), SCNVector3(0, -0.1, 0), floorTex, repeat: 5)
        texturedBox(SCNVector3(14, 0.2, 12), SCNVector3(0, 4.3, 0), floorTex, repeat: 5)
        texturedBox(SCNVector3(14, 4.2, 0.2), SCNVector3(0, 2.0, -6), wallTex, repeat: 3)
        texturedBox(SCNVector3(14, 4.2, 0.2), SCNVector3(0, 2.0, 6), wallTex, repeat: 3)
        texturedBox(SCNVector3(0.2, 4.2, 12), SCNVector3(-7, 2, 0), wallTex, repeat: 3)
        texturedBox(SCNVector3(0.2, 4.2, 12), SCNVector3(7, 2, 0), wallTex, repeat: 3)
        box(SCNVector3(2.6, 3.4, 0.25), SCNVector3(0, 1.7, -5.85), UIColor(red: 0.05, green: 0.06, blue: 0.09, alpha: 1))
        box(SCNVector3(2.5, 3.4, 0.35), SCNVector3(0, 1.7, -5.86), UIColor(red: 0.16, green: 0.18, blue: 0.24, alpha: 1))
        doorNode = interactable("door", 0, GameState.shared.txt("الباب", "Door"), SCNVector3(2.1, 3.0, 0.3), SCNVector3(0, 1.55, -5.62), UIColor(red: 0.32, green: 0.14, blue: 0.08, alpha: 1))
        box(SCNVector3(0.16, 0.16, 0.18), SCNVector3(0.74, 1.45, -5.40), UIColor(red: 0.95, green: 0.78, blue: 0.28, alpha: 1), emissive: UIColor(red: 0.45, green: 0.30, blue: 0.03, alpha: 1))
        box(SCNVector3(1.8, 0.06, 0.5), SCNVector3(-3.2, 4.16, -2.0), UIColor(red: 0.65, green: 0.82, blue: 1.0, alpha: 1), emissive: UIColor(red: 0.35, green: 0.55, blue: 0.85, alpha: 1))
        box(SCNVector3(1.8, 0.06, 0.5), SCNVector3(3.2, 4.16, 1.2), UIColor(red: 1.0, green: 0.82, blue: 0.58, alpha: 1), emissive: UIColor(red: 0.55, green: 0.35, blue: 0.15, alpha: 1))
        box(SCNVector3(2.4, 0.14, 1.1), SCNVector3(0, 0.85, 2.2), UIColor(red: 0.30, green: 0.19, blue: 0.12, alpha: 1))
        box(SCNVector3(2.7, 2.2, 0.3), SCNVector3(-4.6, 1.4, 5.4), UIColor(red: 0.15, green: 0.19, blue: 0.27, alpha: 1))
        box(SCNVector3(1.4, 1.5, 0.8), SCNVector3(4.8, 0.75, 4.9), UIColor(red: 0.20, green: 0.16, blue: 0.24, alpha: 1))
        box(SCNVector3(1.7, 1.1, 0.1), SCNVector3(-2.4, 2.2, -5.75), UIColor(red: 0.36, green: 0.20, blue: 0.30, alpha: 1))
    }

    // MARK: Puzzles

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
        let n = cfg.switches.count
        for i in 0..<n {
            let x = -3.2 + Float(i) * (6.4 / Float(max(1, n - 1)))
            let target = cfg.switches[i]
            let node = interactable("switch", i, "\(GameState.shared.txt("مفتاح", "Switch")) \(i+1)", SCNVector3(0.62, 0.62, 0.22), SCNVector3(x, 1.8, -5.34), target ? UIColor(red: 0.20, green: 0.06, blue: 0.07, alpha: 1) : UIColor(red: 0.10, green: 0.65, blue: 0.30, alpha: 1))
            node.value = target ? 0 : 1
        }
    }

    private func setupKeypad() {
        let k = interactable("keypad", 0, GameState.shared.txt("لوحة الأرقام", "Keypad"), SCNVector3(0.9, 1.2, 0.2), SCNVector3(3.8, 1.7, -5.34), UIColor(red: 0.05, green: 0.24, blue: 0.40, alpha: 1))
        setColor(k, UIColor(red: 0.05, green: 0.24, blue: 0.40, alpha: 1), emission: UIColor(red: 0.02, green: 0.12, blue: 0.22, alpha: 1))
    }

    private func setupHidden() {
        let pos = [
            SCNVector3(-5.4, 1.7, -4.4), SCNVector3(-3.4, 1.2, -5.34), SCNVector3(-1.2, 2.3, -5.34),
            SCNVector3(1.2, 1.6, -5.34), SCNVector3(3.4, 1.2, -5.34), SCNVector3(5.4, 2.0, -4.4),
            SCNVector3(-5.6, 1.4, 1.0), SCNVector3(5.6, 1.5, 1.2),
        ]
        let names = GameState.shared.arabic ? spotNamesAr : spotNamesEn
        for i in 0..<8 {
            _ = interactable("spot", i, names[i], SCNVector3(0.6, 0.6, 0.6), pos[i], UIColor(red: 0.23, green: 0.26, blue: 0.34, alpha: 1), sphere: true)
        }
    }

    private func setupCrates() {
        let n = cfg.crates.count
        for i in 0..<n {
            let x = -3.6 + Float(i) * (7.2 / Float(max(1, n - 1)))
            platePositions.append(SCNVector3(x, 0.10, 0.8))
            box(SCNVector3(1.15, 0.08, 1.15), platePositions[i], palette(i).withAlphaComponent(0.65))
        }
        for (crateIndex, plate) in cfg.crates.enumerated() {
            let p = platePositions[plate]
            let node = interactable("crate", crateIndex, "\(GameState.shared.txt("صندوق", "Crate")) \(crateIndex+1)", SCNVector3(0.85, 0.85, 0.85), SCNVector3(p.x, 0.55, p.z), palette(crateIndex))
            node.value = plate
        }
    }

    private func setupLaser() {
        let n = cfg.mirrors.count
        for i in 0..<n {
            let x = -3.5 + Float(i) * (7.0 / Float(max(1, n - 1)))
            let target = cfg.mirrors[i]
            let node = interactable("mirror", i, "\(GameState.shared.txt("مرآة", "Mirror")) \(i+1)", SCNVector3(0.5, 0.8, 0.4), SCNVector3(x, 2.15, -3.8), target ? UIColor(red: 0.95, green: 0.45, blue: 0.10, alpha: 1) : UIColor(red: 0.10, green: 0.75, blue: 0.35, alpha: 1))
            node.value = target ? 0 : 1
        }
        box(SCNVector3(0.5, 0.5, 0.5), SCNVector3(-5.6, 2.15, -3.8), UIColor(red: 0.85, green: 0.18, blue: 0.10, alpha: 1))
        updateBeam()
    }

    private func setupMemory() {
        let n = cfg.sequence.count
        for i in 0..<n {
            let a = 2 * .pi * Float(i) / Float(n)
            let p = SCNVector3(cos(a) * 2.3, 1.4 + sin(a * 2) * 0.25, 0.5 + sin(a) * 1.4)
            let node = interactable("orb", i, "\(GameState.shared.txt("ضوء", "Light")) \(i+1)", SCNVector3(0.7, 0.7, 0.7), p, palette(i), sphere: true)
            setColor(node, palette(i), emission: UIColor(red: 0.02, green: 0.08, blue: 0.16, alpha: 1))
        }
        playMemory()
    }

    private func setupValves() {
        for i in 0..<4 {
            let x = -2.7 + Float(i) * 1.8
            let target = cfg.valves[i]
            let node = interactable("valve", i, "\(GameState.shared.txt("صمام", "Valve")) \(i+1)", SCNVector3(0.7, 0.7, 0.35), SCNVector3(x, 1.7, -5.34), palette(i))
            node.value = (target + 3) % 10
        }
    }

    private func setupWires() {
        for i in 0..<4 {
            let y = 2.5 - Float(i) * 0.65
            let l = interactable("wireL", i, "\(GameState.shared.txt("طرف", "End")) \(i+1)", SCNVector3(0.45, 0.45, 0.35), SCNVector3(-4.5, y, -5.34), palette(i), sphere: true)
            l.payload = [i]
            let r = interactable("wireR", i, "\(GameState.shared.txt("طرف", "End")) \(i+1)", SCNVector3(0.45, 0.45, 0.35), SCNVector3(4.5, y, -5.34), palette(cfg.wires[i]), sphere: true)
            r.payload = [i]
        }
    }

    private func setupSymbols() {
        for i in 0..<5 {
            let x = -3.2 + Float(i) * 1.6
            let node = interactable("symbol", i, symbolSet[i], SCNVector3(0.8, 0.8, 0.3), SCNVector3(x, 1.9, -5.34), palette(i))
            node.payload = [i]
        }
    }

    private func setupSafe() {
        for i in 0..<3 {
            let x = -1.8 + Float(i) * 1.8
            let node = interactable("safe", i, "\(GameState.shared.txt("قرص", "Dial")) \(i+1)", SCNVector3(1.0, 1.0, 0.4), SCNVector3(x, 1.8, -5.30), UIColor(red: 0.22, green: 0.24, blue: 0.30, alpha: 1), sphere: true)
            node.value = (cfg.safeCode[i] + 5) % 10
        }
    }

    private func palette(_ i: Int) -> UIColor {
        let c: [UIColor] = [
            UIColor(red: 0.88, green: 0.26, blue: 0.28, alpha: 1),
            UIColor(red: 0.22, green: 0.62, blue: 0.95, alpha: 1),
            UIColor(red: 0.95, green: 0.76, blue: 0.20, alpha: 1),
            UIColor(red: 0.25, green: 0.82, blue: 0.45, alpha: 1),
            UIColor(red: 0.68, green: 0.38, blue: 0.90, alpha: 1),
        ]
        return c[i % c.count]
    }

    // MARK: HUD + input

    private func setupHUD() {
        let top = UIView()
        top.backgroundColor = UIColor.black.withAlphaComponent(0.45)
        top.layer.cornerRadius = 14
        top.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(top)
        NSLayoutConstraint.activate([
            top.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 22),
            top.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -22),
            top.topAnchor.constraint(equalTo: view.safeAreaLayoutGuide.topAnchor, constant: 8),
            top.heightAnchor.constraint(equalToConstant: 56),
        ])
        let title = makeLabel(LevelData.title(GameState.shared.chapter, GameState.shared.level, ar: GameState.shared.arabic), size: 19, color: UIColor(red: 0.65, green: 0.9, blue: 1, alpha: 1), weight: .bold)
        title.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(title)
        timeLabel = makeLabel("⏱ \(cfg.time)", size: 24, color: UIColor(red: 1, green: 0.86, blue: 0.35, alpha: 1), weight: .bold)
        timeLabel.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(timeLabel)
        keyLabel = makeLabel("🔒", size: 24, color: .white)
        keyLabel.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(keyLabel)
        let pause = makeButton(GameState.shared.txt("إيقاف", "Pause"), { [weak self] in self?.showPause() }, height: 42)
        pause.titleLabel?.font = UIFont.systemFont(ofSize: 15, weight: .bold)
        pause.translatesAutoresizingMaskIntoConstraints = false
        top.addSubview(pause)
        NSLayoutConstraint.activate([
            title.leadingAnchor.constraint(equalTo: top.leadingAnchor, constant: 14),
            title.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            timeLabel.centerXAnchor.constraint(equalTo: top.centerXAnchor),
            timeLabel.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            keyLabel.trailingAnchor.constraint(equalTo: pause.leadingAnchor, constant: -18),
            keyLabel.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            pause.trailingAnchor.constraint(equalTo: top.trailingAnchor, constant: -8),
            pause.centerYAnchor.constraint(equalTo: top.centerYAnchor),
            pause.widthAnchor.constraint(equalToConstant: 110),
        ])
        let tools = UIStackView()
        tools.axis = .horizontal
        tools.spacing = 8
        tools.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(tools)
        NSLayoutConstraint.activate([
            tools.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 22),
            tools.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 8),
        ])
        tools.addArrangedSubview(makeButton(GameState.shared.txt("تلميح", "Hint"), { [weak self] in self?.useHint() }, height: 44))
        tools.addArrangedSubview(makeButton("+60s", { [weak self] in self?.useTime() }, height: 44))
        tools.addArrangedSubview(makeButton(GameState.shared.txt("تخطي", "Skip"), { [weak self] in self?.skipLevel() }, height: 44))
        interactButton = makeButton(GameState.shared.txt("تفاعل", "INTERACT"), { [weak self] in self?.interact() }, height: 84)
        interactButton.titleLabel?.font = UIFont.systemFont(ofSize: 20, weight: .bold)
        interactButton.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(interactButton)
        NSLayoutConstraint.activate([
            interactButton.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -28),
            interactButton.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            interactButton.widthAnchor.constraint(equalToConstant: 230),
        ])
        messageLabel = makeLabel("", size: 19, color: .white)
        messageLabel.textAlignment = .center
        messageLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(messageLabel)
        NSLayoutConstraint.activate([
            messageLabel.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 170),
            messageLabel.trailingAnchor.constraint(equalTo: view.trailingAnchor, constant: -260),
            messageLabel.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -26),
        ])
        focusLabel = makeLabel("", size: 16, color: UIColor(red: 0.65, green: 0.9, blue: 1, alpha: 1))
        focusLabel.textAlignment = .center
        focusLabel.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(focusLabel)
        NSLayoutConstraint.activate([
            focusLabel.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            focusLabel.topAnchor.constraint(equalTo: top.bottomAnchor, constant: 14),
        ])
        let cross = makeLabel("✛", size: 38, color: UIColor.white.withAlphaComponent(0.75))
        cross.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(cross)
        NSLayoutConstraint.activate([
            cross.centerXAnchor.constraint(equalTo: view.centerXAnchor),
            cross.centerYAnchor.constraint(equalTo: view.centerYAnchor),
        ])
        joystickBase.backgroundColor = UIColor.black.withAlphaComponent(0.22)
        joystickBase.layer.cornerRadius = 62
        joystickBase.layer.borderWidth = 2
        joystickBase.layer.borderColor = UIColor.white.withAlphaComponent(0.25).cgColor
        joystickBase.translatesAutoresizingMaskIntoConstraints = false
        view.addSubview(joystickBase)
        NSLayoutConstraint.activate([
            joystickBase.leadingAnchor.constraint(equalTo: view.leadingAnchor, constant: 24),
            joystickBase.bottomAnchor.constraint(equalTo: view.bottomAnchor, constant: -24),
            joystickBase.widthAnchor.constraint(equalToConstant: 124),
            joystickBase.heightAnchor.constraint(equalToConstant: 124),
        ])
        joystickKnob.backgroundColor = UIColor(red: 0.55, green: 0.88, blue: 1, alpha: 0.55)
        joystickKnob.layer.cornerRadius = 26
        joystickKnob.translatesAutoresizingMaskIntoConstraints = false
        joystickBase.addSubview(joystickKnob)
        NSLayoutConstraint.activate([
            joystickKnob.centerXAnchor.constraint(equalTo: joystickBase.centerXAnchor),
            joystickKnob.centerYAnchor.constraint(equalTo: joystickBase.centerYAnchor),
            joystickKnob.widthAnchor.constraint(equalToConstant: 52),
            joystickKnob.heightAnchor.constraint(equalToConstant: 52),
        ])
    }

    private func setupGestures() {
        view.isUserInteractionEnabled = true
        lookPan = UIPanGestureRecognizer(target: self, action: #selector(look(_:)))
        lookPan.delegate = self
        view.addGestureRecognizer(lookPan)
        joyPan = UIPanGestureRecognizer(target: self, action: #selector(moveJoystick(_:)))
        joyPan.delegate = self
        view.addGestureRecognizer(joyPan)
        centerTap = UITapGestureRecognizer(target: self, action: #selector(centerTapped(_:)))
        centerTap.delegate = self
        view.addGestureRecognizer(centerTap)
    }

    func gestureRecognizer(_ g: UIGestureRecognizer, shouldReceive touch: UITouch) -> Bool {
        if touch.view is UIButton { return false }
        let p = touch.location(in: view)
        let split = view.bounds.width * 0.40
        if g === joyPan { return p.x < split }
        if g === lookPan {
            if p.x < split { return false }
            if interactButton.frame.contains(p) { return false }
            return true
        }
        if g === centerTap {
            let c = CGPoint(x: view.bounds.midX, y: view.bounds.midY)
            return abs(p.x - c.x) < 100 && abs(p.y - c.y) < 100
        }
        return true
    }

    @objc private func look(_ g: UIPanGestureRecognizer) {
        guard !paused, overlay == nil else { return }
        let t = g.translation(in: view)
        g.setTranslation(.zero, in: view)
        let s = Float(GameState.shared.save.sensitivity)
        yaw -= Float(t.x) * 0.0032 * s
        pitch = max(-1.1, min(1.1, pitch - Float(t.y) * 0.0032 * s))
    }

    @objc private func moveJoystick(_ g: UIPanGestureRecognizer) {
        guard !paused, overlay == nil else { return }
        let t = g.translation(in: view)
        let r: CGFloat = 62
        let dx = max(-r, min(r, t.x))
        let dy = max(-r, min(r, t.y))
        let mag = sqrt(dx * dx + dy * dy)
        let scale = mag > r ? r / mag : 1
        let kx = dx * scale
        let ky = dy * scale
        joy = CGVector(dx: kx / r, dy: -ky / r)
        joystickKnob.transform = CGAffineTransform(translationX: kx, y: ky)
        if g.state == .ended || g.state == .cancelled {
            joy = .zero
            joystickKnob.transform = .identity
        }
    }

    @objc private func centerTapped(_ g: UITapGestureRecognizer) { interact() }

    @objc private func tick(_ link: CADisplayLink) {
        let now = link.timestamp
        let dt = lastTS == 0 ? 0 : Float(min(0.05, now - lastTS))
        lastTS = now
        guard !paused, overlay == nil, !solved else { updateFocus(); return }
        timeLeft -= dt
        if timeLeft <= 0 { failLevel(); return }
        timeLabel.text = "⏱ \(max(0, Int(timeLeft)))"
        let f = SCNVector3(sin(yaw), 0, -cos(yaw))
        let r = SCNVector3(cos(yaw), 0, sin(yaw))
        let sp: Float = 3.2 * dt
        let jx = Float(joy.dx)
        let jy = Float(joy.dy)
        let mx: Float = (f.x * jy + r.x * jx) * sp
        let mz: Float = (f.z * jy + r.z * jx) * sp
        player.x = max(-5.4, min(5.4, player.x + mx))
        player.z = max(-4.7, min(4.7, player.z + mz))
        let moveMag = min(1.0, sqrt(jx * jx + jy * jy))
        let bob = Float(sin(now * 9.0)) * 0.018 * moveMag
        cameraNode.position = SCNVector3(player.x, 1.6 + bob, player.z)
        cameraNode.eulerAngles = SCNVector3(pitch, yaw, 0)
        updateFocus()
    }

    private func updateFocus() {
        let p = CGPoint(x: scnView.bounds.midX, y: scnView.bounds.midY)
        let hits = scnView.hitTest(p, options: [SCNHitTestOption.searchMode: 1, SCNHitTestOption.boundingBoxOnly: false])
        var found: GameNode? = nil
        for h in hits {
            var n: SCNNode? = h.node
            while let cur = n {
                if let gn = cur as? GameNode { found = gn; break }
                n = cur.parent
            }
            if found != nil { break }
        }
        if focus !== found {
            if let old = focus { tint(old, old.baseColor) }
            focus = found
            if let f = focus {
                tint(f, f.baseColor, emission: UIColor(red: 0.25, green: 0.8, blue: 1, alpha: 1))
            }
        }
        focusLabel.text = found?.label ?? ""
        interactButton.setTitle(found?.label ?? GameState.shared.txt("تفاعل", "INTERACT"), for: .normal)
    }

    private func showMessage(_ s: String) { messageLabel.text = s }

    // MARK: Interaction

    private func interact() {
        guard !paused, overlay == nil, !solved else { return }
        guard let n = focus else { return }
        Sound.shared.play("click")
        switch n.kind {
        case "door": tryDoor()
        case "switch": toggleSwitch(n)
        case "keypad": showKeypad()
        case "spot": checkSpot(n)
        case "crate": pushCrate(n)
        case "mirror": rotateMirror(n)
        case "orb": pressOrb(n)
        case "valve": rotateValve(n)
        case "wire": tapWire(n)
        case "symbol": pressSymbol(n)
        case "safe": rotateSafe(n)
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
            showMessage(GameState.shared.txt("الباب مقفل: \(LevelData.clue(cfg, ar: GameState.shared.arabic))", "Locked: \(LevelData.clue(cfg, ar: GameState.shared.arabic))"))
            Sound.shared.play("fail")
            return
        }
        finishLevel()
    }

    private func toggleSwitch(_ n: GameNode) {
        n.value = 1 - n.value
        setColor(n, n.value == 1 ? UIColor(red: 0.10, green: 0.72, blue: 0.34, alpha: 1) : UIColor(red: 0.24, green: 0.07, blue: 0.08, alpha: 1), emission: n.value == 1 ? UIColor(red: 0.04, green: 0.45, blue: 0.16, alpha: 1) : nil)
        Sound.shared.play("keypad")
        var ok = true
        for s in interactables where s.kind == "switch" {
            if s.value != (cfg.switches[s.index] ? 1 : 0) { ok = false }
        }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func checkSpot(_ n: GameNode) {
        if hasKey { showMessage(GameState.shared.txt("المفتاح معك، افتح الباب", "You have the key, open the door")); return }
        if n.index == cfg.hiddenIndex {
            hasKey = true
            keyLabel.text = "🔑"
            setColor(n, UIColor(red: 1, green: 0.85, blue: 0.25, alpha: 1), emission: UIColor(red: 0.7, green: 0.5, blue: 0.05, alpha: 1))
            Sound.shared.play("pickup")
            showMessage(GameState.shared.txt("وجدت المفتاح! اذهب للباب", "Key found! Go to the door"))
            unlock()
        } else {
            showMessage(GameState.shared.txt("لا يوجد شيء هنا", "Nothing here"))
        }
    }

    private func pushCrate(_ n: GameNode) {
        guard !platePositions.isEmpty else { return }
        n.value = (n.value + 1) % platePositions.count
        let p = platePositions[n.value]
        n.position = SCNVector3(p.x, 0.55, p.z)
        Sound.shared.play("step")
        var ok = true
        for c in interactables where c.kind == "crate" {
            if c.value != c.index { ok = false }
        }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func rotateMirror(_ n: GameNode) {
        n.value = 1 - n.value
        setColor(n, n.value == 1 ? UIColor(red: 0.95, green: 0.45, blue: 0.10, alpha: 1) : UIColor(red: 0.10, green: 0.75, blue: 0.35, alpha: 1))
        Sound.shared.play("keypad")
        updateBeam()
        var ok = true
        for m in interactables where m.kind == "mirror" {
            if m.value != (cfg.mirrors[m.index] ? 1 : 0) { ok = false }
        }
        if ok { unlock() } else { showMessage(GameState.shared.txt("دوّر المرايا حتى يصبح الشعاع أخضر", "Rotate mirrors until the beam is green")) }
    }

    private func updateBeam() {
        for n in beamNodes { n.removeFromParentNode() }
        beamNodes.removeAll()
        var pts = [SCNVector3(-5.6, 2.15, -3.8)]
        for m in interactables where m.kind == "mirror" { pts.append(m.position) }
        pts.append(SCNVector3(0, 2.15, -5.55))
        let c: UIColor = solved
            ? UIColor(red: 0.2, green: 1, blue: 0.35, alpha: 1)
            : UIColor(red: 1, green: 0.42, blue: 0.08, alpha: 1)
        if pts.count > 1 {
            for i in 0..<(pts.count - 1) {
                let a = pts[i], b = pts[i+1]
                let dx = b.x - a.x, dz = b.z - a.z
                let len = sqrt(dx*dx + dz*dz)
                if len < 0.05 { continue }
                let n = box(SCNVector3(0.05, 0.05, len), SCNVector3((a.x+b.x)/2, (a.y+b.y)/2, (a.z+b.z)/2), c, emissive: c)
                n.eulerAngles.y = atan2(dx, dz)
                beamNodes.append(n)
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
                if let n = self.interactables.first(where: { $0.kind == "orb" && $0.index == self.cfg.sequence[i] }) {
                    self.setColor(n, UIColor(red: 0.2, green: 0.95, blue: 1, alpha: 1), emission: UIColor(red: 0.15, green: 0.8, blue: 1, alpha: 1))
                    Sound.shared.play("keypad")
                }
            }
            DispatchQueue.main.asyncAfter(deadline: .now() + Double(i) * 0.72 + 0.82) { [weak self] in
                guard let self = self else { return }
                if let n = self.interactables.first(where: { $0.kind == "orb" && $0.index == self.cfg.sequence[i] }) {
                    self.setColor(n, self.palette(i), emission: UIColor(red: 0.02, green: 0.08, blue: 0.16, alpha: 1))
                }
            }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + Double(cfg.sequence.count) * 0.72 + 1.0) { [weak self] in
            guard let self = self else { return }
            self.memoryBusy = false
            self.showMessage(GameState.shared.txt("الآن اضغط بالترتيب", "Now press in order"))
        }
    }

    private func pressOrb(_ n: GameNode) {
        guard !memoryBusy, !solved else { return }
        if n.index == cfg.sequence[memoryStep] {
            setColor(n, UIColor(red: 0.2, green: 1, blue: 0.4, alpha: 1), emission: UIColor(red: 0.1, green: 0.8, blue: 0.25, alpha: 1))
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

    private func rotateValve(_ n: GameNode) {
        n.value = (n.value + 1) % 10
        Sound.shared.play("keypad")
        var ok = true
        for v in interactables where v.kind == "valve" {
            if v.value != cfg.valves[v.index] { ok = false }
        }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func tapWire(_ n: GameNode) {
        if n.kind == "wireL" {
            wireFrom = n
            showMessage(GameState.shared.txt("اختر الطرف المقابل", "Choose the matching end"))
            return
        }
        guard let from = wireFrom else { showMessage(GameState.shared.txt("اختر طرفاً أولاً", "Choose a left end first")); return }
        if from.payload.first == cfg.wires[n.index] && !wireDone.contains(n.index) {
            wireDone.insert(n.index)
            setColor(from, palette(n.index), emission: UIColor(red: 0.1, green: 0.6, blue: 0.2, alpha: 1))
            setColor(n, palette(n.index), emission: UIColor(red: 0.1, green: 0.6, blue: 0.2, alpha: 1))
            Sound.shared.play("pickup")
            wireFrom = nil
            if wireDone.count == 4 { unlock() }
        } else {
            Sound.shared.play("fail")
            showMessage(GameState.shared.txt("لون غير مطابق", "Wrong color"))
            wireFrom = nil
        }
    }

    private func pressSymbol(_ n: GameNode) {
        guard !solved else { return }
        if n.payload.first == cfg.symbols[symbolStep] {
            setColor(n, palette(n.index), emission: UIColor(red: 0.1, green: 0.7, blue: 0.3, alpha: 1))
            Sound.shared.play("click")
            symbolStep += 1
            if symbolStep == cfg.symbols.count { unlock() }
        } else {
            Sound.shared.play("fail")
            symbolStep = 0
            showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
        }
    }

    private func rotateSafe(_ n: GameNode) {
        n.value = (n.value + 1) % 10
        Sound.shared.play("keypad")
        var ok = true
        for d in interactables where d.kind == "safe" {
            if d.value != cfg.safeCode[d.index] { ok = false }
        }
        if ok { unlock() } else { showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic)) }
    }

    private func unlock() {
        guard !solved else { return }
        solved = true
        setColor(doorNode, UIColor(red: 0.08, green: 0.62, blue: 0.28, alpha: 1), emission: UIColor(red: 0.04, green: 0.5, blue: 0.18, alpha: 1))
        if cfg.kind == .laser { updateBeam() }
        keyLabel.text = solved ? "🔓" : "🔒"
        Sound.shared.play("door")
        showMessage(GameState.shared.txt("الباب مفتوح! اضغط عليه للهروب", "Door open! Press it to escape"))
    }

    // MARK: Overlays

    private func showKeypad() {
        guard overlay == nil else { return }
        paused = true
        keypadBuffer = ""
        let o = UIView(frame: view.bounds)
        o.backgroundColor = UIColor.black.withAlphaComponent(0.72)
        view.addSubview(o)
        overlay = o
        let panel = UIView()
        panel.backgroundColor = UIColor(red: 0.04, green: 0.08, blue: 0.16, alpha: 0.98)
        panel.layer.cornerRadius = 22
        panel.layer.borderWidth = 2
        panel.layer.borderColor = UIColor(red: 0.3, green: 0.7, blue: 1, alpha: 0.6).cgColor
        panel.translatesAutoresizingMaskIntoConstraints = false
        o.addSubview(panel)
        NSLayoutConstraint.activate([
            panel.centerXAnchor.constraint(equalTo: o.centerXAnchor),
            panel.centerYAnchor.constraint(equalTo: o.centerYAnchor),
            panel.widthAnchor.constraint(equalToConstant: 430),
        ])
        let disp = makeLabel("____", size: 42, color: UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1), weight: .bold)
        disp.textAlignment = .center
        disp.tag = 91
        panel.addSubview(disp)
        let grid = UIStackView()
        grid.axis = .vertical
        grid.spacing = 8
        for row in [["1","2","3"], ["4","5","6"], ["7","8","9"], ["C","0","OK"]] {
            let h = UIStackView()
            h.axis = .horizontal
            h.distribution = .fillEqually
            h.spacing = 8
            for d in row {
                let b = makeButton(d, { [weak self] in
                    guard let self = self else { return }
                    if d == "C" { self.keypadBuffer = "" }
                    else if d == "OK" {
                        if self.keypadBuffer == self.cfg.code {
                            Sound.shared.play("success")
                            self.closeOverlay()
                            self.unlock()
                        } else {
                            Sound.shared.play("fail")
                            self.keypadBuffer = ""
                            disp.text = GameState.shared.txt("رمز خاطئ", "Wrong code")
                            return
                        }
                    } else if self.keypadBuffer.count < self.cfg.code.count {
                        self.keypadBuffer += d
                        Sound.shared.play("keypad")
                    }
                    self.updateKeypadDisplay(disp)
                }, height: 58)
                h.addArrangedSubview(b)
            }
            grid.addArrangedSubview(h)
        }
        grid.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(grid)
        let close = makeButton(GameState.shared.txt("إغلاق", "Close"), { [weak self] in self?.closeOverlay() }, height: 48)
        close.translatesAutoresizingMaskIntoConstraints = false
        panel.addSubview(close)
        NSLayoutConstraint.activate([
            disp.topAnchor.constraint(equalTo: panel.topAnchor, constant: 18),
            disp.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            disp.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            grid.topAnchor.constraint(equalTo: disp.bottomAnchor, constant: 16),
            grid.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            grid.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            close.topAnchor.constraint(equalTo: grid.bottomAnchor, constant: 12),
            close.leadingAnchor.constraint(equalTo: panel.leadingAnchor, constant: 18),
            close.trailingAnchor.constraint(equalTo: panel.trailingAnchor, constant: -18),
            close.bottomAnchor.constraint(equalTo: panel.bottomAnchor, constant: -18),
        ])
        updateKeypadDisplay(disp)
    }

    private func updateKeypadDisplay(_ l: UILabel) {
        var s = keypadBuffer
        while s.count < cfg.code.count { s += "_" }
        l.text = s
    }

    private func showPause() {
        guard overlay == nil else { return }
        paused = true
        let o = UIView(frame: view.bounds)
        o.backgroundColor = UIColor.black.withAlphaComponent(0.76)
        view.addSubview(o)
        overlay = o
        let v = UIStackView()
        v.axis = .vertical
        v.spacing = 14
        v.translatesAutoresizingMaskIntoConstraints = false
        o.addSubview(v)
        NSLayoutConstraint.activate([
            v.centerXAnchor.constraint(equalTo: o.centerXAnchor),
            v.centerYAnchor.constraint(equalTo: o.centerYAnchor),
            v.widthAnchor.constraint(equalToConstant: 420),
        ])
        v.addArrangedSubview(makeLabel(GameState.shared.txt("إيقاف مؤقت", "PAUSED"), size: 40, color: UIColor(red: 0.6, green: 0.9, blue: 1, alpha: 1), weight: .bold))
        v.addArrangedSubview(makeButton(GameState.shared.txt("متابعة", "Resume"), { [weak self] in self?.closeOverlay() }))
        v.addArrangedSubview(makeButton(GameState.shared.txt("إعادة الغرفة", "Restart"), { [weak self] in
            guard let self = self else { return }
            GameState.shared.finished = false
            var stack = self.navigationController?.viewControllers ?? []
            if !stack.isEmpty { stack[stack.count - 1] = GameViewController() }
            self.navigationController?.setViewControllers(stack, animated: false)
        }))
        v.addArrangedSubview(makeButton(GameState.shared.txt("الفصول", "Chapters"), { [weak self] in
            guard let self = self else { return }
            let root = self.navigationController?.viewControllers.first ?? MainMenuViewController()
            self.navigationController?.setViewControllers([root, ChapterViewController()], animated: true)
        }))
    }

    private func closeOverlay() {
        overlay?.removeFromSuperview()
        overlay = nil
        paused = false
    }

    private func useHint() {
        if solved { return }
        if !GameState.shared.save.spendItem("hint") {
            guard GameState.shared.save.spendGems(30) else {
                showMessage(GameState.shared.txt("تحتاج تلميحاً أو 30 جوهرة", "Need a hint or 30 gems"))
                return
            }
        }
        hintsUsed += 1
        Sound.shared.play("hint")
        showMessage(LevelData.clue(cfg, ar: GameState.shared.arabic))
    }

    private func useTime() {
        if solved { return }
        if !GameState.shared.save.spendItem("time") {
            guard GameState.shared.save.spendGems(45) else { showMessage(GameState.shared.txt("تحتاج 45 جوهرة", "Need 45 gems")); return }
        }
        timeLeft += 60
        showMessage(GameState.shared.txt("أضيف 60 ثانية", "+60 seconds"))
    }

    private func skipLevel() {
        if solved { return }
        if !GameState.shared.save.spendItem("skip") {
            guard GameState.shared.save.spendGems(90) else { showMessage(GameState.shared.txt("تحتاج 90 جوهرة", "Need 90 gems")); return }
        }
        solved = true
        finishLevel()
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
