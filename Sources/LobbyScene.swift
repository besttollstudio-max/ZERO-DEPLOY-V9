import SpriteKit

/// Strictly grounded horizontal 60 FPS test lobby (no jumping, authentic Mobi Army 3 walk logic).
final class LobbyScene: SKScene {
    var moveDirection: CGFloat = 0 // -1 left, 0 stop, +1 right
    var onHUDUpdate: ((Int, String) -> Void)?

    private let worldNode = SKNode()
    private let cameraNode = SKCameraNode()
    private let playerNode = ChibiCharacterNode()

    private let worldWidth: CGFloat = 2400
    private let floorTopY: CGFloat = 68
    private let maxRunSpeed: CGFloat = 225
    private let acceleration: CGFloat = 1900
    private let deceleration: CGFloat = 2250

    private var velocityX: CGFloat = 0
    private var lastUpdateTime: TimeInterval = 0
    private var dustCooldown: CGFloat = 0
    private var fpsAccumulator: TimeInterval = 0
    private var fpsFrames: Int = 0
    private var currentFPS: Int = 60

    private var currentHair: HairStyle = .yellow
    private var currentClass: CharacterClass = .cyber
    private var currentWeapon: WeaponType = .at
    private var currentName: String = "Chiến Binh"

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.05, green: 0.08, blue: 0.22, alpha: 1.0)
        scaleMode = .resizeFill

        if worldNode.parent == nil {
            addChild(worldNode)
            buildEnvironment()
            setupPlayer()
            camera = cameraNode
            addChild(cameraNode)
            snapCameraToPlayer()
        }
    }

    func configurePlayer(name: String, hair: HairStyle, characterClass: CharacterClass, weapon: WeaponType) {
        currentName = name
        currentHair = hair
        currentClass = characterClass
        currentWeapon = weapon
        playerNode.applyAppearance(hair: hair, characterClass: characterClass, weapon: weapon)
        playerNode.setNameVisible(true, text: name)
    }

    func triggerInteractPulse() {
        playerNode.triggerReadyNudge()
    }

    private func buildEnvironment() {
        let skyRect = SKSpriteNode(
            color: UIColor(red: 0.07, green: 0.11, blue: 0.28, alpha: 1.0),
            size: CGSize(width: worldWidth + 600, height: 800)
        )
        skyRect.position = CGPoint(x: worldWidth / 2, y: 400)
        skyRect.zPosition = -20
        worldNode.addChild(skyRect)

        let horizon = SKSpriteNode(
            color: UIColor(red: 0.16, green: 0.22, blue: 0.44, alpha: 0.55),
            size: CGSize(width: worldWidth + 600, height: 110)
        )
        horizon.position = CGPoint(x: worldWidth / 2, y: floorTopY + 55)
        horizon.zPosition = -18
        worldNode.addChild(horizon)

        for i in 0..<48 {
            let sx = CGFloat((i * 197 + 43) % Int(worldWidth))
            let sy = floorTopY + 90 + CGFloat((i * 89 + 31) % 280)
            let radius: CGFloat = (i % 3 == 0) ? 1.7 : 1.0
            let star = SKShapeNode(circleOfRadius: radius)
            star.fillColor = UIColor.white.withAlphaComponent(i % 2 == 0 ? 0.65 : 0.35)
            star.strokeColor = .clear
            star.position = CGPoint(x: sx, y: sy)
            star.zPosition = -15
            worldNode.addChild(star)
        }

        // Clean stone-tile horizontal sidewalk matching original lobby proportions
        let floorBase = SKSpriteNode(
            color: UIColor(red: 0.17, green: 0.20, blue: 0.28, alpha: 1.0),
            size: CGSize(width: worldWidth, height: floorTopY)
        )
        floorBase.anchorPoint = CGPoint(x: 0, y: 0)
        floorBase.position = CGPoint(x: 0, y: 0)
        floorBase.zPosition = -5
        worldNode.addChild(floorBase)

        let curb = SKSpriteNode(
            color: UIColor(red: 0.36, green: 0.42, blue: 0.54, alpha: 1.0),
            size: CGSize(width: worldWidth, height: 6)
        )
        curb.anchorPoint = CGPoint(x: 0, y: 1)
        curb.position = CGPoint(x: 0, y: floorTopY)
        curb.zPosition = -4
        worldNode.addChild(curb)

        let curbBorder = SKSpriteNode(
            color: UIColor(red: 0.08, green: 0.10, blue: 0.15, alpha: 1.0),
            size: CGSize(width: worldWidth, height: 2)
        )
        curbBorder.anchorPoint = CGPoint(x: 0, y: 1)
        curbBorder.position = CGPoint(x: 0, y: floorTopY + 1)
        curbBorder.zPosition = -3
        worldNode.addChild(curbBorder)

        let tileW: CGFloat = 46
        let tileCount = Int(worldWidth / tileW)
        for i in 0..<tileCount {
            let x = CGFloat(i) * tileW
            let seam = SKSpriteNode(
                color: UIColor(red: 0.10, green: 0.12, blue: 0.18, alpha: 0.78),
                size: CGSize(width: 2, height: floorTopY - 6)
            )
            seam.anchorPoint = CGPoint(x: 0.5, y: 0)
            seam.position = CGPoint(x: x, y: 0)
            seam.zPosition = -4
            worldNode.addChild(seam)

            if i % 5 == 0 {
                let post = SKSpriteNode(
                    color: UIColor(red: 0.28, green: 0.34, blue: 0.46, alpha: 0.52),
                    size: CGSize(width: 3, height: 22)
                )
                post.anchorPoint = CGPoint(x: 0.5, y: 0)
                post.position = CGPoint(x: x, y: floorTopY)
                post.zPosition = -6
                worldNode.addChild(post)

                let mark = SKLabelNode(fontNamed: "Menlo-Bold")
                mark.text = "\(Int(x))m"
                mark.fontSize = 8
                mark.fontColor = UIColor.white.withAlphaComponent(0.35)
                mark.position = CGPoint(x: x, y: floorTopY - 22)
                mark.zPosition = -3
                worldNode.addChild(mark)
            }
        }

        // Map boundary bollards
        for bx in [CGFloat(32), worldWidth - 32] {
            let barrier = SKShapeNode(rectOf: CGSize(width: 10, height: 36), cornerRadius: 3)
            barrier.fillColor = UIColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 0.9)
            barrier.strokeColor = UIColor(red: 0.16, green: 0.10, blue: 0.04, alpha: 1.0)
            barrier.lineWidth = 2
            barrier.position = CGPoint(x: bx, y: floorTopY + 18)
            barrier.zPosition = -2
            worldNode.addChild(barrier)
        }
    }

    private func setupPlayer() {
        // Authentic compact lobby scale (~49pt tall -> ~1/7 of landscape height!)
        playerNode.setScale(0.54)
        playerNode.position = CGPoint(x: worldWidth * 0.5, y: floorTopY)
        playerNode.zPosition = 10
        playerNode.applyAppearance(hair: currentHair, characterClass: currentClass, weapon: currentWeapon)
        playerNode.setNameVisible(true, text: currentName)
        worldNode.addChild(playerNode)
    }

    private func snapCameraToPlayer() {
        let halfW = max(180, size.width * 0.5)
        let clampedX = min(max(playerNode.position.x, halfW), max(halfW, worldWidth - halfW))
        cameraNode.position = CGPoint(x: clampedX, y: size.height * 0.5)
    }

    private func spawnDustPuff(at pos: CGPoint) {
        let radius = CGFloat.random(in: 2.0...3.4)
        let puff = SKShapeNode(circleOfRadius: radius)
        puff.fillColor = UIColor(white: 0.88, alpha: 0.36)
        puff.strokeColor = .clear
        puff.position = CGPoint(x: pos.x + CGFloat.random(in: -2...2), y: pos.y + CGFloat.random(in: 0...2))
        puff.zPosition = 5
        worldNode.addChild(puff)

        let driftX = -moveDirection * CGFloat.random(in: 6...14)
        let move = SKAction.moveBy(x: driftX, y: CGFloat.random(in: 5...11), duration: 0.22)
        let fade = SKAction.fadeOut(withDuration: 0.22)
        let grow = SKAction.scale(to: 1.4, duration: 0.22)
        puff.run(SKAction.sequence([SKAction.group([move, fade, grow]), SKAction.removeFromParent()]))
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        snapCameraToPlayer()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: CGFloat = (lastUpdateTime == 0) ? (1.0 / 60.0) : CGFloat(min(currentTime - lastUpdateTime, 1.0 / 20.0))
        lastUpdateTime = currentTime

        // Smooth horizontal acceleration & crisp stopping (strictly grounded)
        if moveDirection != 0 {
            let targetV = moveDirection * maxRunSpeed
            let delta = targetV - velocityX
            let maxStep = acceleration * dt
            if abs(delta) <= maxStep {
                velocityX = targetV
            } else {
                velocityX += (delta > 0 ? 1 : -1) * maxStep
            }
            playerNode.setFacingRight(moveDirection > 0)
        } else {
            let stopStep = deceleration * dt
            if abs(velocityX) <= stopStep {
                velocityX = 0
            } else {
                velocityX -= (velocityX > 0 ? 1 : -1) * stopStep
            }
        }

        var nextX = playerNode.position.x + velocityX * dt
        let minX: CGFloat = 52
        let maxX: CGFloat = worldWidth - 52
        if nextX < minX {
            nextX = minX
            velocityX = 0
        } else if nextX > maxX {
            nextX = maxX
            velocityX = 0
        }

        // Character always remains grounded on floorTopY
        playerNode.position = CGPoint(x: nextX, y: floorTopY)

        if abs(velocityX) > maxRunSpeed * 0.65 {
            dustCooldown -= dt
            if dustCooldown <= 0 {
                let behindX = nextX - (velocityX > 0 ? 11 : -11)
                spawnDustPuff(at: CGPoint(x: behindX, y: floorTopY + 1))
                dustCooldown = 0.18
            }
        } else {
            dustCooldown = 0.05
        }

        playerNode.updateAnimation(dt: dt, horizontalSpeed: velocityX, maxSpeed: maxRunSpeed)

        // Smooth lerped camera with gentle look-ahead & edge lock
        let halfW = max(180, size.width * 0.5)
        let lookAhead: CGFloat = (velocityX / maxRunSpeed) * 24.0
        let rawTargetX = playerNode.position.x + lookAhead
        let clampedTargetX = min(max(rawTargetX, halfW), max(halfW, worldWidth - halfW))
        let smoothFactor = min(1.0, dt * 8.5)
        cameraNode.position.x += (clampedTargetX - cameraNode.position.x) * smoothFactor
        cameraNode.position.y = size.height * 0.5

        fpsAccumulator += TimeInterval(dt)
        fpsFrames += 1
        if fpsAccumulator >= 0.25 {
            currentFPS = Int(round(Double(fpsFrames) / fpsAccumulator))
            fpsAccumulator = 0
            fpsFrames = 0
            let stateText = abs(velocityX) > 6 ? "Chạy" : "Đứng"
            let fpsVal = currentFPS
            DispatchQueue.main.async { [weak self] in
                self?.onHUDUpdate?(fpsVal, stateText)
            }
        }
    }
}
