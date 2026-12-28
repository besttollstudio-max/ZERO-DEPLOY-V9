import SpriteKit

/// Authentic Mobi Army 3 style horizontal test lobby:
/// - Elevated 3-row stone-block sidewalk (~27% of screen height) so character stands cleanly ABOVE controls
/// - Crisp constant-speed arcade run (~265 pt/s) matching the original lobby video, instant stop, zero jumping!
final class LobbyScene: SKScene {
    var moveDirection: CGFloat = 0 // -1 left, 0 stop, +1 right
    var onHUDUpdate: ((Int, String) -> Void)?

    private let worldNode = SKNode()
    private let cameraNode = SKCameraNode()
    private let playerNode = ChibiCharacterNode()

    private let worldWidth: CGFloat = 2400
    // Elevated stone-block floor height matching original lobby (~27% of 390pt iPhone landscape = 106pt!)
    private let floorTopY: CGFloat = 106
    private let maxRunSpeed: CGFloat = 265
    private let acceleration: CGFloat = 3400
    private let deceleration: CGFloat = 3800

    private var velocityX: CGFloat = 0
    private var lastUpdateTime: TimeInterval = 0
    private var dustCooldown: CGFloat = 0
    private var fpsAccumulator: TimeInterval = 0
    private var fpsFrames: Int = 0
    private var currentFPS: Int = 60

