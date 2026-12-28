import SpriteKit

final class ChibiCharacterNode: SKNode {
    private let shadowNode: SKShapeNode
    private let flipNode = SKNode()
    private let bodyRoot = SKNode()

    private let rightLegPivot = SKNode() // Far leg
    private let leftLegPivot = SKNode()  // Near leg
    private let upperBodyPivot = SKNode()
    private let weaponPivot = SKNode()   // Strictly behind torso (`zPosition = -1`)
    private let headPivot = SKNode()

    private let rightLegSprite = SKSpriteNode()
    private let leftLegSprite = SKSpriteNode()
    private let torsoSprite = SKSpriteNode()
    private let weaponSprite = SKSpriteNode()
    private let muzzleFlashNode = SKSpriteNode()
    private let headSprite = SKSpriteNode()

    // Nameplate outside flipNode so text never mirrors
    private let nameContainer = SKNode()
    private let nameOutlineLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
    private let nameLabel = SKLabelNode(fontNamed: "Helvetica-Bold")

    // Core animation state
    private var animTime: CGFloat = 0
    private var stridePhase: CGFloat = 0
    private var facingRight: Bool = true
    private var currentWeapon: WeaponType = .at

    // Aiming & recoil state
    private(set) var targetAimMode: AimMode = .rest
    private var currentGunAngle: CGFloat = AimMode.rest.angleRadians
    private var recoilAmount: CGFloat = 0          // 1 -> 0 springy kickback along barrel
    private var flashTimer: CGFloat = 0            // muzzle flash visibility countdown
    private var burstRemaining: Int = 0            // multi-shot queue for K98 (2) & MG42 (3)
    private var burstCooldown: CGFloat = 0
    private var equipHopProgress: CGFloat = 0      // brief preview hop when switching gear
    private var isEquipHopping: Bool = false

    // Exact SpriteKit offsets matching extracted v4 assets (foot ground = (0, 0))
    private let hipY: CGFloat = 12.5
    private let leftHipX: CGFloat = -4.2
    private let rightHipX: CGFloat = 7.6
    private let baseUpperY: CGFloat = 12.0
    private let neckLocalX: CGFloat = -2.16
    private let neckLocalY: CGFloat = 25.5
    private var baseWeaponSocket = CGPoint(x: 7.5, y: 19.2)
    private var muzzleTipLocal = CGPoint(x: 49.0, y: 0.0)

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
        weaponPivot.position = baseWeaponSocket
        weaponPivot.zPosition = -1
        weaponPivot.zRotation = AimMode.rest.angleRadians
        weaponSprite.anchorPoint = CGPoint(x: 0.06, y: 0.50)
        weaponSprite.position = .zero
        weaponPivot.addChild(weaponSprite)

        // Crisp muzzle flash attached directly to weaponSprite so it ALWAYS aligns with barrel tip!
        let flashTex = SKTexture(imageNamed: "muzzle_flash")
        flashTex.filteringMode = .linear
        muzzleFlashNode.texture = flashTex
        muzzleFlashNode.size = CGSize(width: 30, height: 24)
        muzzleFlashNode.anchorPoint = CGPoint(x: 0.08, y: 0.50)
        muzzleFlashNode.zPosition = 2
        muzzleFlashNode.isHidden = true
        weaponSprite.addChild(muzzleFlashNode)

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

        // Nameplate above hair (unflipped)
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

    func setAimMode(_ mode: AimMode) {
        targetAimMode = mode
    }

    func applyAppearance(hair: HairStyle, characterClass: CharacterClass, weapon: WeaponType, triggerPreviewHop: Bool = false) {
        currentWeapon = weapon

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

        // Exact socket & muzzle tip coordinates per weapon (@2x -> pt)
        switch weapon {
        case .at:
            baseWeaponSocket = CGPoint(x: 7.5, y: 31.2 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.06, y: 0.50)
            muzzleTipLocal = CGPoint(x: 49.0, y: 0.0)
        case .k98:
            baseWeaponSocket = CGPoint(x: 6.5, y: 30.8 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.08, y: 0.44)
            muzzleTipLocal = CGPoint(x: 55.0, y: 2.0)
        case .mg42:
            baseWeaponSocket = CGPoint(x: 6.5, y: 29.8 - baseUpperY)
            weaponSprite.anchorPoint = CGPoint(x: 0.08, y: 0.56)
            muzzleTipLocal = CGPoint(x: 54.0, y: 2.5)
        }
        weaponPivot.position = baseWeaponSocket
        muzzleFlashNode.position = muzzleTipLocal

        if triggerPreviewHop {
            isEquipHopping = true
            equipHopProgress = 0
        }
    }

