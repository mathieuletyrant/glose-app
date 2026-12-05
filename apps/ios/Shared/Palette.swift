import SwiftUI
import UIKit

extension Color {
    /// Glose's blue (the logo's ground, #4B4BC8), lighter on a dark screen so that text in it stays readable.
    static let glose = Color(uiColor: UIColor { traits in
        traits.userInterfaceStyle == .dark
            ? UIColor(red: 0.64, green: 0.64, blue: 0.98, alpha: 1)
            : UIColor(red: 0.294, green: 0.294, blue: 0.784, alpha: 1)
    })
}
