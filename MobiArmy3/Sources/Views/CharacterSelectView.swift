import SwiftUI

struct CharacterSelectView: View {
    @ObservedObject var viewModel: CharacterSelectViewModel
    @FocusState private var isNameFocused: Bool

    var body: some View {
        GeometryReader { geo in
            let safeH = geo.size.height
            let panelWidth = min(max(geo.size.width * 0.43, 310), 374)
            let panelHeight = min(max(safeH * 0.72, 248), 292)

            ZStack {
                ArcticBackgroundView()

                Color.clear
                    .contentShape(Rectangle())
                    .onTapGesture {
                        isNameFocused = false
                    }

                // Top bar: Authentic Back Button + Sound Toggle
                VStack {
                    HStack {
                        ArmyBackButton {
                            isNameFocused = false
                            viewModel.goBackToTitle()
                        }
                        Spacer()
                        Button {
                            viewModel.isMuted.toggle()
                        } label: {
                            Image(systemName: viewModel.isMuted ? "speaker.slash.fill" : "speaker.wave.2.fill")
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(Color(hex: 0x421B05))
                                .frame(width: 36, height: 31)
                        }
                        .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 8))
                    }
                    .padding(.horizontal, 16)
                    .padding(.top, 10)
                    Spacer()
                }

                // Centered Mobi Army 3 Sky-Blue Panel + Bottom Start Button
                VStack(spacing: 8) {
                    mainBluePanel(width: panelWidth, height: panelHeight)

                    Button {
                        isNameFocused = false
                        viewModel.confirmCharacter()
                    } label: {
                        Text("Bắt đầu")
                            .frame(width: 146, height: 37)
                    }
                    .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 12, fontSize: 16))
                }
                .offset(y: 4)

                if let errorMsg = viewModel.validationError {
                    VStack {
                        Spacer()
                        Text(errorMsg)
                            .font(.system(size: 13, weight: .bold, design: .rounded))
                            .foregroundColor(.white)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 8)
                            .background(
                                Capsule()
                                    .fill(Color(hex: 0xB8202C).opacity(0.94))
                                    .overlay(Capsule().stroke(Color.white.opacity(0.35), lineWidth: 1))
                            )
                            .padding(.bottom, 12)
                    }
                    .transition(.opacity)
                }
            }
        }
    }

    private func mainBluePanel(width: CGFloat, height: CGFloat) -> some View {
        ZStack {
            // Authentic Sky-Blue Rounded Panel (#04A2FB)
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .fill(
                    LinearGradient(
                        colors: [Color(hex: 0x06A8FF), Color(hex: 0x04A2FB), Color(hex: 0x0397EB)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color(hex: 0x52D2FF).opacity(0.50), lineWidth: 1.4)
                        .padding(1.5)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .stroke(Color(hex: 0x065391), lineWidth: 2.3)
                )
                .shadow(color: Color(hex: 0x051E40).opacity(0.42), radius: 8, x: 0, y: 4)

            VStack(spacing: 10) {
                // 1. Dark Navy Player Name Input Capsule (#00335B)
                HStack(spacing: 6) {
                    TextField("Nhập tên...", text: $viewModel.playerName)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .accentColor(Color(hex: 0xFFD95C))
                        .disableAutocorrection(true)
                        .textInputAutocapitalization(.never)
                        .focused($isNameFocused)
                        .onChange(of: viewModel.playerName) { newValue in
                            if newValue.count > 16 {
                                viewModel.playerName = String(newValue.prefix(16))
                            }
                            if viewModel.validationError != nil {
                                viewModel.validationError = nil
                            }
                        }

                    if isNameFocused && !viewModel.playerName.isEmpty {
                        Button {
                            viewModel.playerName = ""
                        } label: {
                            Image(systemName: "xmark.circle.fill")
                                .font(.system(size: 14))
                                .foregroundColor(Color.white.opacity(0.55))
                        }
                    }
                }
                .padding(.horizontal, 14)
                .frame(height: 34)
                .background(
                    Capsule(style: .continuous)
                        .fill(Color(hex: 0x00335B))
                        .overlay(
                            Capsule(style: .continuous)
                                .stroke(
                                    isNameFocused ? Color(hex: 0xFFD95C) : Color(hex: 0x3D84B0).opacity(0.65),
                                    lineWidth: isNameFocused ? 1.8 : 1.4
                                )
                        )
                )
                .padding(.horizontal, 20)
                .padding(.top, 12)

                // 2. Middle Split: Compact Balanced Character (Left) + 3 Two-Way Golden Buttons (Right)
                HStack(alignment: .bottom, spacing: 8) {
                    ZStack {
                        PixelCharacterView(
                            hairColor: viewModel.hairColor,
                            outfit: viewModel.outfit,
                            weapon: viewModel.weapon,
                            bounceTrigger: viewModel.bounceTrigger,
                            isFiringPreview: viewModel.isFiringPreview
                        )
                        // Compact authentic Army 3 scale — leaves clean sky-blue space above head
                        .frame(width: 84, height: 87)
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 2)
                    .contentShape(Rectangle())
                    .onTapGesture {
                        viewModel.triggerCharacterPop()
                        viewModel.triggerFirePreview()
                        SoundFXManager.shared.playClick()
                    }

                    VStack(spacing: 7) {
                        ArmySelectorPillButton(
                            title: viewModel.hairColor.rawValue,
                            onPrevious: {
                                isNameFocused = false
                                viewModel.cycleHairColor(step: -1)
                            },
                            onNext: {
                                isNameFocused = false
                                viewModel.cycleHairColor(step: 1)
                            }
                        )

                        ArmySelectorPillButton(
                            title: viewModel.outfit.rawValue,
                            onPrevious: {
                                isNameFocused = false
                                viewModel.cycleOutfit(step: -1)
                            },
                            onNext: {
                                isNameFocused = false
                                viewModel.cycleOutfit(step: 1)
                            }
                        )

                        ArmySelectorPillButton(
                            title: viewModel.weapon.rawValue,
                            onPrevious: {
                                isNameFocused = false
                                viewModel.cycleWeapon(step: -1)
                            },
                            onNext: {
                                isNameFocused = false
                                viewModel.cycleWeapon(step: 1)
                            }
                        )
                    }
                    .frame(width: width * 0.47)
                }
                .padding(.horizontal, 16)

                // 3. Bottom 2x3 Authentic HD RPG Stat Icons Grid
                let stats = viewModel.totalStats
                VStack(spacing: 7) {
                    HStack(spacing: 8) {
                        StatBadgeItem(kind: .hp, value: stats.hp)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        StatBadgeItem(kind: .armor, value: stats.armor)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        StatBadgeItem(kind: .attack, value: stats.attack)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    HStack(spacing: 8) {
                        StatBadgeItem(kind: .luck, value: stats.luck)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        StatBadgeItem(kind: .team, value: stats.team)
                            .frame(maxWidth: .infinity, alignment: .leading)
                        StatBadgeItem(kind: .speed, value: stats.speed)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 12)
            }
        }
        .frame(width: width, height: height)
    }
}
