import SpriteKit

final class ChibiCharacterNode: SKNode {
    // Visual hierarchy
    private let shadowNode: SKShapeNode
    private let flipNode = SKNode()
    private let backLegPivot = SKNode()
    private let frontLegPivot = SKNode()
    private let upperBodyPivot = SKNode()
    private let headPivot = SKNode()
    private let weaponRigPivot = SKNode()

    private let backLegSprite: SKSpriteNode
    private let frontLegSprite: SKSpriteNode
    private let torsoSprite: SKSpriteNode
    private let headSprite: SKSpriteNode
    private let backHandSprite: SKSpriteNode
    private let gunSprite: SKSpriteNode
    private let frontHandSprite: SKSpriteNode

    // Nameplate stays outside flipNode so text never mirrors!
    private let nameContainer = SKNode()
    private let nameOutlineLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
    private let nameLabel = SKLabelNode(fontNamed: "Helvetica-Bold")

    // Animation state
    private var animTime: CGFloat = 0
    private var stridePhase: CGFloat = 0
    private var idleLiftTimer: CGFloat = 1.8
    private var liftProgress: CGFloat = 0
    private var isLiftingGun: Bool = false
    private var currentWeapon: WeaponType = .at
    private var facingRight: Bool = true

    // Base layout constants matching extracted chibi sprites (foot ground = (0, 0))
    private let baseUpperBodyY: CGFloat = 12.0
    private let baseGunAngle: CGFloat = -0.20 // ~ -11.5 deg forward-down, exact hip-carry angle

    override init() {
        shadowNode = SKShapeNode(ellipseOf: CGSize(width: 56, height: 14))
        shadowNode.fillColor = UIColor(white: 0.0, alpha: 0.42)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: 0, y: 1)
        shadowNode.zPosition = 0

        backLegSprite = SKSpriteNode()
        frontLegSprite = SKSpriteNode()
        torsoSprite = SKSpriteNode()
        headSprite = SKSpriteNode()
        backHandSprite = SKSpriteNode()
        gunSprite = SKSpriteNode()
        frontHandSprite = SKSpriteNode()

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

        // Upper body pivot (torso + head + weapon rig)
        upperBodyPivot.position = CGPoint(x: 0, y: baseUpperBodyY)
        upperBodyPivot.zPosition = 3
        flipNode.addChild(upperBodyPivot)

        torsoSprite.position = CGPoint(x: -8.4, y: 15.8)
        torsoSprite.zPosition = 0
        upperBodyPivot.addChild(torsoSprite)

        // Head pivot at neck
        headPivot.position = CGPoint(x: -2.2, y: 34.0)
        headPivot.zPosition = 1
        headSprite.position = CGPoint(x: 0, y: 30.4)
        headPivot.addChild(headSprite)
        upperBodyPivot.addChild(headPivot)

        // Weapon rig pivot held low at hip/waist level
        weaponRigPivot.position = CGPoint(x: 2.0, y: 13.5)
        weaponRigPivot.zPosition = 2
        weaponRigPivot.zRotation = baseGunAngle
        upperBodyPivot.addChild(weaponRigPivot)

        // Layer order inside weapon rig (facing right):
        // 0 = Back hand (supports forward barrel/forend BEHIND gun)
        // 1 = Gun sprite (pointing right, hip level)
        // 2 = Front hand (grips stock/trigger IN FRONT of gun - never backwards!)
        backHandSprite.zPosition = 0
        backHandSprite.setScale(0.84)
        backHandSprite.color = .black
        backHandSprite.colorBlendFactor = 0.20
        weaponRigPivot.addChild(backHandSprite)

        gunSprite.zPosition = 1
        weaponRigPivot.addChild(gunSprite)

        frontHandSprite.zPosition = 2
        frontHandSprite.setScale(0.92)
        weaponRigPivot.addChild(frontHandSprite)

        // Nameplate above head (unflipped)
        nameContainer.zPosition = 20
        nameContainer.position = CGPoint(x: 0, y: 118)

        nameOutlineLabel.fontSize = 15
        nameOutlineLabel.fontColor = UIColor(white: 0.0, alpha: 0.85)
        nameOutlineLabel.verticalAlignmentMode = .bottom
        nameOutlineLabel.position = CGPoint(x: 1.2, y: -1.2)
        nameContainer.addChild(nameOutlineLabel)

