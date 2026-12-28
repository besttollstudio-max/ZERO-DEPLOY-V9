import SwiftUI
import Combine
import UIKit

struct StarterHouseView: View {
    @ObservedObject var store: GameStore

    // Vị trí chân nhân vật bám mặt sàn gỗ (normalized 0..1)
    @State private var footX: CGFloat = 0.28
    @State private var footY: CGFloat = 0.77
    @State private var velX: CGFloat = 0
    @State private var velY: CGFloat = 0
    @State private var altitude: CGFloat = 0 // Độ cao so với sàn khi Khinh công
    @State private var isFlying: Bool = false

    @State private var facingRight: Bool = true
    @State private var inputDX: CGFloat = 0
    @State private var inputDY: CGFloat = 0
    @State private var joyKnob: CGSize = .zero

    // Chiến đấu & Combo Đấm -> Đá cắt gió
    @State private var attackState: ChibiAnimState? = nil
    @State private var attackEndTime: TimeInterval = 0
    @State private var comboStep: Int = 0
    @State private var slashEffects: [WindSlashFX] = []
    @State private var dustEffects: [DustPuffFX] = []
    @State private var lastDustTime: TimeInterval = 0
    @State private var blasts: [KiBlastFX] = []

    // UI Popups
    @State private var showNPCDialog: Bool = true
    @State private var showInventorySheet: Bool = false
    @State private var showChestSheet: Bool = false
    @State private var showMenuSheet: Bool = false
    @State private var confirmDeleteStep: Int = 0

    // Vòng lặp 60fps thật
    @State private var animTime: TimeInterval = Date().timeIntervalSinceReferenceDate
    @State private var lastTick: TimeInterval = Date().timeIntervalSinceReferenceDate
    private let gameLoop = Timer.publish(every: 1.0 / 60.0, on: .main, in: .common).autoconnect()
    private let regenTimer = Timer.publish(every: 1.2, on: .main, in: .common).autoconnect()

    // Vị trí chân NPC đứng gọn trên sàn gỗ bên trái Bàn Ngọc Rồng 4 sao (không đè bàn!)
    private let npcFootX: CGFloat = 0.54
    private let npcFootY: CGFloat = 0.75
    private let chestX: CGFloat = 0.89
    private let chestY: CGFloat = 0.67

    private var currentAnimState: ChibiAnimState {
        if let atk = attackState { return atk }
        if isFlying || altitude > 4 { return .fly }
        if hypot(velX, velY) > 0.03 { return .run }
        return .idle
    }

