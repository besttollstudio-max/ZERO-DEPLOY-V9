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
    let code: String
    let title: String
    let systemIcon: String
    let accentColor: Color
}

@MainActor
final class ZeroAdminStore: ObservableObject {
    let appVersion = "v1.4.0"

    private static let themeDefaultsKey = "zero_admin_hud_theme_v140"

    // Multi-Theme HUD Engine (CLASSIC / TACTICAL / QUANTUM) — lưu UserDefaults
    @Published var currentTheme: ZeroHUDTheme = .classic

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

    // [03] Danh sách tài khoản (Identity Vault)
    @Published var accounts: [ZeroAccount] = ZeroAccount.sampleAccounts
    @Published var expandedAccountID: UUID? = nil

    // [01] Điều khiển Bật/Tắt Server 3 pha (CORE ONLINE / KILLSWITCH ARMED / SEV-1 BLACKOUT)
    @Published var powerPhase: ZeroPowerPhase = .online
    @Published var selectedGracePreset: ZeroGracePreset = .fiveMin
    @Published var selectedMaintenanceDuration: ZeroMaintenanceDuration = .thirtyMin
    @Published var autoReopenOnFinish: Bool = true
    @Published var graceRemainingSeconds: Int = 300
    @Published var maintenanceRemainingSeconds: Int = 1800

    // Chọn mẫu & tùy biến khung thông báo VIP gửi App khách
    @Published var selectedNoticeTemplate: ZeroNoticeTemplate = .vipGold
    @Published var customNoticeHeadlines: [ZeroNoticeTemplate: String] = [:]
    @Published var customNoticeBodies: [ZeroNoticeTemplate: String] = [:]

    @Published private(set) var deviceID: String = ""

    private var toastTask: Task<Void, Never>? = nil
    private var powerTimerTask: Task<Void, Never>? = nil

    let modules: [ZeroMenuModule] = [
        ZeroMenuModule(
            id: "power",
            code: "01",
            title: "CORE POWER & KILLSWITCH",
            systemIcon: "power",
            accentColor: ZeroTheme.green
        ),
        ZeroMenuModule(
            id: "monitor",
            code: "02",
            title: "GIÁM SÁT & TIẾN ĐỘ ĐƠN CHẠY",
            systemIcon: "chart.xyaxis.line",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "accounts",
            code: "03",
            title: "QUẢN LÝ TÀI KHOẢN",
            systemIcon: "person.2.fill",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "services",
            code: "04",
            title: "QUẢN LÝ DỊCH VỤ",
            systemIcon: "shippingbox.fill",
            accentColor: ZeroTheme.hazardYellow
        ),
        ZeroMenuModule(
            id: "config",
            code: "05",
            title: "CẤU HÌNH SERVER & KEYCHAIN VAULT",
            systemIcon: "gearshape.2.fill",
            accentColor: ZeroTheme.cyan
        ),
        ZeroMenuModule(
            id: "updates",
            code: "06",
            title: "THÔNG BÁO & PUSH REALTIME",
            systemIcon: "megaphone.fill",
            accentColor: ZeroTheme.amber
        ),
        ZeroMenuModule(
            id: "mailbox",
            code: "07",
            title: "HỘP THƯ BẢO MẬT",
            systemIcon: "shield.lefthalf.filled",
            accentColor: ZeroTheme.slate
        )
    ]

    init() {
        self.deviceID = ZeroKeychain.persistentDeviceID()
        if let savedRaw = UserDefaults.standard.string(forKey: Self.themeDefaultsKey),
           let savedTheme = ZeroHUDTheme(rawValue: savedRaw) {
            self.currentTheme = savedTheme
        }
        reloadFromKeychain()
    }

    var palette: ZeroHUDPalette {
        ZeroHUDPalette.resolve(theme: currentTheme, phase: powerPhase)
    }

