import SwiftUI
import UIKit

enum BeatTheme {
    static let paper = Color.adaptive(light: 0xFAFAFE, dark: 0x12121C)
    static let surface = Color.adaptive(light: 0xF0EFF8, dark: 0x1C1C2C)
    static let card = Color.adaptive(light: 0xFFFFFF, dark: 0x222234)
    static let ink = Color.adaptive(light: 0x1B1934, dark: 0xF5F3FF)
    static let muted = Color.adaptive(light: 0x55546B, dark: 0xBCBCD0)
    static let border = Color.adaptive(light: 0xE4E2F0, dark: 0x3A394F)
    static let accent = Color.adaptive(light: 0x5545C9, dark: 0xB4AAFF)
    static let accentLight = Color.adaptive(light: 0xE2DDFB, dark: 0x5C4E9A)
    static let gold = Color.adaptive(light: 0xF1B194, dark: 0xF1B194)

    static let brandDark = Color(hex: 0x19172F)
    static let primaryAction = Color.adaptive(light: 0x5545C9, dark: 0xB4AAFF)
    static let primaryActionText = Color.adaptive(light: 0xFFFFFF, dark: 0x1B1934)
    static let moodPanel = Color.adaptive(light: 0xF0EDFD, dark: 0x25223B)
    static let moodCanvas = Color.adaptive(light: 0xFFFFFF, dark: 0x302C48)
    static let moodButton = Color.adaptive(light: 0xFFFFFF, dark: 0x302C48)
    static let moodBorder = Color.adaptive(light: 0xDED8F6, dark: 0x494060)
}

enum BeatFont {
    static func regular(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size)
    }

    static func light(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size).weight(.light)
    }

    static func medium(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size).weight(.medium)
    }

    static func semibold(_ size: CGFloat) -> Font {
        .custom("Inter-Regular", size: size).weight(.semibold)
    }

    static func italic(_ size: CGFloat) -> Font {
        .custom("Inter-Italic_Light-Italic", size: size)
    }

    static let body = regular(16)
}

extension Color {
    static func adaptive(light: UInt, dark: UInt) -> Color {
        Color(
            UIColor { traits in
                UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
            }
        )
    }

    init(hex: UInt, alpha: Double = 1) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: alpha
        )
    }
}

private extension UIColor {
    convenience init(hex: UInt) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
