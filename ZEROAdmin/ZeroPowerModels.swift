import Foundation
import SwiftUI

/// 3 pha điều khiển nguồn Server chuẩn quân sự / sci-fi:
/// 1. online    -> CORE ONLINE (LIVE)
/// 2. countdown -> KILLSWITCH ARMED (đếm ngược chờ cắt quyền truy cập app khách)
/// 3. lockdown  -> SEV-1 BLACKOUT (đang phong tỏa toàn bộ hệ thống)
enum ZeroPowerPhase: String, Equatable {
    case online
    case countdown
    case lockdown

    var menuTitle: String {
        switch self {
        case .online:    return "CORE ONLINE"
        case .countdown: return "KILLSWITCH ARMED"
        case .lockdown:  return "SEV-1 BLACKOUT"
        }
    }

    var menuBadgeText: String {
        switch self {
        case .online:    return "LIVE"
        case .countdown: return "ARMED"
        case .lockdown:  return "SEALED"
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
        case .immediate: return "INSTANT"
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
        case .fifteenMin: return "15m"
        case .thirtyMin:  return "30m"
        case .oneHour:    return "1h"
        case .twoHours:   return "2h"
        case .indefinite: return "INF"
        }
    }

    var fullLabel: String {
        switch self {
        case .fifteenMin: return "15 MINS"
        case .thirtyMin:  return "30 MINS"
        case .oneHour:    return "01 HOUR"
        case .twoHours:   return "02 HOURS"
        case .indefinite: return "INDEFINITE"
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
        case .vipGold:       return "VIP GOLD"
        case .sevEmergency:  return "SEV-1 ALERT"
        case .cyberOptimize: return "CYBER CORE"
        }
    }

    var tabIcon: String {
        switch self {
        case .vipGold:       return "sparkles"
        case .sevEmergency:  return "bolt.fill"
        case .cyberOptimize: return "cpu"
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
        case .vipGold:       return ZeroTheme.badgeAmberBg.opacity(0.48)
        case .sevEmergency:  return ZeroTheme.badgeRedBg.opacity(0.62)
        case .cyberOptimize: return ZeroTheme.badgeCyanBg.opacity(0.48)
        }
    }

    var defaultHeadline: String {
        switch self {
        case .vipGold:
            return "ZERO CORE UPGRADE · SCHEDULED LOCKDOWN"
        case .sevEmergency:
            return "EMERGENCY PROTOCOL · ALL CLIENTS SEALED"
        case .cyberOptimize:
            return "INFRASTRUCTURE SYNC · API GATEWAY PAUSED"
        }
    }

    var defaultBody: String {
        switch self {
        case .vipGold:
            return "Hệ thống nâng cấp lõi ZERO SERVER & tối ưu bảo mật. Toàn bộ kết nối app khách sẽ bị niêm phong khi đếm ngược kết thúc. [ZERO COMMAND]"
        case .sevEmergency:
            return "Kích hoạt phong tỏa khẩn cấp SEV-1 nhằm bảo vệ tuyệt đối tài khoản & số dư ví. Mọi phiên client bị ngắt cho đến khi mở khóa. [ZERO SECURITY]"
        case .cyberOptimize:
            return "Đang đồng bộ cụm dữ liệu tốc độ cao & cân bằng tải toàn hệ thống. Dữ liệu bảo toàn 100%, tự mở kết nối ngay sau bảo trì. [ZERO NETOPS]"
        }
    }

    var badgeCode: String {
        switch self {
        case .vipGold:       return "VIP BROADCAST"
        case .sevEmergency:  return "SEV-1 BLACKOUT"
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
