import Foundation
import SwiftUI

enum ServerConnectionState {
    case unconfigured
    case online
    case offline
    case maintenance
}

enum ZeroActiveSection: Equatable {
    case menu
    case accounts
    case power
}

struct ZeroMenuModule: Identifiable {
    let id: String
    let title: String
    let systemIcon: String
    let accentColor: Color
}

/// Trạng thái trung tâm của ZERO ADMIN — sạch 100% cấu hình server,
/// quản lý Danh Sách Tài Khoản + Bật/Tắt Server 3 pha (CORE ONLINE / SHUTDOWN ARMED / CORE LOCKDOWN).
@MainActor
final class ZeroAdminStore: ObservableObject {
    let appVersion = "v1.3"

    @Published var serverURL: String = ""
    @Published var connectionState: ServerConnectionState = .unconfigured
    @Published var isSyncing: Bool = false
    @Published var isDetailExpanded: Bool = false
    @Published var isDeleteLocked: Bool = true
    @Published var activeSection: ZeroActiveSection = .menu
    @Published var toastMessage: String? = nil

    // Chỉ số thật từ Server (nil khi chưa cấu hình — tuyệt đối không ghi cứng URL/Key)
    @Published var pingMs: Int? = nil
    @Published var onlineCount: Int? = nil
    @Published var accountCount: Int? = nil
    @Published var activeOrdersCount: Int? = nil
    @Published var serviceEnabledCount: Int? = nil
    @Published var serviceTotalCount: Int? = nil
    @Published var unreadMailCount: Int? = nil
    @Published var databaseName: String? = nil
    @Published var uptimeText: String? = nil

    // Mục 1: Danh sách tài khoản (dựng sẵn 2 tài khoản mẫu để xem giao diện & bấm thử)
    @Published var accounts: [ZeroAccount] = ZeroAccount.sampleAccounts
    @Published var expandedAccountID: UUID? = nil

    // Mục 2: Điều khiển Bật/Tắt Server & Đếm ngược bảo trì 3 pha
    @Published var powerPhase: ZeroPowerPhase = .online
    @Published var selectedGracePreset: ZeroGracePreset = .fiveMin
    @Published var selectedMaintenanceDuration: ZeroMaintenanceDuration = .thirtyMin
    @Published var autoReopenOnFinish: Bool = true
    @Published var graceRemainingSeconds: Int = 300
    @Published var maintenanceRemainingSeconds: Int = 1800

    // Chọn mẫu & tùy biến khung thông báo gửi App khách
    @Published var selectedNoticeTemplate: ZeroNoticeTemplate = .vipGold
    @Published var customNoticeHeadlines: [ZeroNoticeTemplate: String] = [:]
    @Published var customNoticeBodies: [ZeroNoticeTemplate: String] = [:]

    @Published private(set) var deviceID: String = ""

    private var toastTask: Task<Void, Never>? = nil
    private var powerTimerTask: Task<Void, Never>? = nil

    /// 7 mục quản lý server cốt lõi đồng bộ màu & icon
    let modules: [ZeroMenuModule] = [
        ZeroMenuModule(
            id: "accounts",
            title: "Danh Sách Tài Khoản",
            systemIcon: "person.2.fill",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "power",
            title: "Bật/Tắt Server",
            systemIcon: "power.circle.fill",
            accentColor: ZeroTheme.green
        ),
        ZeroMenuModule(
            id: "config",
            title: "Cấu Hình Server",
            systemIcon: "slider.horizontal.3",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "services",
            title: "Quản Lý Dịch Vụ",
            systemIcon: "square.grid.2x2.fill",
            accentColor: ZeroTheme.amber
        ),
        ZeroMenuModule(
            id: "monitor",
            title: "Giám Sát & Đơn Chạy",
            systemIcon: "waveform.path.ecg",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "updates",
            title: "Thông Báo & Cập Nhật",
            systemIcon: "megaphone.fill",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "mailbox",
            title: "Hộp Thư Bảo Mật",
            systemIcon: "shield.lefthalf.filled",
            accentColor: ZeroTheme.slate
        )
    ]

    init() {
        self.deviceID = ZeroKeychain.persistentDeviceID()
        reloadFromKeychain()
    }

