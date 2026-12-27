import SwiftUI

/// Card 3 (Mục 2: BẬT/TẮT SERVER)
/// - Dải băng sọc vàng đen chạy viền trên/dưới
/// - Khung HUD trạng thái lõi (biểu tượng phóng xạ xoay + sóng nhịp tim ECG thật)
/// - 1 nút hành động đổi theo đúng bối cảnh (Kích hoạt đếm ngược / Hủy đếm ngược / Mở lại Server)
/// - Thanh trượt khóa an toàn Interlock Slider chống bấm nhầm
/// - Đếm ngược trước khi khóa (Grace Period: 1p, 2p, 5p, 10p, Bật ngay) + Dự kiến bảo trì + Tự mở lại
/// - 3 Mẫu khung thông báo VIP cho App khách + Sửa nội dung + Xem trước màn hình khóa khách
struct ZeroPowerControlView: View {
    @ObservedObject var store: ZeroAdminStore

    @State private var sliderHintPulse: Bool = false
    @State private var showEditNoticeSheet: Bool = false
    @State private var showClientPreviewSheet: Bool = false

    var body: some View {
        VStack(spacing: 0) {
            ZeroHazardStripeBar(
                height: 7,
                speed: store.powerPhase == .lockdown ? 36.0 : (store.powerPhase == .countdown ? 28.0 : 18.0)
            )

            // Header bar
            HStack(spacing: 8) {
                Image(systemName: "power")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundColor(headerAccentColor)
                    .shadow(color: headerAccentColor.opacity(0.65), radius: 5)

                Text("BẬT/TẮT SERVER")
                    .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                    .tracking(0.6)
                    .foregroundColor(ZeroTheme.textWhite)

                Spacer()

                Button {
                    store.returnToMenu()
                } label: {
                    HStack(spacing: 3) {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 9.5, weight: .bold))
                        Text("Menu")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.textSecondary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 6)
                    .background(ZeroTheme.bgRow)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 12)
            .padding(.vertical, 10)

            Rectangle()
                .fill(ZeroTheme.hairline)
                .frame(height: 1)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(spacing: 11) {
                    reactorStatusBox

                    tacticalActionBox

                    ZeroInterlockSlider(
                        phase: store.powerPhase,
                        gracePreset: store.selectedGracePreset,
                        highlight: sliderHintPulse
                    ) {
                        handleSliderCompleted()
                    }

                    gracePeriodSection

                    vipNoticeSection
                }
                .padding(.horizontal, 11)
                .padding(.vertical, 11)
            }

