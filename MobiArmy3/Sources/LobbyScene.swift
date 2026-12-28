import SpriteKit
import UIKit

final class LobbyScene: SKScene {
    // World coordinates match exact 1344x756 HD bg_lobby.png
    private let worldW: CGFloat = 1344
    private let worldH: CGFloat = 756
    // Brick floor top edge in image coordinates is y=516 from top => 756 - 516 = 240 from bottom
    private let floorY: CGFloat = 240

    private let cameraNode = SKCameraNode()
    private let playerContainer = SKNode()
    private let playerSprite = SKSpriteNode()
    private let nameLabelNode = SKNode()
    private let pointerNode = SKShapeNode()
    private let npcHighlightRing = SKShapeNode(ellipseOf: CGSize(width: 74, height: 18))
    private let chatBubbleNode = SKNode()

    private var textures: [SKTexture] = []
    private var facingRight: Bool = true
    private var moveDirection: CGFloat = 0 // -1 left, 0 idle, +1 right
    private var walkSpeed: CGFloat = 215
    private var lastUpdateTime: TimeInterval = 0

    private var runCycleTimer: TimeInterval = 0
    private var isRunningAnim: Bool = false
    private var emoteTimer: TimeInterval = 0
    private var idleBreathTimer: TimeInterval = 0

    private var currentNearbyNPC: LobbyNPC?
    var onNearbyNPCChanged: ((LobbyNPC?) -> Void)?
    var onTapNPC: ((LobbyNPC) -> Void)?

    private var activeHair: HairStyleOption = .leafGreen
    private var activeOutfit: OutfitOption = .swat
    private var activePlayerName: String = "Army3.Vn"

    override func didMove(to view: SKView) {
        backgroundColor = UIColor(red: 0.35, green: 0.67, blue: 0.59, alpha: 1.0)
        setupWorld()
        setupPlayer()
        setupCamera()
        updateCameraScale(for: view.bounds.size)
    }

    override func didChangeSize(_ oldSize: CGSize) {
        super.didChangeSize(oldSize)
        if let v = view {
            updateCameraScale(for: v.bounds.size)
        }
    }

    func configure(name: String, hair: HairStyleOption, outfit: OutfitOption, speedStat: Int) {
        activePlayerName = name
        activeHair = hair
        activeOutfit = outfit
        walkSpeed = CGFloat(max(190, min(280, Int(Double(speedStat) * 0.62))))
        textures = SpriteLibrary.shared.skTextures(hair: hair, outfit: outfit)
        if let first = textures.first {
            playerSprite.texture = first
        }
        rebuildNameTag()
    }

    func setMoveDirection(_ dir: CGFloat) {
        moveDirection = dir
        if dir > 0 && !facingRight {
            facingRight = true
            playerSprite.xScale = 1.0
        } else if dir < 0 && facingRight {
            facingRight = false
            playerSprite.xScale = -1.0
        }
        if dir != 0 {
            emoteTimer = 0
            if !isRunningAnim {
                isRunningAnim = true
                runCycleTimer = 0
                if textures.count > 2 {
                    playerSprite.texture = textures[2] // Brief gun-up stow transition
                }
            }
        }
    }

    func triggerActionEmote() {
        guard moveDirection == 0, textures.count >= 2 else { return }
        emoteTimer = 0.85
        playerSprite.texture = textures[1] // Aim Up 45° pose!
        spawnDustPuff(at: CGPoint(x: playerContainer.position.x, y: floorY + 2))
    }

    func showChatBubble(_ message: String) {
        chatBubbleNode.removeAllChildren()
        chatBubbleNode.removeAllActions()

        let trimmed = String(message.prefix(48))
        let label = SKLabelNode(fontNamed: "AvenirNext-Bold")
        label.text = trimmed
        label.fontSize = 15
        label.fontColor = UIColor(red: 0.08, green: 0.14, blue: 0.24, alpha: 1.0)
        label.verticalAlignmentMode = .center
        label.horizontalAlignmentMode = .center

        let w = max(70, label.frame.width + 24)
        let h: CGFloat = 30
        let bg = SKShapeNode(rectOf: CGSize(width: w, height: h), cornerRadius: 10)
        bg.fillColor = UIColor.white.withAlphaComponent(0.95)
        bg.strokeColor = UIColor(red: 0.08, green: 0.28, blue: 0.50, alpha: 1.0)
        bg.lineWidth = 2

        bg.addChild(label)
        chatBubbleNode.addChild(bg)
        chatBubbleNode.position = CGPoint(x: 0, y: 158)
        chatBubbleNode.alpha = 0
        chatBubbleNode.setScale(0.85)

        let seq = SKAction.sequence([
            SKAction.group([
                SKAction.fadeIn(withDuration: 0.15),
                SKAction.scale(to: 1.0, duration: 0.15)
            ]),
            SKAction.wait(forDuration: 3.2),
            SKAction.fadeOut(withDuration: 0.35),
            SKAction.removeFromParent()
        ])
        bg.run(seq)
        chatBubbleNode.alpha = 1
        chatBubbleNode.setScale(1)
    }

