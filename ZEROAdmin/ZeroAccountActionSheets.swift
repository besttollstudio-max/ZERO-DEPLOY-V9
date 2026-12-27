import SwiftUI

struct ZeroAccountSheetHost: View {
    @ObservedObject var store: ZeroAdminStore
    let kind: AccountSheetKind

    var body: some View {
        Group {
            switch kind {
            case .create:
                CreateAccountSheet(store: store)
            case .edit(let id):
                if let acc = store.account(by: id) {
                    EditAccountSheet(store: store, account: acc)
                }
            case .balance(let id):
                if let acc = store.account(by: id) {
                    BalanceAdjustSheet(store: store, account: acc)
                }
            case .orders(let id):
                if let acc = store.account(by: id) {
                    AccountOrdersSheet(account: acc)
                }
            case .notify(let id):
                if let acc = store.account(by: id) {
                    SendNotifySheet(store: store, account: acc)
                }
            case .password(let id):
                if let acc = store.account(by: id) {
                    ResetPasswordSheet(store: store, account: acc)
                }
            }
        }
        .preferredColorScheme(.dark)
    }
}

// MARK: - Shared Dark Sheet Components
private struct SheetHeader: View {
    let title: String
    let subtitle: String?
    let onClose: () -> Void

    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 13.5, weight: .bold, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                if let sub = subtitle, !sub.isEmpty {
                    Text(sub)
                        .font(.system(size: 11, weight: .regular, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted)
                }
            }
            Spacer()
            Button(action: onClose) {
                Text("Đóng")
                    .font(.system(size: 11.5, weight: .medium, design: .monospaced))
                    .foregroundColor(ZeroTheme.textSecondary)
                    .padding(.horizontal, 10)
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
    }
}

private struct DarkField: View {
    let label: String
    let placeholder: String
    @Binding var text: String
    var keyboard: UIKeyboardType = .default

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text(label)
                .font(.system(size: 11, weight: .medium, design: .monospaced))
                .foregroundColor(ZeroTheme.textMuted)
            ZStack(alignment: .leading) {
                if text.isEmpty {
                    Text(placeholder)
                        .font(.system(size: 12.5, design: .monospaced))
                        .foregroundColor(ZeroTheme.textMuted.opacity(0.75))
                }
                TextField("", text: $text)
                    .font(.system(size: 12.5, design: .monospaced))
                    .foregroundColor(ZeroTheme.textWhite)
                    .keyboardType(keyboard)
                    .autocorrectionDisabled(true)
                    .textInputAutocapitalization(.never)
            }
            .padding(.horizontal, 11)
            .padding(.vertical, 10)
            .background(ZeroTheme.bgInput)
            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
            )
        }
    }
}

// MARK: - 1. Create Account Sheet
private struct CreateAccountSheet: View {
    @ObservedObject var store: ZeroAdminStore
    @Environment(\.dismiss) private var dismiss

    @State private var username: String = ""
    @State private var email: String = ""
    @State private var phone: String = ""
    @State private var tier: String = "Thành viên"
    @State private var balanceText: String = "0"

    private let tiers = ["Thành viên", "VIP 1", "VIP 2", "VIP 3"]

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SheetHeader(title: "TẠO TÀI KHOẢN MỚI", subtitle: "Thêm tài khoản vào danh sách quản lý") {
                        dismiss()
                    }

