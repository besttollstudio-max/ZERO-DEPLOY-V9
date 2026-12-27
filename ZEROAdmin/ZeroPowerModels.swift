import Foundation
import SwiftUI

/// 3 pha điều khiển nguồn Server:
/// 1. online    -> CORE ONLINE (LIVE)
/// 2. countdown -> SHUTDOWN ARMED (đếm ngược chờ khóa app khách)
/// 3. lockdown  -> CORE LOCKDOWN (SEV-1 đang bảo trì, khóa app khách)
enum ZeroPowerPhase: String, Equatable {
    case online
    case countdown
    case lockdown

    var menuTitle: String {
        switch self {
        case .online:    return "CORE ONLINE"
        case .countdown: return "SHUTDOWN ARMED"
        case .lockdown:  return "CORE LOCKDOWN"
        }
    }

    var menuBadgeText: String {
        switch self {
        case .online:    return "LIVE"
        case .countdown: return "ARMED"
        case .lockdown:  return "SEV-1"
        }
    }

    var isHazardVisible: Bool {
        self == .countdown || self == .lockdown
    }
}

enum ZeroGracePreset: Int, CaseIterable, Identifiable {
    case oneMin = 60
    case twoMin = 120
    case fiveMin = 300
    case tenMin = 600
    case immediate = 0

    var id: Int { rawValue }

    var label: String {
        switch self {
        case .oneMin:    return "1p"
        case .twoMin:    return "2p"
        case .fiveMin:   return "5p"
        case .tenMin:    return "10p"
        case .immediate: return "Bật ngay"
        }
    }

    var isRecommended: Bool {
        self == .fiveMin
    }
}

enum ZeroMaintenanceDuration: Int, CaseIterable, Identifiable {
    case fifteenMin = 900
    case thirtyMin = 1800
    case oneHour = 3600
    case twoHours = 7200
    case indefinite = 0

    var id: Int { rawValue }

    var shortLabel: String {
        switch self {
        case .fifteenMin: return "15p"
        case .thirtyMin:  return "30p"
        case .oneHour:    return "1h"
        case .twoHours:   return "2h"
        case .indefinite: return "Vô hạn"
        }
    }

    var fullLabel: String {
        switch self {
        case .fifteenMin: return "15 PHÚT"
        case .thirtyMin:  return "30 PHÚT"
        case .oneHour:    return "1 GIỜ"
        case .twoHours:   return "2 GIỜ"
        case .indefinite: return "CHƯA XÁC ĐỊNH"
        }
    }
}

enum ZeroNoticeTemplate: String, CaseIterable, Identifiable {
    case vipGold
    case sevEmergency
    case cyberOptimize

    var id: String { rawValue }

    var tabTitle: String {
        switch self {
        case .vipGold:       return "MẪU 1: CHUẨN VIP"
        case .sevEmergency:  return "MẪU 2: KHẨN CẤP"
        case .cyberOptimize: return "MẪU 3: TỐI ƯU"
        }
    }

    var tabIcon: String {
        switch self {
        case .vipGold:       return "sparkles"
        case .sevEmergency:  return "bolt.fill"
        case .cyberOptimize: return "gearshape.fill"
        }
    }

    var accentColor: Color {
        switch self {
        case .vipGold:       return ZeroTheme.amber
        case .sevEmergency:  return ZeroTheme.red
        case .cyberOptimize: return ZeroTheme.cyan
        }
    }

    var borderColor: Color {
        switch self {
        case .vipGold:       return ZeroTheme.borderAmber
        case .sevEmergency:  return ZeroTheme.borderRed
        case .cyberOptimize: return ZeroTheme.borderCyan
        }
    }

    var bgTint: Color {
        switch self {
        case .vipGold:       return ZeroTheme.badgeAmberBg.opacity(0.42)
        case .sevEmergency:  return ZeroTheme.badgeRedBg.opacity(0.55)
        case .cyberOptimize: return ZeroTheme.badgeCyanBg.opacity(0.45)
        }
    }

    var defaultHeadline: String {
        switch self {
        case .vipGold:
            return "HỆ THỐNG NÂNG CẤP LÕI ZERO SERVER"
        case .sevEmergency:
            return "CẢNH BÁO BẢO TRÌ KHẨN CẤP SEV-1"
        case .cyberOptimize:
            return "ĐỒNG BỘ & TỐI ƯU HẠ TẦNG API CORE"
        }
    }

    var defaultBody: String {
        switch self {
        case .vipGold:
            return "Vui lòng hoàn tất giao dịch đang mở. Toàn bộ ứng dụng khách sẽ tạm khóa an toàn khi hết đếm ngược. Cảm ơn quý khách đã thông cảm! [ZERO TEAM]"
        case .sevEmergency:
            return "Phát hiện tác vụ cần cách ly khẩn cấp để bảo vệ tài khoản & số dư ví. Mọi phiên thao tác sẽ tạm ngưng cho đến khi hệ thống mở lại. [ZERO SECURITY]"
        case .cyberOptimize:
            return "Đang nâng cấp tốc độ xử lý đơn và tối ưu độ trễ máy chủ. Dữ liệu tài khoản được giữ nguyên 100%, vui lòng quay lại sau ít phút. [ZERO CORE]"
        }
    }

    var badgeCode: String {
        switch self {
        case .vipGold:       return "VIP BROADCAST"
        case .sevEmergency:  return "SEV-1 LOCKDOWN"
        case .cyberOptimize: return "CORE SYNC"
        }
    }
}

enum ZeroClockFormat {
    static func hhmmss(_ totalSeconds: Int) -> String {
        let s = max(0, totalSeconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        return String(format: "%02d:%02d:%02d", h, m, sec)
    }

    static func mmss(_ totalSeconds: Int) -> String {
        let s = max(0, totalSeconds)
        if s >= 3600 {
            return hhmmss(s)
        }
        let m = s / 60
        let sec = s % 60
        return String(format: "%02d:%02d", m, sec)
    }

    static func spacedHHMMSS(_ totalSeconds: Int) -> (h: String, m: String, s: String) {
        let s = max(0, totalSeconds)
        let h = s / 3600
        let m = (s % 3600) / 60
        let sec = s % 60
        return (
            String(format: "%02d", h),
            String(format: "%02d", m),
            String(format: "%02d", sec)
        )
    }
}
