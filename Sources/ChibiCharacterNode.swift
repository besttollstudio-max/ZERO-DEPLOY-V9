import SpriteKit

final class ChibiCharacterNode: SKNode {
    // Visual hierarchy
    private let shadowNode: SKShapeNode
    private let flipNode = SKNode()
    private let backLegPivot = SKNode()
    private let frontLegPivot = SKNode()
    private let upperBodyPivot = SKNode()
    private let headPivot = SKNode()
    private let weaponRigPivot = SKNode() // Anchored at the EXACT shoulder joint!

    private let backLegSprite = SKSpriteNode()
    private let frontLegSprite = SKSpriteNode()
    private let torsoSprite = SKSpriteNode()
    private let headSprite = SKSpriteNode()
    private let backArmSprite = SKSpriteNode()
    private let gunSprite = SKSpriteNode()
    private let frontArmSprite = SKSpriteNode()

    // Nameplate outside flipNode so text never mirrors when facing left
    private let nameContainer = SKNode()
    private let nameOutlineLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
    private let nameLabel = SKLabelNode(fontNamed: "Helvetica-Bold")

    // Animation state
    private var animTime: CGFloat = 0
    private var stridePhase: CGFloat = 0
    private var idleLiftTimer: CGFloat = 2.6
    private var liftProgress: CGFloat = 0
    private var isLiftingGun: Bool = false
    private var facingRight: Bool = true

    // Base layout constants matching extracted armless torso & shoulder joint
    private let baseUpperBodyY: CGFloat = 12.0
    private let baseGunAngle: CGFloat = -0.10 // ~ -6 deg natural low hip carry

    override init() {
        shadowNode = SKShapeNode(ellipseOf: CGSize(width: 54, height: 13))
        shadowNode.fillColor = UIColor(white: 0.0, alpha: 0.44)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 0, y: 1)
        shadowNode.zPosition = 0

        super.init()

        addChild(shadowNode)
        addChild(flipNode)

        // Back leg pivot at hip
        backLegPivot.position = CGPoint(x: -6.0, y: 12.0)
        backLegPivot.zPosition = 1
        backLegSprite.position = CGPoint(x: -2.4, y: -7.1)
        backLegPivot.addChild(backLegSprite)
        flipNode.addChild(backLegPivot)

        // Front leg pivot at hip
        frontLegPivot.position = CGPoint(x: 6.0, y: 12.0)
        frontLegPivot.zPosition = 2
        frontLegSprite.position = CGPoint(x: 2.0, y: -7.1)
        frontLegPivot.addChild(frontLegSprite)
        flipNode.addChild(frontLegPivot)

        // Upper body pivot (armless torso + shoulder weapon rig + head)
        upperBodyPivot.position = CGPoint(x: 0, y: baseUpperBodyY)
        upperBodyPivot.zPosition = 3
        flipNode.addChild(upperBodyPivot)

        // Armless torso (hanging arms removed cleanly)
        torsoSprite.position = CGPoint(x: -10.25, y: 15.75)
        torsoSprite.zPosition = 0
        upperBodyPivot.addChild(torsoSprite)

        // Shoulder-anchored weapon rig: BOTH arms + gun rotate together as ONE solid unit!
        weaponRigPivot.position = CGPoint(x: -13.5, y: 26.5)
        weaponRigPivot.zPosition = 2
        weaponRigPivot.zRotation = baseGunAngle
        upperBodyPivot.addChild(weaponRigPivot)

        // Layer 0 inside weapon rig: Back arm reaching behind gun to support foregrip
        backArmSprite.anchorPoint = CGPoint(x: 0.77, y: 0.45)
        backArmSprite.zPosition = 0
        weaponRigPivot.addChild(backArmSprite)

        // Layer 1 inside weapon rig: Weapon gripped squarely in both hands
        gunSprite.zPosition = 1
        weaponRigPivot.addChild(gunSprite)

        // Layer 2 inside weapon rig: Front bent arm anchored at shoulder (0,0) -> gloved hand at (+30, -15)
        frontArmSprite.anchorPoint = CGPoint(x: 0.224, y: 0.738)
        frontArmSprite.position = .zero
        frontArmSprite.zPosition = 2
        weaponRigPivot.addChild(frontArmSprite)

        // Head sits cleanly above shoulder seam so chin/hair overlaps shoulder cap naturally
        headPivot.position = CGPoint(x: -2.25, y: 34.0)
        headPivot.zPosition = 3
        headSprite.position = CGPoint(x: 0, y: 30.38)
        headPivot.addChild(headSprite)
        upperBodyPivot.addChild(headPivot)

