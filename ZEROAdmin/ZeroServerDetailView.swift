import SwiftUI

struct ZeroServerDetailView: View {
    @ObservedObject var store: ZeroAdminStore
    @State private var showClearConfirm: Bool = false

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme
        let cut = theme.chamferSize

        ZStack {
            ZeroTacticalGlassBackdrop(
                accent: palette.primaryAccent,
                secondaryAccent: palette.secondaryAccent,
                showCircuit: theme == .quantum,
                radialOrigin: UnitPoint(x: 0.5, y: 0.25)
            )

            VStack(spacing: 0) {
                ZeroArmorHeaderBar(
                    icon: "server.rack",
                    title: "[05] CHI TIẾT SERVER & KEYCHAIN VAULT",
                    accent: palette.primaryAccent,
                    rightBadge: store.appVersion,
                    showHazardTicks: true,
                    tintOpacity: 0.22,
                    barHeight: 24
                )

                HStack(spacing: 12) {
                    Spacer()

                    Button {
                        ZeroHaptics.light()
                        store.isDeleteLocked.toggle()
                        store.showToast(store.isDeleteLocked ? "Đã khóa nút xóa Keychain" : "Đã mở khóa nút xóa Keychain")
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: store.isDeleteLocked ? "key" : "key.fill")
                                .font(.system(size: 11, weight: .bold))
                            Text(store.isDeleteLocked ? "Khóa" : "Mở khóa")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(store.isDeleteLocked ? ZeroTheme.textMuted : ZeroTheme.hazardYellow)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(ZeroTheme.bgRow)
                        .clipShape(ZeroChamferedShape(cut: 4))
                        .overlay(
                            ZeroChamferedShape(cut: 4)
                                .stroke((store.isDeleteLocked ? ZeroTheme.borderRow : ZeroTheme.hazardYellow).opacity(0.85), lineWidth: 0.9)
                        )
                    }
                    .buttonStyle(.plain)

                    Button {
                        ZeroHaptics.light()
                        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                            store.isDetailExpanded = false
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Image(systemName: "chevron.up")
                                .font(.system(size: 10, weight: .bold))
                            Text("Gọn")
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        }
                        .foregroundColor(palette.primaryAccent)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(ZeroTheme.bgRow)
                        .clipShape(ZeroChamferedShape(cut: 4))
                        .overlay(
                            ZeroChamferedShape(cut: 4)
                                .stroke(palette.primaryAccent.opacity(0.65), lineWidth: 0.9)
                        )
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 9)

                VStack(spacing: 8) {
                    detailRow(label: "MÁY CHỦ", value: store.displayServerHost, isMuted: !store.isConfigured, accent: palette.primaryAccent)
                    detailRow(label: "CƠ SỞ DỮ LIỆU", value: store.databaseName ?? "—", isMuted: store.databaseName == nil, accent: palette.primaryAccent)
                    detailRow(label: "UPTIME", value: store.uptimeText ?? "—", isMuted: store.uptimeText == nil, accent: palette.primaryAccent)
                    detailRow(label: "CORE STATUS", value: store.powerPhase.menuTitle, isMuted: false, accent: store.statusColor)
                    detailRow(label: "HUD ENGINE", value: "\(theme.label) · \(store.appVersion)", isMuted: false, accent: palette.secondaryAccent)
                    detailRow(label: "MÃ THIẾT BỊ", value: store.deviceID, isMuted: false, accent: ZeroTheme.textPrimary)
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 14)

                Button {
                    if store.isDeleteLocked {
                        ZeroHaptics.warning()
                        store.showToast("Bấm nút Khóa ở trên để mở khóa trước khi xóa")
                    } else {
                        ZeroHaptics.light()
                        showClearConfirm = true
                    }
                } label: {
                    HStack(spacing: 7) {
                        Image(systemName: "rectangle.portrait.and.arrow.right")
                            .font(.system(size: 12, weight: .bold))
                        Text("ĐĂNG XUẤT & XÓA KHÓA KEYCHAIN")
                            .font(.system(size: 11, weight: .heavy, design: .monospaced))
                    }
                    .foregroundColor(store.isDeleteLocked ? ZeroTheme.red.opacity(0.75) : ZeroTheme.neonRed)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(ZeroTheme.badgeRedBg.opacity(store.isDeleteLocked ? 0.72 : 1.0))
                    .clipShape(ZeroChamferedShape(cut: 6))
                    .overlay(
                        ZeroChamferedShape(cut: 6)
                            .stroke(ZeroTheme.red.opacity(store.isDeleteLocked ? 0.55 : 0.95), lineWidth: 1.15)
                    )
                }
                .buttonStyle(.plain)
                .padding(.horizontal, 12)

                Spacer(minLength: 0)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .clipShape(ZeroChamferedShape(cut: cut))
        .overlay(
            ZeroArmorRimOverlay(
                primary: palette.primaryAccent,
                secondary: palette.secondaryAccent,
                cut: cut,
                lineWidth: 1.4,
                showLeftPillar: false,
                glowStrength: 0.36,
                showCornerTicks: true
            )
        )
        .alert("Xóa toàn bộ khóa Keychain?", isPresented: $showClearConfirm) {
            Button("Hủy", role: .cancel) {}
            Button("Xóa sạch", role: .destructive) {
                store.clearKeychainVault()
            }
        } message: {
            Text("Thao tác này sẽ xóa URL máy chủ, Admin Key và HMAC Secret đang lưu cục bộ trên iPhone.")
        }
    }

    private func detailRow(label: String, value: String, isMuted: Bool, accent: Color) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Text(label)
                .font(.system(size: 9.8, weight: .bold, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 10.8, weight: .bold, design: .monospaced))
                .foregroundColor(isMuted ? ZeroTheme.textMuted : accent)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7.5)
        .background(Color.black.opacity(0.45))
        .clipShape(ZeroChamferedShape(cut: 4))
        .overlay(
            ZeroChamferedShape(cut: 4)
                .stroke(accent.opacity(isMuted ? 0.20 : 0.42), lineWidth: 0.8)
        )
    }
}