    private func setupWorld() {
        removeAllChildren()

        // Main HD Lobby Background (1344x756)
        if let bgUI = SpriteLibrary.loadBundledImage(named: "bg_lobby") {
            let tex = SKTexture(image: bgUI)
            tex.filteringMode = .linear
            let bgNode = SKSpriteNode(texture: tex, size: CGSize(width: worldW, height: worldH))
            bgNode.anchorPoint = .zero
            bgNode.position = .zero
            bgNode.zPosition = 0
            addChild(bgNode)

            // Seamless side extensions so ultra-wide iPhones never see black bars
            if let cg = bgUI.cgImage {
                if let leftSlice = cg.cropping(to: CGRect(x: 0, y: 0, width: 96, height: cg.height)) {
                    let lTex = SKTexture(cgImage: leftSlice)
                    let leftExt = SKSpriteNode(texture: lTex, size: CGSize(width: 280, height: worldH))
                    leftExt.anchorPoint = CGPoint(x: 1, y: 0)
                    leftExt.position = CGPoint(x: 2, y: 0)
                    leftExt.zPosition = -1
                    addChild(leftExt)
                }
                if let rightSlice = cg.cropping(to: CGRect(x: cg.width - 96, y: 0, width: 96, height: cg.height)) {
                    let rTex = SKTexture(cgImage: rightSlice)
                    let rightExt = SKSpriteNode(texture: rTex, size: CGSize(width: 280, height: worldH))
                    rightExt.anchorPoint = CGPoint(x: 0, y: 0)
                    rightExt.position = CGPoint(x: worldW - 2, y: 0)
                    rightExt.zPosition = -1
                    addChild(rightExt)
                }
            }
        }

        // Subtle golden floor highlight ring when standing near an NPC
        npcHighlightRing.fillColor = UIColor(red: 1.0, green: 0.85, blue: 0.22, alpha: 0.22)
        npcHighlightRing.strokeColor = UIColor(red: 1.0, green: 0.88, blue: 0.30, alpha: 0.90)
        npcHighlightRing.lineWidth = 2.5
        npcHighlightRing.zPosition = 5
        npcHighlightRing.alpha = 0
        addChild(npcHighlightRing)
    }

    private func setupPlayer() {
        playerContainer.position = CGPoint(x: 305, y: floorY)
        playerContainer.zPosition = 20

        // Scale matches exact chibi height of the 4 NPCs (~104pt tall on 1344x756 world)
        playerSprite.size = CGSize(width: 124, height: 124)
        // Feet sit cleanly at y=228/240 from top => 12/240 = 0.05 from bottom of cell
        playerSprite.anchorPoint = CGPoint(x: 0.47, y: 0.05)
        playerSprite.position = .zero
        if let first = textures.first {
            playerSprite.texture = first
        }
        playerContainer.addChild(playerSprite)

        // Downward blue pointer triangle right above head
        let triPath = CGMutablePath()
        triPath.move(to: CGPoint(x: -11, y: 12))
        triPath.addLine(to: CGPoint(x: 11, y: 12))
        triPath.addLine(to: CGPoint(x: 0, y: 0))
        triPath.closeSubpath()
        pointerNode.path = triPath
        pointerNode.fillColor = UIColor(red: 0.28, green: 0.62, blue: 1.0, alpha: 1.0)
        pointerNode.strokeColor = UIColor(red: 0.04, green: 0.14, blue: 0.32, alpha: 1.0)
        pointerNode.lineWidth = 2.0
        pointerNode.position = CGPoint(x: 0, y: 98)
        pointerNode.zPosition = 25
        let bob = SKAction.sequence([
            SKAction.moveBy(x: 0, y: 4, duration: 0.45),
            SKAction.moveBy(x: 0, y: -4, duration: 0.45)
        ])
        pointerNode.run(SKAction.repeatForever(bob))
        playerContainer.addChild(pointerNode)

        // Floating cyan player name with black stroke
        nameLabelNode.position = CGPoint(x: 0, y: 122)
        nameLabelNode.zPosition = 25
        rebuildNameTag()
        playerContainer.addChild(nameLabelNode)

        chatBubbleNode.zPosition = 30
        playerContainer.addChild(chatBubbleNode)

        addChild(playerContainer)
    }