        // Nameplate above head (unflipped)
        nameContainer.zPosition = 20
        nameContainer.position = CGPoint(x: 0, y: 118)

        nameOutlineLabel.fontSize = 24
        nameOutlineLabel.fontColor = UIColor(white: 0.0, alpha: 0.88)
        nameOutlineLabel.verticalAlignmentMode = .bottom
        nameOutlineLabel.position = CGPoint(x: 1.8, y: -1.8)
        nameContainer.addChild(nameOutlineLabel)

        nameLabel.fontSize = 24
        nameLabel.fontColor = .white
        nameLabel.verticalAlignmentMode = .bottom
        nameLabel.position = .zero
        nameContainer.addChild(nameLabel)

        addChild(nameContainer)

        applyAppearance(hair: .green, characterClass: .seal, weapon: .at)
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

        let legBTex = SKTexture(imageNamed: characterClass.legBackAssetName)
        legBTex.filteringMode = .linear
        backLegSprite.texture = legBTex
        backLegSprite.size = legBTex.size()

        let legFTex = SKTexture(imageNamed: characterClass.legFrontAssetName)
        legFTex.filteringMode = .linear
        frontLegSprite.texture = legFTex
        frontLegSprite.size = legFTex.size()

        let frontArmTex = SKTexture(imageNamed: characterClass.frontArmAssetName)
        frontArmTex.filteringMode = .linear
        frontArmSprite.texture = frontArmTex
        frontArmSprite.size = frontArmTex.size()

        let backArmTex = SKTexture(imageNamed: characterClass.backArmAssetName)
        backArmTex.filteringMode = .linear
        backArmSprite.texture = backArmTex
        backArmSprite.size = backArmTex.size()

        let gunTex = SKTexture(imageNamed: weapon.assetName)
        gunTex.filteringMode = .linear
        gunSprite.texture = gunTex
        gunSprite.size = gunTex.size()

        // Lock every gun's trigger/grip squarely inside the front arm's gloved hand at (+30, -15)
        // and place back arm hand directly onto the foregrip/barrel!
        gunSprite.position = CGPoint(x: 30.0, y: -15.0)
        switch weapon {
        case .k98:
            gunSprite.anchorPoint = CGPoint(x: 0.33, y: 0.35)
            backArmSprite.position = CGPoint(x: 50.0, y: -13.0)
        case .mg42:
            gunSprite.anchorPoint = CGPoint(x: 0.30, y: 0.33)
            backArmSprite.position = CGPoint(x: 50.0, y: -14.0)
        case .at:
            gunSprite.anchorPoint = CGPoint(x: 0.34, y: 0.33)
            backArmSprite.position = CGPoint(x: 52.0, y: -15.0)
        }

