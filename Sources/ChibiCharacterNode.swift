import SpriteKit

/// Authentic Mobi Army 3 style articulated squat chibi:
/// - Near right arm (red sleeve + black fingerless fist) rests snugly against belly inside torso layer.
/// - Weapon is held out of sight by the far left hand BEHIND the torso (`weaponPivot.zPosition = -1`),
///   emerging cleanly from behind the chest edge at -16 deg and rotating up cleanly during idle flourish.
/// - Fast, snappy arcade leg cycle during horizontal running (zero sliding, zero lobby jumping).
final class ChibiCharacterNode: SKNode {
    private let shadowNode: SKShapeNode
    private let flipNode = SKNode()
    private let bodyRoot = SKNode() // Moves vertically for tiny equip/preview flourish hop

    private let rightLegPivot = SKNode() // Far leg (behind)
    private let leftLegPivot = SKNode()  // Near leg (front)
    private let upperBodyPivot = SKNode()
    private let weaponPivot = SKNode()   // Strictly behind torso!
    private let headPivot = SKNode()

    private let rightLegSprite = SKSpriteNode()
    private let leftLegSprite = SKSpriteNode()
    private let torsoSprite = SKSpriteNode()
    private let weaponSprite = SKSpriteNode()
    private let headSprite = SKSpriteNode()

    // Nameplate outside flipNode so text never mirrors
    private let nameContainer = SKNode()
    private let nameOutlineLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
    private let nameLabel = SKLabelNode(fontNamed: "Helvetica-Bold")

    // Animation state
    private var animTime: CGFloat = 0
    private var stridePhase: CGFloat = 0
    private var facingRight: Bool = true

    // Authentic Mobi Army 3 idle/equip gun-raise flourish (used in character creation & interact tap)
    var allowAutoIdleFlourish: Bool = false
    private var idleFlourishTimer: CGFloat = 2.6
    private var flourishProgress: CGFloat = 0
    private var isFlourishing: Bool = false
    private var flourishHasHop: Bool = false

    // Exact SpriteKit offsets matching extracted v4 assets (foot ground = (0, 0))
    private let hipY: CGFloat = 12.5
    private let leftHipX: CGFloat = -4.2
    private let rightHipX: CGFloat = 7.6
    private let baseUpperY: CGFloat = 12.0
    private let neckLocalX: CGFloat = -2.16
    private let neckLocalY: CGFloat = 25.5
    private let baseGunAngle: CGFloat = -0.27 // ~ -15.5 deg downward carry matching IMG_9612

    override init() {
        shadowNode = SKShapeNode(ellipseOf: CGSize(width: 52, height: 12))
        shadowNode.fillColor = UIColor(white: 0.0, alpha: 0.46)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: -1, y: 1)
        shadowNode.zPosition = 0

        super.init()

        addChild(shadowNode)
        addChild(flipNode)
        flipNode.addChild(bodyRoot)

        // Far leg (right boot peeking forward)
        rightLegPivot.position = CGPoint(x: rightHipX, y: hipY)
        rightLegPivot.zPosition = 1
        rightLegSprite.position = CGPoint(x: 8.46 - rightHipX, y: 6.12 - hipY)
        rightLegPivot.addChild(rightLegSprite)
        bodyRoot.addChild(rightLegPivot)

        // Near leg (left boot)
        leftLegPivot.position = CGPoint(x: leftHipX, y: hipY)
        leftLegPivot.zPosition = 2
        leftLegSprite.position = CGPoint(x: -4.59 - leftHipX, y: 6.03 - hipY)
        leftLegPivot.addChild(leftLegSprite)
        bodyRoot.addChild(leftLegPivot)

        // Upper body (torso + fist on belly + backpack + hidden left-hand gun behind chest + head)
        upperBodyPivot.position = CGPoint(x: 0, y: baseUpperY)
        upperBodyPivot.zPosition = 3
        bodyRoot.addChild(upperBodyPivot)

        // Hidden left-hand weapon pivot strictly BEHIND torso (`zPosition = -1`)
        weaponPivot.position = CGPoint(x: 8.5, y: 31.0 - baseUpperY)
        weaponPivot.zPosition = -1
        weaponPivot.zRotation = baseGunAngle
        weaponSprite.anchorPoint = CGPoint(x: 0.06, y: 0.50)
        weaponSprite.position = .zero
        weaponPivot.addChild(weaponSprite)
        upperBodyPivot.addChild(weaponPivot)

        // Torso + red sleeve + black fist + lumpy olive backpack in front of weapon base
        torsoSprite.position = CGPoint(x: -15.21, y: 30.51 - baseUpperY)
        torsoSprite.zPosition = 0
        upperBodyPivot.addChild(torsoSprite)

