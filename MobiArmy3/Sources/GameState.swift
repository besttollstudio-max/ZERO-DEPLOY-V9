import SwiftUI
import Combine

final class GameState: ObservableObject {
    @Published var screen: AppScreen = .login
    @Published var playerName: String = ""
    @Published var selectedHairIndex: Int = 0
    @Published var selectedOutfitIndex: Int = 0
    @Published var selectedWeaponIndex: Int = 0

    // MOD & Visual Calibration
    @Published var showModPanel: Bool = false
    @Published var spriteScale: Double = 1.0
    @Published var brightnessBoost: Double = 0.08
    @Published var saturationBoost: Double = 1.15
    @Published var manualFrameLock: Bool = false
    @Published var lockedFrameIndex: Int = 0

    // Login preview state
    @Published var loginPreviewMode: LoginPreviewMode = .autoDemo
    @Published var loginFrame: Int = 0
    @Published var loginFacingRight: Bool = true

    // Live FPS readout
    @Published var fpsText: String = "60 FPS, 16 ms"

    // Catalog matching Mobi Army 3 video
    let hairOptions: [HairOption] = [
        HairOption(id: 0, name: "Tóc xanh", hueDegrees: 0, saturation: 1.0, badgeColor: Color(hex: 0x7AB342)),
        HairOption(id: 1, name: "Tóc xám bạc", hueDegrees: 0, saturation: 0.25, badgeColor: Color(hex: 0xC8CDD6)),
        HairOption(id: 2, name: "Tóc tím xanh", hueDegrees: 145, saturation: 1.05, badgeColor: Color(hex: 0x6765A8)),
        HairOption(id: 3, name: "Tóc xám tro", hueDegrees: -25, saturation: 0.45, badgeColor: Color(hex: 0x9E968E)),
        HairOption(id: 4, name: "Tóc vàng", hueDegrees: -48, saturation: 1.25, badgeColor: Color(hex: 0xF2C94C))
    ]

    let outfitOptions: [OutfitOption] = [
        OutfitOption(id: 0, name: "Kaki lính", pack: .khaki, hueDegrees: 0, saturation: 1.0, bonusHP: 400, bonusArmor: 0),
        OutfitOption(id: 1, name: "CYBER", pack: .blue, hueDegrees: 0, saturation: 1.0, bonusHP: 0, bonusArmor: 0),
        OutfitOption(id: 2, name: "Xám ghi", pack: .blue, hueDegrees: 0, saturation: 0.30, bonusHP: 0, bonusArmor: 0),
        OutfitOption(id: 3, name: "Nâu đất", pack: .khaki, hueDegrees: -18, saturation: 1.12, bonusHP: 0, bonusArmor: 0),
        OutfitOption(id: 4, name: "Xanh rêu", pack: .khaki, hueDegrees: 24, saturation: 1.08, bonusHP: 0, bonusArmor: 20),
        OutfitOption(id: 5, name: "Skin Ninja", pack: .ninja, hueDegrees: 0, saturation: 1.0, bonusHP: 500, bonusArmor: 25),
        OutfitOption(id: 6, name: "Iron Man", pack: .iron, hueDegrees: 0, saturation: 1.0, bonusHP: 600, bonusArmor: 40)
    ]

    let weaponOptions: [WeaponOption] = [
        WeaponOption(id: 0, name: "MG42", bulletCount: 3, attack: 70, reloadTime: 350, blastRadius: 26, projectileColor: Color(hex: 0xFFE066), desc: "Ống trụ đầu chóp · 3 viên"),
        WeaponOption(id: 1, name: "K98", bulletCount: 2, attack: 85, reloadTime: 285, blastRadius: 22, projectileColor: Color(hex: 0x56D6F8), desc: "Súng trường báng gỗ · 2 viên"),
        WeaponOption(id: 2, name: "AT4", bulletCount: 1, attack: 115, reloadTime: 320, blastRadius: 42, projectileColor: Color(hex: 0xFF7B47), desc: "Phóng lựu hộp xám · 1 viên")
    ]

    // Auto demo timeline on login screen (exact 17-frame timings from video)
    private var previewTimer: AnyCancellable?
    private var stepElapsedMs: Double = 0
    private var autoSequenceIndex: Int = 0

    // Sequence of (frameIndex, durationMs)
    private let autoSequence: [(Int, Double)] = [
        (0, 120), (1, 200), (0, 120), (1, 200), (0, 120), (1, 200),
        (2, 65), (3, 65), (4, 65), (5, 65), (6, 65), (7, 65), (8, 120),
        (7, 55), (6, 55), (5, 55), (4, 80),
        (9, 65), (10, 65), (11, 65), (12, 65),
        (13, 65), (14, 65), (15, 65), (16, 65),
        (13, 65), (14, 65), (15, 65), (16, 65),
        (12, 65), (11, 65), (10, 65), (9, 65)
    ]