        nameLabel.fontSize = 15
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
        currentWeapon = weapon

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

        let handTex = SKTexture(imageNamed: characterClass.handAssetName)
        handTex.filteringMode = .linear
        backHandSprite.texture = handTex
        backHandSprite.size = handTex.size()
        frontHandSprite.texture = handTex
        frontHandSprite.size = handTex.size()

        let gunTex = SKTexture(imageNamed: weapon.assetName)
        gunTex.filteringMode = .linear
        gunSprite.texture = gunTex
        gunSprite.size = gunTex.size()

        // Fine-tune exact hand & gun anchor positions per weapon so hands grip cleanly!
        switch weapon {
        case .k98:
            gunSprite.anchorPoint = CGPoint(x: 0.30, y: 0.45)
            gunSprite.position = CGPoint(x: 4, y: 0)
            frontHandSprite.position = CGPoint(x: 2, y: -5)
            backHandSprite.position = CGPoint(x: 28, y: -3)
        case .mg42:
            gunSprite.anchorPoint = CGPoint(x: 0.32, y: 0.48)
            gunSprite.position = CGPoint(x: 5, y: -1)
            frontHandSprite.position = CGPoint(x: 3, y: -6)
            backHandSprite.position = CGPoint(x: 30, y: -2)
        case .at:
            gunSprite.anchorPoint = CGPoint(x: 0.36, y: 0.46)
            gunSprite.position = CGPoint(x: 3, y: 0)
            frontHandSprite.position = CGPoint(x: 2, y: -6)
            backHandSprite.position = CGPoint(x: 27, y: -5)
        }

