import SwiftUI
import SpriteKit
import UIKit

struct LobbyView: View {
    @ObservedObject var session: GameSession

    @State private var scene: LobbyScene = {
        let s = LobbyScene(size: CGSize(width: 1344, height: 756))
        s.scaleMode = .resizeFill
        return s
    }()
    @State private var nearbyNPC: LobbyNPC? = nil
    @State private var activeModalNPC: LobbyNPC? = nil
    @State private var showChatSheet: Bool = false
    @State private var chatDraft: String = ""
    @State private var holdingLeft: Bool = false
    @State private var holdingRight: Bool = false

    var body: some View {
        GeometryReader { geo in
            ZStack {
                // 60fps SpriteKit Side-Scrolling Lobby
                SpriteView(scene: scene)
                    .ignoresSafeArea()

                // Authentic Mobi Army 3 Minimal Corner HUD Overlay
                VStack {
                    // TOP BAR: Left Exit Tab | Center Coin & Gem | Right Chat Tab
                    HStack(alignment: .top) {
                        // Top-Left Blue Tab + Orange Exit Arrow
                        Button(action: {
                            triggerHaptic(.light)
                            withAnimation(.easeInOut(duration: 0.22)) {
                                session.isInLobby = false
                            }
                        }) {
                            CornerBlueTab(position: .topLeft) {
                                SmallOrangeIconBadge(systemName: "arrow.right.to.line", flipX: true)
                            }
                        }
                        .buttonStyle(ScalePressButtonStyle())

                        Spacer()

                        // Top-Center Coin & Gem Counters (Real extracted icons)
                        HStack(spacing: 24) {
                            HStack(spacing: 6) {
                                if let coinImg = SpriteLibrary.shared.icon(at: 6) {
                                    Image(uiImage: coinImg)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 24, height: 24)
                                }
                                OutlinedGoldText(text: formatNumber(session.coins), size: 15)
                            }

                            HStack(spacing: 6) {
                                if let gemImg = SpriteLibrary.shared.icon(at: 7) {
                                    Image(uiImage: gemImg)
                                        .resizable()
                                        .scaledToFit()
                                        .frame(width: 24, height: 24)
                                }
                                OutlinedGoldText(text: formatNumber(session.gems), size: 15)
                            }
                        }
                        .padding(.top, 8)

                        Spacer()

                        // Top-Right Blue Tab + Orange Chat Bubble
                        Button(action: {
                            triggerHaptic(.light)
                            showChatSheet = true
                        }) {
                            CornerBlueTab(position: .topRight) {
                                SmallOrangeIconBadge(systemName: "bubble.left.fill", flipX: false)
                            }
                        }
                        .buttonStyle(ScalePressButtonStyle())
                    }

                    Spacer()

                    // Floating hint when standing near an NPC
                    if let npc = nearbyNPC, activeModalNPC == nil, !showChatSheet {
                        Button(action: {
                            triggerHaptic(.medium)
                            activeModalNPC = npc
                        }) {
                            HStack(spacing: 6) {
                                Image(systemName: "hand.tap.fill")
                                    .font(.system(size: 12, weight: .bold))
                                Text("Tương tác: \(npc.name)")
                                    .font(.system(size: 13, weight: .heavy, design: .rounded))
                            }
                            .foregroundColor(Color(red: 0.24, green: 0.11, blue: 0.01))
                            .padding(.horizontal, 14)
                            .padding(.vertical, 6)
                            .background(
                                Capsule()
                                    .fill(Color(red: 1.0, green: 0.80, blue: 0.20))
                                    .overlay(
                                        Capsule().stroke(Color(red: 0.36, green: 0.18, blue: 0.02), lineWidth: 2)
                                    )
                            )
                            .shadow(color: .black.opacity(0.35), radius: 4, y: 2)
                        }
                        .padding(.bottom, 6)
                        .transition(.scale.combined(with: .opacity))
                    }

                    // BOTTOM CONTROLS: Left Blue Pad (< >) | Right Blue Pad (Round Action Button)
                    HStack(alignment: .bottom) {
                        // Bottom-Left Movement Pad
                        HStack(spacing: 12) {
                            HoldArrowPadButton(isRight: false, isPressed: $holdingLeft) { pressed in
                                if pressed {
                                    holdingRight = false
                                    scene.setMoveDirection(-1)
                                } else if !holdingRight {
                                    scene.setMoveDirection(0)
                                }
                            }

                            HoldArrowPadButton(isRight: true, isPressed: $holdingRight) { pressed in
                                if pressed {
                                    holdingLeft = false
                                    scene.setMoveDirection(1)
                                } else if !holdingLeft {
                                    scene.setMoveDirection(0)
                                }
                            }
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            UnevenBlueCornerBackground(topRightRadius: 22, topLeftRadius: 0)
                        )

                        Spacer()

                        // Bottom-Right Round Action Button
                        Button(action: {
                            triggerHaptic(.medium)
                            if let npc = nearbyNPC {
                                activeModalNPC = npc
                            } else {
                                scene.triggerActionEmote()
                            }
                        }) {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [
                                                Color(red: 1.00, green: 0.80, blue: 0.22),
                                                Color(red: 0.94, green: 0.58, blue: 0.06)
                                            ],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                    .overlay(
                                        Circle()
                                            .stroke(Color(red: 0.34, green: 0.16, blue: 0.02), lineWidth: 3)
                                    )
                                    .frame(width: 48, height: 48)

                                if nearbyNPC != nil {
                                    Image(systemName: "exclamationmark")
                                        .font(.system(size: 20, weight: .black))
                                        .foregroundColor(Color(red: 0.27, green: 0.12, blue: 0.01))
                                }
                            }
                            .padding(.horizontal, 12)
                            .padding(.vertical, 8)
                            .background(
                                UnevenBlueCornerBackground(topRightRadius: 0, topLeftRadius: 22)
                            )
                        }
                        .buttonStyle(ScalePressButtonStyle())
                    }
                }
                .ignoresSafeArea()

                // NPC Interaction Modal
                if let npc = activeModalNPC {
                    Color.black.opacity(0.48)
                        .ignoresSafeArea()
                        .onTapGesture { activeModalNPC = nil }

                    NPCModalView(
                        npc: npc,
                        session: session,
                        onProfileUpdated: { syncSceneProfile() },
                        onClose: { activeModalNPC = nil }
                    )
                    .transition(.scale(scale: 0.92).combined(with: .opacity))
                }

                // Quick In-Lobby Chat Popup
                if showChatSheet {
                    Color.black.opacity(0.45)
                        .ignoresSafeArea()
                        .onTapGesture { showChatSheet = false }

                    VStack(spacing: 12) {
                        Text("Chat nhanh tại sảnh")
                            .font(.system(size: 16, weight: .heavy, design: .rounded))
                            .foregroundColor(.white)

                        TextField("Nhập tin nhắn...", text: $chatDraft)
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(.white)
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 8)
                                    .fill(Color(red: 0.10, green: 0.22, blue: 0.38))
                            )

                        HStack(spacing: 10) {
                            ArmyGoldButton(title: "Đóng", height: 34) {
                                showChatSheet = false
                            }
                            ArmyGoldButton(title: "Gửi", height: 34) {
                                let msg = chatDraft.trimmingCharacters(in: .whitespacesAndNewlines)
                                if !msg.isEmpty {
                                    scene.showChatBubble(msg)
                                    chatDraft = ""
                                }
                                showChatSheet = false
                            }
                        }
                    }
                    .padding(16)
                    .frame(width: min(geo.size.width * 0.48, 340))
                    .background(
                        RoundedRectangle(cornerRadius: 14)
                            .fill(Color(red: 0.10, green: 0.56, blue: 0.90))
                            .overlay(
                                RoundedRectangle(cornerRadius: 14)
                                    .stroke(Color(red: 0.04, green: 0.26, blue: 0.50), lineWidth: 3)
                            )
                    )
                }
            }
        }
        .onAppear {
            syncSceneProfile()
            scene.onNearbyNPCChanged = { npc in
                withAnimation(.easeOut(duration: 0.15)) {
                    nearbyNPC = npc
                }
            }
            scene.onTapNPC = { npc in
                triggerHaptic(.light)
                withAnimation(.easeOut(duration: 0.15)) {
                    activeModalNPC = npc
                }
            }
        }
    }

    private func syncSceneProfile() {
        scene.configure(
            name: session.displayName,
            hair: session.hair,
            outfit: session.outfit,
            speedStat: session.totalSpeed
        )
    }

    private func formatNumber(_ value: Int) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .decimal
        formatter.groupingSeparator = "."
        return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
    }

    private func triggerHaptic(_ style: UIImpactFeedbackGenerator.FeedbackStyle) {
        UIImpactFeedbackGenerator(style: style).impactOccurred()
    }
}

