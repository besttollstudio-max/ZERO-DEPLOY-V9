import SpriteKit

/// Articulated 2D chibi character built from cohesive cel-shaded sprite layers:
/// - Both hands & gun are unified inside `upperBodySprite` so hands ALWAYS grip the gun cleanly
///   with zero floating weapons, zero distorted arms, and zero jumping.
/// - Grounded 60 FPS locomotion: alternating hip-pivoted legs with proper foot-floor contact,
///   subtle forward run lean, double-bounce stride cadence, and calm idle breathing.
final class ChibiCharacterNode: SKNode {
    private let shadowNode: SKShapeNode
    private let flipNode = SKNode()
    private let backLegPivot = SKNode()
    private let frontLegPivot = SKNode()
    private let upperBodyPivot = SKNode()
    private let headPivot = SKNode()

    private let backLegSprite = SKSpriteNode()
    private let frontLegSprite = SKSpriteNode()
    private let upperBodySprite = SKSpriteNode()
    private let headSprite = SKSpriteNode()

    // Nameplate stays outside flipNode so text never mirrors when walking left
    private let nameContainer = SKNode()
    private let nameOutlineLabel = SKLabelNode(fontNamed: "Helvetica-Bold")
    private let nameLabel = SKLabelNode(fontNamed: "Helvetica-Bold")

    private var animTime: CGFloat = 0
    private var stridePhase: CGFloat = 0
    private var switchBounce: CGFloat = 0
    private var facingRight: Bool = true

    // Exact SpriteKit offsets relative to ground foot origin (0, 0)
    private let hipY: CGFloat = 12.0
    private let baseUpperY: CGFloat = 11.5
    private let backHipX: CGFloat = -6.0
    private let frontHipX: CGFloat = 4.5
    private let neckLocalX: CGFloat = -4.5
    private let neckLocalY: CGFloat = 23.0