    private func rebuildNameTag() {
        nameLabelNode.removeAllChildren()
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: 20, weight: .black),
            .foregroundColor: UIColor(red: 0.28, green: 0.88, blue: 1.0, alpha: 1.0),
            .strokeColor: UIColor(red: 0.02, green: 0.08, blue: 0.16, alpha: 1.0),
            .strokeWidth: -5.5
        ]
        let lbl = SKLabelNode(attributedText: NSAttributedString(string: activePlayerName, attributes: attrs))
        lbl.horizontalAlignmentMode = .center
        lbl.verticalAlignmentMode = .center
        nameLabelNode.addChild(lbl)
    }

    private func setupCamera() {
        cameraNode.position = CGPoint(x: worldW * 0.5, y: worldH * 0.5)
        addChild(cameraNode)
        camera = cameraNode
    }

    private func updateCameraScale(for viewSize: CGSize) {
        guard viewSize.width > 0, viewSize.height > 0 else { return }
        // Fit full vertical height (756) cleanly so sky, NPCs, brick floor, and palm trees are ALWAYS 100% visible!
        let scale = worldH / viewSize.height
        cameraNode.setScale(scale)
        clampCamera()
    }

    private func clampCamera() {
        guard let v = view, v.bounds.height > 0 else {
            cameraNode.position = CGPoint(x: worldW * 0.5, y: worldH * 0.5)
            return
        }
        let visibleWorldW = v.bounds.width * cameraNode.xScale
        if visibleWorldW >= worldW {
            cameraNode.position = CGPoint(x: worldW * 0.5, y: worldH * 0.5)
        } else {
            let halfVis = visibleWorldW * 0.5
            let targetX = max(halfVis, min(worldW - halfVis, playerContainer.position.x))
            cameraNode.position = CGPoint(x: targetX, y: worldH * 0.5)
        }
    }

    override func touchesEnded(_ touches: Set<UITouch>, with event: UIEvent?) {
        guard let touch = touches.first else { return }
        let loc = touch.location(in: self)
        // Check if user tapped directly on one of the 4 NPCs
        if loc.y >= floorY - 12 && loc.y <= floorY + 145 {
            for npc in LobbyNPC.allCases {
                if abs(loc.x - npc.mapX) <= 52 {
                    onTapNPC?(npc)
                    return
                }
            }
        }
    }

    override func update(_ currentTime: TimeInterval) {
        if lastUpdateTime == 0 {
            lastUpdateTime = currentTime
            return
        }
        let dt = min(currentTime - lastUpdateTime, 0.05)
        lastUpdateTime = currentTime

        // 1. Movement & Running Animation (gun slung up behind back!)
        if moveDirection != 0 {
            let nextX = playerContainer.position.x + moveDirection * walkSpeed * CGFloat(dt)
            playerContainer.position.x = max(72, min(worldW - 148, nextX))

            runCycleTimer += dt
            if textures.count >= 6 {
                if runCycleTimer < 0.07 {
                    playerSprite.texture = textures[2] // Stow gun up
                } else {
                    // Crisp 4-step alternating run loop: Run1 -> Run2 -> Run3 -> Run2
                    let runFrames = [3, 4, 5, 4]
                    let stepIdx = Int((runCycleTimer - 0.07) / 0.11) % runFrames.count
                    let chosen = runFrames[stepIdx]
                    if playerSprite.texture !== textures[chosen] {
                        playerSprite.texture = textures[chosen]
                        if chosen == 3 || chosen == 5 {
                            spawnDustPuff(at: CGPoint(
                                x: playerContainer.position.x - (facingRight ? 22 : -22),
                                y: floorY + 3
                            ))
                        }
                    }
                    // Subtle energetic vertical bounce during mid-stride
                    playerSprite.position.y = (chosen == 4) ? 3.5 : 0.0
                }
            }
        } else {
            if isRunningAnim {
                isRunningAnim = false
                playerSprite.position.y = 0
                if textures.count > 0 {
                    playerSprite.texture = textures[0] // Back to standing combat stance
                }
            }

            if emoteTimer > 0 {
                emoteTimer -= dt
                if emoteTimer <= 0, textures.count > 0 {
                    playerSprite.texture = textures[0]
                }
            } else {
                // Gentle idle breathing
                idleBreathTimer += dt
                playerSprite.yScale = 1.0 + CGFloat(sin(idleBreathTimer * 3.4)) * 0.015
            }
        }

        clampCamera()
        checkNearbyNPC()
    }

    private func checkNearbyNPC() {
        var found: LobbyNPC?
        for npc in LobbyNPC.allCases {
            if abs(playerContainer.position.x - npc.mapX) < 62 {
                found = npc
                break
            }
        }
        if found != currentNearbyNPC {
            currentNearbyNPC = found
            DispatchQueue.main.async { [weak self] in
                self?.onNearbyNPCChanged?(found)
            }
            if let npc = found {
                npcHighlightRing.position = CGPoint(x: npc.mapX, y: floorY + 2)
                npcHighlightRing.removeAllActions()
                npcHighlightRing.run(SKAction.fadeIn(withDuration: 0.15))
            } else {
                npcHighlightRing.removeAllActions()
                npcHighlightRing.run(SKAction.fadeOut(withDuration: 0.15))
            }
        }
    }

    private func spawnDustPuff(at point: CGPoint) {
        let puff = SKShapeNode(circleOfRadius: 5.5)
        puff.fillColor = UIColor.white.withAlphaComponent(0.75)
        puff.strokeColor = .clear
        puff.position = point
        puff.zPosition = 15
        addChild(puff)
        let dx: CGFloat = facingRight ? -18 : 18
        let act = SKAction.sequence([
            SKAction.group([
                SKAction.moveBy(x: dx, y: 9, duration: 0.28),
                SKAction.scale(to: 1.7, duration: 0.28),
                SKAction.fadeOut(withDuration: 0.28)
            ]),
            SKAction.removeFromParent()
        ])
        puff.run(act)
    }
}