// MARK: - NPC Modal View (Quân nhu / Tình báo / Đội trưởng / Chỉ huy)
struct NPCModalView: View {
    let npc: LobbyNPC
    @ObservedObject var session: GameSession
    let onProfileUpdated: () -> Void
    let onClose: () -> Void

    var body: some View {
        VStack(spacing: 10) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(npc.name.uppercased())
                        .font(.system(size: 16, weight: .black, design: .rounded))
                        .foregroundColor(.white)
                    Text(npc.subtitle)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(Color.white.opacity(0.85))
                }
                Spacer()
                Button(action: onClose) {
                    ArmyGoldIconButton(systemName: "xmark", size: 30)
                }
            }

            Divider().background(Color.white.opacity(0.35))

            switch npc {
            case .quanNhu:
                VStack(spacing: 8) {
                    Text("Đổi nhanh ngoại hình & trang bị ngay tại sảnh:")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(Color(red: 0.04, green: 0.14, blue: 0.25))
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 8) {
                        ArmyGoldButton(title: session.hair.title, height: 34, fontSize: 13) {
                            session.cycleHair()
                            onProfileUpdated()
                        }
                        ArmyGoldButton(title: session.outfit.title, height: 34, fontSize: 13) {
                            session.cycleOutfit()
                            onProfileUpdated()
                        }
                        ArmyGoldButton(title: session.weapon.title, height: 34, fontSize: 13) {
                            session.cycleWeapon()
                            onProfileUpdated()
                        }
                    }

                    Text(session.weapon.summary)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundColor(.white.opacity(0.95))
                        .frame(maxWidth: .infinity, alignment: .leading)
                }

            case .tinhBao:
                VStack(spacing: 8) {
                    Text("Đặc nhiệm: \(session.displayName)  •  Số đạn: \(session.weapon.bulletCount)")
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(.white)
                        .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 8) {
                        StatCellView(iconIndex: 0, value: session.totalHP)
                        StatCellView(iconIndex: 1, value: session.totalArmor)
                        StatCellView(iconIndex: 2, value: session.totalDamage)
                    }
                    HStack(spacing: 8) {
                        StatCellView(iconIndex: 3, value: session.totalLuck)
                        StatCellView(iconIndex: 4, value: session.totalTeam)
                        StatCellView(iconIndex: 5, value: session.totalSpeed)
                    }
                }

            case .doiTruong:
                VStack(alignment: .leading, spacing: 6) {
                    infoRow(label: "Biệt đội hiện tại", value: "Tân thủ Army3.Vn")
                    infoRow(label: "Quân hàm", value: "Binh nhì (Cấp 1)")
                    infoRow(label: "Trạng thái", value: "Sẵn sàng lập tổ đội")
                }

            case .chiHuy:
                VStack(alignment: .leading, spacing: 6) {
                    infoRow(label: "Bản đồ 1", value: "Băng Đảo (Chuẩn bị mở)")
                    infoRow(label: "Bản đồ 2", value: "Biển Xanh (Chuẩn bị mở)")
                    infoRow(label: "Bản đồ 3", value: "Núi Lửa (Chuẩn bị mở)")
                }
            }
        }
        .padding(14)
        .frame(width: 370)
        .background(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 0.13, green: 0.65, blue: 0.95),
                            Color(red: 0.08, green: 0.55, blue: 0.88)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Color(red: 0.04, green: 0.28, blue: 0.52), lineWidth: 3)
                )
                .shadow(color: .black.opacity(0.45), radius: 12, y: 6)
        )
    }

    private func infoRow(label: String, value: String) -> some View {
        HStack {
            Text(label)
                .font(.system(size: 12, weight: .bold))
                .foregroundColor(Color(red: 0.04, green: 0.15, blue: 0.28))
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .heavy))
                .foregroundColor(.white)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(RoundedRectangle(cornerRadius: 7).fill(Color.black.opacity(0.16)))
    }
}

