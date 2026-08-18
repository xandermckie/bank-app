/// X Credit Union — semantic color, type, and spacing tokens.
/// Views must use these names, not raw hex, so contrast can be audited in one place.
import SwiftUI
import UIKit

/// Brand and surface colors with light/dark pairs that meet WCAG 2.2 AA for text.
enum XCUTheme {
    /// Navy used for chrome, primary buttons, and selected navigation.
    static let primary = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.49, green: 0.64, blue: 0.84, alpha: 1) // #7EA2D6 on dark
            : UIColor(red: 0, green: 26 / 255, blue: 65 / 255, alpha: 1) // #001A41
    })

    /// Fill for large navy regions (login hero, primary button) — stays navy in both modes.
    static let primaryFill = Color(red: 0, green: 26 / 255, blue: 65 / 255)

    static let onPrimary = Color.white

    /// First-responder red for badges and destructive actions. Contrast ≥ 4.5:1 on white.
    static let brandRed = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.98, green: 0.44, blue: 0.40, alpha: 1) // #F97066
            : UIColor(red: 180 / 255, green: 35 / 255, blue: 24 / 255, alpha: 1) // #B42318
    })

    static let onRed = Color.white

    static let background = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 7 / 255, green: 11 / 255, blue: 20 / 255, alpha: 1)
            : UIColor(red: 244 / 255, green: 246 / 255, blue: 249 / 255, alpha: 1)
    })

    static let surface = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 18 / 255, green: 26 / 255, blue: 43 / 255, alpha: 1)
            : UIColor.white
    })

    static let foreground = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 248 / 255, green: 250 / 255, blue: 252 / 255, alpha: 1)
            : UIColor(red: 11 / 255, green: 21 / 255, blue: 36 / 255, alpha: 1)
    })

    static let muted = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 148 / 255, green: 163 / 255, blue: 184 / 255, alpha: 1)
            : UIColor(red: 92 / 255, green: 107 / 255, blue: 128 / 255, alpha: 1)
    })

    static let border = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 42 / 255, green: 53 / 255, blue: 72 / 255, alpha: 1)
            : UIColor(red: 215 / 255, green: 222 / 255, blue: 232 / 255, alpha: 1)
    })

    static let success = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 61 / 255, green: 220 / 255, blue: 151 / 255, alpha: 1)
            : UIColor(red: 14 / 255, green: 122 / 255, blue: 74 / 255, alpha: 1)
    })

    static let cardRadius: CGFloat = 12
    static let buttonHeight: CGFloat = 52
    static let spacing: CGFloat = 8
}

/// Shared animation that collapses when the member asked for reduced motion.
enum XCUMotion {
    /// Returns a short ease-out animation, or `nil` when Reduce Motion is on.
    static func standard(_ reduce: Bool) -> Animation? {
        reduce ? nil : .easeOut(duration: 0.2)
    }
}