    /// Fires weapon burst at current aim angle (if resting at -16°, snaps to 0° straight shot!).
    func triggerShoot(overrideAim: AimMode? = nil) {
        if let forced = overrideAim {
            targetAimMode = forced
        } else if targetAimMode == .rest {
            targetAimMode = .straight
        }
        burstRemaining = currentWeapon.bulletCount
        burstCooldown = 0
    }

    private func fireSingleShot() {
        recoilAmount = 1.0
        flashTimer = (currentWeapon == .at) ? 0.13 : 0.09
        muzzleFlashNode.isHidden = false
        let flashScale: CGFloat = (currentWeapon == .at) ? 1.18 : (currentWeapon == .mg42 ? 0.92 : 0.85)
        muzzleFlashNode.setScale(flashScale)
        muzzleFlashNode.zRotation = CGFloat.random(in: -0.14...0.14)

        // Subtle cartoon smoke puff emitted from exact barrel tip into parent world space
        if let host = parent {
            let tipInHost = weaponSprite.convert(muzzleTipLocal, to: host)
            let puff = SKShapeNode(circleOfRadius: currentWeapon == .at ? 4.8 : 3.2)
            puff.fillColor = UIColor(white: 0.94, alpha: 0.55)
            puff.strokeColor = .clear
            puff.position = tipInHost
            puff.zPosition = zPosition + 2
            host.addChild(puff)

            let dirX: CGFloat = facingRight ? 1.0 : -1.0
            let dx = cos(currentGunAngle) * 14.0 * dirX
            let dy = sin(currentGunAngle) * 14.0 + 7.0
            let move = SKAction.moveBy(x: dx, y: dy, duration: 0.28)
            let grow = SKAction.scale(to: 1.8, duration: 0.28)
            let fade = SKAction.fadeOut(withDuration: 0.28)
            puff.run(SKAction.sequence([SKAction.group([move, grow, fade]), SKAction.removeFromParent()]))
        }
    }