// MARK: - Authentic HUD Components
enum CornerTabPosition { case topLeft, topRight }

struct CornerBlueTab<Content: View>: View {
    let position: CornerTabPosition
    let content: () -> Content

    var body: some View {
        content()
            .padding(.horizontal, 12)
            .padding(.vertical, 7)
            .background(
                ZStack {
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [
                                    Color(red: 0.16, green: 0.66, blue: 0.96),
                                    Color(red: 0.07, green: 0.49, blue: 0.85)
                                ],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Color(red: 0.03, green: 0.22, blue: 0.44), lineWidth: 2.5)
                        )
                }
            )
            .padding(.top, 4)
            .padding(position == .topLeft ? .leading : .trailing, 8)
    }
}

struct SmallOrangeIconBadge: View {
    let systemName: String
    let flipX: Bool

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 6, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [
                            Color(red: 1.00, green: 0.80, blue: 0.22),
                            Color(red: 0.94, green: 0.58, blue: 0.06)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 6, style: .continuous)
                        .stroke(Color(red: 0.34, green: 0.16, blue: 0.02), lineWidth: 2)
                )
                .frame(width: 32, height: 24)

            Image(systemName: systemName)
                .font(.system(size: 13, weight: .black))
                .foregroundColor(Color(red: 0.22, green: 0.10, blue: 0.01))
                .scaleEffect(x: flipX ? -1 : 1, y: 1)
        }
    }
}

