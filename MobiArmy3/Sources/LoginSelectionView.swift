import SwiftUI

struct LoginSelectionView: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        GeometryReader { geo in
            let w = geo.size.width
            let h = geo.size.height
            let cardW = min(max(w * 0.40, 290), 360)
            let cardH = min(max(h * 0.72, 240), 305)

            ZStack {
                // Bright Khu Cong Nghe Background
                Image("login_bg")
                    .resizable()
                    .scaledToFill()
                    .frame(width: w, height: h)
                    .clipped()
                    .brightness(0.03)
                    .saturation(1.06)

                SnowOverlayView()

                // Left location badge
                VStack {
                    Spacer()
                    HStack {
                        Text("Khu công nghệ")
                            .font(.system(size: 16, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .shadow(color: Color.black.opacity(0.65), radius: 3, x: 0, y: 1)
                            .padding(.leading, 18)
                        Spacer()
                    }
                    Spacer()
                }

                // Top HUD Bar
                VStack {
                    HStack(alignment: .top) {
                        GoldIconBadgeButton(systemName: "arrow.left") {
                            state.loginFacingRight.toggle()
                        }

                        Spacer()

                        VStack(spacing: 1) {
                            Text(state.fpsText)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.95))
                            Text("mobiarmy3.me")
                                .font(.system(size: 10, weight: .medium, design: .monospaced))
                                .foregroundColor(.white.opacity(0.80))
                        }
                        .shadow(color: .black.opacity(0.6), radius: 2, x: 0, y: 1)

                        Spacer()

                        GoldIconBadgeButton(systemName: "slider.horizontal.3", label: "MOD") {
                            withAnimation(.easeOut(duration: 0.2)) {
                                state.showModPanel.toggle()
                            }
                        }
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)

                    Spacer()
                }

                // Center Golden Character Selection Card
                VStack(spacing: 0) {
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .fill(
                                LinearGradient(
                                    colors: [Color(hex: 0xFFE37E), Color(hex: 0xF5B946), Color(hex: 0xE89F2F)],
                                    startPoint: .top,
                                    endPoint: .bottom
                                )
                            )
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .stroke(ZeroTheme.goldBorder, lineWidth: 2.5)
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.white.opacity(0.45), lineWidth: 1)
                            .padding(2)

                        VStack(spacing: 8) {
                            // Name Input
                            ZStack(alignment: .leading) {
                                RoundedRectangle(cornerRadius: 9, style: .continuous)
                                    .fill(Color(hex: 0xF2CA66))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 9, style: .continuous)
                                            .stroke(ZeroTheme.goldBorder.opacity(0.45), lineWidth: 1.2)
                                    )
                                if state.playerName.isEmpty {
                                    Text("Tên nhân vật")
                                        .font(.system(size: 14, weight: .semibold, design: .rounded))
                                        .foregroundColor(ZeroTheme.goldText.opacity(0.55))
                                        .padding(.horizontal, 10)
                                }
                                TextField("", text: $state.playerName)
                                    .font(.system(size: 14, weight: .bold, design: .rounded))
                                    .foregroundColor(ZeroTheme.goldText)
                                    .padding(.horizontal, 10)
                            }
                            .frame(height: 30)