        if triggerFlourish {
            triggerGunLift()
        }
    }

    func triggerGunLift() {
        isLiftingGun = true
        liftProgress = 0
        idleLiftTimer = 4.0
    }

    func updateAnimation(dt: CGFloat, horizontalSpeed: CGFloat, maxSpeed: CGFloat, airHeight: CGFloat) {
        let clampedDt = min(dt, 1.0 / 20.0)
        animTime += clampedDt

        let absSpeed = abs(horizontalSpeed)
        let speedRatio = min(1.0, absSpeed / max(1.0, maxSpeed))
        let isRunning = absSpeed > 8.0 && airHeight <= 1.0
        let isAirborne = airHeight > 1.0

        // Shadow tracks ground & shrinks slightly during jump
        shadowNode.position = CGPoint(x: 0, y: 1.0 - airHeight)
        let shadowScale = max(0.55, 1.0 - airHeight / 160.0)
        shadowNode.xScale = shadowScale
        shadowNode.yScale = shadowScale
        shadowNode.alpha = max(0.35, 1.0 - airHeight / 190.0)

        if isAirborne {
            let lerpRate = min(1.0, clampedDt * 14.0)
            backLegPivot.zRotation += (0.36 - backLegPivot.zRotation) * lerpRate
            frontLegPivot.zRotation += (-0.32 - frontLegPivot.zRotation) * lerpRate
            backLegPivot.position.y += (14.5 - backLegPivot.position.y) * lerpRate
            frontLegPivot.position.y += (15.5 - frontLegPivot.position.y) * lerpRate

            upperBodyPivot.zRotation += (-0.05 - upperBodyPivot.zRotation) * lerpRate
            upperBodyPivot.position.y += (baseUpperBodyY + 2.0 - upperBodyPivot.position.y) * lerpRate
            headPivot.zRotation += (0.03 - headPivot.zRotation) * lerpRate
            weaponRigPivot.zRotation += (0.18 - weaponRigPivot.zRotation) * lerpRate
            return
        }

        if isRunning {
            isLiftingGun = false
            liftProgress = 0
            idleLiftTimer = 3.0

            // Crisp chibi run cycle synced with ground speed
            stridePhase += clampedDt * (8.0 + speedRatio * 9.5)
            let s = sin(stridePhase)
            let c = cos(stridePhase)

            let legSwing: CGFloat = 0.56 * speedRatio
            frontLegPivot.zRotation = s * legSwing
            backLegPivot.zRotation = -s * legSwing

            let frontLift = max(0, c) * 4.4 * speedRatio
            let backLift = max(0, -c) * 4.4 * speedRatio
            frontLegPivot.position.x = 6.0 + s * 4.2 * speedRatio
            backLegPivot.position.x = -6.0 - s * 4.2 * speedRatio
            frontLegPivot.position.y = 12.0 + frontLift
            backLegPivot.position.y = 12.0 + backLift

            // Subtle sprint lean & crisp double-bounce
            let bounce = abs(s) * 3.2 * speedRatio
            upperBodyPivot.position.y = baseUpperBodyY + bounce
            upperBodyPivot.zRotation = -0.095 * speedRatio + s * 0.025 * speedRatio

            let headLag = sin(stridePhase * 2.0 - 0.55)
            headPivot.position.y = 34.0 + headLag * 1.0 * speedRatio
            headPivot.zRotation = 0.04 * speedRatio - headLag * 0.02 * speedRatio

            // Entire shoulder-arm-gun assembly rocks naturally with stride
            weaponRigPivot.zRotation = baseGunAngle + 0.04 * speedRatio + s * 0.04 * speedRatio
        } else {
            let settle = min(1.0, clampedDt * 14.0)
            frontLegPivot.zRotation += (0 - frontLegPivot.zRotation) * settle
            backLegPivot.zRotation += (0 - backLegPivot.zRotation) * settle
            frontLegPivot.position.x += (6.0 - frontLegPivot.position.x) * settle
            backLegPivot.position.x += (-6.0 - backLegPivot.position.x) * settle
            frontLegPivot.position.y += (12.0 - frontLegPivot.position.y) * settle
            backLegPivot.position.y += (12.0 - backLegPivot.position.y) * settle

            let breathe = sin(animTime * 3.1)
            let targetBodyY = baseUpperBodyY + breathe * 1.05
            upperBodyPivot.position.y += (targetBodyY - upperBodyPivot.position.y) * settle
            upperBodyPivot.zRotation += (0 - upperBodyPivot.zRotation) * settle

            headPivot.position.y += (34.0 + breathe * 0.4 - headPivot.position.y) * settle
            headPivot.zRotation += (breathe * 0.015 - headPivot.zRotation) * settle

            // Subtle, natural tactical arm+gun raise (shoulder stays locked, barrel stays below eyes!)
            if isLiftingGun {
                liftProgress += clampedDt
                let liftDuration: CGFloat = 1.35
                if liftProgress >= liftDuration {
                    isLiftingGun = false
                    liftProgress = 0
                } else {
                    let phase = liftProgress / liftDuration
                    let liftCurve: CGFloat
                    if phase < 0.30 {
                        let t = phase / 0.30
                        liftCurve = t * t * (3.0 - 2.0 * t)
                    } else if phase < 0.65 {
                        liftCurve = 1.0
                    } else {
                        let t = (phase - 0.65) / 0.35
                        liftCurve = 1.0 - (t * t * (3.0 - 2.0 * t))
                    }
                    // Gentle +18 deg raise — arm & gun pivot together cleanly from shoulder!
                    weaponRigPivot.zRotation = baseGunAngle + liftCurve * 0.31
                }
            } else {
                idleLiftTimer -= clampedDt
                if idleLiftTimer <= 0 {
                    isLiftingGun = true
                    liftProgress = 0
                    idleLiftTimer = 4.6
                }
                let idleGunTarget = baseGunAngle + breathe * 0.02
                weaponRigPivot.zRotation += (idleGunTarget - weaponRigPivot.zRotation) * settle
            }
        }
    }
}