    var currentHair: HairOption { hairOptions[selectedHairIndex] }
    var currentOutfit: OutfitOption { outfitOptions[selectedOutfitIndex] }
    var currentWeapon: WeaponOption { weaponOptions[selectedWeaponIndex] }

    var effectiveHueDegrees: Double {
        if currentOutfit.pack == .ninja || currentOutfit.pack == .iron {
            return 0
        }
        return currentOutfit.hueDegrees + currentHair.hueDegrees * 0.55
    }

    var effectiveSaturation: Double {
        if currentOutfit.pack == .ninja || currentOutfit.pack == .iron {
            return saturationBoost
        }
        return max(0.25, currentOutfit.saturation * currentHair.saturation * saturationBoost)
    }

    var displayedLoginFrame: Int {
        manualFrameLock ? lockedFrameIndex : loginFrame
    }

    static func frameCaption(_ index: Int) -> String {
        switch index {
        case 0: return "F00 · Idle 1 (100ms)"
        case 1: return "F01 · Idle 2 (200ms)"
        case 2: return "F02 · Aim -45°"
        case 3: return "F03 · Aim -22°"
        case 4: return "F04 · Aim 0° Thẳng"
        case 5: return "F05 · Aim +22°"
        case 6: return "F06 · Aim +45° Chéo"
        case 7: return "F07 · Aim +68°"
        case 8: return "F08 · Aim +90° Đứng"
        case 9: return "F09 · Cất 1: Nâng súng"
        case 10: return "F10 · Cất 2: Vắt vai"
        case 11: return "F11 · Cất 3: Gài lưng"
        case 12: return "F12 · Cất 4: Lấy đà"
        case 13: return "F13 · Chạy 1: Thu chân"
        case 14: return "F14 · Chạy 2: Sải rộng"
        case 15: return "F15 · Chạy 3: Tiếp đất"
        case 16: return "F16 · Chạy 4: Đổi bước"
        default: return "F00"
        }
    }

    init() {
        startLoginPreviewLoop()
    }

    func cycleHair() {
        selectedHairIndex = (selectedHairIndex + 1) % hairOptions.count
    }

    func cycleOutfit() {
        selectedOutfitIndex = (selectedOutfitIndex + 1) % outfitOptions.count
    }

    func cycleWeapon() {
        selectedWeaponIndex = (selectedWeaponIndex + 1) % weaponOptions.count
    }

    func cyclePreviewMode(delta: Int) {
        let all = LoginPreviewMode.allCases
        if let idx = all.firstIndex(of: loginPreviewMode) {
            let next = (idx + delta + all.count) % all.count
            loginPreviewMode = all[next]
            stepElapsedMs = 0
            autoSequenceIndex = 0
        }
    }

    func triggerQuickActionPreview() {
        manualFrameLock = false
        loginPreviewMode = .aimSweep
        stepElapsedMs = 0
        autoSequenceIndex = 0
    }

    private func startLoginPreviewLoop() {
        previewTimer = Timer.publish(every: 1.0 / 30.0, on: .main, in: .common)
            .autoconnect()
            .sink { [weak self] _ in
                guard let self = self, self.screen == .login, !self.manualFrameLock else { return }
                self.advanceLoginPreview(dtMs: 33.33)
            }
    }

    private func advanceLoginPreview(dtMs: Double) {
        stepElapsedMs += dtMs
        switch loginPreviewMode {
        case .autoDemo:
            let item = autoSequence[autoSequenceIndex % autoSequence.count]
            loginFrame = item.0
            if stepElapsedMs >= item.1 {
                stepElapsedMs = 0
                autoSequenceIndex = (autoSequenceIndex + 1) % autoSequence.count
            }
        case .idle:
            let seq: [(Int, Double)] = [(0, 120), (1, 220)]
            let item = seq[autoSequenceIndex % seq.count]
            loginFrame = item.0
            if stepElapsedMs >= item.1 {
                stepElapsedMs = 0
                autoSequenceIndex = (autoSequenceIndex + 1) % seq.count
            }
        case .aimSweep:
            let frames = [2, 3, 4, 5, 6, 7, 8, 7, 6, 5, 4, 3]
            loginFrame = frames[autoSequenceIndex % frames.count]
            if stepElapsedMs >= 75 {
                stepElapsedMs = 0
                autoSequenceIndex = (autoSequenceIndex + 1) % frames.count
            }
        case .runLoop:
            let frames = [13, 14, 15, 16]
            loginFrame = frames[autoSequenceIndex % frames.count]
            if stepElapsedMs >= 65 {
                stepElapsedMs = 0
                autoSequenceIndex = (autoSequenceIndex + 1) % frames.count
            }
        }
    }
}
