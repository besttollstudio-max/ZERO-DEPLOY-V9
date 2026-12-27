import SwiftUI

struct TitleSplashView: View {
    @ObservedObject var viewModel: CharacterSelectViewModel

    var body: some View {
        ZStack {
            ArcticBackgroundView()

            VStack(spacing: 18) {
                VStack(spacing: 5) {
                    Text("MOBI ARMY 3")
                        .font(.system(size: 40, weight: .black, design: .rounded))
                        .foregroundColor(Color(hex: 0xFFE054))
                        .shadow(color: Color(hex: 0x4A1F05), radius: 0, x: 0, y: 3)
                        .shadow(color: Color.black.opacity(0.45), radius: 6, x: 0, y: 4)

                    Text("PHÁO BINH BẮN TỌA ĐỘ • BẢN HD iOS")
                        .font(.system(size: 12, weight: .heavy, design: .rounded))
                        .foregroundColor(.white)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 5)
                        .background(Capsule().fill(Color(hex: 0x00335B).opacity(0.88)))
                }

                Button {
                    viewModel.openCharacterSelect()
                } label: {
                    Text("Chọn Nhân Vật")
                        .frame(width: 210, height: 42)
                }
                .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 12, fontSize: 16))
            }
        }
    }
}

struct LobbyReadyView: View {
    @ObservedObject var viewModel: CharacterSelectViewModel

    var body: some View {
        ZStack {
            ArcticBackgroundView()

            VStack {
                HStack {
                    ArmyBackButton {
                        viewModel.openCharacterSelect()
                    }
                    Spacer()
                }
                .padding(.horizontal, 16)
                .padding(.top, 10)
                Spacer()
            }

            VStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 15, style: .continuous)
                        .fill(
                            LinearGradient(
                                colors: [Color(hex: 0x05A6FA), Color(hex: 0x03A1F8), Color(hex: 0x0398EB)],
                                startPoint: .top,
                                endPoint: .bottom
                            )
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 15, style: .continuous)
                                .stroke(Color(hex: 0x065391), lineWidth: 2.3)
                        )
                        .shadow(color: Color(hex: 0x051E40).opacity(0.42), radius: 8, x: 0, y: 4)

                    HStack(spacing: 16) {
                        VStack(spacing: 6) {
                            PixelCharacterView(
                                hairColor: viewModel.hairColor,
                                outfit: viewModel.outfit,
                                weapon: viewModel.weapon,
                                bounceTrigger: viewModel.bounceTrigger,
                                isFiringPreview: viewModel.isFiringPreview
                            )
                            .frame(width: 108, height: 94)
                            .onTapGesture {
                                viewModel.triggerCharacterPop()
                                viewModel.triggerFirePreview()
                                SoundFXManager.shared.playClick()
                            }

                            Text(viewModel.playerName)
                                .font(.system(size: 14, weight: .heavy, design: .rounded))
                                .foregroundColor(.white)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 4)
                                .background(Capsule().fill(Color(hex: 0x00335B)))
                        }

                        VStack(alignment: .leading, spacing: 6) {
                            Text("ĐÃ SẴN SÀNG RA TRẬN")
                                .font(.system(size: 13.5, weight: .black, design: .rounded))
                                .foregroundColor(Color(hex: 0xFFF2A6))
                                .shadow(color: Color(hex: 0x00335B), radius: 0, x: 0, y: 1)

                            Text("Bộ đồ: \(viewModel.outfit.rawValue) • Vũ khí: \(viewModel.weapon.rawValue)")
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(hex: 0x042645))

                            Text(viewModel.outfit.descriptionText)
                                .font(.system(size: 11.5, weight: .semibold, design: .rounded))
                                .foregroundColor(Color.white.opacity(0.95))
                                .fixedSize(horizontal: false, vertical: true)

                            let s = viewModel.totalStats
                            Text("HP: \(s.hp)  |  Giáp: \(s.armor)  |  Công: \(s.attack)")
                                .font(.system(size: 12.5, weight: .heavy, design: .rounded))
                                .foregroundColor(Color(hex: 0x062038))
                                .padding(.top, 2)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .padding(16)
                }
                .frame(width: 405, height: 188)

                HStack(spacing: 12) {
                    Button {
                        viewModel.openCharacterSelect()
                    } label: {
                        Text("Đổi đồ lại")
                            .frame(width: 136, height: 37)
                    }
                    .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 11, fontSize: 14.5))

                    Button {
                        viewModel.triggerFirePreview()
                        viewModel.triggerCharacterPop()
                        SoundFXManager.shared.playConfirm()
                    } label: {
                        Text("Bắn thử súng")
                            .frame(width: 148, height: 37)
                    }
                    .buttonStyle(ArmyGoldButtonStyle(cornerRadius: 11, fontSize: 14.5))
                }
            }
        }
    }
}