    var body: some View {
        if let char = store.character {
            GeometryReader { geo in
                let w = geo.size.width
                let h = geo.size.height
                let safeLeft = max(geo.safeAreaInsets.leading, 14)
                let safeRight = max(geo.safeAreaInsets.trailing, 14)

                // Mốc chuẩn chiều cao NPC và tỷ lệ 2 hình thái Sơ sinh (~64%) / Trưởng thành (~102%)
                let npcHeight = min(max(h * 0.255, 88), 112)
                let playerHeight = npcHeight * char.growthStage.heightRatioToNPC

                ZStack {
                    // 1. Nền Nhà 2D cổ điển ấm áp, thoáng rộng
                    BundleImage(name: "bg_house_2d", contentMode: .fill)
                        .frame(width: w, height: h)
                        .clipped()
                        .overlay(char.planet.houseTint)
                        .ignoresSafeArea()

                    // 2. Vùng chạm cửa ra Làng khởi đầu bên trái
                    Button {
                        store.appendLog("[Hệ thống]: Cổng ra \(char.planet.starterVillageName) sẽ mở ở bản v1.3 (có Mộc Nhân & Boss)!")
                    } label: {
                        VStack(spacing: 4) {
                            Text(char.planet.starterVillageName)
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(.white)
                                .padding(.horizontal, 9)
                                .padding(.vertical, 3)
                                .background(Capsule().fill(Color.black.opacity(0.62)))
                            Color.clear
                                .frame(width: w * 0.14, height: h * 0.42)
                                .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .position(x: w * 0.20, y: h * 0.54)
                    .zIndex(1)

                    // 3. Vùng chạm Rương đồ góc phải
                    Button {
                        showChestSheet = true
                    } label: {
                        VStack(spacing: 4) {
                            Text("Rương đồ")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundColor(.yellow)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2.5)
                                .background(Capsule().fill(Color.black.opacity(0.65)))
                            Color.clear
                                .frame(width: w * 0.14, height: h * 0.22)
                                .contentShape(Rectangle())
                        }
                    }
                    .buttonStyle(.plain)
                    .position(x: w * chestX, y: h * chestY)
                    .zIndex(2)

                    // 4. Bụi chạy bám mặt sàn
                    ForEach(dustEffects) { puff in
                        DustPuffOverlayView(fx: puff, now: animTime)
                            .position(x: w * puff.x, y: h * puff.y)
                            .zIndex(Double(puff.y * 100) - 1)
                    }

                    // 5. NPC đứng gọn trên mặt sàn gỗ (sắp lớp zIndex động theo vị trí chân Y)
                    Button {
                        showNPCDialog = true
                    } label: {
                        VStack(spacing: 2) {
                            if char.questStep < 2 {
                                Text("!")
                                    .font(.system(size: 19, weight: .black))
                                    .foregroundColor(.yellow)
                                    .shadow(color: .black, radius: 2)
                                    .offset(y: CGFloat(sin(animTime * 4.5)) * 2.5)
                            }
                            Text(char.planet.npcName)
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.yellow)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 2)
                                .background(Capsule().fill(Color.black.opacity(0.62)))

                            ZStack(alignment: .bottom) {
                                // Bóng bám sàn thật dưới chân NPC
                                Ellipse()
                                    .fill(Color.black.opacity(0.36))
                                    .frame(width: npcHeight * 0.56, height: 11)
                                    .blur(radius: 1.8)
                                    .offset(y: 3)

                                BundleImage(name: char.planet.npcImageName, contentMode: .fit)
                                    .frame(height: npcHeight)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .position(x: w * npcFootX, y: h * npcFootY - npcHeight * 0.5 - 16)
                    .zIndex(Double(npcFootY * 100))

                    // 6. Nhân vật người chơi (chuyển động 60fps thật + bóng đổ bám sàn + zIndex động)
                    VStack(spacing: 2) {
                        Text(char.name)
                            .font(.system(size: 10.5, weight: .black))
                            .foregroundColor(Color(red: 0.55, green: 0.96, blue: 1.0))
                            .shadow(color: .black, radius: 2)

                        AnimatedChibiSpriteView(
                            planet: char.planet,
                            hair: char.hair,
                            height: playerHeight,
                            facingRight: facingRight,
                            state: currentAnimState,
                            animTime: animTime,
                            altitude: altitude
                        )
                    }
                    .position(x: w * footX, y: h * footY - playerHeight * 0.5 - 8)
                    .zIndex(Double(footY * 100) + (altitude > 4 ? 25 : 0))

                    // 7. Hiệu ứng cắt gió sắc nét khi Đấm / Đá
                    ForEach(slashEffects) { slash in
                        WindSlashOverlayView(
                            fx: slash,
                            now: animTime,
                            sizeScale: char.growthStage == .newborn ? 0.85 : 1.08
                        )
                        .position(x: w * slash.x, y: h * slash.y)
                        .zIndex(Double(slash.y * 100) + 5)
                    }

                    // 8. Tia chưởng (khi đã mở khóa kỹ năng nâng cao)
                    ForEach(blasts) { blast in
                        Capsule()
                            .fill(
                                LinearGradient(
                                    colors: [.white, blast.color, blast.color.opacity(0.12)],
                                    startPoint: blast.direction > 0 ? .trailing : .leading,
                                    endPoint: blast.direction > 0 ? .leading : .trailing
                                )
                            )
                            .frame(width: 72, height: 15)
                            .shadow(color: blast.color, radius: 10)
                            .position(x: w * blast.x, y: h * blast.y)
                            .zIndex(120)
                    }

                    // 9. Lớp HUD & Điều khiển (chừa lề an toàn tránh Dynamic Island)
                    VStack(spacing: 0) {
                        HStack(alignment: .top) {
                            topLeftHUD(char: char)
                            Spacer()
                            topRightHUD(char: char)
                        }
                        .padding(.leading, safeLeft)
                        .padding(.trailing, safeRight)
                        .padding(.top, 8)

                        Spacer()

                        if showNPCDialog {
                            npcDialogBox(char: char)
                                .padding(.bottom, 6)
                        } else if char.questStep == 1 {
                            questTrackerPill(char: char)
                                .padding(.bottom, 4)
                        }

                        HStack(alignment: .bottom) {
                            VStack(alignment: .leading, spacing: 5) {
                                if store.controlMode == .dpad {
                                    dPadControls
                                } else {
                                    virtualJoystick
                                }

                                if let latestLog = store.systemLogs.last {
                                    Text(latestLog)
                                        .font(.system(size: 10, weight: .bold))
                                        .foregroundColor(Color(red: 1.0, green: 0.92, blue: 0.56))
                                        .padding(.horizontal, 8)
                                        .padding(.vertical, 3)
                                        .background(RoundedRectangle(cornerRadius: 6).fill(Color.black.opacity(0.70)))
                                        .lineLimit(1)
                                }
                            }
                            Spacer()
                            actionButtons(char: char)
                        }
                        .padding(.leading, safeLeft)
                        .padding(.trailing, safeRight)
                        .padding(.bottom, 8)
                    }
                    .zIndex(200)

                    // 10. Popups Hành trang / Rương đồ / Menu
                    if showInventorySheet {
                        inventoryOverlay(char: char).zIndex(300)
                    }
                    if showChestSheet {
                        chestOverlay(char: char).zIndex(300)
                    }
                    if showMenuSheet {
                        menuOverlay(char: char).zIndex(300)
                    }
                }
            }
            .ignoresSafeArea()
            .onReceive(gameLoop) { nowDate in
                let now = nowDate.timeIntervalSinceReferenceDate
                let dt = min(CGFloat(now - lastTick), 0.04)
                lastTick = now
                animTime = now
                stepPhysics(dt: dt, now: now)
            }
            .onReceive(regenTimer) { _ in
                store.regenTick()
            }
        }
    }

    // MARK: - Vật lý 60fps mượt mà (Gia tốc + Phanh + Trọng lực + Bụi chạy)
    private func stepPhysics(dt: CGFloat, now: TimeInterval) {
        // Kết thúc trạng thái đấm/đá đúng nhịp animation
        if attackState != nil && now >= attackEndTime {
            attackState = nil
        }

        let maxSpeedX: CGFloat = isFlying ? 0.36 : 0.29
        let maxSpeedY: CGFloat = 0.20
        let targetVX = inputDX * maxSpeedX
        let targetVY = inputDY * maxSpeedY

        // Gia tốc mượt khi bắt đầu chạy & phanh mượt khi thả tay
        let smoothing: CGFloat = (inputDX != 0 || inputDY != 0) ? 14.0 : 18.0
        let blend = min(1.0, smoothing * dt)
        velX += (targetVX - velX) * blend
        velY += (targetVY - velY) * blend

        if abs(velX) < 0.005 { velX = 0 }
        if abs(velY) < 0.005 { velY = 0 }

        if velX > 0.01 { facingRight = true }
        if velX < -0.01 { facingRight = false }

        // Giới hạn đi bám đúng mặt sàn gỗ trong nhà
        footX = min(max(footX + velX * dt, 0.14), 0.90)
        footY = min(max(footY + velY * dt, 0.66), 0.87)

        // Trọng lực mượt cho trạng thái Khinh công / Đáp đất
        let targetAlt: CGFloat = isFlying ? 58 : 0
        altitude += (targetAlt - altitude) * min(1.0, 9.5 * dt)
        if !isFlying && altitude < 0.8 {
            altitude = 0
        }

        // Bụi bật sau gót chân khi chạy trên sàn
        if !isFlying && altitude < 2 && hypot(velX, velY) > 0.10 && (now - lastDustTime) > 0.16 {
            lastDustTime = now
            let behindX = footX + (facingRight ? -0.022 : 0.022)
            dustEffects.append(DustPuffFX(x: behindX, y: footY, facingRight: facingRight, createdAt: now))
        }

        // Dọn hiệu ứng cắt gió & bụi đã hoàn tất
        slashEffects.removeAll { (now - $0.createdAt) >= $0.duration }
        dustEffects.removeAll { (now - $0.createdAt) >= $0.duration }

        // Cập nhật tia chưởng
        if !blasts.isEmpty {
            for i in blasts.indices {
                blasts[i].x += blasts[i].direction * 1.05 * dt
            }
            blasts.removeAll { $0.x < -0.1 || $0.x > 1.1 }
        }
    }

    // MARK: - Top HUD
    private func topLeftHUD(char: PlayerCharacter) -> some View {
        HStack(spacing: 8) {
            ChibiHeadPortraitView(hair: char.hair, size: 44, isSelected: true)

            VStack(alignment: .leading, spacing: 2.5) {
                HStack(spacing: 5) {
                    Text(char.name)
                        .font(.system(size: 12, weight: .black))
                        .foregroundColor(.white)
                    Text(char.growthStage == .newborn ? "Sơ sinh" : "Trưởng thành")
                        .font(.system(size: 8.5, weight: .black))
                        .foregroundColor(.black)
                        .padding(.horizontal, 5)
                        .padding(.vertical, 1)
                        .background(Capsule().fill(Color.yellow))
                }

                hudBar(value: char.hp, maxVal: char.maxHP, color: Color(red: 0.24, green: 0.78, blue: 0.34))
                hudBar(value: char.ki, maxVal: char.maxKI, color: Color(red: 0.22, green: 0.68, blue: 0.96))

                Text("Sức mạnh: \(char.power) • Tiềm năng: \(char.potential)")
                    .font(.system(size: 9.2, weight: .bold))
                    .foregroundColor(Color(red: 1.0, green: 0.94, blue: 0.72))
            }
        }
        .padding(6)
        .background(
            RoundedRectangle(cornerRadius: 11)
                .fill(Color.black.opacity(0.58))
                .overlay(RoundedRectangle(cornerRadius: 11).stroke(Color.yellow.opacity(0.45), lineWidth: 1))
        )
    }

    private func hudBar(value: Int, maxVal: Int, color: Color) -> some View {
        ZStack {
            RoundedRectangle(cornerRadius: 4)
                .fill(Color.black.opacity(0.75))
                .frame(width: 120, height: 11.5)
            GeometryReader { g in
                RoundedRectangle(cornerRadius: 4)
                    .fill(color)
                    .frame(width: g.size.width * CGFloat(value) / CGFloat(max(maxVal, 1)))
            }
            .frame(width: 120, height: 11.5)
            Text("\(value) / \(maxVal)")
                .font(.system(size: 8.8, weight: .black))
                .foregroundColor(.white)
        }
    }

    private func topRightHUD(char: PlayerCharacter) -> some View {
        VStack(alignment: .trailing, spacing: 5) {
            VStack(alignment: .trailing, spacing: 1) {
                Text(char.planet.starterHouseName)
                    .font(.system(size: 12, weight: .black))
                    .foregroundColor(.white)
                Text("Khu 0")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(.yellow)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(
                RoundedRectangle(cornerRadius: 9)
                    .fill(Color(red: 0.22, green: 0.14, blue: 0.08).opacity(0.88))
                    .overlay(RoundedRectangle(cornerRadius: 9).stroke(Color.yellow.opacity(0.82), lineWidth: 1.4))
            )

            HStack(spacing: 5) {
                hudMiniButton(title: "Hành trang") { showInventorySheet = true }
                hudMiniButton(title: "Rương đồ") { showChestSheet = true }
                hudMiniButton(title: "Menu") {
                    confirmDeleteStep = 0
                    showMenuSheet = true
                }
            }
        }
    }

    private func hudMiniButton(title: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 10, weight: .black))
                .foregroundColor(.white)
                .padding(.horizontal, 9)
                .padding(.vertical, 5.5)
                .background(
                    RoundedRectangle(cornerRadius: 7)
                        .fill(Color(red: 0.30, green: 0.18, blue: 0.09).opacity(0.92))
                        .overlay(RoundedRectangle(cornerRadius: 7).stroke(Color.yellow.opacity(0.82), lineWidth: 1.3))
                )
        }
        .buttonStyle(.plain)
    }

