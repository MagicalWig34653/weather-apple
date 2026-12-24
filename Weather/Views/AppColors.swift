import SwiftUI
import UIKit

/// Colours with a checked contrast of at least 4.5 : 1 (WCAG 1.4.3) on the sheet, card and wizard backgrounds.
/// The system cyan, orange and secondary grey stay below 3.5 : 1 in light mode (HIG review, finding F4).
extension Color {
    /// Tint of actions and links.
    static let accentAction = adaptive(light: 0x00697A, dark: 0x5AD2F5)
    /// Fill of the prominent button; white text on it, the same in both appearances.
    static let accentFill = adaptive(light: 0x00697A, dark: 0x00697A)
    /// Warning and error text.
    static let warningText = adaptive(light: 0x9A4600, dark: 0xFF9F0A)
    /// Footnotes, sources and hints.
    static let secondaryText = adaptive(light: 0x56565C, dark: 0xB4B4BB)

    private static func adaptive(light: UInt32, dark: UInt32) -> Color {
        Color(UIColor { traits in
            let hex = traits.userInterfaceStyle == .dark ? dark : light
            return UIColor(red: CGFloat((hex >> 16) & 0xFF) / 255, green: CGFloat((hex >> 8) & 0xFF) / 255,
                           blue: CGFloat(hex & 0xFF) / 255, alpha: 1)
        })
    }
}