    /// Unified 60 FPS animation update.
    /// - Parameters:
    ///   - dt: delta time in seconds
    ///   - horizontalSpeed: ground velocity in pt/s (or simulated run speed when `forceRunInPlace` is true)
    ///   - maxSpeed: top run speed in pt/s
    func updateAnimation(dt: CGFloat, horizontalSpeed: CGFloat, maxSpeed: CGFloat) {
        let clampedDt = min(dt, 1.0 / 20.0)
        animTime += clampedDt

        // Process multi-shot weapon bursts (AT = 1, K98 = 2, MG42 = 3)
        if burstRemaining > 0 {
            burstCooldown -= clampedDt
            if burstCooldown <= 0 {
                fireSingleShot()
                burstRemaining -= 1
                burstCooldown = (currentWeapon == .mg42) ? 0.11 : 0.16
            }
        }

        // Decay recoil & muzzle flash cleanly
        if recoilAmount > 0 {
            recoilAmount = max(0, recoilAmount - clampedDt * 6.5)
        }
        if flashTimer > 0 {
            flashTimer -= clampedDt
            if flashTimer <= 0 {
                muzzleFlashNode.isHidden = true
            }
        }

        // Optional brief preview hop when swapping gear in character creation
        if isEquipHopping {
            equipHopProgress += clampedDt
            let hopDuration: CGFloat = 0.30
            if equipHopProgress >= hopDuration {
                isEquipHopping = false
                bodyRoot.position.y = 0
            } else {
                let hp = equipHopProgress / hopDuration
                bodyRoot.position.y = sin(hp * .pi) * 6.0
            }
        } else {
            bodyRoot.position.y = 0
        }

        let absSpeed = abs(horizontalSpeed)
        let speedRatio = min(1.0, absSpeed / max(1.0, maxSpeed))
        let isRunning = absSpeed > 5.0

        // Compute smooth recoil kickback values
        let kickCurve = recoilAmount * recoilAmount
        let gunKickBack: CGFloat = -kickCurve * (currentWeapon == .at ? 7.5 : 5.0)
        let bodyKickTilt: CGFloat = kickCurve * (currentWeapon == .at ? 0.10 : 0.06)
        let bodyKickX: CGFloat = -kickCurve * (currentWeapon == .at ? 2.4 : 1.5)

        if isRunning {
            // While running, lower gun cleanly back to -16 deg carry posture
            targetAimMode = .rest
            let angleLerp = min(1.0, clampedDt * 18.0)
            currentGunAngle += (AimMode.rest.angleRadians - currentGunAngle) * angleLerp

            // Crisp, unmistakable Mobi Army 3 arcade stride cycle (~3 cycles/sec)
            stridePhase += clampedDt * (11.5 + speedRatio * 7.5)
            let s = sin(stridePhase)
            let c = cos(stridePhase)

            // Wide stubby-leg swing + clear lift so running looks punchy and grounded (zero ice-skating!)
            let swingAngle: CGFloat = 0.68 * speedRatio
            let stepReach: CGFloat = 7.2 * speedRatio
            let stepLift: CGFloat = 4.5 * speedRatio

            leftLegPivot.zRotation = s * swingAngle
            rightLegPivot.zRotation = -s * swingAngle

            leftLegPivot.position.x = leftHipX + s * stepReach
            rightLegPivot.position.x = rightHipX - s * stepReach

            leftLegPivot.position.y = hipY + max(0, c) * stepLift
            rightLegPivot.position.y = hipY + max(0, -c) * stepLift

            // Forward sprint lean + rhythmic double-bounce
            let bounce = abs(s) * 2.8 * speedRatio
            upperBodyPivot.position.x = bodyKickX
            upperBodyPivot.position.y = baseUpperY + bounce
            upperBodyPivot.zRotation = -0.09 * speedRatio + s * 0.025 * speedRatio + bodyKickTilt

            let headWave = sin(stridePhase * 2.0 - 0.45)
            headPivot.position.y = neckLocalY + headWave * 0.9 * speedRatio
            headPivot.zRotation = 0.03 * speedRatio - headWave * 0.015 * speedRatio

            weaponPivot.position = baseWeaponSocket
            weaponPivot.zRotation = currentGunAngle + 0.04 * speedRatio + s * 0.06 * speedRatio
            weaponSprite.position = CGPoint(x: gunKickBack, y: 0)

            shadowNode.xScale = 1.0 + abs(s) * 0.12 * speedRatio
        } else {
            let settle = min(1.0, clampedDt * 16.0)
            let isAiming = (targetAimMode != .rest)

            // When aiming/shooting, brace legs slightly wider for a grounded tactical stance!
            let stanceSpread: CGFloat = isAiming ? 2.2 : 0.0
            let stanceRot: CGFloat = isAiming ? 0.08 : 0.0
            leftLegPivot.zRotation += (stanceRot - leftLegPivot.zRotation) * settle
            rightLegPivot.zRotation += (-stanceRot - rightLegPivot.zRotation) * settle
            leftLegPivot.position.x += ((leftHipX - stanceSpread) - leftLegPivot.position.x) * settle
            rightLegPivot.position.x += ((rightHipX + stanceSpread) - rightLegPivot.position.x) * settle
            leftLegPivot.position.y += (hipY - leftLegPivot.position.y) * settle
            rightLegPivot.position.y += (hipY - rightLegPivot.position.y) * settle

            // Smooth gun angle interpolation to exact target (Rest -16°, Straight 0°, Diagonal +42°, Up +84°)
            let aimSpeed: CGFloat = min(1.0, clampedDt * 15.0)
            currentGunAngle += (targetAimMode.angleRadians - currentGunAngle) * aimSpeed

            // Adjust socket slightly forward/up when pointing straight up (+84°) so barrel rises cleanly right in front of face
            let upBlend = max(0, min(1, (currentGunAngle - 0.5) / 0.96))
            let socketX = baseWeaponSocket.x + upBlend * 2.8
            let socketY = baseWeaponSocket.y + upBlend * 2.4
            weaponPivot.position = CGPoint(x: socketX, y: socketY)

            let breathe = sin(animTime * 3.2)
            let breatheAmp: CGFloat = isAiming ? 0.55 : 1.05
            upperBodyPivot.position.x += (bodyKickX - upperBodyPivot.position.x) * min(1.0, clampedDt * 22.0)
            upperBodyPivot.position.y += ((baseUpperY + breathe * breatheAmp) - upperBodyPivot.position.y) * settle
            upperBodyPivot.zRotation += (bodyKickTilt - upperBodyPivot.zRotation) * min(1.0, clampedDt * 22.0)

            // Head tilts naturally upward when aiming diagonally or straight up!
            let desiredHeadTilt = targetAimMode.headTiltRadians + breathe * 0.015 + bodyKickTilt * 0.6
            headPivot.position.y += ((neckLocalY + breathe * 0.35) - headPivot.position.y) * settle
            headPivot.zRotation += (desiredHeadTilt - headPivot.zRotation) * settle

            weaponPivot.zRotation = currentGunAngle + breathe * 0.02
            weaponSprite.position = CGPoint(x: gunKickBack, y: 0)

            let targetShadow: CGFloat = isEquipHopping ? 0.85 : (isAiming ? 1.06 : 1.0)
            shadowNode.xScale += (targetShadow - shadowNode.xScale) * settle
        }
    }
}