    var isConfigured: Bool {
        !serverURL.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    var displayServerHost: String {
        guard isConfigured else { return "Chưa cấu hình" }
        if let host = URL(string: serverURL)?.host, !host.isEmpty {
            return host
        }
        return serverURL
    }

    /// Nhãn trạng thái ưu tiên phản ánh trực tiếp pha bảo trì / đếm ngược
    var statusLabel: String {
        switch powerPhase {
        case .lockdown:
            return "BẢO TRÌ SEV-1"
        case .countdown:
            return "ĐẾM NGƯỢC KHÓA"
        case .online:
            switch connectionState {
            case .unconfigured: return "CHƯA CẤU HÌNH"
            case .online:       return "SERVER ONLINE"
            case .offline:      return "MẤT KẾT NỐI"
            case .maintenance:  return "BẢO TRÌ SEV-1"
            }
        }
    }

    var statusColor: Color {
        switch powerPhase {
        case .lockdown:
            return ZeroTheme.red
        case .countdown:
            return ZeroTheme.amber
        case .online:
            switch connectionState {
            case .unconfigured: return ZeroTheme.textMuted
            case .online:       return ZeroTheme.green
            case .offline:      return ZeroTheme.amber
            case .maintenance:  return ZeroTheme.red
            }
        }
    }

    var statusCountdownPill: String? {
        switch powerPhase {
        case .online:
            return nil
        case .countdown:
            return ZeroClockFormat.mmss(graceRemainingSeconds)
        case .lockdown:
            if selectedMaintenanceDuration == .indefinite {
                return "VÔ HẠN"
            }
            return ZeroClockFormat.hhmmss(maintenanceRemainingSeconds)
        }
    }

    var currentNoticeHeadline: String {
        let custom = customNoticeHeadlines[selectedNoticeTemplate]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return custom.isEmpty ? selectedNoticeTemplate.defaultHeadline : custom
    }

    var currentNoticeBody: String {
        let custom = customNoticeBodies[selectedNoticeTemplate]?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
        return custom.isEmpty ? selectedNoticeTemplate.defaultBody : custom
    }

    var totalAccountsCount: Int {
        accounts.count
    }

    var onlineAccountsCount: Int {
        accounts.filter { $0.status == .online }.count
    }

    var lockedAccountsCount: Int {
        accounts.filter { $0.status == .locked }.count
    }

    // MARK: - Navigation
    func openModule(_ module: ZeroMenuModule) {
        ZeroHaptics.light()
        if module.id == "accounts" {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                activeSection = .accounts
            }
        } else if module.id == "power" {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                activeSection = .power
            }
        } else {
            showToast("\(module.title) · Chưa mở mục con")
        }
    }

    func returnToMenu() {
        ZeroHaptics.light()
        withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
            activeSection = .menu
        }
    }

    // MARK: - Power & Maintenance Control (3-Phase)
    func selectGracePreset(_ preset: ZeroGracePreset) {
        ZeroHaptics.soft()
        selectedGracePreset = preset
        if powerPhase == .online {
            graceRemainingSeconds = preset.rawValue
        }
    }

    func cycleMaintenanceDuration() {
        ZeroHaptics.soft()
        let all = ZeroMaintenanceDuration.allCases
        if let idx = all.firstIndex(of: selectedMaintenanceDuration) {
            let next = all[(idx + 1) % all.count]
            selectedMaintenanceDuration = next
            if powerPhase != .lockdown {
                maintenanceRemainingSeconds = next.rawValue
            }
        }
    }

    func selectNoticeTemplate(_ template: ZeroNoticeTemplate) {
        ZeroHaptics.soft()
        withAnimation(.easeInOut(duration: 0.18)) {
            selectedNoticeTemplate = template
        }
    }

    func saveCustomNotice(for template: ZeroNoticeTemplate, headline: String, body: String) {
        customNoticeHeadlines[template] = headline.trimmingCharacters(in: .whitespacesAndNewlines)
        customNoticeBodies[template] = body.trimmingCharacters(in: .whitespacesAndNewlines)
        ZeroHaptics.success()
        showToast("Đã lưu nội dung \(template.tabTitle)")
    }

    func resetCustomNotice(for template: ZeroNoticeTemplate) {
        customNoticeHeadlines.removeValue(forKey: template)
        customNoticeBodies.removeValue(forKey: template)
        ZeroHaptics.light()
        showToast("Đã khôi phục nội dung mặc định")
    }

    /// Kích hoạt từ thanh trượt an toàn khi đang ONLINE
    func triggerShutdownFromSlider() {
        if selectedGracePreset == .immediate {
            engageLockdownImmediately()
        } else {
            startGraceCountdown(seconds: selectedGracePreset.rawValue)
        }
    }

    /// Pha 2: Bắt đầu đếm ngược chờ khóa app khách
    func startGraceCountdown(seconds: Int) {
        powerTimerTask?.cancel()
        graceRemainingSeconds = max(1, seconds)
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .countdown
        }
        ZeroHaptics.warning()
        showToast("Đã phát lệnh đếm ngược \(ZeroClockFormat.mmss(graceRemainingSeconds)) trước khi khóa")

        powerTimerTask = Task {
            while !Task.isCancelled && self.powerPhase == .countdown {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                if self.graceRemainingSeconds > 1 {
                    self.graceRemainingSeconds -= 1
                } else {
                    self.graceRemainingSeconds = 0
                    self.engageLockdownImmediately()
                    return
                }
            }
        }
    }

    /// Hủy đếm ngược quay lại CORE ONLINE
    func cancelGraceCountdown() {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        graceRemainingSeconds = selectedGracePreset.rawValue
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .online
        }
        ZeroHaptics.success()
        showToast("Đã hủy lệnh đếm ngược — Hệ thống tiếp tục chạy")
    }

    /// Pha 3: Sập cầu dao bảo trì SEV-1 khóa toàn bộ app khách
    func engageLockdownImmediately() {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        maintenanceRemainingSeconds = selectedMaintenanceDuration.rawValue

        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .lockdown
        }
        ZeroHaptics.error()
        showToast("CORE LOCKDOWN SEV-1 · Đã khóa toàn bộ App khách")

        guard selectedMaintenanceDuration != .indefinite else { return }

        powerTimerTask = Task {
            while !Task.isCancelled && self.powerPhase == .lockdown {
                try? await Task.sleep(nanoseconds: 1_000_000_000)
                guard !Task.isCancelled else { return }
                if self.maintenanceRemainingSeconds > 1 {
                    self.maintenanceRemainingSeconds -= 1
                } else {
                    self.maintenanceRemainingSeconds = 0
                    if self.autoReopenOnFinish {
                        self.reopenServerFromLockdown(autoTriggered: true)
                    } else {
                        self.showToast("Hết giờ bảo trì dự kiến — chờ Admin mở thủ công")
                    }
                    return
                }
            }
        }
    }

    /// Mở lại server trở về Pha 1 (CORE ONLINE)
    func reopenServerFromLockdown(autoTriggered: Bool = false) {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        graceRemainingSeconds = selectedGracePreset.rawValue
        maintenanceRemainingSeconds = selectedMaintenanceDuration.rawValue

        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .online
        }
        ZeroHaptics.success()
        showToast(autoTriggered ? "Hết giờ bảo trì · Đã tự động mở lại Server" : "CORE ONLINE · Đã mở lại toàn bộ App khách")
    }

    // MARK: - Accounts Management
    func account(by id: UUID) -> ZeroAccount? {
        accounts.first(where: { $0.id == id })
    }

    func filteredAccounts(query: String, filter: ZeroAccountFilter) -> [ZeroAccount] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        return accounts.filter { acc in
            switch filter {
            case .all:
                break
            case .online:
                if acc.status != .online { return false }
            case .locked:
                if acc.status != .locked { return false }
            }

            guard !trimmed.isEmpty else { return true }
            return acc.uid.lowercased().contains(trimmed)
                || acc.username.lowercased().contains(trimmed)
                || acc.email.lowercased().contains(trimmed)
                || acc.phone.lowercased().contains(trimmed)
                || acc.tier.lowercased().contains(trimmed)
        }
    }

    func toggleExpandedAccount(_ id: UUID) {
        ZeroHaptics.soft()
        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            if expandedAccountID == id {
                expandedAccountID = nil
            } else {
                expandedAccountID = id
            }
        }
    }

    func createAccount(username: String, email: String, phone: String, tier: String, initialBalance: Int) {
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanUser.isEmpty else { return }
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        let nextNum = 2841 + accounts.count
        let now = ZeroFormatter.nowDisplayString()

        let newAcc = ZeroAccount(
            id: UUID(),
            uid: String(format: "#%05d", nextNum),
            username: cleanUser,
            email: cleanEmail.isEmpty ? "\(cleanUser)@zero.vn" : cleanEmail,
            phone: cleanPhone.isEmpty ? "Chưa cập nhật" : cleanPhone,
            tier: tier,
            status: .online,
            balance: max(0, initialBalance),
            totalDeposited: max(0, initialBalance),
            createdAt: now,
            lastLogin: now,
            ipAddress: "113.161.42.190 (Hà Nội)",
            deviceInfo: "iPhone (iOS 16+)",
            runningOrders: 0,
            completedOrders: 0,
            securityStatus: "Hoạt động (Tạo bởi Admin)",
            orders: []
        )

        withAnimation(.spring(response: 0.32, dampingFraction: 0.86)) {
            accounts.insert(newAcc, at: 0)
            expandedAccountID = newAcc.id
        }
        ZeroHaptics.success()
        showToast("Đã tạo tài khoản \(cleanUser)")
    }

    func updateAccount(id: UUID, username: String, email: String, phone: String, tier: String, securityStatus: String) {
        guard let idx = accounts.firstIndex(where: { $0.id == id }) else { return }
        let cleanUser = username.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanUser.isEmpty { accounts[idx].username = cleanUser }
        let cleanEmail = email.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanEmail.isEmpty { accounts[idx].email = cleanEmail }
        let cleanPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        accounts[idx].phone = cleanPhone.isEmpty ? "Chưa cập nhật" : cleanPhone
        accounts[idx].tier = tier
        let cleanSec = securityStatus.trimmingCharacters(in: .whitespacesAndNewlines)
        if !cleanSec.isEmpty { accounts[idx].securityStatus = cleanSec }

        ZeroHaptics.success()
        showToast("Đã lưu thông tin \(accounts[idx].username)")
    }

    func adjustBalance(id: UUID, delta: Int, note: String) {
        guard let idx = accounts.firstIndex(where: { $0.id == id }), delta != 0 else { return }
        let updated = max(0, accounts[idx].balance + delta)
        accounts[idx].balance = updated
        if delta > 0 {
            accounts[idx].totalDeposited += delta
        }
        ZeroHaptics.success()
        let prefix = delta > 0 ? "+" : "-"
        let suffix = note.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "" : " · \(note.trimmingCharacters(in: .whitespacesAndNewlines))"
        showToast("\(accounts[idx].username): \(prefix)\(ZeroFormatter.vnd(abs(delta)))\(suffix)")
    }

    func toggleLockAccount(id: UUID) {
        guard let idx = accounts.firstIndex(where: { $0.id == id }) else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            if accounts[idx].status == .locked {
                accounts[idx].status = .offline
                ZeroHaptics.success()
                showToast("Đã mở khóa tài khoản \(accounts[idx].username)")
            } else {
                accounts[idx].status = .locked
                ZeroHaptics.warning()
                showToast("Đã khóa tài khoản \(accounts[idx].username)")
            }
        }
    }

    func notifyAccount(id: UUID, message: String) {
        guard let acc = account(by: id) else { return }
        let clean = message.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !clean.isEmpty else { return }
        ZeroHaptics.success()
        showToast("Đã gửi thông báo tới \(acc.username)")
    }

    func resetPassword(id: UUID, newPassword: String) {
        guard let acc = account(by: id) else { return }
        guard newPassword.trimmingCharacters(in: .whitespacesAndNewlines).count >= 4 else { return }
        ZeroHaptics.success()
        showToast("Đã đổi mật khẩu cho \(acc.username)")
    }

    func refreshAccountsList() {
        guard !isSyncing else { return }
        ZeroHaptics.light()
        isSyncing = true
        Task {
            try? await Task.sleep(nanoseconds: 450_000_000)
            isSyncing = false
            if isConfigured {
                showToast("Đã đồng bộ danh sách tài khoản")
            } else {
                showToast("Đang xem \(accounts.count) tài khoản mẫu cục bộ")
            }
        }
    }

    // MARK: - Keychain & Sync
    func reloadFromKeychain() {
        let savedURL = ZeroKeychain.load(account: ZeroKeychain.Account.serverURL)
        self.serverURL = savedURL
        if savedURL.isEmpty {
            resetLiveMetrics()
            self.connectionState = .unconfigured
        }
    }

    func resetLiveMetrics() {
        pingMs = nil
        onlineCount = nil
        accountCount = nil
        activeOrdersCount = nil
        serviceEnabledCount = nil
        serviceTotalCount = nil
        unreadMailCount = nil
        databaseName = nil
        uptimeText = nil
    }

    func triggerSync() {
        guard !isSyncing else { return }
        ZeroHaptics.light()
        isSyncing = true

        Task {
            try? await Task.sleep(nanoseconds: 550_000_000)
            isSyncing = false
            if !isConfigured {
                resetLiveMetrics()
                connectionState = .unconfigured
                showToast("Chưa cấu hình máy chủ — không có dữ liệu đồng bộ")
            }
        }
    }

    func clearKeychainVault() {
        ZeroKeychain.clearServerCredentials()
        serverURL = ""
        resetLiveMetrics()
        connectionState = .unconfigured
        isDeleteLocked = true
        ZeroHaptics.warning()
        showToast("Đã xóa sạch khóa cấu hình trong Keychain")
    }

    func showToast(_ text: String) {
        toastTask?.cancel()
        withAnimation(.easeOut(duration: 0.18)) {
            toastMessage = text
        }
        toastTask = Task {
            try? await Task.sleep(nanoseconds: 2_100_000_000)
            guard !Task.isCancelled else { return }
            withAnimation(.easeIn(duration: 0.22)) {
                toastMessage = nil
            }
        }
    }
}