    private var currentHair: HairStyle = .teal
    private var currentClass: CharacterClass = .delta
    private var currentWeapon: WeaponType = .at
    private var currentName: String = "Chiến Binh"

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.06, green: 0.09, blue: 0.24, alpha: 1.0)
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

    /// Tapping the bottom-right yellow interact button performs the authentic standing gun-raise pose (no jump!).
    func triggerInteractAction() {
        if abs(velocityX) < 10 {
            playerNode.triggerGunRaise(withSmallHop: false)
        }
    }

    private func buildEnvironment() {
        // Simple clean starry night sky (no heavy city)
        let skyRect = SKSpriteNode(
            color: UIColor(red: 0.08, green: 0.11, blue: 0.27, alpha: 1.0),
            size: CGSize(width: worldWidth + 600, height: 800)
        )
        skyRect.position = CGPoint(x: worldWidth / 2, y: 400)
        skyRect.zPosition = -20
        worldNode.addChild(skyRect)

        let horizon = SKSpriteNode(
            color: UIColor(red: 0.17, green: 0.22, blue: 0.42, alpha: 0.55),
            size: CGSize(width: worldWidth + 600, height: 115)
        )
        horizon.position = CGPoint(x: worldWidth / 2, y: floorTopY + 58)
        horizon.zPosition = -18
        worldNode.addChild(horizon)

        for i in 0..<52 {
            let sx = CGFloat((i * 197 + 43) % Int(worldWidth))
            let sy = floorTopY + 75 + CGFloat((i * 89 + 31) % 240)
            let radius: CGFloat = (i % 3 == 0) ? 1.7 : 1.0
            let star = SKShapeNode(circleOfRadius: radius)
            star.fillColor = UIColor.white.withAlphaComponent(i % 2 == 0 ? 0.65 : 0.35)
            star.strokeColor = .clear
            star.position = CGPoint(x: sx, y: sy)
            star.zPosition = -15
            worldNode.addChild(star)
        }

        // Authentic 3-row dark grey-blue stone brick sidewalk matching original lobby video!
        let floorBase = SKSpriteNode(
            color: UIColor(red: 0.16, green: 0.19, blue: 0.27, alpha: 1.0),
            size: CGSize(width: worldWidth, height: floorTopY)
        )
        floorBase.anchorPoint = CGPoint(x: 0, y: 0)
        floorBase.position = CGPoint(x: 0, y: 0)
        floorBase.zPosition = -6
        worldNode.addChild(floorBase)

        // Bright upper curb strip where characters stand
        let curbTop = SKSpriteNode(
            color: UIColor(red: 0.42, green: 0.48, blue: 0.60, alpha: 1.0),
            size: CGSize(width: worldWidth, height: 8)
        )
        curbTop.anchorPoint = CGPoint(x: 0, y: 1)
        curbTop.position = CGPoint(x: 0, y: floorTopY)
        curbTop.zPosition = -4
        worldNode.addChild(curbTop)

        let curbEdgeDark = SKSpriteNode(
            color: UIColor(red: 0.08, green: 0.10, blue: 0.16, alpha: 1.0),
            size: CGSize(width: worldWidth, height: 2)
        )
        curbEdgeDark.anchorPoint = CGPoint(x: 0, y: 1)
        curbEdgeDark.position = CGPoint(x: 0, y: floorTopY + 1)
        curbEdgeDark.zPosition = -3
        worldNode.addChild(curbEdgeDark)

        // Horizontal mortar rows dividing the thick sidewalk into 3 brick courses
        let rowYs: [CGFloat] = [floorTopY - 8, floorTopY - 38, floorTopY - 70]
        for ry in rowYs {
            let line = SKSpriteNode(
                color: UIColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.85),
                size: CGSize(width: worldWidth, height: 2)
            )
            line.anchorPoint = CGPoint(x: 0, y: 0.5)
            line.position = CGPoint(x: 0, y: ry)
            line.zPosition = -4
            worldNode.addChild(line)
        }

        // Staggered vertical stone brick seams (gives unmistakable speed sensation when running!)
        let brickW: CGFloat = 52
        let brickCount = Int(worldWidth / brickW) + 1
        for i in 0..<brickCount {
            let baseX = CGFloat(i) * brickW

            // Row 1 seams (top course)
            let s1 = SKSpriteNode(
                color: UIColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.80),
                size: CGSize(width: 2, height: 30)
            )
            s1.position = CGPoint(x: baseX, y: floorTopY - 23)
            s1.zPosition = -4
            worldNode.addChild(s1)

            // Row 2 seams (staggered by half brick)
            let s2 = SKSpriteNode(
                color: UIColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.80),
                size: CGSize(width: 2, height: 32)
            )
            s2.position = CGPoint(x: baseX + brickW * 0.5, y: floorTopY - 54)
            s2.zPosition = -4
            worldNode.addChild(s2)

            // Row 3 seams (bottom course)
            let s3 = SKSpriteNode(
                color: UIColor(red: 0.09, green: 0.11, blue: 0.17, alpha: 0.80),
                size: CGSize(width: 2, height: 36)
            )
            s3.position = CGPoint(x: baseX, y: floorTopY - 88)
            s3.zPosition = -4
            worldNode.addChild(s3)

            // Subtle stone highlight block on alternate bricks
            if i % 2 == 0 {
                let hi = SKSpriteNode(
                    color: UIColor(red: 0.22, green: 0.26, blue: 0.36, alpha: 0.50),
                    size: CGSize(width: brickW - 8, height: 22)
                )
                hi.position = CGPoint(x: baseX + brickW * 0.5, y: floorTopY - 23)
                hi.zPosition = -5
                worldNode.addChild(hi)
            }

            // Distance marker every 5 bricks
            if i % 5 == 0 {
                let mark = SKLabelNode(fontNamed: "Menlo-Bold")
                mark.text = "\(Int(baseX))m"
                mark.fontSize = 8
                mark.fontColor = UIColor.white.withAlphaComponent(0.32)
                mark.position = CGPoint(x: baseX, y: floorTopY - 26)
                mark.zPosition = -3
                worldNode.addChild(mark)
            }
        }

        // Left & right boundary markers
        for bx in [CGFloat(32), worldWidth - 32] {
            let barrier = SKShapeNode(rectOf: CGSize(width: 10, height: 38), cornerRadius: 3)
            barrier.fillColor = UIColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 0.9)
            barrier.strokeColor = UIColor(red: 0.16, green: 0.10, blue: 0.04, alpha: 1.0)
            barrier.lineWidth = 2
            barrier.position = CGPoint(x: bx, y: floorTopY + 19)
            barrier.zPosition = -2
            worldNode.addChild(barrier)
        }
    }

    private func setupPlayer() {
        // Authentic Mobi Army 3 lobby proportion (~55pt tall, standing boldly ON TOP of curb!)
        playerNode.setScale(0.56)
        playerNode.allowAutoIdleFlourish = false
        playerNode.position = CGPoint(x: worldWidth * 0.5, y: floorTopY - 2)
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
        puff.fillColor = UIColor(white: 0.90, alpha: 0.36)
        puff.strokeColor = .clear
        puff.position = CGPoint(x: pos.x + CGFloat.random(in: -2...2), y: pos.y + CGFloat.random(in: 0...2))
        puff.zPosition = 5
        worldNode.addChild(puff)

        let driftX = -moveDirection * CGFloat.random(in: 7...15)
        let move = SKAction.moveBy(x: driftX, y: CGFloat.random(in: 4...10), duration: 0.20)
        let fade = SKAction.fadeOut(withDuration: 0.20)
        let grow = SKAction.scale(to: 1.4, duration: 0.20)
        puff.run(SKAction.sequence([SKAction.group([move, fade, grow]), SKAction.removeFromParent()]))
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        snapCameraToPlayer()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: CGFloat = (lastUpdateTime == 0) ? (1.0 / 60.0) : CGFloat(min(currentTime - lastUpdateTime, 1.0 / 20.0))
        lastUpdateTime = currentTime

        // Crisp snappy start & clean instant stop (zero slippery sliding!)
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
        let minX: CGFloat = 54
        let maxX: CGFloat = worldWidth - 54
        if nextX < minX {
            nextX = minX
            velocityX = 0
        } else if nextX > maxX {
            nextX = maxX
            velocityX = 0
        }

        playerNode.position = CGPoint(x: nextX, y: floorTopY - 2)

        if abs(velocityX) > maxRunSpeed * 0.65 {
            dustCooldown -= dt
            if dustCooldown <= 0 {
                let behindX = nextX - (velocityX > 0 ? 12 : -12)
                spawnDustPuff(at: CGPoint(x: behindX, y: floorTopY))
                dustCooldown = 0.16
            }
        } else {
            dustCooldown = 0.04
        }

        playerNode.updateAnimation(dt: dt, horizontalSpeed: velocityX, maxSpeed: maxRunSpeed)

        // Smooth camera tracking with edge clamping
        let halfW = max(180, size.width * 0.5)
        let lookAhead: CGFloat = (velocityX / maxRunSpeed) * 22.0
        let rawTargetX = playerNode.position.x + lookAhead
        let clampedTargetX = min(max(rawTargetX, halfW), max(halfW, worldWidth - halfW))
        let smoothFactor = min(1.0, dt * 9.5)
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