    func selectTheme(_ theme: ZeroHUDTheme) {
        guard currentTheme != theme else { return }
        ZeroHaptics.light()
        withAnimation(.easeInOut(duration: 0.24)) {
            currentTheme = theme
        }
        UserDefaults.standard.set(theme.rawValue, forKey: Self.themeDefaultsKey)
        showToast("HUD ENGINE · \(theme.label) MODE")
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

    var statusLabel: String {
        switch powerPhase {
        case .lockdown:
            return "SEV-1 BLACKOUT"
        case .countdown:
            return "KILLSWITCH ARMED"
        case .online:
            switch connectionState {
            case .unconfigured: return "CHƯA CẤU HÌNH"
            case .online:       return "SERVER ONLINE"
            case .offline:      return "MẤT KẾT NỐI"
            case .maintenance:  return "SEV-1 BLACKOUT"
            }
        }
    }

    var statusColor: Color {
        switch powerPhase {
        case .lockdown:
            return ZeroTheme.red
        case .countdown:
            return ZeroTheme.hazardYellow
        case .online:
            switch connectionState {
            case .unconfigured: return ZeroTheme.textMuted
            case .online:       return palette.primaryAccent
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
                return "INDEFINITE"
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
    func openModule(id: String) {
        if let mod = modules.first(where: { $0.id == id }) {
            openModule(mod)
        }
    }

    func openModule(_ module: ZeroMenuModule) {
        ZeroHaptics.light()
        if module.id == "accounts" {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                isDetailExpanded = false
                activeSection = .accounts
            }
        } else if module.id == "power" {
            withAnimation(.spring(response: 0.34, dampingFraction: 0.86)) {
                isDetailExpanded = false
                activeSection = .power
            }
        } else if module.id == "config" {
            withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
                isDetailExpanded = true
            }
        } else {
            showToast("[\(module.code)] \(module.title) · Chưa mở mục con")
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
        showToast("SAVED · \(template.tabTitle)")
    }

    func resetCustomNotice(for template: ZeroNoticeTemplate) {
        customNoticeHeadlines.removeValue(forKey: template)
        customNoticeBodies.removeValue(forKey: template)
        ZeroHaptics.light()
        showToast("RESET DEFAULT BROADCAST")
    }

    func triggerShutdownFromSlider() {
        if selectedGracePreset == .immediate {
            engageLockdownImmediately()
        } else {
            startGraceCountdown(seconds: selectedGracePreset.rawValue)
        }
    }

    func startGraceCountdown(seconds: Int) {
        powerTimerTask?.cancel()
        graceRemainingSeconds = max(1, seconds)
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .countdown
        }
        ZeroHaptics.warning()
        showToast("KILLSWITCH ARMED · T-MINUS \(ZeroClockFormat.mmss(graceRemainingSeconds))")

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

    func cancelGraceCountdown() {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        graceRemainingSeconds = selectedGracePreset.rawValue
        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .online
        }
        ZeroHaptics.success()
        showToast("SEQUENCE ABORTED · REACTOR ONLINE")
    }

    func engageLockdownImmediately() {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        maintenanceRemainingSeconds = selectedMaintenanceDuration.rawValue

        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .lockdown
        }
        ZeroHaptics.error()
        showToast("SEV-1 BLACKOUT · ALL CLIENTS SEALED")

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
                        self.showToast("BLACKOUT COMPLETE · AWAITING OVERRIDE")
                    }
                    return
                }
            }
        }
    }

    func reopenServerFromLockdown(autoTriggered: Bool = false) {
        powerTimerTask?.cancel()
        powerTimerTask = nil
        graceRemainingSeconds = selectedGracePreset.rawValue
        maintenanceRemainingSeconds = selectedMaintenanceDuration.rawValue

        withAnimation(.spring(response: 0.36, dampingFraction: 0.84)) {
            powerPhase = .online
        }
        ZeroHaptics.success()
        showToast(autoTriggered ? "AUTO-RESTORE · REACTOR CORE ONLINE" : "OVERRIDE ACCEPTED · ALL CLIENTS UNLOCKED")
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
