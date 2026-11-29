import UIKit
import SpriteKit

final class DreamItemNode: SKSpriteNode {
    let itemId: String
    let value: Int
    let index: Int

    init(id: String, value: Int, index: Int, image: UIImage?) {
        self.itemId = id
        self.value = value
        self.index = index
        let texture = image.map { SKTexture(image: $0) }
        super.init(texture: texture, color: .clear, size: CGSize(width: 132, height: 132))
        name = "item"
        zPosition = 20
    }

    required init?(coder aDecoder: NSCoder) { fatalError("init(coder:) has not been implemented") }
}

protocol DreamSceneDelegate: AnyObject {
    func dreamScene(_ scene: DreamScene, collected item: String, value: Int, index: Int)
    func dreamScene(_ scene: DreamScene, combined output: String)
    func dreamSceneDidSolve(_ scene: DreamScene)
    func dreamSceneDidTapDoor(_ scene: DreamScene)
    func dreamScene(_ scene: DreamScene, message: String)
}

final class DreamScene: SKScene {
    weak var sceneDelegate: DreamSceneDelegate?
    var plan: LevelPlan!
    var viewSize: CGSize = UIScreen.main.bounds.size
    var panVector = CGVector.zero
    private(set) var isSolved = false

    private let world = SKNode()
    private let cameraNode = SKCameraNode()
    private var door: SKSpriteNode!
    private var itemNodes: [DreamItemNode] = []

    private var dragged: DreamItemNode?
    private var dragStart = CGPoint.zero
    private var nodeStart = CGPoint.zero
    private var didMoveNode = false
    private var lastTime: CFTimeInterval = 0

    private var puzzleStep = 0
    private var puzzleBusy = false

    private func bundledImage(_ name: String, _ folder: String) -> UIImage? {
        guard let url = Bundle.main.url(forResource: name, withExtension: "png", subdirectory: folder) else { return nil }
        return UIImage(contentsOfFile: url.path)
    }

    override func didMove(to view: SKView) {
        super.didMove(to: view)
        backgroundColor = Theme.deep
        self.camera = cameraNode
        cameraNode.position = .zero
        addChild(world)
        physicsWorld.gravity = CGVector(dx: 0, dy: -1.8)

        setupWorld()
        setupDoor()
        setupItems()
        if plan.kind == .memory { playMemory() }
        if let first = plan.collectibles.first {
            sceneDelegate?.dreamScene(self, message: LevelData.clue(plan))
            _ = first
        }
    }

    private func setupWorld() {
        let image = bundledImage("room\(plan.chapter)", "rooms")
        let bg = SKSpriteNode(texture: image.map { SKTexture(image: $0) })
        bg.size = CGSize(width: 2200, height: 1240)
        bg.zPosition = -20
        world.addChild(bg)

        world.physicsBody = SKPhysicsBody(edgeLoopFrom: CGRect(x: -1100, y: -620, width: 2200, height: 1240))
        world.physicsBody?.friction = 0.7
        world.physicsBody?.isDynamic = false

        // Subtle decorative shelves and stones.
        for i in 0..<6 {
            let shelf = SKSpriteNode(color: UIColor(white: 0.55, alpha: 0.10), size: CGSize(width: 300, height: 22))
            shelf.position = CGPoint(x: -820 + CGFloat(i % 3) * 620, y: 330 - CGFloat(i / 3) * 120)
            shelf.zPosition = -10
            world.addChild(shelf)
        }
        for i in 0..<9 {
            let stone = SKSpriteNode(color: UIColor(white: 0.60, alpha: 0.12), size: CGSize(width: 60, height: 36))
            stone.position = CGPoint(x: -900 + CGFloat(i) * 210, y: -500)
            stone.zPosition = -8
            world.addChild(stone)
        }
    }