                    DarkField(label: "Username *", placeholder: "vd: linhchi_vip", text: $username)
                    DarkField(label: "Email", placeholder: "vd: linhchi@gmail.com", text: $email, keyboard: .emailAddress)
                    DarkField(label: "Số điện thoại", placeholder: "vd: 0988 123 456", text: $phone, keyboard: .phonePad)
                    DarkField(label: "Số dư ban đầu (VNĐ)", placeholder: "0", text: $balanceText, keyboard: .numberPad)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cấp bậc")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        HStack(spacing: 6) {
                            ForEach(tiers, id: \.self) { item in
                                let selected = tier == item
                                Button {
                                    tier = item
                                } label: {
                                    Text(item)
                                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                        .foregroundColor(selected ? ZeroTheme.cyan : ZeroTheme.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(selected ? ZeroTheme.badgeCyanBg : ZeroTheme.bgRow)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .strokeBorder(selected ? ZeroTheme.borderCyan : ZeroTheme.borderRow, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        let initial = Int(balanceText.filter { $0.isNumber }) ?? 0
                        store.createAccount(
                            username: username,
                            email: email,
                            phone: phone,
                            tier: tier,
                            initialBalance: initial
                        )
                        dismiss()
                    } label: {
                        Text("Tạo Tài Khoản Ngay")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.green)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(ZeroTheme.badgeGreenBg)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ZeroTheme.borderGreen, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .disabled(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .opacity(username.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
    }
}

// MARK: - 2. Edit Account Sheet
private struct EditAccountSheet: View {
    @ObservedObject var store: ZeroAdminStore
    let account: ZeroAccount
    @Environment(\.dismiss) private var dismiss

    @State private var username: String
    @State private var email: String
    @State private var phone: String
    @State private var tier: String
    @State private var securityStatus: String

    private let tiers = ["Thành viên", "VIP 1", "VIP 2", "VIP 3"]

    init(store: ZeroAdminStore, account: ZeroAccount) {
        self.store = store
        self.account = account
        _username = State(initialValue: account.username)
        _email = State(initialValue: account.email)
        _phone = State(initialValue: account.phone)
        _tier = State(initialValue: account.tier)
        _securityStatus = State(initialValue: account.securityStatus)
    }

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SheetHeader(title: "SỬA TÀI KHOẢN", subtitle: "UID \(account.uid) · \(account.username)") {
                        dismiss()
                    }

                    DarkField(label: "Username", placeholder: "Username", text: $username)
                    DarkField(label: "Email", placeholder: "Email", text: $email, keyboard: .emailAddress)
                    DarkField(label: "Số điện thoại", placeholder: "SĐT", text: $phone, keyboard: .phonePad)
                    DarkField(label: "Ghi chú trạng thái", placeholder: "Hoạt động (Đã bảo mật)", text: $securityStatus)

                    VStack(alignment: .leading, spacing: 6) {
                        Text("Cấp bậc")
                            .font(.system(size: 11, weight: .medium, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                        HStack(spacing: 6) {
                            ForEach(tiers, id: \.self) { item in
                                let selected = tier == item
                                Button {
                                    tier = item
                                } label: {
                                    Text(item)
                                        .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                        .foregroundColor(selected ? ZeroTheme.amber : ZeroTheme.textSecondary)
                                        .frame(maxWidth: .infinity)
                                        .padding(.vertical, 8)
                                        .background(selected ? ZeroTheme.badgeAmberBg : ZeroTheme.bgRow)
                                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                        .overlay(
                                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                                .strokeBorder(selected ? ZeroTheme.borderAmber : ZeroTheme.borderRow, lineWidth: 1)
                                        )
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    Button {
                        store.updateAccount(
                            id: account.id,
                            username: username,
                            email: email,
                            phone: phone,
                            tier: tier,
                            securityStatus: securityStatus
                        )
                        dismiss()
                    } label: {
                        Text("Lưu Thay Đổi")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundColor(ZeroTheme.cyan)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(ZeroTheme.badgeCyanBg)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(ZeroTheme.borderCyan, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
    }
}

// MARK: - 3. Balance Adjust Sheet
private struct BalanceAdjustSheet: View {
    @ObservedObject var store: ZeroAdminStore
    let account: ZeroAccount
    @Environment(\.dismiss) private var dismiss

    @State private var isAdding: Bool = true
    @State private var amountText: String = "100000"
    @State private var note: String = ""

    private let presets = [50_000, 100_000, 200_000, 500_000]

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SheetHeader(
                        title: "CỘNG / TRỪ SỐ DƯ VÍ",
                        subtitle: "\(account.username) · Hiện có \(ZeroFormatter.vnd(account.balance))"
                    ) {
                        dismiss()
                    }

                    HStack(spacing: 8) {
                        modeButton(title: "+ Cộng tiền", active: isAdding, color: ZeroTheme.green, bg: ZeroTheme.badgeGreenBg, border: ZeroTheme.borderGreen) {
                            isAdding = true
                        }
                        modeButton(title: "- Trừ tiền", active: !isAdding, color: ZeroTheme.red, bg: ZeroTheme.badgeRedBg, border: ZeroTheme.borderRed) {
                            isAdding = false
                        }
                    }

                    DarkField(label: "Số tiền (VNĐ)", placeholder: "100000", text: $amountText, keyboard: .numberPad)

                    HStack(spacing: 6) {
                        ForEach(presets, id: \.self) { val in
                            Button {
                                amountText = "\(val)"
                            } label: {
                                Text("\(val / 1000)k")
                                    .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                    .foregroundColor(ZeroTheme.textPrimary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 8)
                                    .background(ZeroTheme.bgRow)
                                    .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 8, style: .continuous)
                                            .strokeBorder(ZeroTheme.borderRow, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }

                    DarkField(label: "Lý do / Ghi chú", placeholder: "vd: Nạp chuyển khoản ngân hàng", text: $note)

                    Button {
                        let raw = Int(amountText.filter { $0.isNumber }) ?? 0
                        guard raw > 0 else { return }
                        store.adjustBalance(id: account.id, delta: isAdding ? raw : -raw, note: note)
                        dismiss()
                    } label: {
                        Text(isAdding ? "Xác Nhận Cộng Tiền" : "Xác Nhận Trừ Tiền")
                            .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                            .foregroundColor(isAdding ? ZeroTheme.green : ZeroTheme.red)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(isAdding ? ZeroTheme.badgeGreenBg : ZeroTheme.badgeRedBg)
                            .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                            .overlay(
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .strokeBorder(isAdding ? ZeroTheme.borderGreen : ZeroTheme.borderRed, lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .padding(.top, 4)
                }
                .padding(16)
            }
        }
    }

    private func modeButton(title: String, active: Bool, color: Color, bg: Color, border: Color, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 12, weight: .semibold, design: .monospaced))
                .foregroundColor(active ? color : ZeroTheme.textMuted)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 10)
                .background(active ? bg : ZeroTheme.bgRow)
                .clipShape(RoundedRectangle(cornerRadius: 9, style: .continuous))
                .overlay(
                    RoundedRectangle(cornerRadius: 9, style: .continuous)
                        .strokeBorder(active ? border : ZeroTheme.borderRow, lineWidth: 1)
                )
        }
        .buttonStyle(.plain)
    }
}

// MARK: - 4. Account Orders Sheet
private struct AccountOrdersSheet: View {
    let account: ZeroAccount
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            VStack(spacing: 12) {
                SheetHeader(
                    title: "LỊCH SỬ ĐƠN HÀNG",
                    subtitle: "\(account.username) · \(account.ordersSummary)"
                ) {
                    dismiss()
                }
                .padding(.horizontal, 16)
                .padding(.top, 16)

                ScrollView {
                    if account.orders.isEmpty {
                        Text("Tài khoản này chưa có đơn hàng nào.")
                            .font(.system(size: 12, design: .monospaced))
                            .foregroundColor(ZeroTheme.textMuted)
                            .padding(.top, 40)
                    } else {
                        VStack(spacing: 8) {
                            ForEach(account.orders) { order in
                                VStack(alignment: .leading, spacing: 6) {
                                    HStack {
                                        Text(order.id)
                                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                                            .foregroundColor(ZeroTheme.cyan)
                                        Spacer()
                                        Text(order.statusText)
                                            .font(.system(size: 10.5, weight: .semibold, design: .monospaced))
                                            .foregroundColor(order.isRunning ? ZeroTheme.amber : ZeroTheme.green)
                                    }

                                    Text(order.serviceName)
                                        .font(.system(size: 12.5, weight: .medium, design: .monospaced))
                                        .foregroundColor(ZeroTheme.textWhite)

                                    HStack {
                                        Text("SL: \(order.quantity) · \(ZeroFormatter.vnd(order.amount))")
                                            .font(.system(size: 11, design: .monospaced))
                                            .foregroundColor(ZeroTheme.textSecondary)
                                        Spacer()
                                        Text(order.createdAt)
                                            .font(.system(size: 10, design: .monospaced))
                                            .foregroundColor(ZeroTheme.textMuted)
                                    }
                                }
                                .padding(12)
                                .background(ZeroTheme.bgInner)
                                .clipShape(RoundedRectangle(cornerRadius: 11, style: .continuous))
                                .overlay(
                                    RoundedRectangle(cornerRadius: 11, style: .continuous)
                                        .strokeBorder(ZeroTheme.borderCard, lineWidth: 1)
                                )
                            }
                        }
                        .padding(.horizontal, 16)
                        .padding(.bottom, 16)
                    }
                }
            }
        }
    }
}

// MARK: - 5. Send Notification Sheet
private struct SendNotifySheet: View {
    @ObservedObject var store: ZeroAdminStore
    let account: ZeroAccount
    @Environment(\.dismiss) private var dismiss

    @State private var message: String = ""

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: "GỬI THÔNG BÁO RIÊNG", subtitle: "Người nhận: \(account.username)") {
                    dismiss()
                }

                DarkField(label: "Nội dung thông báo", placeholder: "Nhập tin nhắn gửi đến tài khoản...", text: $message)

                Button {
                    store.notifyAccount(id: account.id, message: message)
                    dismiss()
                } label: {
                    Text("Gửi Thông Báo")
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.cyan)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(ZeroTheme.badgeCyanBg)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ZeroTheme.borderCyan, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .disabled(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .opacity(message.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? 0.45 : 1.0)

                Spacer()
            }
            .padding(16)
        }
    }
}

// MARK: - 6. Reset Password Sheet
private struct ResetPasswordSheet: View {
    @ObservedObject var store: ZeroAdminStore
    let account: ZeroAccount
    @Environment(\.dismiss) private var dismiss

    @State private var newPassword: String = ""

    var body: some View {
        ZStack {
            ZeroTheme.bgOuter.ignoresSafeArea()
            VStack(alignment: .leading, spacing: 14) {
                SheetHeader(title: "ĐỔI MẬT KHẨU", subtitle: "Tài khoản: \(account.username)") {
                    dismiss()
                }

                DarkField(label: "Mật khẩu mới (tối thiểu 4 ký tự)", placeholder: "Nhập mật khẩu mới...", text: $newPassword)

                Button {
                    store.resetPassword(id: account.id, newPassword: newPassword)
                    dismiss()
                } label: {
                    Text("Cập Nhật Mật Khẩu")
                        .font(.system(size: 12.5, weight: .bold, design: .monospaced))
                        .foregroundColor(ZeroTheme.amber)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(ZeroTheme.badgeAmberBg)
                        .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(ZeroTheme.borderAmber, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
                .disabled(newPassword.trimmingCharacters(in: .whitespacesAndNewlines).count < 4)
                .opacity(newPassword.trimmingCharacters(in: .whitespacesAndNewlines).count < 4 ? 0.45 : 1.0)

                Spacer()
            }
            .padding(16)
        }
    }
}
