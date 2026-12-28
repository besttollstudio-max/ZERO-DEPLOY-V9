import SwiftUI
import Combine

final class ArenaEngine: ObservableObject {
    @Published var playerX: CGFloat = 170
    @Published var facingRight: Bool = true
    @Published var aimIndex: Int = 2 // 0..6 -> -45, -22, 0, +22, +45, +68, +90
    @Published var animState: CharacterAnimState = .idle
    @Published var currentFrame: Int = 0

    @Published var isHoldingLeft: Bool = false
    @Published var isHoldingRight: Bool = false
    @Published var isCharging: Bool = false
    @Published var chargePower: CGFloat = 0
    @Published var lastPowerMark: CGFloat = 0
    @Published var wind: CGFloat = 1.2 // -4 ... +4

    @Published var projectiles: [Projectile] = []
    @Published var blasts: [BlastFX] = []
    @Published var damages: [FloatingDamage] = []
    @Published var targets: [TrainingTarget] = [
        TrainingTarget(id: 0, x: 520, hp: 500, maxHP: 500),
        TrainingTarget(id: 1, x: 670, hp: 500, maxHP: 500)
    ]
    @Published var shotsFired: Int = 0

    let aimAngles: [Double] = [-45, -22, 0, 22, 45, 68, 90]

    private var timer: AnyCancellable?
    private var frameTimerMs: Double = 0
    private var idleToggle: Int = 0
    private var holsterStep: Int = 0
    private var runStep: Int = 0
    private var arenaWidth: CGFloat = 800
    private var groundY: CGFloat = 290
    private var pendingBurstCount: Int = 0
    private var burstCooldownMs: Double = 0
    private var pendingPower: CGFloat = 0
    private var pendingWeapon: WeaponOption?

    var currentAimDegrees: Double {
        aimAngles[max(0, min(aimAngles.count - 1, aimIndex))]
    }

    func configure(width: CGFloat, groundY: CGFloat) {
        self.arenaWidth = max(480, width)
        self.groundY = groundY
        if playerX > arenaWidth - 70 { playerX = 140 }
        if targets.count == 2 {
            targets[0].x = arenaWidth * 0.64
            targets[1].x = arenaWidth * 0.82
        }
    }

