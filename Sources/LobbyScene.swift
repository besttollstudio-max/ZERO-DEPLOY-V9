import SpriteKit

final class LobbyScene: SKScene {
    // External live controls driven by SwiftUI touch pad
    var moveDirection: CGFloat = 0 // -1 left, 0 stop, +1 right
    var onHUDUpdate: ((Int, String) -> Void)?

    private let worldNode = SKNode()
    private let cameraNode = SKCameraNode()
    private let playerNode = ChibiCharacterNode()

    // Physics & smooth locomotion parameters
    private let worldWidth: CGFloat = 2400
    private let floorTopY: CGFloat = 62
    private let maxRunSpeed: CGFloat = 245
    private let acceleration: CGFloat = 1850
    private let deceleration: CGFloat = 2150
    private let jumpVelocity: CGFloat = 330
    private let gravity: CGFloat = -1180

    private var velocityX: CGFloat = 0
    private var velocityY: CGFloat = 0
    private var airHeight: CGFloat = 0
    private var lastUpdateTime: TimeInterval = 0
    private var dustCooldown: CGFloat = 0
    private var fpsAccumulator: TimeInterval = 0
    private var fpsFrames: Int = 0
    private var currentFPS: Int = 60

    // Appearance cache
    private var currentHair: HairStyle = .green
    private var currentClass: CharacterClass = .seal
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

    func triggerJumpAction() {
        if airHeight <= 1.0 {
            velocityY = jumpVelocity
            spawnDustPuff(at: CGPoint(x: playerNode.position.x, y: floorTopY + 2), count: 3)
        }
        playerNode.triggerGunLift()
    }

    private func buildEnvironment() {
        // Simple starry night background (no heavy city)
        let skyRect = SKSpriteNode(
            color: UIColor(red: 0.07, green: 0.11, blue: 0.28, alpha: 1.0),
            size: CGSize(width: worldWidth + 600, height: 800)
        )
        skyRect.position = CGPoint(x: worldWidth / 2, y: 400)
        skyRect.zPosition = -20
        worldNode.addChild(skyRect)

        // Subtle glowing horizon band
        let horizon = SKSpriteNode(
            color: UIColor(red: 0.16, green: 0.22, blue: 0.44, alpha: 0.55),
            size: CGSize(width: worldWidth + 600, height: 120)
        )
        horizon.position = CGPoint(x: worldWidth / 2, y: floorTopY + 60)
        horizon.zPosition = -18
        worldNode.addChild(horizon)

        // Minimal stars
        for i in 0..<48 {
            let sx = CGFloat((i * 197 + 43) % Int(worldWidth))
            let sy = floorTopY + 90 + CGFloat((i * 89 + 31) % 280)
            let radius: CGFloat = (i % 3 == 0) ? 1.8 : 1.1
            let star = SKShapeNode(circleOfRadius: radius)
            star.fillColor = UIColor.white.withAlphaComponent(i % 2 == 0 ? 0.65 : 0.35)
            star.strokeColor = .clear
            star.position = CGPoint(x: sx, y: sy)
            star.zPosition = -15
            worldNode.addChild(star)
        }

        // Clean horizontal stone-tile floor strip (helps gauge movement speed & smoothness!)
        let floorBase = SKSpriteNode(
            color: UIColor(red: 0.18, green: 0.21, blue: 0.29, alpha: 1.0),
            size: CGSize(width: worldWidth, height: floorTopY)
        )
        floorBase.anchorPoint = CGPoint(x: 0, y: 0)
        floorBase.position = CGPoint(x: 0, y: 0)
        floorBase.zPosition = -5
        worldNode.addChild(floorBase)

        // Top curb highlight strip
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

        // Floor tiles + distance markers every 200pt so scrolling feel is crystal clear
        let tileW: CGFloat = 48
        let tileCount = Int(worldWidth / tileW)
        for i in 0..<tileCount {
            let x = CGFloat(i) * tileW
            let seam = SKSpriteNode(
                color: UIColor(red: 0.11, green: 0.13, blue: 0.19, alpha: 0.75),
                size: CGSize(width: 2, height: floorTopY - 6)
            )
            seam.anchorPoint = CGPoint(x: 0.5, y: 0)
            seam.position = CGPoint(x: x, y: 0)
            seam.zPosition = -4
            worldNode.addChild(seam)

            if i % 5 == 0 {
                // Subtle test-zone floor post marker
                let post = SKSpriteNode(
                    color: UIColor(red: 0.28, green: 0.34, blue: 0.46, alpha: 0.55),
                    size: CGSize(width: 4, height: 26)
                )
                post.anchorPoint = CGPoint(x: 0.5, y: 0)
                post.position = CGPoint(x: x, y: floorTopY)
                post.zPosition = -6
                worldNode.addChild(post)

                let mark = SKLabelNode(fontNamed: "Menlo-Bold")
                mark.text = "\(Int(x))m"
                mark.fontSize = 9
                mark.fontColor = UIColor.white.withAlphaComponent(0.35)
                mark.position = CGPoint(x: x, y: floorTopY - 22)
                mark.zPosition = -3
                worldNode.addChild(mark)
            }
        }

        // Left & right glowing map boundary bollards
        for bx in [CGFloat(32), worldWidth - 32] {
            let barrier = SKShapeNode(rectOf: CGSize(width: 12, height: 42), cornerRadius: 3)
            barrier.fillColor = UIColor(red: 0.96, green: 0.74, blue: 0.22, alpha: 0.9)
            barrier.strokeColor = UIColor(red: 0.16, green: 0.10, blue: 0.04, alpha: 1.0)
            barrier.lineWidth = 2
            barrier.position = CGPoint(x: bx, y: floorTopY + 21)
            barrier.zPosition = -2
            worldNode.addChild(barrier)
        }
    }