    private func setupDoor() {
        let img = bundledImage("door", "ui")
        door = SKSpriteNode(texture: img.map { SKTexture(image: $0) })
        door.size = CGSize(width: 360, height: 680)
        door.position = CGPoint(x: 820, y: -10)
        door.zPosition = 5
        door.name = "door"
        door.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: 300, height: 620))
        door.physicsBody?.isDynamic = false
        world.addChild(door)
    }

    private func setupItems() {
        let count = plan.collectibles.count
        let columns = min(5, max(3, count))
        for (i, c) in plan.collectibles.enumerated() {
            let col = i % columns
            let row = i / columns
            let x = -760 + CGFloat(col) * 330 + CGFloat((i * 37) % 30)
            let y = 300 - CGFloat(row) * 245 + CGFloat((i * 53) % 24)
            let iconName: String
            if c.id == "digit" { iconName = "digit\(c.value)" }
            else if c.id == "rune" { iconName = "rune" }
            else if c.id == "orb" { iconName = "orb" }
            else { iconName = itemIcon(c.id) }

            let node = DreamItemNode(id: c.id, value: c.value, index: i, image: bundledImage(iconName, "items"))
            node.position = CGPoint(x: x, y: y)
            if plan.kind == .hidden && c.id == "key" { node.size = CGSize(width: 112, height: 112) }
            node.physicsBody = SKPhysicsBody(rectangleOf: CGSize(width: node.size.width * 0.72, height: node.size.height * 0.72))
            node.physicsBody?.mass = 0.5
            node.physicsBody?.friction = 0.75
            node.physicsBody?.restitution = 0.12
            node.physicsBody?.linearDamping = 0.25
            node.physicsBody?.allowsRotation = false
            world.addChild(node)
            itemNodes.append(node)

            let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
            if c.id == "digit" { label.text = String(c.value) }
            else if c.id == "rune" { label.text = runeSymbols[c.value % runeSymbols.count] }
            else { label.text = itemName(c.id) }
            label.fontSize = 20
            label.fontColor = Theme.cream
            label.position = CGPoint(x: 0, y: -node.size.height / 2 - 18)
            label.zPosition = -1
            node.addChild(label)
        }
    }

    // MARK: - Camera

    override func update(_ currentTime: TimeInterval) {
        let dt = lastTime == 0 ? 0 : min(0.05, currentTime - lastTime)
        lastTime = currentTime
        let speed = CGFloat(560 * dt)
        cameraNode.position.x += panVector.dx * speed
        cameraNode.position.y += panVector.dy * speed
        clampCamera()
    }

    private func clampCamera() {
        let halfW = viewSize.width / 2
        let halfH = viewSize.height / 2
        let minX = -1100 + halfW
        let maxX = 1100 - halfW
        let minY = -620 + halfH
        let maxY = 620 - halfH
        cameraNode.position.x = minX > maxX ? 0 : max(minX, min(maxX, cameraNode.position.x))
        cameraNode.position.y = minY > maxY ? 0 : max(minY, min(maxY, cameraNode.position.y))
    }

    // MARK: - Touches

    override func touchesBegan(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, !isSolved else { return }
        let p = touch.location(in: world)
        if let hit = itemNodes.reversed().first(where: { $0.contains(p) }) {
            dragged = hit
            dragStart = p
            nodeStart = hit.position
            didMoveNode = false
            hit.zPosition = 100
            hit.physicsBody?.isDynamic = false
            return
        }
        if door.contains(p) {
            Sound.shared.play("tap")
            sceneDelegate?.dreamSceneDidTapDoor(self)
        }
    }

    override func touchesMoved(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first, let node = dragged else { return }
        let p = touch.location(in: world)
        if hypot(p.x - dragStart.x, p.y - dragStart.y) > 10 { didMoveNode = true }
        if didMoveNode { node.position = p }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let node = dragged else { return }
        node.physicsBody?.isDynamic = true
        node.zPosition = 20
        dragged = nil

        if didMoveNode {
            didMoveNode = false
            if let target = nearestItem(to: node) {
                if let output = crafted(from: node.itemId, and: target.itemId) {
                    remove(node)
                    remove(target)
                    Sound.shared.play("combine")
                    sceneDelegate?.dreamScene(self, combined: output)
                }
            }
        } else {
            handleTap(node)
        }
    }

    override func touchesCancelled(_ touches: Set<UITouch>, with event: UIEvent?) {
        dragged?.physicsBody?.isDynamic = true
        dragged?.zPosition = 20
        dragged = nil
        didMoveNode = false
    }

    private func nearestItem(to node: DreamItemNode) -> DreamItemNode? {
        var best: DreamItemNode?
        var bestDistance: CGFloat = 115
        for other in itemNodes where other !== node {
            let d = hypot(other.position.x - node.position.x, other.position.y - node.position.y)
            if d < bestDistance {
                bestDistance = d
                best = other
            }
        }
        return best
    }

    private func remove(_ node: DreamItemNode) {
        node.removeFromParent()
        if let i = itemNodes.firstIndex(where: { $0 === node }) { itemNodes.remove(at: i) }
    }

    private func handleTap(_ node: DreamItemNode) {
        if (plan.kind == .sequence && node.itemId == "rune") || (plan.kind == .memory && node.itemId == "orb") {
            pressPuzzleNode(node)
            return
        }
        if plan.kind == .hidden && node.itemId != "key" {
            sceneDelegate?.dreamScene(self, message: GameState.shared.txt("لا يوجد شيء هنا", "Nothing here"))
            return
        }
        Sound.shared.play("pickup")
        sceneDelegate?.dreamScene(self, collected: node.itemId, value: node.value, index: node.index)
        remove(node)
    }

    private func pressPuzzleNode(_ node: DreamItemNode) {
        guard !puzzleBusy, !isSolved else { return }
        guard puzzleStep < plan.sequence.count else { return }
        if node.value == plan.sequence[puzzleStep] {
            node.alpha = 0.35
            Sound.shared.play("tap")
            puzzleStep += 1
            if puzzleStep == plan.sequence.count { solvePuzzle() }
        } else {
            Sound.shared.play("fail")
            puzzleStep = 0
            for n in itemNodes where n.itemId == node.itemId { n.alpha = 1.0 }
            if plan.kind == .memory { playMemory() }
            sceneDelegate?.dreamScene(self, message: GameState.shared.txt("خطأ، حاول مرة ثانية", "Wrong, try again"))
        }
    }

    private func playMemory() {
        puzzleBusy = true
        puzzleStep = 0
        for n in itemNodes where n.itemId == "orb" { n.alpha = 1.0 }
        for (step, value) in plan.sequence.enumerated() {
            let delay = Double(step) * 0.78 + 0.6
            DispatchQueue.main.asyncAfter(deadline: .now() + delay) { [weak self] in
                guard let self = self else { return }
                if let node = self.itemNodes.first(where: { $0.itemId == "orb" && $0.value == value }) {
                    node.run(.sequence([
                        .scale(to: 1.35, duration: 0.18),
                        .scale(to: 1.0, duration: 0.18),
                    ]))
                    Sound.shared.play("tap")
                }
            }
        }
        let total = Double(plan.sequence.count) * 0.78 + 1.2
        DispatchQueue.main.asyncAfter(deadline: .now() + total) { [weak self] in
            guard let self = self else { return }
            self.puzzleBusy = false
            self.sceneDelegate?.dreamScene(self, message: GameState.shared.txt("الآن أعد الترتيب", "Now repeat the order"))
        }
    }

    func solvePuzzle() {
        guard !isSolved else { return }
        isSolved = true
        door.color = UIColor(red: 0.30, green: 0.85, blue: 0.48, alpha: 1)
        door.colorBlendFactor = 0.55
        Sound.shared.play("door")
        sceneDelegate?.dreamSceneDidSolve(self)
    }

    func useKeyOnDoor() {
        solvePuzzle()
    }
}