    func start() {
        stop()
        timer = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                self?.tick(dt: 1.0 / 60.0)
            }
    }

    func stop() {
        timer?.cancel()
        timer = nil
    }

    func stepAim(delta: Int) {
        let next = max(0, min(aimAngles.count - 1, aimIndex + delta))
        if next != aimIndex {
            aimIndex = next
            if animState == .idle || animState == .aim {
                animState = .aim
                currentFrame = 2 + aimIndex
                frameTimerMs = 0
            }
        }
    }

    func beginCharge() {
        isHoldingLeft = false
        isHoldingRight = false
        isCharging = true
        chargePower = 0.05
        animState = .aim
        currentFrame = 2 + aimIndex
    }

    func releaseFire(weapon: WeaponOption) {
        guard isCharging else { return }
        isCharging = false
        lastPowerMark = chargePower
        pendingPower = max(0.15, chargePower)
        pendingWeapon = weapon
        pendingBurstCount = weapon.bulletCount
        burstCooldownMs = 0
        shotsFired += 1
        // Change wind gently after shot
        wind = CGFloat(Int.random(in: -35...35)) / 10.0
    }

    func resetTargets() {
        for i in targets.indices {
            targets[i].hp = targets[i].maxHP
            targets[i].hitFlash = 0
        }
    }

    private func spawnProjectile(weapon: WeaponOption, power: CGFloat) {
        let deg = currentAimDegrees
        let rad = deg * .pi / 180.0
        let speed = 260.0 + Double(power) * 520.0
        let dir: Double = facingRight ? 1.0 : -1.0
        let vx = CGFloat(cos(rad) * speed * dir)
        let vy = CGFloat(-sin(rad) * speed)
        let muzzleX = playerX + CGFloat(dir * 26.0)
        let muzzleY = groundY - 34.0 - CGFloat(sin(rad) * 16.0)

        let p = Projectile(
            x: muzzleX,
            y: muzzleY,
            vx: vx,
            vy: vy,
            color: weapon.projectileColor,
            radius: weapon.id == 2 ? 7 : 4.5,
            trail: [CGPoint(x: muzzleX, y: muzzleY)]
        )
        projectiles.append(p)
    }

    private func tick(dt: Double) {
        let dtMs = dt * 1000.0
        let wantsMove = isHoldingLeft || isHoldingRight

        // Power charging
        if isCharging {
            chargePower = min(1.0, chargePower + CGFloat(dt * 0.85))
        }

        // Burst queue
        if pendingBurstCount > 0, let w = pendingWeapon {
            burstCooldownMs -= dtMs
            if burstCooldownMs <= 0 {
                spawnProjectile(weapon: w, power: pendingPower)
                pendingBurstCount -= 1
                burstCooldownMs = 110
            }
        }

        // Character 17-frame authentic state machine
        if wantsMove && !isCharging {
            facingRight = isHoldingRight
            switch animState {
            case .idle, .aim, .unholster:
                animState = .holster
                holsterStep = 0
                frameTimerMs = 0
                currentFrame = 9
            case .holster:
                frameTimerMs += dtMs
                if frameTimerMs >= 55 {
                    frameTimerMs = 0
                    holsterStep += 1
                    if holsterStep >= 4 {
                        animState = .run
                        runStep = 0
                        currentFrame = 13
                    } else {
                        currentFrame = 9 + holsterStep
                    }
                }
            case .run:
                let moveSpeed: CGFloat = 155
                let dx = (isHoldingRight ? 1 : -1) * moveSpeed * CGFloat(dt)
                playerX = max(48, min(arenaWidth - 48, playerX + dx))
                frameTimerMs += dtMs
                if frameTimerMs >= 60 {
                    frameTimerMs = 0
                    runStep = (runStep + 1) % 4
                    currentFrame = 13 + runStep
                }
            }
        } else {
            switch animState {
            case .run, .holster:
                animState = .unholster
                holsterStep = 3
                frameTimerMs = 0
                currentFrame = 12
            case .unholster:
                frameTimerMs += dtMs
                if frameTimerMs >= 55 {
                    frameTimerMs = 0
                    holsterStep -= 1
                    if holsterStep < 0 {
                        animState = .idle
                        idleToggle = 0
                        currentFrame = 0
                    } else {
                        currentFrame = 9 + holsterStep
                    }
                }
            case .aim:
                currentFrame = 2 + aimIndex
                if !isCharging {
                    frameTimerMs += dtMs
                    if frameTimerMs >= 1600 {
                        animState = .idle
                        frameTimerMs = 0
                        idleToggle = 0
                        currentFrame = 0
                    }
                }
            case .idle:
                frameTimerMs += dtMs
                let limit = idleToggle == 0 ? 110.0 : 210.0
                if frameTimerMs >= limit {
                    frameTimerMs = 0
                    idleToggle = 1 - idleToggle
                    currentFrame = idleToggle
                }
            }
        }

        // Physics for projectiles
        let gravity: CGFloat = 520
        var surviving: [Projectile] = []
        for var p in projectiles {
            p.vx += wind * 26.0 * CGFloat(dt)
            p.vy += gravity * CGFloat(dt)
            p.x += p.vx * CGFloat(dt)
            p.y += p.vy * CGFloat(dt)
            p.trail.append(CGPoint(x: p.x, y: p.y))
            if p.trail.count > 14 { p.trail.removeFirst() }

            var hit = false
            // Check target hits
            for i in targets.indices where targets[i].hp > 0 {
                let tx = targets[i].x
                let ty = groundY - 26
                let dist = hypot(p.x - tx, p.y - ty)
                if dist < 30 {
                    hit = true
                    let dmg = (pendingWeapon?.attack ?? 80) + Int.random(in: -8...12)
                    targets[i].hp = max(0, targets[i].hp - dmg)
                    targets[i].hitFlash = 1.0
                    damages.append(FloatingDamage(x: tx, y: ty - 24, text: "-\(dmg)", color: Color(hex: 0xFFE066)))
                    blasts.append(BlastFX(x: p.x, y: p.y, maxRadius: pendingWeapon?.blastRadius ?? 30))
                    break
                }
            }
            if !hit && p.y >= groundY {
                hit = true
                blasts.append(BlastFX(x: p.x, y: groundY, maxRadius: pendingWeapon?.blastRadius ?? 28))
            }
            if !hit && p.x > -40 && p.x < arenaWidth + 40 && p.y < groundY + 40 {
                surviving.append(p)
            }
        }
        projectiles = surviving

        // Animate blasts
        blasts = blasts.compactMap { b in
            var copy = b
            copy.progress += CGFloat(dt * 3.2)
            return copy.progress < 1.0 ? copy : nil
        }

        // Animate floating damage
        damages = damages.compactMap { d in
            var copy = d
            copy.y -= CGFloat(dt * 36)
            copy.alpha -= dt * 1.15
            return copy.alpha > 0.02 ? copy : nil
        }

        // Decay target flash
        for i in targets.indices where targets[i].hitFlash > 0 {
            targets[i].hitFlash = max(0, targets[i].hitFlash - dt * 4.0)
        }
    }
}