    private func questTrackerPill(char: PlayerCharacter) -> some View {
        let done = char.punchPracticeCount >= 3
        return Button {
            showNPCDialog = true
        } label: {
            Text(done
                 ? "[Nhiệm vụ] Gặp \(char.planet.npcName) báo cáo ✓"
                 : "[Nhiệm vụ] Tập đấm thường (\(char.punchPracticeCount)/3) →")
                .font(.system(size: 11, weight: .black))
                .foregroundColor(done ? Color(red: 0.45, green: 1.0, blue: 0.55) : .yellow)
                .padding(.horizontal, 12)
                .padding(.vertical, 4)
                .background(
                    Capsule()
                        .fill(Color.black.opacity(0.68))
                        .overlay(Capsule().stroke(Color.yellow.opacity(0.65), lineWidth: 1))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - NPC Dialog
    private func npcDialogBox(char: PlayerCharacter) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("\(char.planet.npcName):")
                .font(.system(size: 12, weight: .black))
                .foregroundColor(.yellow)

            Text(StarterDatabase.npcGreeting(
                for: char.planet,
                playerName: char.name,
                questStep: char.questStep,
                punchCount: char.punchPracticeCount
            ))
            .font(.system(size: 11.2, weight: .semibold))
            .foregroundColor(.white)
            .fixedSize(horizontal: false, vertical: true)

            HStack(spacing: 8) {
                if char.questStep == 0 {
                    dialogButton(title: "Nhận nhiệm vụ", highlight: true) {
                        store.advanceStarterQuest()
                        showNPCDialog = false
                    }
                } else if char.questStep == 1 && char.punchPracticeCount >= 3 {
                    dialogButton(title: "Báo cáo nhiệm vụ", highlight: true) {
                        store.advanceStarterQuest()
                    }
                }
                dialogButton(title: "Mở Rương đồ", highlight: false) {
                    showNPCDialog = false
                    showChestSheet = true
                }
                dialogButton(title: "Đóng", highlight: false) {
                    showNPCDialog = false
                }
            }
        }
        .padding(10)
        .frame(maxWidth: 430)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .fill(Color(red: 0.14, green: 0.10, blue: 0.07).opacity(0.92))
                .overlay(RoundedRectangle(cornerRadius: 12).stroke(Color.yellow.opacity(0.85), lineWidth: 1.8))
        )
    }