            ZeroHazardStripeBar(
                height: 7,
                speed: store.powerPhase == .lockdown ? 36.0 : (store.powerPhase == .countdown ? 28.0 : 18.0)
            )
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .background(ZeroTheme.bgInner)
        .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .strokeBorder(
                    store.powerPhase == .lockdown
                        ? ZeroTheme.borderRed
                        : (store.powerPhase == .countdown ? ZeroTheme.borderAmber : ZeroTheme.borderCard),
                    lineWidth: 1
                )
        )
        .sheet(isPresented: $showEditNoticeSheet) {
            ZeroEditNoticeSheet(store: store, template: store.selectedNoticeTemplate)
        }
        .sheet(isPresented: $showClientPreviewSheet) {
            ZeroClientMaintenancePreviewSheet(store: store)
        }
    }

    private var headerAccentColor: Color {
        switch store.powerPhase {
        case .online:    return ZeroTheme.green
        case .countdown: return ZeroTheme.amber
        case .lockdown:  return ZeroTheme.red
        }
    }

    // MARK: - 1. Khung HUD Trạng Thái Lõi (Ngàm góc + Phóng xạ + Sóng ECG)
    private var reactorStatusBox: some View {
        let phase = store.powerPhase
        let accent: Color = {
            switch phase {
            case .online:    return ZeroTheme.green
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.red
            }
        }()
        let bgFill: Color = {
            switch phase {
            case .online:    return Color(red: 13/255, green: 30/255, blue: 26/255)
            case .countdown: return Color(red: 36/255, green: 26/255, blue: 14/255)
            case .lockdown:  return Color(red: 38/255, green: 14/255, blue: 18/255)
            }
        }()
        let titleText: String = {
            switch phase {
            case .online:    return "HỆ THỐNG ĐANG CHẠY"
            case .countdown: return "ĐẾM NGƯỢC: \(ZeroClockFormat.mmss(store.graceRemainingSeconds))"
            case .lockdown:  return "HỆ THỐNG ĐANG BẢO TRÌ"
            }
        }()
        let subText: String = {
            switch phase {
            case .online:
                return "CORE ACTIVE · CỔNG API ĐANG MỞ"
            case .countdown:
                return "ARMED · SẮP KHÓA TOÀN BỘ APP KHÁCH"
            case .lockdown:
                let rem = store.selectedMaintenanceDuration == .indefinite
                    ? "VÔ THỜI HẠN"
                    : "CÒN \(ZeroClockFormat.hhmmss(store.maintenanceRemainingSeconds))"
                return "SEV-1 LOCKDOWN · \(rem)"
            }
        }()
        let microLeft: String = {
            switch phase {
            case .online:    return "POWER: 100%"
            case .countdown: return "GRACE: ARMED"
            case .lockdown:  return "POWER: 0% CUT"
            }
        }()
        let microRight: String = {
            switch phase {
            case .online:    return "CORE: LIVE"
            case .countdown: return "SYNC: PUSH"
            case .lockdown:  return "CLIENT: LOCKED"
            }
        }()

        return ZStack {
            // Nền kính tối
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .fill(bgFill)

            // Vạch sọc cảnh báo mảnh hai bên mép
            HStack {
                ZeroEdgeHazardTicks(color: accent.opacity(0.28), width: 6)
                    .padding(.vertical, 12)
                Spacer()
                ZeroEdgeHazardTicks(color: accent.opacity(0.28), width: 6)
                    .padding(.vertical, 12)
            }
            .padding(.horizontal, 4)

            // Thanh sáng nhấn giữa cạnh trên & cạnh dưới
            VStack {
                Capsule()
                    .fill(accent)
                    .frame(width: 96, height: 2.2)
                    .shadow(color: accent.opacity(0.8), radius: 4)
                Spacer()
                Capsule()
                    .fill(accent.opacity(0.85))
                    .frame(width: 72, height: 2.0)
            }
            .padding(.vertical, 1)

            // Ngàm góc HUD
            ZeroHUDCornerBrackets(color: accent.opacity(0.85), length: 10, lineWidth: 1.4, inset: 6)

            // Nội dung chính
            VStack(spacing: 4) {
                HStack {
                    Text(microLeft)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(accent.opacity(0.75))
                    Spacer()
                    Text(microRight)
                        .font(.system(size: 8.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(accent.opacity(0.75))
                }
                .padding(.horizontal, 14)

                HStack(spacing: 10) {
                    ZeroRadiationEmblemView(phase: phase, size: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(titleText)
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundColor(accent)
                            .lineLimit(1)
                            .minimumScaleFactor(0.82)
                            .monospacedDigit()

                        Text(subText)
                            .font(.system(size: 9.5, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.78)
                            .monospacedDigit()
                    }

                    Spacer(minLength: 4)

                    ZeroECGWaveformView(phase: phase)
                }
                .padding(.horizontal, 14)
                .padding(.bottom, 4)
            }
            .padding(.vertical, 8)
        }
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(accent.opacity(0.85), lineWidth: 1.3)
        )
        .shadow(color: accent.opacity(0.24), radius: 10)
    }

    // MARK: - 2. Nút Hành Động Đơn Đổi Theo Đúng Bối Cảnh
    private var tacticalActionBox: some View {
        let phase = store.powerPhase
        let isReopen = (phase == .lockdown)
        let isCountdown = (phase == .countdown)

        let accent: Color = isReopen ? ZeroTheme.green : (isCountdown ? ZeroTheme.amber : ZeroTheme.red)
        let bgFill: Color = isReopen
            ? Color(red: 14/255, green: 34/255, blue: 26/255)
            : (isCountdown ? Color(red: 40/255, green: 28/255, blue: 14/255) : Color(red: 42/255, green: 14/255, blue: 18/255))

        let mainTitle: String = {
            switch phase {
            case .online:
                return store.selectedGracePreset == .immediate
                    ? "TẮT KHẨN CẤP SERVER"
                    : "KÍCH HOẠT BẢO TRÌ SAU ĐẾM NGƯỢC"
            case .countdown:
                return "HỦY ĐẾM NGƯỢC · GIỮ SERVER CHẠY"
            case .lockdown:
                return "MỞ LẠI SERVER NGAY"
            }
        }()

        let line1: String = {
            switch phase {
            case .online:
                return store.selectedGracePreset == .immediate
                    ? "[ HỆ THỐNG ĐANG ONLINE · TRƯỢT ĐỂ NGẮT NGAY ]"
                    : "[ ĐẾM NGƯỢC \(store.selectedGracePreset.label.uppercased()) TRƯỚC KHI KHÓA APP KHÁCH ]"
            case .countdown:
                return "[ ĐANG PHÁT CẢNH BÁO · CÒN \(ZeroClockFormat.mmss(store.graceRemainingSeconds)) ĐỂ HỦY ]"
            case .lockdown:
                return "[ APP KHÁCH ĐANG BỊ KHÓA · TRƯỢT ĐỂ MỞ LẠI ]"
            }
        }()

        let line2: String = {
            switch phase {
            case .online:    return "[ COUNTDOWN TO SEV-1 SHUTDOWN · ARMED ]"
            case .countdown: return "[ BẤM ĐÂY ĐỂ HỦY HOẶC TRƯỢT ĐỂ KHÓA NGAY ]"
            case .lockdown:  return "[ RESTORE CORE PROTOCOL · READY ]"
            }
        }()

        let iconName: String = {
            switch phase {
            case .online:    return "exclamationmark.triangle.fill"
            case .countdown: return "xmark.shield.fill"
            case .lockdown:  return "power.circle.fill"
            }
        }()

        return Button {
            handleActionBoxTap()
        } label: {
            TimelineView(.animation(minimumInterval: 1.0 / 16.0)) { timeline in
                let pulse = 0.45 + 0.55 * sin(timeline.date.timeIntervalSinceReferenceDate * 4.5)

                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(bgFill)

                    HStack {
                        ZeroEdgeHazardTicks(color: accent.opacity(0.42), width: 6)
                            .padding(.vertical, 12)
                        Spacer()
                        ZeroEdgeHazardTicks(color: accent.opacity(0.42), width: 6)
                            .padding(.vertical, 12)
                    }
                    .padding(.horizontal, 4)

                    VStack {
                        Capsule()
                            .fill(phase == .online ? ZeroTheme.amber : accent)
                            .frame(width: 84, height: 2.2)
                        Spacer()
                        Capsule()
                            .fill(accent.opacity(0.85))
                            .frame(width: 68, height: 2.0)
                    }
                    .padding(.vertical, 1)

                    ZeroHUDCornerBrackets(color: accent.opacity(0.85), length: 10, lineWidth: 1.4, inset: 6)

                    VStack(spacing: 5) {
                        HStack(spacing: 7) {
                            Image(systemName: iconName)
                                .font(.system(size: 13, weight: .bold))
                                .foregroundColor(accent)
                            Text(mainTitle)
                                .font(.system(size: 12.5, weight: .heavy, design: .monospaced))
                                .foregroundColor(ZeroTheme.textWhite)
                                .lineLimit(1)
                                .minimumScaleFactor(0.78)
                        }

                        Text(line1)
                            .font(.system(size: 9.2, weight: .semibold, design: .monospaced))
                            .foregroundColor(accent.opacity(0.92))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                            .monospacedDigit()

                        Text(line2)
                            .font(.system(size: 8.8, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                    }
                    .padding(.horizontal, 18)
                    .padding(.vertical, 14)

                    // Chấm beacon báo động nhấp nháy ở góc phải
                    HStack {
                        Spacer()
                        Circle()
                            .fill(accent.opacity(pulse))
                            .frame(width: 8, height: 8)
                            .shadow(color: accent.opacity(0.9 * pulse), radius: 5)
                            .padding(.trailing, 14)
                    }
                }
                .overlay(
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .strokeBorder(accent.opacity(0.88), lineWidth: 1.4)
                )
                .shadow(color: accent.opacity(0.26 * pulse), radius: 10)
            }
        }
        .buttonStyle(.plain)
    }

    // MARK: - 3. Đặt Thời Gian Đếm Ngược Trước Khi Khóa (Grace Period)
    private var gracePeriodSection: some View {
        let displaySeconds: Int = {
            switch store.powerPhase {
            case .online:    return store.selectedGracePreset.rawValue
            case .countdown: return store.graceRemainingSeconds
            case .lockdown:  return store.maintenanceRemainingSeconds
            }
        }()
        let parts = ZeroClockFormat.spacedHHMMSS(displaySeconds)
        let clockCaption: String = {
            switch store.powerPhase {
            case .online:    return "THỜI GIAN CHỜ TRƯỚC KHI KHÓA"
            case .countdown: return "ĐANG ĐẾM NGƯỢC ĐẾN LÚC KHÓA"
            case .lockdown:
                return store.selectedMaintenanceDuration == .indefinite
                    ? "BẢO TRÌ VÔ THỜI HẠN"
                    : "THỜI GIAN BẢO TRÌ CÒN LẠI"
            }
        }()
        let clockColor: Color = {
            switch store.powerPhase {
            case .online:    return ZeroTheme.amber
            case .countdown: return ZeroTheme.amber
            case .lockdown:  return ZeroTheme.red
            }
        }()

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 6) {
                Image(systemName: "timer")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(ZeroTheme.amber)
                Text("ĐẾM NGƯỢC ĐẾN LÚC BẮT ĐẦU BẢO TRÌ")
                    .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                    .tracking(0.4)
                    .foregroundColor(ZeroTheme.amber)
                    .lineLimit(1)
                    .minimumScaleFactor(0.82)
            }

            // 5 nút chọn nhanh Grace Period
            HStack(spacing: 5) {
                ForEach(ZeroGracePreset.allCases) { preset in
                    let isSelected = store.selectedGracePreset == preset
                    Button {
                        store.selectGracePreset(preset)
                    } label: {
                        HStack(spacing: 2) {
                            Text(preset.label)
                                .font(.system(size: 10.5, weight: isSelected ? .bold : .medium, design: .monospaced))
                            if preset.isRecommended && isSelected {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 8))
                            }
                        }
                        .foregroundColor(isSelected ? ZeroTheme.amber : ZeroTheme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 3)
                        .background(isSelected ? ZeroTheme.badgeAmberBg : ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isSelected ? ZeroTheme.amber.opacity(0.9) : ZeroTheme.borderRow, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                    .disabled(store.powerPhase != .online)
                    .opacity(store.powerPhase == .online ? 1.0 : 0.55)
                }
            }

            // Đồng hồ LED + Cột Dự kiến bảo trì / Tự mở lại
            HStack(spacing: 10) {
                VStack(spacing: 3) {
                    if store.powerPhase == .lockdown && store.selectedMaintenanceDuration == .indefinite {
                        Text("[  ∞  :  ∞  ]")
                            .font(.system(size: 17, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.red)
                    } else {
                        Text("[ \(parts.h) : \(parts.m) : \(parts.s) ]")
                            .font(.system(size: 16.5, weight: .bold, design: .monospaced))
                            .foregroundColor(clockColor)
                            .monospacedDigit()
                            .lineLimit(1)
                            .minimumScaleFactor(0.8)
                    }

                    Text(clockCaption)
                        .font(.system(size: 8.3, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 9)
                .padding(.horizontal, 6)
                .background(ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .strokeBorder(
                            store.powerPhase == .online ? ZeroTheme.borderRow : clockColor.opacity(0.7),
                            lineWidth: 1
                        )
                )

                VStack(alignment: .trailing, spacing: 6) {
                    Button {
                        store.cycleMaintenanceDuration()
                    } label: {
                        HStack(spacing: 4) {
                            Text("Dự kiến:")
                                .font(.system(size: 10, design: .monospaced))
                                .foregroundColor(ZeroTheme.textMuted)
                            Text(store.selectedMaintenanceDuration.shortLabel)
                                .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                                .foregroundColor(ZeroTheme.cyan)
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 9))
                                .foregroundColor(ZeroTheme.cyan.opacity(0.8))
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 5)
                        .background(ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 7, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 7, style: .continuous)
                                .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)

                    HStack(spacing: 6) {
                        Text("Tự mở lại")
                            .font(.system(size: 10, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                        Toggle("", isOn: $store.autoReopenOnFinish)
                            .labelsHidden()
                            .tint(ZeroTheme.green)
                            .scaleEffect(0.78)
                            .frame(width: 40, height: 22)
                    }
                }
            }
        }
    }

    // MARK: - 4. Chọn Mẫu Khung Thông Báo Bảo Trì VIP (3 Kiểu Khung)
    private var vipNoticeSection: some View {
        let tpl = store.selectedNoticeTemplate
        let countdownText = store.powerPhase == .countdown
            ? ZeroClockFormat.mmss(store.graceRemainingSeconds)
            : (store.selectedGracePreset == .immediate ? "NGAY LẬP TỨC" : ZeroClockFormat.mmss(store.selectedGracePreset.rawValue))

        return VStack(alignment: .leading, spacing: 8) {
            HStack {
                HStack(spacing: 6) {
                    Image(systemName: "envelope.badge.shield.half.filled")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(tpl.accentColor)
                    Text("MẪU THÔNG BÁO BẢO TRÌ (VIP)")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .tracking(0.4)
                        .foregroundColor(tpl.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }

                Spacer()

                Button {
                    ZeroHaptics.light()
                    showClientPreviewSheet = true
                } label: {
                    HStack(spacing: 4) {
                        Image(systemName: "eye.fill")
                            .font(.system(size: 9.5))
                        Text("Xem trước")
                            .font(.system(size: 10, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.cyan)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(ZeroTheme.badgeCyanBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule()
                            .strokeBorder(ZeroTheme.borderCyan.opacity(0.8), lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }

            // 3 Tab chọn mẫu khung
            HStack(spacing: 5) {
                ForEach(ZeroNoticeTemplate.allCases) { item in
                    let isSelected = store.selectedNoticeTemplate == item
                    Button {
                        store.selectNoticeTemplate(item)
                    } label: {
                        HStack(spacing: 3) {
                            Image(systemName: item.tabIcon)
                                .font(.system(size: 9, weight: .semibold))
                            Text(item.tabTitle)
                                .font(.system(size: 9.2, weight: isSelected ? .bold : .medium, design: .monospaced))
                                .lineLimit(1)
                                .minimumScaleFactor(0.7)
                        }
                        .foregroundColor(isSelected ? item.accentColor : ZeroTheme.textMuted)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 4)
                        .background(isSelected ? item.bgTint : ZeroTheme.bgRow)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .strokeBorder(isSelected ? item.accentColor.opacity(0.9) : ZeroTheme.borderRow, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }

            // Khung hiển thị thông báo VIP theo đúng style đã chọn
            ZStack {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(tpl.bgTint)

                if tpl == .sevEmergency {
                    VStack {
                        ZeroHazardStripeBar(height: 4, speed: 16, isAnimated: true)
                        Spacer()
                        ZeroHazardStripeBar(height: 4, speed: 16, isAnimated: true)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                }

                ZeroHUDCornerBrackets(color: tpl.accentColor, length: 9, lineWidth: 1.5, inset: 5)

                VStack(alignment: .leading, spacing: 6) {
                    HStack(alignment: .top, spacing: 6) {
                        Image(systemName: tpl == .sevEmergency ? "exclamationmark.octagon.fill" : (tpl == .vipGold ? "bell.badge.fill" : "bolt.horizontal.circle.fill"))
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(tpl.accentColor)

                        Text(
                            store.powerPhase == .lockdown
                                ? "HỆ THỐNG ĐANG KHÓA BẢO TRÌ SEV-1"
                                : "HỆ THỐNG SẼ TẠM KHÓA SAU: \(countdownText)"
                        )
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .foregroundColor(tpl.accentColor)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                        .monospacedDigit()

                        Spacer(minLength: 4)

                        Button {
                            ZeroHaptics.light()
                            showEditNoticeSheet = true
                        } label: {
                            Image(systemName: "pencil")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(ZeroTheme.textPrimary)
                                .padding(5)
                                .background(ZeroTheme.bgOuter.opacity(0.65))
                                .clipShape(RoundedRectangle(cornerRadius: 6, style: .continuous))
                        }
                        .buttonStyle(.plain)
                    }

                    Text("\(store.currentNoticeHeadline) · DỰ KIẾN: \(store.selectedMaintenanceDuration.fullLabel)")
                        .font(.system(size: 9.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .fixedSize(horizontal: false, vertical: true)

                    Text(store.currentNoticeBody)
                        .font(.system(size: 10, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textPrimary.opacity(0.9))
                        .fixedSize(horizontal: false, vertical: true)

                    HStack(spacing: 5) {
                        Image(systemName: "bolt.fill")
                            .font(.system(size: 9))
                            .foregroundColor(tpl.accentColor)
                        Text("PUSH REALTIME · \(tpl.badgeCode) · KHÓA TOÀN BỘ APP KHÁCH")
                            .font(.system(size: 8.6, weight: .semibold, design: .monospaced))
                            .foregroundColor(tpl.accentColor.opacity(0.9))
                            .lineLimit(1)
                            .minimumScaleFactor(0.72)
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 12)
                .padding(.vertical, tpl == .sevEmergency ? 13 : 11)
            }
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(tpl.borderColor.opacity(0.95), lineWidth: 1.1)
            )
            .shadow(color: tpl.accentColor.opacity(0.18), radius: 8)
        }
    }

    // MARK: - Actions
    private func handleActionBoxTap() {
        switch store.powerPhase {
        case .countdown:
            store.cancelGraceCountdown()
        case .online, .lockdown:
            ZeroHaptics.warning()
            withAnimation(.easeInOut(duration: 0.25)) {
                sliderHintPulse = true
            }
            Task {
                try? await Task.sleep(nanoseconds: 700_000_000)
                withAnimation(.easeOut(duration: 0.25)) {
                    sliderHintPulse = false
                }
            }
            store.showToast(
                store.powerPhase == .lockdown
                    ? "Kéo thanh trượt bên dưới để xác nhận MỞ LẠI SERVER"
                    : "Kéo thanh trượt an toàn bên dưới để xác nhận"
            )
        }
    }

    private func handleSliderCompleted() {
        switch store.powerPhase {
        case .online:
            store.triggerShutdownFromSlider()
        case .countdown:
            store.engageLockdownImmediately()
        case .lockdown:
            store.reopenServerFromLockdown(autoTriggered: false)
        }
    }
}

// MARK: - Thanh Trượt An Toàn Interlock Slider (Kéo thật bằng DragGesture)
private struct ZeroInterlockSlider: View {
    let phase: ZeroPowerPhase
    let gracePreset: ZeroGracePreset
    let highlight: Bool
    let onComplete: () -> Void

    @State private var dragX: CGFloat = 0
    @State private var didTrigger: Bool = false

    private let thumbWidth: CGFloat = 58
    private let trackHeight: CGFloat = 44

    private var promptText: String {
        switch phase {
        case .online:
            if gracePreset == .immediate {
                return ">>> TRƯỢT ĐỂ KHÓA BẢO TRÌ NGAY"
            }
            return ">>> TRƯỢT ĐỂ BẮT ĐẦU ĐẾM NGƯỢC \(ZeroClockFormat.mmss(gracePreset.rawValue))"
        case .countdown:
            return ">>> TRƯỢT ĐỂ KHÓA NGAY LẬP TỨC"
        case .lockdown:
            return ">>> TRƯỢT ĐỂ MỞ LẠI SERVER"
        }
    }

    private var accentColor: Color {
        switch phase {
        case .online:    return ZeroTheme.hazardYellow
        case .countdown: return ZeroTheme.red
        case .lockdown:  return ZeroTheme.green
        }
    }

    var body: some View {
        GeometryReader { geo in
            let maxSlide = max(1, geo.size.width - thumbWidth - 8)
            let progress = min(1, max(0, dragX / maxSlide))

            ZStack(alignment: .leading) {
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(ZeroTheme.bgRow)

                // Vệt sáng chạy theo tay cầm
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .fill(accentColor.opacity(0.16 + 0.16 * Double(progress)))
                    .frame(width: min(geo.size.width, dragX + thumbWidth + 4))

                // Chữ hướng dẫn giữa thanh trượt
                HStack {
                    Spacer().frame(width: thumbWidth + 8)
                    Text(promptText)
                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                        .foregroundColor(
                            highlight
                                ? accentColor
                                : ZeroTheme.textSecondary.opacity(max(0.15, 1.0 - Double(progress) * 1.3))
                        )
                        .lineLimit(1)
                        .minimumScaleFactor(0.72)
                    Spacer(minLength: 8)
                }

                // Tay cầm sọc chéo + ổ khóa
                ZStack {
                    ZeroHazardStripeBar(
                        height: trackHeight - 8,
                        speed: 0,
                        stripeColor: accentColor.opacity(0.35),
                        trackColor: Color(red: 28/255, green: 30/255, blue: 34/255),
                        isAnimated: false
                    )
                    .frame(width: thumbWidth, height: trackHeight - 8)
                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                            .strokeBorder(accentColor.opacity(0.85), lineWidth: 1.1)
                    )

                    Image(systemName: phase == .lockdown ? "lock.open.fill" : "lock.fill")
                        .font(.system(size: 14, weight: .bold))
                        .foregroundColor(accentColor)
                }
                .offset(x: 4 + dragX)
                .gesture(
                    DragGesture(minimumDistance: 2)
                        .onChanged { value in
                            let clamped = min(maxSlide, max(0, value.translation.width))
                            dragX = clamped
                        }
                        .onEnded { _ in
                            if dragX >= maxSlide * 0.74 && !didTrigger {
                                didTrigger = true
                                ZeroHaptics.heavy()
                                onComplete()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    dragX = 0
                                }
                                Task {
                                    try? await Task.sleep(nanoseconds: 250_000_000)
                                    didTrigger = false
                                }
                            } else {
                                withAnimation(.spring(response: 0.32, dampingFraction: 0.78)) {
                                    dragX = 0
                                }
                            }
                        }
                )
            }
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(
                        highlight ? accentColor : ZeroTheme.borderCard,
                        lineWidth: highlight ? 1.4 : 1
                    )
            )
            .shadow(color: highlight ? accentColor.opacity(0.35) : .clear, radius: 8)
        }
        .frame(height: trackHeight)
    }
}

// MARK: - Sheet Chỉnh Sửa Nội Dung Thông Báo Bảo Trì
private struct ZeroEditNoticeSheet: View {
    @ObservedObject var store: ZeroAdminStore
    let template: ZeroNoticeTemplate
    @Environment(\.dismiss) private var dismiss

    @State private var headline: String
    @State private var bodyText: String

    init(store: ZeroAdminStore, template: ZeroNoticeTemplate) {
        self.store = store
        self.template = template
        let savedHead = store.customNoticeHeadlines[template] ?? template.defaultHeadline
        let savedBody = store.customNoticeBodies[template] ?? template.defaultBody
        _headline = State(initialValue: savedHead)
        _bodyText = State(initialValue: savedBody)
    }

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("SỬA NỘI DUNG THÔNG BÁO")
                            .font(.system(size: 13, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textWhite)
                        Text(template.tabTitle)
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundColor(template.accentColor)
                    }
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Text("Đóng")
                            .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(ZeroTheme.bgRow)
                            .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                    }
                    .buttonStyle(.plain)
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Tiêu đề thông báo")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    TextField("Nhập tiêu đề...", text: $headline)
                        .font(.system(size: 12.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .padding(11)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                        )
                }

                VStack(alignment: .leading, spacing: 6) {
                    Text("Nội dung hiển thị trên App khách")
                        .font(.system(size: 11, weight: .medium, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    TextEditor(text: $bodyText)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .scrollContentBackground(.hidden)
                        .frame(height: 130)
                        .padding(8)
                        .background(ZeroTheme.bgInput)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                        )
                }

                HStack(spacing: 10) {
                    Button {
                        store.resetCustomNotice(for: template)
                        headline = template.defaultHeadline
                        bodyText = template.defaultBody
                    } label: {
                        Text("Mặc định")
                            .font(.system(size: 12, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textSecondary)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(ZeroTheme.bgRow)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)

                    Button {
                        store.saveCustomNotice(for: template, headline: headline, body: bodyText)
                        dismiss()
                    } label: {
                        Text("Lưu Thông Báo")
                            .font(.system(size: 12, weight: .bold, design: .monospaced))
                            .foregroundColor(template.accentColor)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(template.bgTint)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(template.borderColor, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                }

                Spacer()
            }
            .padding(16)
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Sheet Xem Trước Màn Hình Khóa Bảo Trì Trên App Khách
private struct ZeroClientMaintenancePreviewSheet: View {
    @ObservedObject var store: ZeroAdminStore
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let tpl = store.selectedNoticeTemplate
        let accent = tpl.accentColor
        let previewClock: String = {
            if store.powerPhase == .countdown {
                return ZeroClockFormat.hhmmss(store.graceRemainingSeconds)
            }
            if store.selectedMaintenanceDuration == .indefinite {
                return "CHƯA XÁC ĐỊNH"
            }
            return ZeroClockFormat.hhmmss(
                store.powerPhase == .lockdown
                    ? store.maintenanceRemainingSeconds
                    : store.selectedMaintenanceDuration.rawValue
            )
        }()

        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()

            VStack(spacing: 0) {
                ZeroHazardStripeBar(height: 8, speed: 30)

                HStack {
                    Text("XEM TRƯỚC MÀN HÌNH APP KHÁCH")
                        .font(.system(size: 10.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                    Spacer()
                    Button {
                        dismiss()
                    } label: {
                        Text("Đóng")
                            .font(.system(size: 11, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textPrimary)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(ZeroTheme.bgRow)
                            .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 12)

                Spacer()

                VStack(spacing: 16) {
                    ZeroRadiationEmblemView(
                        phase: tpl == .sevEmergency ? .lockdown : (tpl == .vipGold ? .countdown : .online),
                        size: 74
                    )

                    Text(tpl.badgeCode)
                        .font(.system(size: 10.5, weight: .heavy, design: .monospaced))
                        .tracking(1.4)
                        .foregroundColor(accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 5)
                        .background(tpl.bgTint)
                        .clipShape(Capsule())
                        .overlay(
                            Capsule()
                                .strokeBorder(tpl.borderColor, lineWidth: 1)
                        )

                    Text(store.currentNoticeHeadline)
                        .font(.system(size: 15, weight: .heavy, design: .monospaced))
                        .foregroundColor(ZeroTheme.textWhite)
                        .multilineTextAlignment(.center)

                    Text(store.currentNoticeBody)
                        .font(.system(size: 12, design: .monospaced))
                        .foregroundColor(ZeroTheme.textSecondary)
                        .multilineTextAlignment(.center)
                        .lineSpacing(4)

                    VStack(spacing: 4) {
                        Text(store.powerPhase == .countdown ? "BẮT ĐẦU KHÓA SAU" : "THỜI GIAN DỰ KIẾN")
                            .font(.system(size: 9.5, weight: .semibold, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        Text(previewClock)
                            .font(.system(size: 22, weight: .bold, design: .monospaced))
                            .foregroundColor(accent)
                            .monospacedDigit()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 12)
                    .background(ZeroTheme.bgInner)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .strokeBorder(tpl.borderColor, lineWidth: 1)
                    )

                    HStack(spacing: 6) {
                        Image(systemName: "lock.fill")
                            .font(.system(size: 11))
                        Text("TOÀN BỘ THAO TÁC ĐÃ TẠM KHÓA")
                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                    }
                    .foregroundColor(ZeroTheme.textMuted)
                }
                .padding(20)
                .background(ZeroTheme.bgInner.opacity(0.88))
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
                .overlay(
                    ZStack {
                        RoundedRectangle(cornerRadius: 16, style: .continuous)
                            .strokeBorder(accent.opacity(0.75), lineWidth: 1.3)
                        ZeroHUDCornerBrackets(color: accent, length: 14, lineWidth: 1.8, inset: 8)
                    }
                )
                .padding(.horizontal, 18)

                Spacer()

                ZeroHazardStripeBar(height: 8, speed: 30)
            }
        }
        .preferredColorScheme(.dark)
    }
}
