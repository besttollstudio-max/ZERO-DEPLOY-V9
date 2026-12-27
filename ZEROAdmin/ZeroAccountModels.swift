import Foundation
import SwiftUI

enum ZeroAccountFilter: String, CaseIterable, Identifiable {
    case all
    case online
    case locked

    var id: String { rawValue }
}

enum ZeroAccountStatus: String, Codable, CaseIterable {
    case online
    case offline
    case locked

    var badgeText: String {
        switch self {
        case .online:  return "ONLINE"
        case .offline: return "OFFLINE"
        case .locked:  return "LOCKED"
        }
    }

    var upperBadgeText: String {
        switch self {
        case .online:  return "ONLINE"
        case .offline: return "OFFLINE"
        case .locked:  return "LOCKED"
        }
    }

    var dotColor: Color {
        switch self {
        case .online:  return ZeroTheme.green
        case .offline: return ZeroTheme.amber
        case .locked:  return ZeroTheme.red
        }
    }

    var badgeBg: Color {
        switch self {
        case .online:  return ZeroTheme.badgeGreenBg
        case .offline: return ZeroTheme.bgInput
        case .locked:  return ZeroTheme.badgeRedBg
        }
    }

    var badgeBorder: Color {
        switch self {
        case .online:  return ZeroTheme.borderGreen
        case .offline: return ZeroTheme.borderRow
        case .locked:  return ZeroTheme.borderRed
        }
    }

    var textColor: Color {
        switch self {
        case .online:  return ZeroTheme.green
        case .offline: return ZeroTheme.textSecondary
        case .locked:  return ZeroTheme.red
        }
    }
}

struct ZeroAccountOrder: Identifiable, Hashable {
    let id: String
    let serviceName: String
    let quantity: Int
    let amount: Int
    let statusText: String
    let isRunning: Bool
    let createdAt: String
}

struct ZeroAccount: Identifiable, Hashable {
    let id: UUID
    var uid: String
    var username: String
    var email: String
    var phone: String
    var tier: String
    var status: ZeroAccountStatus
    var balance: Int
    var totalDeposited: Int
    var createdAt: String
    var lastLogin: String
    var ipAddress: String
    var deviceInfo: String
    var runningOrders: Int
    var completedOrders: Int
    var securityStatus: String
    var orders: [ZeroAccountOrder]

    var isVIP: Bool {
        tier.uppercased().contains("VIP")
    }

    var isLocked: Bool {
        status == .locked
    }

    var ordersSummary: String {
        let running = String(format: "%02d", runningOrders)
        return "\(running) chạy · \(completedOrders) xong"
    }

    var displayStatusDetail: String {
        isLocked ? "Bị khóa bởi Admin" : securityStatus
    }

    var securityHeaderCode: String {
        isLocked ? "SECURITY: LOCKED" : "SECURITY: VERIFIED"
    }

    var initials: String {
        let clean = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return "ZR" }
        return String(clean.prefix(2)).uppercased()
    }

    static let sampleAccounts: [ZeroAccount] = [
        ZeroAccount(
            id: UUID(),
            uid: "#02841",
            username: "trungnguyen.dev",
            email: "trungnguyen.dev@gmail.com",
            phone: "0981 420 841",
            tier: "VIP 3",
            status: .online,
            balance: 1_245_000,
            totalDeposited: 4_850_000,
            createdAt: "12/04/2025 · 14:32",
            lastLogin: "27/12/2026 · 10:42",
            ipAddress: "113.161.42.188 (Hà Nội)",
            deviceInfo: "iPhone 15 Pro (iOS 18.1)",
            runningOrders: 2,
            completedOrders: 14,
            securityStatus: "Hoạt động (Đã bảo mật)",
            orders: [
                ZeroAccountOrder(
                    id: "ORD-9942",
                    serviceName: "Tăng tương tác bài viết Pro",
                    quantity: 2000,
                    amount: 180_000,
                    statusText: "Đang chạy (68%)",
                    isRunning: true,
                    createdAt: "27/12/2026 · 10:15"
                ),
                ZeroAccountOrder(
                    id: "ORD-9938",
                    serviceName: "Theo dõi trang cá nhân VIP",
                    quantity: 1000,
                    amount: 120_000,
                    statusText: "Đang chạy (40%)",
                    isRunning: true,
                    createdAt: "27/12/2026 · 09:50"
                ),
                ZeroAccountOrder(
                    id: "ORD-9810",
                    serviceName: "Bình luận tùy chỉnh tốc độ cao",
                    quantity: 300,
                    amount: 95_000,
                    statusText: "Hoàn thành",
                    isRunning: false,
                    createdAt: "25/12/2026 · 21:18"
                )
            ]
        ),
        ZeroAccount(
            id: UUID(),
            uid: "#02842",
            username: "hoangnam_99",
            email: "hoangnam@gmail.com",
            phone: "0912 885 099",
            tier: "VIP 1",
            status: .offline,
            balance: 320_000,
            totalDeposited: 1_150_000,
            createdAt: "08/09/2025 · 09:15",
            lastLogin: "26/12/2026 · 22:08",
            ipAddress: "14.232.104.51 (Hải Phòng)",
            deviceInfo: "iPhone 14 (iOS 17.6)",
            runningOrders: 0,
            completedOrders: 6,
            securityStatus: "Hoạt động (Đã xác minh)",
            orders: [
                ZeroAccountOrder(
                    id: "ORD-9775",
                    serviceName: "Tăng lượt xem Video tốc độ chuẩn",
                    quantity: 5000,
                    amount: 75_000,
                    statusText: "Hoàn thành",
                    isRunning: false,
                    createdAt: "24/12/2026 · 18:40"
                )
            ]
        )
    ]
}

enum ZeroFormatter {
    static func vnd(_ value: Int) -> String {
        let sign = value < 0 ? "-" : ""
        let digits = String(abs(value))
        var chunks: [String] = []
        var idx = digits.endIndex
        while idx > digits.startIndex {
            let start = digits.index(idx, offsetBy: -3, limitedBy: digits.startIndex) ?? digits.startIndex
            chunks.append(String(digits[start..<idx]))
            idx = start
        }
        return "\(sign)\(chunks.reversed().joined(separator: ".")) đ"
    }

    static func nowDisplayString() -> String {
        let df = DateFormatter()
        df.dateFormat = "dd/MM/yyyy · HH:mm"
        return df.string(from: Date())
    }
}