        // Head sitting squarely on top of collar
        headPivot.position = CGPoint(x: neckLocalX, y: neckLocalY)
        headPivot.zPosition = 1
        headSprite.position = CGPoint(x: 0, y: (66.96 - baseUpperY) - neckLocalY)
        headPivot.addChild(headSprite)
        upperBodyPivot.addChild(headPivot)

        // Crisp nameplate above hair (stays unflipped)
        nameContainer.zPosition = 20
        nameContainer.position = CGPoint(x: -2, y: 102)

        nameOutlineLabel.fontSize = 21
        nameOutlineLabel.fontColor = UIColor(white: 0.0, alpha: 0.90)
        nameOutlineLabel.verticalAlignmentMode = .bottom
        nameOutlineLabel.position = CGPoint(x: 1.5, y: -1.5)
        nameContainer.addChild(nameOutlineLabel)

        nameLabel.fontSize = 21
        nameLabel.fontColor = .white
        nameLabel.verticalAlignmentMode = .bottom
        nameLabel.position = .zero
        nameContainer.addChild(nameLabel)

        addChild(nameContainer)

        applyAppearance(hair: .teal, characterClass: .delta, weapon: .at)
    }

    required init?(coder aDecoder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func setNameVisible(_ visible: Bool, text: String = "") {
        nameContainer.isHidden = !visible
        nameLabel.text = text
        nameOutlineLabel.text = text
    }

    func setFacingRight(_ right: Bool) {
        guard facingRight != right else { return }
        facingRight = right
        flipNode.xScale = right ? 1.0 : -1.0
    }

    func applyAppearance(hair: HairStyle, characterClass: CharacterClass, weapon: WeaponType, triggerFlourish: Bool = false) {
        let headTex = SKTexture(imageNamed: hair.headAssetName)
        headTex.filteringMode = .linear
        headSprite.texture = headTex
        headSprite.size = headTex.size()

        let torsoTex = SKTexture(imageNamed: characterClass.torsoAssetName)
        torsoTex.filteringMode = .linear
        torsoSprite.texture = torsoTex
        torsoSprite.size = torsoTex.size()

        let legLTex = SKTexture(imageNamed: characterClass.legLeftAssetName)
        legLTex.filteringMode = .linear
        leftLegSprite.texture = legLTex
        leftLegSprite.size = legLTex.size()

        let legRTex = SKTexture(imageNamed: characterClass.legRightAssetName)
        legRTex.filteringMode = .linear
        rightLegSprite.texture = legRTex
        rightLegSprite.size = legRTex.size()

        let gunTex = SKTexture(imageNamed: weapon.assetName)
        gunTex.filteringMode = .linear
        weaponSprite.texture = gunTex
        weaponSprite.size = gunTex.size()

        // Slight socket calibration per weapon so barrel emerges cleanly right from chest edge
        switch weapon {
        case .at:
            weaponPivot.position = CGPoint(x: 7.5, y: 31.2 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.06, y: 0.50)
        case .k98:
            weaponPivot.position = CGPoint(x: 6.5, y: 30.8 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.08, y: 0.44)
        case .mg42:
            weaponPivot.position = CGPoint(x: 6.5, y: 29.8 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.08, y: 0.56)
        }

        if triggerFlourish {
            triggerGunRaise(withSmallHop: true)
        }
    }

    /// Triggers the authentic Mobi Army 3 gun-raise inspect animation seen in the character creation video.
    func triggerGunRaise(withSmallHop: Bool) {
        isFlourishing = true
        flourishProgress = 0
        flourishHasHop = withSmallHop
        idleFlourishTimer = 3.6
    }

    func updateAnimation(dt: CGFloat, horizontalSpeed: CGFloat, maxSpeed: CGFloat) {
        let clampedDt = min(dt, 1.0 / 20.0)
        animTime += clampedDt

        let absSpeed = abs(horizontalSpeed)
        let speedRatio = min(1.0, absSpeed / max(1.0, maxSpeed))
        let isRunning = absSpeed > 5.0

        if isRunning {
            // Cancel idle flourish immediately when moving
            isFlourishing = false
            flourishProgress = 0
            bodyRoot.position.y = 0

            // Fast, punchy Mobi Army 3 arcade leg-pump cadence (~2.8 full cycles/sec)
            stridePhase += clampedDt * (10.5 + speedRatio * 7.5)
            let s = sin(stridePhase)
            let c = cos(stridePhase)

            // Generous stubby-leg swing + clear forward lift so feet NEVER look like ice skating
            let swingAngle: CGFloat = 0.58 * speedRatio
            let stepReach: CGFloat = 6.2 * speedRatio
            let stepLift: CGFloat = 4.2 * speedRatio

            leftLegPivot.zRotation = s * swingAngle
            rightLegPivot.zRotation = -s * swingAngle

            leftLegPivot.position.x = leftHipX + s * stepReach
            rightLegPivot.position.x = rightHipX - s * stepReach

            leftLegPivot.position.y = hipY + max(0, c) * stepLift
            rightLegPivot.position.y = hipY + max(0, -c) * stepLift

            // Slight forward run lean + crisp double-bounce synced to steps
            let bounce = abs(s) * 2.8 * speedRatio
            upperBodyPivot.position.y = baseUpperY + bounce
            upperBodyPivot.zRotation = -0.075 * speedRatio + s * 0.022 * speedRatio

            // Head follows with slight crisp bob
            let headWave = sin(stridePhase * 2.0 - 0.45)
            headPivot.position.y = neckLocalY + headWave * 0.9 * speedRatio
            headPivot.zRotation = 0.03 * speedRatio - headWave * 0.015 * speedRatio

            // Gun behind chest stays aimed forward-down, bouncing rhythmically with steps
            weaponPivot.zRotation = baseGunAngle + 0.04 * speedRatio + s * 0.055 * speedRatio

            shadowNode.xScale = 1.0 + abs(s) * 0.10 * speedRatio
            shadowNode.alpha = 1.0
        } else {
            // Plant both stubby boots cleanly on ground
            let settle = min(1.0, clampedDt * 18.0)
            leftLegPivot.zRotation += (0 - leftLegPivot.zRotation) * settle
            rightLegPivot.zRotation += (0 - rightLegPivot.zRotation) * settle
            leftLegPivot.position.x += (leftHipX - leftLegPivot.position.x) * settle
            rightLegPivot.position.x += (rightHipX - rightLegPivot.position.x) * settle
            leftLegPivot.position.y += (hipY - leftLegPivot.position.y) * settle
            rightLegPivot.position.y += (hipY - rightLegPivot.position.y) * settle

            let breathe = sin(animTime * 3.2)
            upperBodyPivot.position.y += (baseUpperY + breathe * 1.0 - upperBodyPivot.position.y) * settle
            upperBodyPivot.zRotation += (0 - upperBodyPivot.zRotation) * settle

            if isFlourishing {
                flourishProgress += clampedDt
                let duration: CGFloat = 1.25
                if flourishProgress >= duration {
                    isFlourishing = false
                    flourishProgress = 0
                    bodyRoot.position.y = 0
                } else {
                    let p = flourishProgress / duration
                    // Smooth raise -> brief hold -> smooth lower (matching 03BAF13E video 00:02.6 & 00:05.3)
                    let curve: CGFloat
                    if p < 0.24 {
                        let t = p / 0.24
                        curve = t * t * (3.0 - 2.0 * t)
                    } else if p < 0.64 {
                        curve = 1.0
                    } else {
                        let t = (p - 0.64) / 0.36
                        curve = 1.0 - (t * t * (3.0 - 2.0 * t))
                    }

                    // Raise barrel up to ~ +50 deg & tilt head slightly up looking along aim!
                    weaponPivot.zRotation = baseGunAngle + curve * 1.15
                    headPivot.zRotation = curve * 0.11
                    headPivot.position.y = neckLocalY + breathe * 0.35 + curve * 0.8

                    // Optional tiny preview hop when switching gear in character creation
                    if flourishHasHop && p < 0.32 {
                        let hp = p / 0.32
                        let hopY = sin(hp * .pi) * 6.5
                        bodyRoot.position.y = hopY
                        shadowNode.xScale = 1.0 - (hopY / 35.0)
                    } else {
                        bodyRoot.position.y = 0
                        shadowNode.xScale += (1.0 - shadowNode.xScale) * settle
                    }
                }
            } else {
                bodyRoot.position.y += (0 - bodyRoot.position.y) * settle
                headPivot.position.y += (neckLocalY + breathe * 0.4 - headPivot.position.y) * settle
                headPivot.zRotation += (breathe * 0.015 - headPivot.zRotation) * settle
                weaponPivot.zRotation += (baseGunAngle + breathe * 0.025 - weaponPivot.zRotation) * settle
                shadowNode.xScale += (1.0 - shadowNode.xScale) * settle

                if allowAutoIdleFlourish {
                    idleFlourishTimer -= clampedDt
                    if idleFlourishTimer <= 0 {
                        triggerGunRaise(withSmallHop: false)
                        idleFlourishTimer = 3.8
                    }
                }
            }
        }
    }
}
