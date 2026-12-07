import UIKit

/// R-28: a tint per cat, so the three fixture cats (all `cat.fill`) look different.
/// The fixture stays unchanged; the color is chosen in the UI by cat ID.
enum CatAppearance {
    static func tintColor(forCatID id: String) -> UIColor {
        switch id {
        case "milo": .systemOrange
        case "luna": .systemGray
        case "leo": .systemBrown
        default: .secondaryLabel
        }
    }
}