struct ArenaView: View {
    @EnvironmentObject var state: GameState
    @StateObject private var engine = ArenaEngine()

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let groundY = h * 0.72

            ZStack {
                // Bright Khu Cong Nghe Arena Panorama
                Image("arena_bg")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                    .brightness(0.04)

                SnowOverlayView()

                // Snowy Metallic Ground Platform
                VStack(spacing: 0) {
                    Spacer()
                    ZStack(alignment: .top) {
                        LinearGradient(
                            colors: [Color(hex: 0x3A4763), Color(hex: 0x1E2638)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                        // Snow crust top rim
                        Rectangle()
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0xEEF6FF), Color(hex: 0xB8D0EC)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                            .frame(height: 8)
                    }
                    .frame(height: h - groundY)
                }

                // Aim Guide Arc + Projectiles + Explosions Canvas
                Canvas { ctx, _ in
                    // Aim guide dotted vector when aiming or charging
                    if engine.animState == .aim || engine.isCharging {
                        let rad = engine.currentAimDegrees * .pi / 180.0
                        let dir: Double = engine.facingRight ? 1.0 : -1.0
                        let ox = engine.playerX + CGFloat(dir * 20)
                        let oy = groundY - 34
                        for step in 1...6 {
                            let d = CGFloat(step) * 14.0
                            let px = ox + CGFloat(cos(rad) * dir) * d
                            let py = oy - CGFloat(sin(rad)) * d
                            let dot = CGRect(x: px - 2.2, y: py - 2.2, width: 4.4, height: 4.4)
                            ctx.fill(Path(ellipseIn: dot), with: .color(Color(hex: 0xFFE680).opacity(0.85)))
                        }
                    }

                    // Projectile trails & cores
                    for p in engine.projectiles {
                        if p.trail.count > 1 {
                            var path = Path()
                            path.move(to: p.trail[0])
                            for pt in p.trail.dropFirst() { path.addLine(to: pt) }
                            ctx.stroke(path, with: .color(p.color.opacity(0.45)), lineWidth: 3)
                        }
                        let core = CGRect(x: p.x - p.radius, y: p.y - p.radius, width: p.radius * 2, height: p.radius * 2)
                        ctx.fill(Path(ellipseIn: core), with: .color(p.color))
                    }

                    // Explosions
                    for b in engine.blasts {
                        let r = b.maxRadius * (0.35 + 0.85 * b.progress)
                        let alpha = Double(1.0 - b.progress)
                        let outer = CGRect(x: b.x - r, y: b.y - r, width: r * 2, height: r * 2)
                        ctx.fill(Path(ellipseIn: outer), with: .color(Color(hex: 0xFF8C2E).opacity(alpha * 0.75)))
                        let innerR = r * 0.52
                        let inner = CGRect(x: b.x - innerR, y: b.y - innerR, width: innerR * 2, height: innerR * 2)
                        ctx.fill(Path(ellipseIn: inner), with: .color(Color(hex: 0xFFF3B0).opacity(alpha)))
                    }
                }
                .allowsHitTesting(false)

                // Practice Targets
                ForEach(engine.targets) { t in
                    if t.hp > 0 {
                        VStack(spacing: 3) {
                            ZStack(alignment: .leading) {
                                Capsule().fill(Color.black.opacity(0.55)).frame(width: 44, height: 6)
                                Capsule().fill(ZeroTheme.red)
                                    .frame(width: 44 * CGFloat(t.hp) / CGFloat(t.maxHP), height: 6)
                            }
                            ZStack {
                                Circle()
                                    .fill(t.hitFlash > 0 ? Color.white : Color(hex: 0xE63946))
                                    .frame(width: 34, height: 34)
                                Circle().stroke(Color.white, lineWidth: 3).frame(width: 22, height: 22)
                                Circle().fill(Color(hex: 0xFFE066)).frame(width: 9, height: 9)
                            }
                            .shadow(color: .black.opacity(0.4), radius: 3, y: 2)
                        }
                        .position(x: t.x, y: groundY - 26)
                    }
                }

                // Floating Damage Popups
                ForEach(engine.damages) { d in
                    Text(d.text)
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(d.color)
                        .shadow(color: .black, radius: 2)
                        .opacity(d.alpha)
                        .position(x: d.x, y: d.y)
                }

                // Player 17-Frame Character Sprite
                let spriteDim = CGFloat(88.0 * state.spriteScale)
                let frameToShow = state.manualFrameLock ? state.lockedFrameIndex : engine.currentFrame
                ZStack {
                    Ellipse()
                        .fill(Color.black.opacity(0.32))
                        .frame(width: spriteDim * 0.50, height: 10)
                        .offset(y: spriteDim * 0.42)

                    ArmySpriteView(
                        pack: state.currentOutfit.pack,
                        frameIndex: frameToShow,
                        facingRight: engine.facingRight,
                        size: spriteDim,
                        hueDegrees: state.effectiveHueDegrees,
                        saturation: state.effectiveSaturation,
                        brightness: state.brightnessBoost
                    )

                    // Name + Angle tag above head
                    VStack(spacing: 1) {
                        Text(state.playerName.isEmpty ? "Chiến binh" : state.playerName)
                            .font(.system(size: 11, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 1)
                            .background(Color.black.opacity(0.45))
                            .cornerRadius(5)
                        Text("\(Int(engine.currentAimDegrees))°")
                            .font(.system(size: 10, weight: .black, design: .monospaced))
                            .foregroundColor(ZeroTheme.goldTop)
                    }
                    .offset(y: -spriteDim * 0.56)
                }
                .position(x: engine.playerX, y: groundY - spriteDim * 0.42)

                // Top Arena HUD
                VStack {
                    HStack(spacing: 10) {
                        GoldIconBadgeButton(systemName: "arrow.left") {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                state.screen = .login
                            }
                        }

                        // Compact Status Pill
                        HStack(spacing: 10) {
                            Text(GameState.frameCaption(frameToShow))
                                .font(.system(size: 11, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.cyan)
                            Text("•")
                                .foregroundColor(.white.opacity(0.4))
                            Text("\(state.currentWeapon.name) (\(state.currentWeapon.bulletCount) viên)")
                                .font(.system(size: 11, weight: .bold, design: .rounded))
                                .foregroundColor(ZeroTheme.amber)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(ZeroTheme.bgCard.opacity(0.85))
                        .cornerRadius(9)
                        .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.white.opacity(0.15), lineWidth: 1))

                        Spacer()

                        // Wind Indicator
                        HStack(spacing: 5) {
                            Image(systemName: "wind")
                                .foregroundColor(ZeroTheme.cyan)
                            Text("GIÓ \(engine.wind >= 0 ? "→" : "←") \(String(format: "%.1f", abs(engine.wind)))")
                                .font(.system(size: 11, weight: .heavy, design: .monospaced))
                                .foregroundColor(.white)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(ZeroTheme.bgCard.opacity(0.85))
                        .cornerRadius(9)

                        GoldIconBadgeButton(systemName: "arrow.counterclockwise", size: 36) {
                            engine.resetTargets()
                        }

                        GoldIconBadgeButton(systemName: "slider.horizontal.3", label: "MOD", size: 36) {
                            withAnimation(.easeOut(duration: 0.2)) {
                                state.showModPanel.toggle()
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .padding(.top, 10)

                    Spacer()

                    // Bottom Combat Controls
                    HStack(alignment: .bottom, spacing: 14) {
                        // Left: Move & Aim D-Pad
                        VStack(spacing: 6) {
                            HoldActionButton(icon: "arrowtriangle.up.fill", size: 40) {
                                engine.stepAim(delta: 1)
                            }
                            HStack(spacing: 24) {
                                HoldPadButton(icon: "arrowtriangle.left.fill", isHeld: $engine.isHoldingLeft)
                                HoldPadButton(icon: "arrowtriangle.right.fill", isHeld: $engine.isHoldingRight)
                            }
                            HoldActionButton(icon: "arrowtriangle.down.fill", size: 40) {
                                engine.stepAim(delta: -1)
                            }
                        }

                        Spacer()

                        // Center: Power Bar
                        VStack(spacing: 4) {
                            HStack {
                                Text("LỰC BẮN")
                                    .font(.system(size: 10, weight: .black, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.85))
                                Spacer()
                                Text("\(Int(engine.chargePower * 100))%")
                                    .font(.system(size: 11, weight: .black, design: .monospaced))
                                    .foregroundColor(ZeroTheme.amber)
                            }
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(ZeroTheme.bgOuter.opacity(0.85))
                                    .frame(height: 16)
                                RoundedRectangle(cornerRadius: 7)
                                    .fill(
                                        LinearGradient(
                                            colors: [ZeroTheme.green, ZeroTheme.amber, ZeroTheme.red],
                                            startPoint: .leading,
                                            endPoint: .trailing
                                        )
                                    )
                                    .frame(width: max(0, 220 * engine.chargePower), height: 16)
                                if engine.lastPowerMark > 0.02 {
                                    Rectangle()
                                        .fill(Color.white)
                                        .frame(width: 2.5, height: 18)
                                        .offset(x: 220 * engine.lastPowerMark)
                                }
                                RoundedRectangle(cornerRadius: 7)
                                    .stroke(Color.white.opacity(0.35), lineWidth: 1.2)
                                    .frame(height: 16)
                            }
                            .frame(width: 220)
                        }
                        .padding(.bottom, 6)

                        Spacer()

                        // Right: Hold-to-Fire Button
                        ZStack {
                            Circle()
                                .fill(
                                    LinearGradient(
                                        colors: engine.isCharging
                                            ? [Color(hex: 0xFF6B4A), Color(hex: 0xC81D25)]
                                            : [Color(hex: 0xFFE67A), Color(hex: 0xEA8C1D)],
                                        startPoint: .top,
                                        endPoint: .bottom
                                    )
                                )
                            Circle()
                                .stroke(ZeroTheme.goldBorder, lineWidth: 3)
                            VStack(spacing: 1) {
                                Image(systemName: "scope")
                                    .font(.system(size: 20, weight: .black))
                                Text("BẮN")
                                    .font(.system(size: 13, weight: .black, design: .rounded))
                            }
                            .foregroundColor(engine.isCharging ? .white : ZeroTheme.goldText)
                        }
                        .frame(width: 72, height: 72)
                        .scaleEffect(engine.isCharging ? 0.93 : 1.0)
                        .shadow(color: .black.opacity(0.4), radius: 4, y: 2)
                        .gesture(
                            DragGesture(minimumDistance: 0)
                                .onChanged { _ in
                                    if !engine.isCharging {
                                        engine.beginCharge()
                                    }
                                }
                                .onEnded { _ in
                                    engine.releaseFire(weapon: state.currentWeapon)
                                }
                        )
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                }
            }
            .onAppear {
                engine.configure(width: w, groundY: groundY)
                engine.start()
            }
            .onDisappear {
                engine.stop()
            }
        }
        .ignoresSafeArea()
    }
}

struct HoldPadButton: View {
    let icon: String
    @Binding var isHeld: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10)
                .fill(
                    LinearGradient(
                        colors: isHeld
                            ? [Color(hex: 0xFFB830), Color(hex: 0xD96B00)]
                            : [Color(hex: 0xFFE678), Color(hex: 0xEFA426)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
            RoundedRectangle(cornerRadius: 10)
                .stroke(ZeroTheme.goldBorder, lineWidth: 2)
            Image(systemName: icon)
                .font(.system(size: 16, weight: .black))
                .foregroundColor(ZeroTheme.goldText)
        }
        .frame(width: 44, height: 38)
        .scaleEffect(isHeld ? 0.94 : 1.0)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isHeld { isHeld = true }
                }
                .onEnded { _ in
                    isHeld = false
                }
        )
    }
}

struct HoldActionButton: View {
    let icon: String
    let size: CGFloat
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(
                        LinearGradient(
                            colors: [Color(hex: 0xFFE678), Color(hex: 0xEFA426)],
                            startPoint: .top,
                            endPoint: .bottom
                        )
                    )
                RoundedRectangle(cornerRadius: 10)
                    .stroke(ZeroTheme.goldBorder, lineWidth: 2)
                Image(systemName: icon)
                    .font(.system(size: 15, weight: .black))
                    .foregroundColor(ZeroTheme.goldText)
            }
            .frame(width: size + 4, height: size - 4)
        }
        .buttonStyle(.plain)
    }
}