    override init() {
        shadowNode = SKShapeNode(ellipseOf: CGSize(width: 46, height: 11))
        shadowNode.fillColor = UIColor(white: 0.0, alpha: 0.45)
        shadowNode.strokeColor = .clear
        shadowNode.position = CGPoint(x: -1, y: 1)
        shadowNode.zPosition = 0

        super.init()

        addChild(shadowNode)
        addChild(flipNode)

        // Back leg pivoted cleanly at back hip
        backLegPivot.position = CGPoint(x: backHipX, y: hipY)
        backLegPivot.zPosition = 1
        backLegSprite.position = CGPoint(x: -7.12 - backHipX, y: 5.5 - hipY)
        backLegPivot.addChild(backLegSprite)
        flipNode.addChild(backLegPivot)

        // Front leg pivoted cleanly at front hip
        frontLegPivot.position = CGPoint(x: frontHipX, y: hipY)
        frontLegPivot.zPosition = 2
        frontLegSprite.position = CGPoint(x: 4.5 - frontHipX, y: 5.75 - hipY)
        frontLegPivot.addChild(frontLegSprite)
        flipNode.addChild(frontLegPivot)

        // Upper body (torso + backpack + both hands gripping gun solidly)
        upperBodyPivot.position = CGPoint(x: 0, y: baseUpperY)
        upperBodyPivot.zPosition = 3
        flipNode.addChild(upperBodyPivot)

        upperBodySprite.zPosition = 0
        upperBodyPivot.addChild(upperBodySprite)

        // Head pivoted at neck directly above collar
        headPivot.position = CGPoint(x: neckLocalX, y: neckLocalY)
        headPivot.zPosition = 1
        headSprite.position = CGPoint(x: 0, y: (60.88 - baseUpperY) - neckLocalY)
        headPivot.addChild(headSprite)
        upperBodyPivot.addChild(headPivot)

        // Nameplate above head (unflipped)
        nameContainer.zPosition = 20
        nameContainer.position = CGPoint(x: -2, y: 96)

        nameOutlineLabel.fontSize = 22
        nameOutlineLabel.fontColor = UIColor(white: 0.0, alpha: 0.88)
        nameOutlineLabel.verticalAlignmentMode = .bottom
        nameOutlineLabel.position = CGPoint(x: 1.6, y: -1.6)
        nameContainer.addChild(nameOutlineLabel)

        nameLabel.fontSize = 22
        nameLabel.fontColor = .white
        nameLabel.verticalAlignmentMode = .bottom
        nameLabel.position = .zero
        nameContainer.addChild(nameLabel)

        addChild(nameContainer)

        applyAppearance(hair: .yellow, characterClass: .cyber, weapon: .at)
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

    func triggerReadyNudge() {
        switchBounce = 1.0
    }

    func applyAppearance(hair: HairStyle, characterClass: CharacterClass, weapon: WeaponType, triggerNudge: Bool = false) {
        let headTex = SKTexture(imageNamed: hair.headAssetName)
        headTex.filteringMode = .linear
        headSprite.texture = headTex
        headSprite.size = headTex.size()

        let upperTex = SKTexture(imageNamed: characterClass.upperBodyAssetName(for: weapon))
        upperTex.filteringMode = .linear
        upperBodySprite.texture = upperTex
        upperBodySprite.size = upperTex.size()

        switch weapon {
        case .k98:
            upperBodySprite.position = CGPoint(x: 8.75, y: 23.75 - baseUpperY)
        case .mg42:
            upperBodySprite.position = CGPoint(x: 8.62, y: 23.88 - baseUpperY)
        case .at:
            upperBodySprite.position = CGPoint(x: 8.25, y: 24.12 - baseUpperY)
        }

        let legBTex = SKTexture(imageNamed: characterClass.legBackAssetName)
        legBTex.filteringMode = .linear
        backLegSprite.texture = legBTex
        backLegSprite.size = legBTex.size()

        let legFTex = SKTexture(imageNamed: characterClass.legFrontAssetName)
        legFTex.filteringMode = .linear
        frontLegSprite.texture = legFTex
        frontLegSprite.size = legFTex.size()

        if triggerNudge {
            triggerReadyNudge()
        }
    }

    /// Grounded 60 FPS animation update (strictly horizontal Idle & Run — no jumping).
    func updateAnimation(dt: CGFloat, horizontalSpeed: CGFloat, maxSpeed: CGFloat) {
        let clampedDt = min(dt, 1.0 / 20.0)
        animTime += clampedDt

        if switchBounce > 0 {
            switchBounce = max(0, switchBounce - clampedDt * 4.5)
        }
        let equipDip = -sin(switchBounce * .pi) * 2.2

        let absSpeed = abs(horizontalSpeed)
        let speedRatio = min(1.0, absSpeed / max(1.0, maxSpeed))
        let isRunning = absSpeed > 6.0

        if isRunning {
            // Crisp chibi stride frequency proportional to actual horizontal speed
            stridePhase += clampedDt * (8.5 + speedRatio * 9.5)
            let s = sin(stridePhase)
            let c = cos(stridePhase)

            // Ground-contact leg cycle:
            // - Swinging forward -> foot lifts cleanly off floor (max(0, c))
            // - Pushing backward -> foot stays planted along floor (y = hipY)
            let swingAngle: CGFloat = 0.44 * speedRatio
            let strideReach: CGFloat = 4.6 * speedRatio
            let stepLift: CGFloat = 3.2 * speedRatio

            frontLegPivot.zRotation = s * swingAngle
            backLegPivot.zRotation = -s * swingAngle

            frontLegPivot.position.x = frontHipX + s * strideReach
            backLegPivot.position.x = backHipX - s * strideReach

            frontLegPivot.position.y = hipY + max(0, c) * stepLift
            backLegPivot.position.y = hipY + max(0, -c) * stepLift

            // Upper body leans subtly forward (~3.7 deg) and bounces twice per stride
            // Hands & gun stay 100% locked together with torso!
            let runBounce = abs(s) * 2.2 * speedRatio
            upperBodyPivot.position.y = baseUpperY + runBounce + equipDip
            upperBodyPivot.zRotation = -0.065 * speedRatio + s * 0.018 * speedRatio

            // Head follows with slight natural secondary inertia
            let headWave = sin(stridePhase * 2.0 - 0.5)
            headPivot.position.y = neckLocalY + headWave * 0.75 * speedRatio
            headPivot.zRotation = 0.028 * speedRatio - headWave * 0.015 * speedRatio

            // Ground shadow widens slightly during wide stride
            shadowNode.xScale = 1.0 + abs(s) * 0.08 * speedRatio
        } else {
            // Smoothly plant both feet squarely on the ground and breathe calmly
            let settle = min(1.0, clampedDt * 15.0)
            frontLegPivot.zRotation += (0 - frontLegPivot.zRotation) * settle
            backLegPivot.zRotation += (0 - backLegPivot.zRotation) * settle
            frontLegPivot.position.x += (frontHipX - frontLegPivot.position.x) * settle
            backLegPivot.position.x += (backHipX - backLegPivot.position.x) * settle
            frontLegPivot.position.y += (hipY - frontLegPivot.position.y) * settle
            backLegPivot.position.y += (hipY - backLegPivot.position.y) * settle

            let breathe = sin(animTime * 3.0)
            let targetBodyY = baseUpperY + breathe * 0.9 + equipDip
            upperBodyPivot.position.y += (targetBodyY - upperBodyPivot.position.y) * settle
            upperBodyPivot.zRotation += (breathe * 0.012 - upperBodyPivot.zRotation) * settle

            headPivot.position.y += (neckLocalY + breathe * 0.35 - headPivot.position.y) * settle
            headPivot.zRotation += (breathe * 0.012 - headPivot.zRotation) * settle

            shadowNode.xScale += (1.0 - shadowNode.xScale) * settle
        }
    }
}