struct UnevenBlueCornerBackground: View {
    let topRightRadius: CGFloat
    let topLeftRadius: CGFloat

    var body: some View {
        RoundedRectangle(cornerRadius: max(topRightRadius, topLeftRadius), style: .continuous)
            .fill(
                LinearGradient(
                    colors: [
                        Color(red: 0.16, green: 0.66, blue: 0.96),
                        Color(red: 0.06, green: 0.48, blue: 0.84)
                    ],
                    startPoint: .top,
                    endPoint: .bottom
                )
            )
            .overlay(
                RoundedRectangle(cornerRadius: max(topRightRadius, topLeftRadius), style: .continuous)
                    .stroke(Color(red: 0.03, green: 0.22, blue: 0.44), lineWidth: 2.8)
            )
            .padding(.bottom, -14)
            .padding(topRightRadius > 0 ? .leading : .trailing, -14)
    }
}

struct HoldArrowPadButton: View {
    let isRight: Bool
    @Binding var isPressed: Bool
    let onChange: (Bool) -> Void

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 10, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: isPressed
                            ? [Color(red: 0.92, green: 0.58, blue: 0.04), Color(red: 0.82, green: 0.44, blue: 0.02)]
                            : [Color(red: 1.00, green: 0.82, blue: 0.22), Color(red: 0.95, green: 0.60, blue: 0.06)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color(red: 0.34, green: 0.16, blue: 0.02), lineWidth: 2.6)
                )
                .frame(width: 48, height: 46)

            Image(systemName: isRight ? "arrowtriangle.right.fill" : "arrowtriangle.left.fill")
                .font(.system(size: 20, weight: .black))
                .foregroundColor(Color(red: 0.28, green: 0.13, blue: 0.01))
        }
        .scaleEffect(isPressed ? 0.93 : 1.0)
        .gesture(
            DragGesture(minimumDistance: 0)
                .onChanged { _ in
                    if !isPressed {
                        isPressed = true
                        onChange(true)
                    }
                }
                .onEnded { _ in
                    if isPressed {
                        isPressed = false
                        onChange(false)
                    }
                }
        )
    }
}

struct OutlinedGoldText: View {
    let text: String
    let size: CGFloat

    var body: some View {
        ZStack {
            Text(text)
                .font(.system(size: size, weight: .black, design: .rounded))
                .foregroundColor(Color.black.opacity(0.85))
                .offset(x: 1, y: 1)
            Text(text)
                .font(.system(size: size, weight: .black, design: .rounded))
                .foregroundColor(Color.black.opacity(0.85))
                .offset(x: -1, y: -1)
            Text(text)
                .font(.system(size: size, weight: .black, design: .rounded))
                .foregroundColor(Color(red: 1.0, green: 0.90, blue: 0.22))
        }
    }
}