    private func dialogButton(title: String, highlight: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text("[ \(title) ]")
                .font(.system(size: 10.8, weight: .black))
                .foregroundColor(highlight ? Color(red: 0.24, green: 0.10, blue: 0.03) : .white)
                .padding(.horizontal, 10)
                .padding(.vertical, 5)
                .background(RoundedRectangle(cornerRadius: 6).fill(highlight ? Color.yellow : Color.white.opacity(0.16)))
        }
        .buttonStyle(.plain)
    }

    // MARK: - Controls: D-Pad & Virtual Joystick
    private var dPadControls: some View {
        VStack(spacing: 4) {
            holdButton(symbol: "chevron.up", dx: 0, dy: -1)
            HStack(spacing: 30) {
                holdButton(symbol: "chevron.left", dx: -1, dy: 0)
                holdButton(symbol: "chevron.right", dx: 1, dy: 0)
            }
            holdButton(symbol: "chevron.down", dx: 0, dy: 1)
        }
    }

    private func holdButton(symbol: String, dx: CGFloat, dy: CGFloat) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 14, weight: .black))
            .foregroundColor(.white)
            .frame(width: 34, height: 34)
            .background(
                RoundedRectangle(cornerRadius: 8)
                    .fill(Color.black.opacity(0.54))
                    .overlay(RoundedRectangle(cornerRadius: 8).stroke(Color.white.opacity(0.55), lineWidth: 1.3))
            )
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { _ in
                        inputDX = dx
                        inputDY = dy
                    }
                    .onEnded { _ in
                        inputDX = 0
                        inputDY = 0
                    }
            )
    }

    private var virtualJoystick: some View {
        let radius: CGFloat = 42
        return ZStack {
            Circle()
                .fill(Color.black.opacity(0.45))
                .overlay(Circle().stroke(Color.white.opacity(0.5), lineWidth: 1.6))
                .frame(width: radius * 2, height: radius * 2)

            Circle()
                .fill(Color.yellow.opacity(0.85))
                .overlay(Circle().stroke(Color.white, lineWidth: 1.5))
                .frame(width: 34, height: 34)
                .offset(joyKnob)
        }
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { val in
                    let dx = val.translation.width
                    let dy = val.translation.height
                    let dist = hypot(dx, dy)
                    let clamped = min(dist, radius)
                    let angle = atan2(dy, dx)
                    joyKnob = CGSize(width: cos(angle) * clamped, height: sin(angle) * clamped)
                    inputDX = clamped > 4 ? (cos(angle) * (clamped / radius)) : 0
                    inputDY = clamped > 4 ? (sin(angle) * (clamped / radius)) : 0
                }
                .onEnded { _ in
                    withAnimation(.spring(response: 0.2, dampingFraction: 0.7)) {
                        joyKnob = .zero
                    }
                    inputDX = 0
                    inputDY = 0
                }
        )
    }

    // MARK: - Action Buttons (Sơ sinh chỉ mở nút Đấm thường + 3 ô khóa; mở khóa khi xong nhiệm vụ)
    private func actionButtons(char: PlayerCharacter) -> some View {
        let skills = StarterDatabase.skills(for: char.planet)
        let blastSkill = skills[0]
        let flySkill = skills[3]
        let beanCount = char.inventory.first(where: { $0.id == 13 })?.quantity ?? 0

        return HStack(alignment: .bottom, spacing: 10) {
            if char.unlockedAdvancedSkills {
                // Đậu thần
                Button {
                    store.useSenzuBean()
                } label: {
                    VStack(spacing: 1) {
                        Image(systemName: "leaf.fill")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)
                        Text("Đậu (\(beanCount))")
                            .font(.system(size: 8.5, weight: .black))
                            .foregroundColor(.white)
                    }
                    .frame(width: 44, height: 44)
                    .background(
                        Circle()
                            .fill(Color(red: 0.16, green: 0.62, blue: 0.24).opacity(0.92))
                            .overlay(Circle().stroke(Color.yellow, lineWidth: 2))
                    )
                    .shadow(color: .black.opacity(0.45), radius: 3, y: 2)
                }
                .buttonStyle(.plain)

                VStack(spacing: 8) {
                    skillIconButton(imageName: blastSkill.imageName, label: blastSkill.name, size: 48) {
                        triggerBlast(char: char, skillName: blastSkill.name)
                    }
                    skillIconButton(imageName: flySkill.imageName, label: isFlying ? "Hạ cánh" : "Khinh công", size: 46) {
                        toggleFly()
                    }
                }
            } else {
                // Đúng chất Sơ sinh: 3 ô kỹ năng đang khóa
                lockedSkillSlot(hint: "Hoàn thành tập đấm thường (3/3) để mở khóa Đậu thần & Kỹ năng!")
                VStack(spacing: 8) {
                    lockedSkillSlot(hint: "Chiêu \(blastSkill.name) sẽ mở sau khi hoàn thành nhiệm vụ khởi đầu!")
                    lockedSkillSlot(hint: "Khinh công sẽ mở sau khi báo cáo nhiệm vụ với \(char.planet.npcName)!")
                }
            }

            // Nút Đấm thường (luôn mở ngay từ lúc sơ sinh — chuỗi Đấm -> Đá cắt gió!)
            Button {
                triggerMeleeCombo(char: char)
            } label: {
                ZStack(alignment: .bottom) {
                    Circle()
                        .fill(
                            RadialGradient(
                                colors: [Color(red: 0.66, green: 0.45, blue: 0.24), Color(red: 0.30, green: 0.18, blue: 0.10)],
                                center: .center,
                                startRadius: 4,
                                endRadius: 34
                            )
                        )
                        .overlay(Circle().stroke(Color(red: 1.0, green: 0.85, blue: 0.36), lineWidth: 2.6))
                        .overlay(
                            Image(systemName: "hand.raised.fingers.spread.fill")
                                .font(.system(size: 24, weight: .black))
                                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.68))
                                .rotationEffect(.degrees(-20))
                        )
                        .frame(width: 62, height: 62)
                        .shadow(color: .black.opacity(0.5), radius: 5, y: 2)

                    Text("Đấm")
                        .font(.system(size: 9.5, weight: .black))
                        .foregroundColor(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 1.5)
                        .background(Capsule().fill(Color.black.opacity(0.78)))
                        .offset(y: 4)
                }
            }
            .buttonStyle(.plain)
        }
    }

    private func lockedSkillSlot(hint: String) -> some View {
        Button {
            store.appendLog("[Kỹ năng khóa]: \(hint)")
        } label: {
            Circle()
                .fill(Color.black.opacity(0.46))
                .overlay(Circle().stroke(Color.white.opacity(0.28), lineWidth: 1.5))
                .overlay(
                    Image(systemName: "lock.fill")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(.white.opacity(0.55))
                )
                .frame(width: 44, height: 44)
        }
        .buttonStyle(.plain)
    }

    private func skillIconButton(imageName: String, label: String, size: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            ZStack(alignment: .bottom) {
                BundleImage(name: imageName, contentMode: .fit)
                    .frame(width: size, height: size)
                    .shadow(color: .black.opacity(0.5), radius: 4, y: 2)

                Text(label)
                    .font(.system(size: 8.5, weight: .black))
                    .foregroundColor(.white)
                    .padding(.horizontal, 5)
                    .padding(.vertical, 1)
                    .background(Capsule().fill(Color.black.opacity(0.75)))
                    .offset(y: 4)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - Melee Combo Đấm -> Đá Cắt Gió + Haptic
    private func triggerMeleeCombo(char: PlayerCharacter) {
        let now = Date().timeIntervalSinceReferenceDate
        let isKick = (comboStep % 2 == 1)
        comboStep += 1

        attackState = isKick ? .kick : .punch
        attackEndTime = now + 0.24

        // Nhích nhẹ người về phía trước khi tung đòn + bụi dậm chân
        let stepDir: CGFloat = facingRight ? 1 : -1
        footX = min(max(footX + stepDir * 0.012, 0.14), 0.90)
        if !isFlying {
            dustEffects.append(DustPuffFX(x: footX - stepDir * 0.015, y: footY, facingRight: facingRight, createdAt: now))
        }

        // Bật hiệu ứng cắt gió sắc nét ngay trước nắm đấm / mũi chân
        slashEffects.append(
            WindSlashFX(
                x: footX + stepDir * 0.025,
                y: footY - (altitude / 400.0),
                facingRight: facingRight,
                isKick: isKick,
                tint: Color(red: 0.45, green: 0.90, blue: 1.0),
                createdAt: now
            )
        )

        let haptic = UIImpactFeedbackGenerator(style: isKick ? .medium : .light)
        haptic.impactOccurred()

        store.recordBasicAttack(isKick: isKick)
    }

    private func toggleFly() {
        isFlying.toggle()
        let haptic = UIImpactFeedbackGenerator(style: .light)
        haptic.impactOccurred()
    }

    private func triggerBlast(char: PlayerCharacter, skillName: String) {
        guard store.consumeKI(15) else { return }
        let now = Date().timeIntervalSinceReferenceDate
        attackState = .punch
        attackEndTime = now + 0.26

        let dir: CGFloat = facingRight ? 1 : -1
        blasts.append(
            KiBlastFX(
                x: footX + dir * 0.06,
                y: footY - 0.10 - (altitude / 400.0),
                direction: dir,
                color: char.planet.auraColor
            )
        )
        store.appendLog("[Kỹ năng]: \(char.name) thi triển \(skillName)!")
    }

    // MARK: - Modals
    private func inventoryOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "HÀNH TRANG (\(char.gold) Vàng • \(char.gems) Ngọc)", onClose: { showInventorySheet = false }) {
            ScrollView {
                VStack(spacing: 6) {
                    ForEach(char.inventory) { item in
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("\(item.name) (ID: \(item.id))")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.yellow)
                                Text("\(item.category) • \(item.statText) • Yêu cầu SM: \(item.requiredPower)")
                                    .font(.system(size: 10))
                                    .foregroundColor(.white.opacity(0.85))
                            }
                            Spacer()
                            Text(item.isEquipped ? "Đang mặc" : "x\(item.quantity)")
                                .font(.system(size: 10, weight: .black))
                                .foregroundColor(item.isEquipped ? .green : .cyan)
                        }
                        .padding(8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                    }
                }
            }
        }
    }

    private func chestOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "RƯƠNG ĐỒ KHỞI ĐẦU", onClose: { showChestSheet = false }) {
            if char.chestItems.isEmpty {
                Text("Rương đồ đã trống. Bạn đã lấy toàn bộ vật phẩm sơ sinh!")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(.white.opacity(0.85))
                    .padding()
            } else {
                ScrollView {
                    VStack(spacing: 6) {
                        ForEach(Array(char.chestItems.enumerated()), id: \.element.id) { idx, item in
                            HStack {
                                VStack(alignment: .leading, spacing: 2) {
                                    Text("\(item.name) (ID: \(item.id))")
                                        .font(.system(size: 12, weight: .bold))
                                        .foregroundColor(.yellow)
                                    Text("\(item.statText) • Yêu cầu SM: \(item.requiredPower)")
                                        .font(.system(size: 10))
                                        .foregroundColor(.white.opacity(0.85))
                                }
                                Spacer()
                                Button("Lấy ra") {
                                    store.claimChestItem(at: idx)
                                }
                                .font(.system(size: 11, weight: .black))
                                .foregroundColor(.black)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Capsule().fill(Color.yellow))
                            }
                            .padding(8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.08)))
                        }
                    }
                }
            }
        }
    }

    private func menuOverlay(char: PlayerCharacter) -> some View {
        modalShell(title: "MENU HỆ THỐNG (v1.2 Anim)", onClose: { showMenuSheet = false }) {
            ScrollView {
                VStack(spacing: 9) {
                    // Chuyển nhanh 2 hình thái Sơ sinh <-> Trưởng thành để test tỷ lệ
                    HStack(spacing: 8) {
                        ForEach(GrowthStage.allCases) { st in
                            let active = char.growthStage == st
                            Button {
                                store.setGrowthStage(st)
                            } label: {
                                Text(st.displayName)
                                    .font(.system(size: 11, weight: .black))
                                    .foregroundColor(active ? .black : .white)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(RoundedRectangle(cornerRadius: 8).fill(active ? Color.yellow : Color.white.opacity(0.14)))
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    // Đổi kiểu điều khiển D-Pad / Joystick
                    Button {
                        store.controlMode = store.controlMode == .dpad ? .joystick : .dpad
                    } label: {
                        HStack {
                            Text("Điều khiển: \(store.controlMode.displayName)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(.white)
                            Spacer()
                            Text("Đổi")
                                .font(.system(size: 10.5, weight: .black))
                                .foregroundColor(.cyan)
                        }
                        .padding(.horizontal, 10)
                        .padding(.vertical, 8)
                        .background(RoundedRectangle(cornerRadius: 8).fill(Color.white.opacity(0.10)))
                    }
                    .buttonStyle(.plain)

                    // Bật/Tắt nhanh bộ skill nâng cao để test Khinh công & Chưởng
                    Button {
                        store.toggleAdvancedSkillsDemo()
                    } label: {
                        Text(char.unlockedAdvancedSkills ? "Về lại chế độ Sơ sinh (Khóa skill)" : "Mở khóa nhanh Khinh công & Chưởng (Test)")
                            .font(.system(size: 11, weight: .bold))
                            .foregroundColor(.yellow)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.yellow.opacity(0.16)))
                    }
                    .buttonStyle(.plain)

                    // Xác nhận 2 bước tạo lại nhân vật
                    if confirmDeleteStep == 0 {
                        Button {
                            confirmDeleteStep = 1
                        } label: {
                            Text("Tạo lại nhân vật mới")
                                .font(.system(size: 11.5, weight: .black))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.red.opacity(0.82)))
                        }
                    } else {
                        HStack(spacing: 8) {
                            Button("Hủy") { confirmDeleteStep = 0 }
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(.white)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 8)
                                .background(RoundedRectangle(cornerRadius: 8).fill(Color.gray.opacity(0.6)))

                            Button("Xác nhận xóa & tạo lại") {
                                showMenuSheet = false
                                store.deleteSavedCharacter()
                            }
                            .font(.system(size: 11.5, weight: .black))
                            .foregroundColor(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 8)
                            .background(RoundedRectangle(cornerRadius: 8).fill(Color.red))
                        }
                    }
                }
            }
        }
    }

    private func modalShell<Content: View>(title: String, onClose: @escaping () -> Void, @ViewBuilder content: () -> Content) -> some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 10) {
                HStack {
                    Text(title)
                        .font(.system(size: 13, weight: .black))
                        .foregroundColor(.yellow)
                    Spacer()
                    Button {
                        onClose()
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 20))
                            .foregroundColor(.white.opacity(0.85))
                    }
                    .buttonStyle(.plain)
                }

                content()
            }
            .padding(14)
            .frame(maxWidth: 400, maxHeight: 270)
            .background(
                RoundedRectangle(cornerRadius: 14)
                    .fill(Color(red: 0.14, green: 0.11, blue: 0.09).opacity(0.96))
                    .overlay(RoundedRectangle(cornerRadius: 14).stroke(Color.yellow, lineWidth: 2))
            )
        }
    }
}