                            // Character Preview + 3 Selector Buttons
                            HStack(spacing: 10) {
                                // Left: Bullet count + Animated 17-frame Chibi
                                VStack(spacing: 2) {
                                    Text("Số đạn: \(state.currentWeapon.bulletCount)")
                                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                                        .foregroundColor(ZeroTheme.goldText)

                                    ZStack {
                                        Ellipse()
                                            .fill(Color.black.opacity(0.22))
                                            .frame(width: 44, height: 10)
                                            .offset(y: 34)

                                        ArmySpriteView(
                                            pack: state.currentOutfit.pack,
                                            frameIndex: state.displayedLoginFrame,
                                            facingRight: state.loginFacingRight,
                                            size: CGFloat(86.0 * state.spriteScale),
                                            hueDegrees: state.effectiveHueDegrees,
                                            saturation: state.effectiveSaturation,
                                            brightness: state.brightnessBoost
                                        )
                                    }
                                    .frame(width: 112, height: 92)
                                    .contentShape(Rectangle())
                                    .onTapGesture {
                                        state.cyclePreviewMode(delta: 1)
                                    }

                                    Text(state.loginPreviewMode.rawValue)
                                        .font(.system(size: 9, weight: .bold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.goldText.opacity(0.75))
                                }
                                .frame(width: 118)

                                // Right: Hair / Outfit / Weapon Buttons
                                VStack(spacing: 6) {
                                    Gold3DButton(title: state.currentHair.name, height: 32, fontSize: 13) {
                                        state.cycleHair()
                                    }
                                    Gold3DButton(title: state.currentOutfit.name, height: 32, fontSize: 13) {
                                        state.cycleOutfit()
                                    }
                                    Gold3DButton(title: state.currentWeapon.name, height: 32, fontSize: 13) {
                                        state.cycleWeapon()
                                    }
                                }
                            }

                            // 6 Stat Icons Grid (2 rows x 3 cols)
                            VStack(spacing: 5) {
                                HStack(spacing: 8) {
                                    statCell(icon: "heart.fill", iconColor: Color(hex: 0xE83845), value: "\(state.currentOutfit.bonusHP)")
                                    statCell(icon: "shield.fill", iconColor: Color(hex: 0xD98218), value: "\(state.currentOutfit.bonusArmor)")
                                    statCell(icon: "scope", iconColor: Color(hex: 0xB85C00), value: "\(state.currentWeapon.attack)")
                                }
                                HStack(spacing: 8) {
                                    statCell(icon: "star.fill", iconColor: Color(hex: 0xE5A00D), value: "1")
                                    statCell(icon: "person.2.fill", iconColor: Color(hex: 0x7A49D9), value: "40")
                                    statCell(icon: "hourglass", iconColor: Color(hex: 0x9E3BD9), value: "\(state.currentWeapon.reloadTime)")
                                }
                            }
                            .padding(.top, 2)
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                    }
                    .frame(width: cardW, height: cardH)
                    .shadow(color: Color.black.opacity(0.38), radius: 8, x: 0, y: 4)

                    // Start Button overlapping bottom edge slightly like original UI
                    Gold3DButton(title: "Bắt đầu", height: 36, fontSize: 15, isPrimary: true) {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            state.screen = .arena
                        }
                    }
                    .frame(width: 138)
                    .offset(y: -14)
                }
                .offset(y: 10)

                // Bottom-Left Arrows & Bottom-Right Action Orb
                VStack {
                    Spacer()
                    HStack {
                        HStack(spacing: 10) {
                            GoldIconBadgeButton(systemName: "arrowtriangle.left.fill", size: 40) {
                                state.cyclePreviewMode(delta: -1)
                            }
                            GoldIconBadgeButton(systemName: "arrowtriangle.right.fill", size: 40) {
                                state.cyclePreviewMode(delta: 1)
                            }
                        }

                        Spacer()

                        Button {
                            state.triggerQuickActionPreview()
                        } label: {
                            ZStack {
                                Circle()
                                    .fill(
                                        LinearGradient(
                                            colors: [Color(hex: 0xFFEA7A), Color(hex: 0xEFA01E)],
                                            startPoint: .top,
                                            endPoint: .bottom
                                        )
                                    )
                                Circle()
                                    .stroke(ZeroTheme.goldBorder, lineWidth: 2.5)
                                Image(systemName: "flame.fill")
                                    .font(.system(size: 18, weight: .bold))
                                    .foregroundColor(ZeroTheme.goldText)
                            }
                            .frame(width: 46, height: 46)
                            .shadow(color: Color.black.opacity(0.35), radius: 3, x: 0, y: 2)
                        }
                        .buttonStyle(.plain)
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 12)
                }
            }
            .frame(width: w, height: h)
        }
        .ignoresSafeArea()
    }

    private func statCell(icon: String, iconColor: Color, value: String) -> some View {
        HStack(spacing: 5) {
            ZStack {
                RoundedRectangle(cornerRadius: 6, style: .continuous)
                    .fill(Color.white.opacity(0.65))
                    .frame(width: 24, height: 24)
                Image(systemName: icon)
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(iconColor)
            }
            Text(value)
                .font(.system(size: 13, weight: .heavy, design: .rounded))
                .foregroundColor(ZeroTheme.goldText)
                .frame(minWidth: 28, alignment: .leading)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
