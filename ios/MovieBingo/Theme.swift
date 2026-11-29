import SwiftUI
import UIKit

/// Colors and type, matching the web version. Every color has a light and a dark value.
enum Theme {
    static let background = Color(light: 0xE9F0F4, dark: 0x0E1824)
    static let paper = Color(light: 0xFFFFFF, dark: 0x162434)
    static let ink = Color(light: 0x1B2B3A, dark: 0xE7EEF3)
    static let muted = Color(light: 0x586B7A, dark: 0x95A8B7)
    static let line = Color(light: 0xC8D6DF, dark: 0x2A3E52)
    static let pine = Color(light: 0x1E5B47, dark: 0x62BC95)
    static let berry = Color(light: 0xB3213A, dark: 0xE85A72)
    static let berrySoft = Color(light: 0xF6DCE1, dark: 0x43202B)
    static let gold = Color(light: 0xD9A532, dark: 0xF0C766)
    static let goldSoft = Color(light: 0xFBEFCF, dark: 0x3D3320)
    /// Christmas Miracle blue, for the free square picked with the card's miracle.
    static let miracle = Color(light: 0x2C6BD1, dark: 0x6EA8FF)
    static let miracleSoft = Color(light: 0xDCE8FB, dark: 0x1C2D4B)
    static let snow = Color(light: 0xFFFFFF, dark: 0xE6F0FA)

    /// Two-player colors. Both keep white text readable in light and dark.
    static let playerOne = Color(light: 0xB3213A, dark: 0xC93A54)
    static let playerTwo = Color(light: 0x1E6E8C, dark: 0x2A86A8)

    static func playerColor(_ player: Int) -> Color {
        player == 0 ? playerOne : playerTwo
    }

    /// Snell Roundhand ships with iOS, so the script title needs no bundled font.
    static func display(_ size: CGFloat, relativeTo style: Font.TextStyle = .largeTitle) -> Font {
        .custom("SnellRoundhand-Bold", size: size, relativeTo: style)
    }

    static func body(_ style: Font.TextStyle, weight: Font.Weight = .regular) -> Font {
        .system(style, design: .rounded, weight: weight)
    }
}

extension Color {
    init(light: UInt32, dark: UInt32) {
        self.init(uiColor: UIColor { traits in
            UIColor(hex: traits.userInterfaceStyle == .dark ? dark : light)
        })
    }
}

extension UIColor {
    convenience init(hex: UInt32) {
        self.init(
            red: CGFloat((hex >> 16) & 0xFF) / 255,
            green: CGFloat((hex >> 8) & 0xFF) / 255,
            blue: CGFloat(hex & 0xFF) / 255,
            alpha: 1
        )
    }
}
