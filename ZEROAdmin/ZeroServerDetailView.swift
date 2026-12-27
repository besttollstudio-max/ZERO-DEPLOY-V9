import SwiftUI

struct ZeroServerDetailView: View {
    @ObservedObject var store: ZeroAdminStore
    @State private var showClearConfirm: Bool = false

    var body: some View {
        let palette = store.palette
        let theme = store.currentTheme

        VStack(spacing: 0) {
            HStack(spacing: 12) {
                HStack(spacing: 6) {
                    Image(systemName: "server.rack")
                        .font(.system(size: 11.5, weight: .bold))
                        .foregroundColor(palette.primaryAccent)
                    Text("CHI TIẾT SERVER & VAULT")
                        .font(.system(size: 11, weight: .heavy, design: .monospaced))
                        .tracking(0.6)
                        .foregroundColor(palette.primaryAccent)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer()

                Button {
                    ZeroHaptics.light()
                    store.isDeleteLocked.toggle()
                    store.showToast(store.isDeleteLocked ? "Đã khóa nút xóa Keychain" : "Đã mở khóa nút xóa Keychain")
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: store.isDeleteLocked ? "key" : "key.fill")
                            .font(.system(size: 11, weight: .medium))
                        Text(store.isDeleteLocked ? "Khóa" : "Mở khóa")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(store.isDeleteLocked ? ZeroTheme.textMuted : ZeroTheme.hazardYellow)
                    .contentShape(Rectangle())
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
                            .font(.system(size: 10, weight: .semibold))
                        Text("Gọn")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.textSecondary)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 12)

            Rectangle()
                .fill(palette.primaryAccent.opacity(0.25))
                .frame(height: 1)

            VStack(spacing: 10) {
                detailRow(
                    label: "Máy chủ",
                    value: store.displayServerHost,
                    isMuted: !store.isConfigured,
                    accent: palette.primaryAccent
                )
                detailRow(
                    label: "Cơ sở dữ liệu",
                    value: store.databaseName ?? "—",
                    isMuted: store.databaseName == nil,
                    accent: palette.primaryAccent
                )
                detailRow(
                    label: "Uptime",
                    value: store.uptimeText ?? "—",
                    isMuted: store.uptimeText == nil,
                    accent: palette.primaryAccent
                )
                detailRow(
                    label: "Core Status",
                    value: store.powerPhase.menuTitle,
                    isMuted: false,
                    accent: store.statusColor
                )
                detailRow(
                    label: "HUD Theme",
                    value: "\(theme.label) ENGINE · \(store.appVersion)",
                    isMuted: false,
                    accent: palette.secondaryAccent
                )
                detailRow(
                    label: "Mã thiết bị",
                    value: store.deviceID,
                    isMuted: false,
                    accent: ZeroTheme.textPrimary
                )
            }
            .padding(.horizontal, 14)
            .padding(.top, 14)
            .padding(.bottom, 16)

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
                        .font(.system(size: 12, weight: .semibold))
                    Text("Đăng xuất & Xóa khóa Keychain")
                        .font(.system(size: 11.8, weight: .bold, design: .monospaced))
                }
                .foregroundColor(store.isDeleteLocked ? ZeroTheme.red.opacity(0.75) : ZeroTheme.red)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(ZeroTheme.badgeRedBg.opacity(store.isDeleteLocked ? 0.72 : 1.0))
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            ZeroTheme.borderRed.opacity(store.isDeleteLocked ? 0.65 : 0.95),
                            lineWidth: 1.1
                        )
                )
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 14)

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(palette.cardTintBackground)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            ZStack {
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .strokeBorder(palette.activeBorder.opacity(0.78), lineWidth: 1.15)
                ZeroHUDCornerBrackets(
                    color: palette.bracketColor,
                    secondaryColor: palette.secondaryBracketColor,
                    length: theme.cornerBracketLength,
                    lineWidth: theme.cornerBracketWidth,
                    inset: 5
                )
            }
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
                .font(.system(size: 11.5, weight: .regular, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
                .lineLimit(1)

            Spacer(minLength: 8)

            Text(value)
                .font(.system(size: 11.5, weight: .semibold, design: .monospaced))
                .foregroundColor(isMuted ? ZeroTheme.textMuted : accent)
                .lineLimit(1)
                .truncationMode(.middle)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 7)
        .background(ZeroTheme.bgRow)
        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 8, style: .continuous)
                .strokeBorder(ZeroTheme.borderRow.opacity(0.85), lineWidth: 0.8)
        )
    }
}
