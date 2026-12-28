import SwiftUI

struct ModPanelView: View {
    @EnvironmentObject var state: GameState

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture {
                    withAnimation(.easeOut(duration: 0.18)) {
                        state.showModPanel = false
                    }
                }

            VStack(spacing: 10) {
                // Header
                HStack {
                    HStack(spacing: 6) {
                        Circle().fill(ZeroTheme.green).frame(width: 8, height: 8)
                        Text("ZERO MOD · 17-FRAME INSPECTOR")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.cyan)
                    }
                    Spacer()
                    Button {
                        withAnimation(.easeOut(duration: 0.18)) {
                            state.showModPanel = false
                        }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.white.opacity(0.75))
                    }
                    .buttonStyle(.plain)
                }

                Divider().background(Color.white.opacity(0.12))

                ScrollView(showsIndicators: false) {
                    VStack(alignment: .leading, spacing: 10) {
                        // Scale Slider
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Tỉ lệ nhân vật")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.85))
                                Spacer()
                                Text(String(format: "%.2fx", state.spriteScale))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.amber)
                            }
                            Slider(value: $state.spriteScale, in: 0.65...1.45, step: 0.05)
                                .tint(ZeroTheme.cyan)
                        }

                        // Brightness Slider
                        VStack(alignment: .leading, spacing: 3) {
                            HStack {
                                Text("Độ sáng sprite")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.white.opacity(0.85))
                                Spacer()
                                Text(String(format: "+%.0f%%", state.brightnessBoost * 100))
                                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.green)
                            }
                            Slider(value: $state.brightnessBoost, in: 0.0...0.25, step: 0.01)
                                .tint(ZeroTheme.green)
                        }

                        // 17-Frame Stepper Lock
                        VStack(alignment: .leading, spacing: 6) {
                            Toggle(isOn: $state.manualFrameLock) {
                                Text("Khóa soi từng frame (0..16)")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(.white)
                            }
                            .toggleStyle(SwitchToggleStyle(tint: ZeroTheme.cyan))

                            if state.manualFrameLock {
                                HStack(spacing: 8) {
                                    Button {
                                        state.lockedFrameIndex = (state.lockedFrameIndex + 16) % 17
                                    } label: {
                                        Image(systemName: "chevron.left")
                                            .frame(width: 30, height: 26)
                                            .background(ZeroTheme.bgInput)
                                            .cornerRadius(6)
                                    }
                                    .buttonStyle(.plain)

                                    Text(GameState.frameCaption(state.lockedFrameIndex))
                                        .font(.system(size: 11, weight: .bold, design: .monospaced))
                                        .foregroundColor(ZeroTheme.amber)
                                        .frame(maxWidth: .infinity)

                                    Button {
                                        state.lockedFrameIndex = (state.lockedFrameIndex + 1) % 17
                                    } label: {
                                        Image(systemName: "chevron.right")
                                            .frame(width: 30, height: 26)
                                            .background(ZeroTheme.bgInput)
                                            .cornerRadius(6)
                                    }
                                    .buttonStyle(.plain)
                                }
                                .foregroundColor(.white)
                            }
                        }

                        // Quick Skin Picker
                        VStack(alignment: .leading, spacing: 6) {
                            Text("Đổi nhanh bộ trang bị")
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(.white.opacity(0.8))

                            LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 6) {
                                ForEach(state.outfitOptions) { opt in
                                    let isSel = state.selectedOutfitIndex == opt.id
                                    Button {
                                        state.selectedOutfitIndex = opt.id
                                    } label: {
                                        Text(opt.name)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(isSel ? ZeroTheme.bgOuter : .white)
                                            .frame(maxWidth: .infinity)
                                            .padding(.vertical, 6)
                                            .background(isSel ? ZeroTheme.cyan : ZeroTheme.bgInput)
                                            .cornerRadius(7)
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                        }
                    }
                }
            }
            .padding(14)
            .frame(width: 320, height: 285)
            .background(ZeroTheme.bgCard)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(ZeroTheme.cyan.opacity(0.35), lineWidth: 1)
            )
            .shadow(color: .black.opacity(0.6), radius: 14)
        }
    }
}
