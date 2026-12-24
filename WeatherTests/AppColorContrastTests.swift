import SwiftUI
import UIKit
import XCTest
@testable import Weather

/// HIG review finding F4: actions, warnings and small grey text need at least 4.5 : 1 (WCAG 1.4.3).
final class AppColorContrastTests: XCTestCase {
    private func components(_ color: UIColor, _ style: UIUserInterfaceStyle) -> [Double] {
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        color.resolvedColor(with: UITraitCollection(userInterfaceStyle: style)).getRed(&r, green: &g, blue: &b, alpha: &a)
        return [Double(r), Double(g), Double(b)]
    }

    private func luminance(_ rgb: [Double]) -> Double {
        let linear = rgb.map { $0 <= 0.04045 ? $0 / 12.92 : pow(($0 + 0.055) / 1.055, 2.4) }
        return 0.2126 * linear[0] + 0.7152 * linear[1] + 0.0722 * linear[2]
    }

    private func ratio(_ a: [Double], _ b: [Double]) -> Double {
        let (x, y) = (luminance(a), luminance(b))
        return (max(x, y) + 0.05) / (min(x, y) + 0.05)
    }

    private func rgb(_ hex: Int) -> [Double] { [16, 8, 0].map { Double((hex >> $0) & 0xFF) / 255 } }

    func testTextColoursReachTheMinimumContrast() {
        // Light: white row, grouped background, wizard card, red and yellow warning card. Dark: black, sheet row, yellow warning card.
        let backgrounds: [(UIUserInterfaceStyle, [Int])] = [(.light, [0xFFFFFF, 0xF2F2F7, 0xEBF4FF, 0xFBE9E9, 0xFDF8E3]),
                                                             (.dark, [0x000000, 0x1C1C1E, 0x2C2C2E, 0x3A341C])]
        for (style, list) in backgrounds {
            for (name, color) in [("action", Color.accentAction), ("warning", Color.warningText), ("secondary", Color.secondaryText)] {
                for background in list {
                    let value = ratio(components(UIColor(color), style), rgb(background))
                    XCTAssertGreaterThanOrEqual(value, 4.5, "\(name) on \(String(background, radix: 16)), style \(style.rawValue)")
                }
            }
        }
        XCTAssertGreaterThanOrEqual(ratio(components(UIColor(Color.accentFill), .dark), rgb(0xFFFFFF)), 4.5, "white text on the prominent button")
    }
}