    private func setupPlayer() {
        // Proportion: ~1/6 of landscape iPhone height (matching Mobi Army 3 lobby)
        playerNode.setScale(0.56)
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

    private func spawnDustPuff(at pos: CGPoint, count: Int = 1) {
        for i in 0..<count {
            let radius = CGFloat.random(in: 2.5...4.8)
            let puff = SKShapeNode(circleOfRadius: radius)
            puff.fillColor = UIColor(white: 0.88, alpha: 0.45)
            puff.strokeColor = .clear
            puff.position = CGPoint(
                x: pos.x + CGFloat(i - count / 2) * 5.0 + CGFloat.random(in: -3...3),
                y: pos.y + CGFloat.random(in: 0...4)
            )
            puff.zPosition = 5
            worldNode.addChild(puff)

            let driftX = -moveDirection * CGFloat.random(in: 8...18)
            let move = SKAction.moveBy(x: driftX, y: CGFloat.random(in: 8...16), duration: 0.26)
            let fade = SKAction.fadeOut(withDuration: 0.26)
            let grow = SKAction.scale(to: 1.5, duration: 0.26)
            puff.run(SKAction.sequence([SKAction.group([move, fade, grow]), SKAction.removeFromParent()]))
        }
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        snapCameraToPlayer()
    }

    override func update(_ currentTime: TimeInterval) {
        let dt: CGFloat
        if lastUpdateTime == 0 {
            dt = 1.0 / 60.0
        } else {
            dt = CGFloat(min(currentTime - lastUpdateTime, 1.0 / 20.0))
        }
        lastUpdateTime = currentTime

        // Horizontal smooth acceleration & snappy deceleration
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

        // Apply horizontal movement & clamp to map bounds
        var nextX = playerNode.position.x + velocityX * dt
        let minX: CGFloat = 56
        let maxX: CGFloat = worldWidth - 56
        if nextX < minX {
            nextX = minX
            velocityX = 0
        } else if nextX > maxX {
            nextX = maxX
            velocityX = 0
        }

        // Vertical jump physics
        if airHeight > 0 || velocityY > 0 {
            velocityY += gravity * dt
            airHeight += velocityY * dt
            if airHeight <= 0 {
                airHeight = 0
                velocityY = 0
                spawnDustPuff(at: CGPoint(x: nextX, y: floorTopY + 2), count: 2)
            }
        }

        playerNode.position = CGPoint(x: nextX, y: floorTopY + airHeight)

        // Footstep dust when running briskly on floor
        if abs(velocityX) > maxRunSpeed * 0.65 && airHeight <= 1.0 {
            dustCooldown -= dt
            if dustCooldown <= 0 {
                let behindX = nextX - (velocityX > 0 ? 14 : -14)
                spawnDustPuff(at: CGPoint(x: behindX, y: floorTopY + 2), count: 1)
                dustCooldown = 0.16
            }
        } else {
            dustCooldown = 0.04
        }

        // Update articulated chibi animation
        playerNode.updateAnimation(
            dt: dt,
            horizontalSpeed: velocityX,
            maxSpeed: maxRunSpeed,
            airHeight: airHeight
        )

        // Smooth lerped camera with subtle look-ahead & edge clamping
        let halfW = max(180, size.width * 0.5)
        let lookAhead: CGFloat = (velocityX / maxRunSpeed) * 28.0
        let rawTargetX = playerNode.position.x + lookAhead
        let clampedTargetX = min(max(rawTargetX, halfW), max(halfW, worldWidth - halfW))
        let smoothFactor = min(1.0, dt * 8.5)
        cameraNode.position.x += (clampedTargetX - cameraNode.position.x) * smoothFactor
        cameraNode.position.y = size.height * 0.5

        // Live FPS & movement state callback (~4x/sec to avoid SwiftUI overhead)
        fpsAccumulator += TimeInterval(dt)
        fpsFrames += 1
        if fpsAccumulator >= 0.25 {
            currentFPS = Int(round(Double(fpsFrames) / fpsAccumulator))
            fpsAccumulator = 0
            fpsFrames = 0
            let stateText: String
            if airHeight > 1.0 {
                stateText = "Nhảy"
            } else if abs(velocityX) > 10 {
                stateText = "Chạy"
            } else {
                stateText = "Đứng"
            }
            let fpsVal = currentFPS
            DispatchQueue.main.async { [weak self] in
                self?.onHUDUpdate?(fpsVal, stateText)
            }
        }
    }
}
