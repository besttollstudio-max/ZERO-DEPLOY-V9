import SwiftUI
import UIKit

enum ZeroHUDTheme: String, CaseIterable, Identifiable {
    case tactical = "tactical"

    var id: String { rawValue }

    var label: String { "TACTICAL" }
    var hubSubtitle: String { "TAC-OPS // CORE" }
    var topMicroHeader: String { "OPERATIONS CONTROL CENTER · LEVEL-01 · SECURITY DIRECTIVE" }
    var hubBannerTitle: String { "TACTICAL DIRECTIVE: EXECUTIVE OPERATIONS CONTROL" }
    var footerBannerTitle: String { "TACTICAL COMMAND CORE v1.4.0 · ENCRYPTED COMBAT PROTOCOL" }
    var cornerBracketWidth: CGFloat { 1.6 }
    var cornerBracketLength: CGFloat { 11 }
    var chamferSize: CGFloat { 10 }
}

struct ZeroHUDPalette {
    let theme: ZeroHUDTheme
    let phase: ZeroPowerPhase

    var isHazardOverride: Bool {
        phase.isHazardVisible
    }

    var primaryAccent: Color {
        if phase == .lockdown { return ZeroTheme.red }
        return ZeroTheme.hazardYellow
    }

    var secondaryAccent: Color {
        if phase == .lockdown { return ZeroTheme.neonRed }
        return ZeroTheme.red
    }

    var tertiaryAccent: Color {
        ZeroTheme.amber
    }

    var cardBorder: Color {
        if phase == .lockdown { return ZeroTheme.red }
        return ZeroTheme.goldBorder
    }

    var activeBorder: Color {
        phase == .lockdown ? ZeroTheme.red : ZeroTheme.hazardYellow
    }

    var bracketColor: Color {
        phase == .lockdown ? ZeroTheme.red : ZeroTheme.hazardYellow
    }

    var secondaryBracketColor: Color {
        ZeroTheme.red
    }

    var badgeBg: Color {
        phase == .lockdown ? ZeroTheme.badgeRedBg : ZeroTheme.badgeAmberBg
    }

    var cardTintBackground: Color {
        if phase == .lockdown { return ZeroTheme.bgCrimsonDeep }
        if phase == .countdown { return ZeroTheme.bgOliveDeep }
        return ZeroTheme.bgInner
    }

    static func resolve(theme: ZeroHUDTheme, phase: ZeroPowerPhase) -> ZeroHUDPalette {
        ZeroHUDPalette(theme: theme, phase: phase)
    }
}

enum ZeroTheme {
    // Deep matte obsidian & military armor fills
    static let bgOuter        = Color(red: 9/255, green: 10/255, blue: 13/255)    // #090A0D
    static let bgInner        = Color(red: 16/255, green: 16/255, blue: 18/255)   // #101012
    static let bgArmorDeep    = Color(red: 12/255, green: 12/255, blue: 14/255)   // #0C0C0E
    static let bgCrimsonDeep  = Color(red: 28/255, green: 10/255, blue: 12/255)   // #1C0A0C
    static let bgCrimsonCard  = Color(red: 36/255, green: 11/255, blue: 14/255)   // #240B0E
    static let bgOliveDeep    = Color(red: 23/255, green: 20/255, blue: 13/255)   // #17140D
    static let bgRustDeep     = Color(red: 30/255, green: 15/255, blue: 11/255)   // #1E0F0B
    static let bgRow          = Color(red: 22/255, green: 22/255, blue: 26/255)   // #16161A
    static let bgInput        = Color(red: 26/255, green: 26/255, blue: 32/255)   // #1A1A20
    static let bgAvatar       = Color(red: 34/255, green: 30/255, blue: 26/255)   // #221E1A

    // Badges
    static let badgeRedBg     = Color(red: 48/255, green: 14/255, blue: 18/255)   // #300E12
    static let badgeGreenBg   = Color(red: 14/255, green: 44/255, blue: 30/255)   // #0E2C1E
    static let badgeCyanBg    = Color(red: 14/255, green: 40/255, blue: 52/255)   // #0E2834
    static let badgeAmberBg   = Color(red: 48/255, green: 34/255, blue: 10/255)   // #30220A
    static let badgePurpleBg  = Color(red: 42/255, green: 16/255, blue: 58/255)   // #2A103A

    // Tactical Armor Borders
    static let goldBorder     = Color(red: 196/255, green: 154/255, blue: 38/255) // #C49A26
    static let goldDimBorder  = Color(red: 138/255, green: 108/255, blue: 30/255) // #8A6C1E
    static let rustBorder     = Color(red: 184/255, green: 74/255, blue: 42/255)  // #B84A2A
    static let crimsonBorder  = Color(red: 196/255, green: 48/255, blue: 52/255)  // #C43034
    static let borderOuter    = Color(red: 52/255, green: 48/255, blue: 42/255)
    static let borderCard     = Color(red: 64/255, green: 56/255, blue: 42/255)
    static let borderRow      = Color(red: 52/255, green: 48/255, blue: 44/255)
    static let borderActive   = Color(red: 196/255, green: 154/255, blue: 38/255)
    static let borderRed      = Color(red: 210/255, green: 52/255, blue: 60/255)
    static let borderGreen    = Color(red: 52/255, green: 182/255, blue: 120/255)
    static let borderCyan     = Color(red: 56/255, green: 168/255, blue: 206/255)
    static let borderAmber    = Color(red: 212/255, green: 154/255, blue: 34/255)
    static let borderPurple   = Color(red: 168/255, green: 62/255, blue: 224/255)
    static let hairline       = Color(red: 46/255, green: 40/255, blue: 34/255)

    // Typography
    static let textMuted      = Color(red: 146/255, green: 136/255, blue: 120/255)
    static let textSecondary  = Color(red: 192/255, green: 182/255, blue: 164/255)
    static let textPrimary    = Color(red: 234/255, green: 230/255, blue: 222/255)
    static let textWhite      = Color(red: 252/255, green: 251/255, blue: 248/255)

    // Accents
    static let green          = Color(red: 52/255, green: 242/255, blue: 152/255)  // #34F298
    static let neonGreen      = Color(red: 112/255, green: 255/255, blue: 188/255)
    static let cyan           = Color(red: 86/255, green: 214/255, blue: 248/255)  // #56D6F8
    static let amber          = Color(red: 255/255, green: 184/255, blue: 38/255)  // #FFB826
    static let hazardYellow   = Color(red: 250/255, green: 204/255, blue: 21/255)  // #FACC15
    static let emberOrange    = Color(red: 244/255, green: 108/255, blue: 42/255)  // #F46C2A
    static let slate          = Color(red: 154/255, green: 162/255, blue: 176/255)
    static let red            = Color(red: 255/255, green: 58/255, blue: 62/255)   // #FF3A3E
    static let neonRed        = Color(red: 255/255, green: 112/255, blue: 114/255) // #FF7072
    static let quantumLilac   = Color(red: 214/255, green: 128/255, blue: 255/255)
}

enum ZeroHaptics {
    static func soft() {
        let gen = UIImpactFeedbackGenerator(style: .soft)
        gen.impactOccurred()
    }
    static func light() {
        let gen = UIImpactFeedbackGenerator(style: .light)
        gen.impactOccurred()
    }
    static func heavy() {
        let gen = UIImpactFeedbackGenerator(style: .heavy)
        gen.impactOccurred()
    }
    static func success() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.success)
    }
    static func warning() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.warning)
    }
    static func error() {
        let gen = UINotificationFeedbackGenerator()
        gen.notificationOccurred(.error)
    }
}