        if triggerFlourish {
            triggerGunLift()
        }
    }

    func triggerGunLift() {
        isLiftingGun = true
        liftProgress = 0
        idleLiftTimer = 3.8
    }

    /// Smooth 60 FPS procedural animation update.
    /// - Parameters:
    ///   - dt: frame delta time in seconds
    ///   - horizontalSpeed: current signed horizontal velocity in pt/s
    ///   - maxSpeed: top run speed in pt/s
    ///   - airHeight: vertical height above floor (0 when grounded)
    func updateAnimation(dt: CGFloat, horizontalSpeed: CGFloat, maxSpeed: CGFloat, airHeight: CGFloat) {
        let clampedDt = min(dt, 1.0 / 20.0)
        animTime += clampedDt

        let absSpeed = abs(horizontalSpeed)
        let speedRatio = min(1.0, absSpeed / max(1.0, maxSpeed))
        let isRunning = absSpeed > 8.0 && airHeight <= 1.0
        let isAirborne = airHeight > 1.0

        // Shadow stays on ground and shrinks gently with jump height
        shadowNode.position = CGPoint(x: 0, y: 1.0 - airHeight)
        let shadowScale = max(0.55, 1.0 - airHeight / 160.0)
        shadowNode.xScale = shadowScale
        shadowNode.yScale = shadowScale
        shadowNode.alpha = max(0.35, 1.0 - airHeight / 190.0)

        if isAirborne {
            // Crisp airborne jump pose
            let lerpRate = min(1.0, clampedDt * 14.0)
            backLegPivot.zRotation += (0.38 - backLegPivot.zRotation) * lerpRate
            frontLegPivot.zRotation += (-0.34 - frontLegPivot.zRotation) * lerpRate
            backLegPivot.position.y += (14.5 - backLegPivot.position.y) * lerpRate
            frontLegPivot.position.y += (15.5 - frontLegPivot.position.y) * lerpRate

            upperBodyPivot.zRotation += (-0.06 - upperBodyPivot.zRotation) * lerpRate
            upperBodyPivot.position.y += (baseUpperBodyY + 2.0 - upperBodyPivot.position.y) * lerpRate
            headPivot.zRotation += (0.04 - headPivot.zRotation) * lerpRate
            weaponRigPivot.zRotation += (0.32 - weaponRigPivot.zRotation) * lerpRate
            return
        }

        if isRunning {
            // Cancel idle gun lift when running so barrel stays aimed cleanly forward
            isLiftingGun = false
            liftProgress = 0
            idleLiftTimer = 2.6

            // Crisp chibi stride cycle synced with actual ground velocity
            stridePhase += clampedDt * (7.5 + speedRatio * 9.5)
            let s = sin(stridePhase)
            let c = cos(stridePhase)

            // Legs alternate briskly with natural lift off the ground on forward swing
            let legSwing: CGFloat = 0.56 * speedRatio
            frontLegPivot.zRotation = s * legSwing
            backLegPivot.zRotation = -s * legSwing

            let frontLift = max(0, c) * 4.4 * speedRatio
            let backLift = max(0, -c) * 4.4 * speedRatio
            frontLegPivot.position.x = 6.0 + s * 4.2 * speedRatio
            backLegPivot.position.x = -6.0 - s * 4.2 * speedRatio
            frontLegPivot.position.y = 12.0 + frontLift
            backLegPivot.position.y = 12.0 + backLift

            // Body leans slightly forward into sprint and bounces twice per full stride
            let bounce = abs(s) * 3.4 * speedRatio
            upperBodyPivot.position.y = baseUpperBodyY + bounce
            upperBodyPivot.zRotation = -0.105 * speedRatio + s * 0.03 * speedRatio

            // Head follows with slight secondary lag for lively weight
            let headLag = sin(stridePhase * 2.0 - 0.55)
            headPivot.position.y = 34.0 + headLag * 1.1 * speedRatio
            headPivot.zRotation = 0.045 * speedRatio - headLag * 0.025 * speedRatio

            // Weapon held firm at hip with subtle stride rhythm
            weaponRigPivot.position.y = 13.5 - headLag * 0.8 * speedRatio
            weaponRigPivot.zRotation = baseGunAngle + 0.05 * speedRatio + s * 0.045 * speedRatio
        } else {
            // Smooth transition to grounded idle breathing
            let settle = min(1.0, clampedDt * 14.0)
            frontLegPivot.zRotation += (0 - frontLegPivot.zRotation) * settle
            backLegPivot.zRotation += (0 - backLegPivot.zRotation) * settle
            frontLegPivot.position.x += (6.0 - frontLegPivot.position.x) * settle
            backLegPivot.position.x += (-6.0 - backLegPivot.position.x) * settle
            frontLegPivot.position.y += (12.0 - frontLegPivot.position.y) * settle
            backLegPivot.position.y += (12.0 - backLegPivot.position.y) * settle

            let breathe = sin(animTime * 3.2)
            let targetBodyY = baseUpperBodyY + breathe * 1.15
            upperBodyPivot.position.y += (targetBodyY - upperBodyPivot.position.y) * settle
            upperBodyPivot.zRotation += (0 - upperBodyPivot.zRotation) * settle

            headPivot.position.y += (34.0 + breathe * 0.45 - headPivot.position.y) * settle
            headPivot.zRotation += (breathe * 0.018 - headPivot.zRotation) * settle
            weaponRigPivot.position.y += (13.5 - weaponRigPivot.position.y) * settle

            // Periodic authentic Mobi Army 3 gun-raise idle animation
            if isLiftingGun {
                liftProgress += clampedDt
                let liftDuration: CGFloat = 1.45
                if liftProgress >= liftDuration {
                    isLiftingGun = false
                    liftProgress = 0
                } else {
                    let phase = liftProgress / liftDuration
                    let liftCurve: CGFloat
                    if phase < 0.28 {
                        let t = phase / 0.28
                        liftCurve = t * t * (3.0 - 2.0 * t)
                    } else if phase < 0.66 {
                        liftCurve = 1.0
                    } else {
                        let t = (phase - 0.66) / 0.34
                        liftCurve = 1.0 - (t * t * (3.0 - 2.0 * t))
                    }
                    let targetAngle = baseGunAngle + liftCurve * 0.92 // raises smoothly ~ +41 deg
                    weaponRigPivot.zRotation = targetAngle
                }
            } else {
                idleLiftTimer -= clampedDt
                if idleLiftTimer <= 0 {
                    isLiftingGun = true
                    liftProgress = 0
                    idleLiftTimer = 4.2
                }
                let idleGunTarget = baseGunAngle + breathe * 0.025
                weaponRigPivot.zRotation += (idleGunTarget - weaponRigPivot.zRotation) * settle
            }
        }
    }
}
