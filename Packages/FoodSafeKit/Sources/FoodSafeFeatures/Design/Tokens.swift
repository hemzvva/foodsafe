import SwiftUI

/// Every colour of `02-DESIGN/tokens.json`. A view never writes a literal colour.
public enum Palette {
    // Surfaces
    public static let paper = Color(hex: 0xF6EAD7)
    public static let card = Color(hex: 0xFAF1DE)
    public static let cardSunk = Color(hex: 0xEDE4D3)
    public static let green = Color(hex: 0x47705A)
    public static let greenWash = Color(hex: 0xDCE4C4)
    public static let coralWash = Color(hex: 0xF8D8CB)
    public static let amberWash = Color(hex: 0xFBE6C7)
    public static let blueWash = Color(hex: 0xDAE9EC)

    // Text
    public static let ink = Color(hex: 0x282E28)
    public static let inkSoft = Color(hex: 0x6B604F)
    public static let greenDeep = Color(hex: 0x2E6A4F)
    public static let coralText = Color(hex: 0x9E4033)
    public static let amberText = Color(hex: 0x8A5A14)
    public static let blueText = Color(hex: 0x3A6680)
    public static let onGreen = Color(hex: 0xFBF4E5)

    // Lines
    public static let lineStrong = Color(hex: 0x827460)
    public static let lineSoft = Color(hex: 0xBFB19A)
    public static let greenStroke = Color(hex: 0x2E6A4F)

    // Decorative fills
    public static let peach = Color(hex: 0xF8DCC4)
    public static let orange = Color(hex: 0xE7A34D)
    public static let yellow = Color(hex: 0xF4CE83)
    public static let lavender = Color(hex: 0xDFDAE9)
    public static let greenPale = Color(hex: 0xEAF0DC)
}

/// `COLOUR.md` §3: the variants that name a pair of a surface and its text.
public enum SurfaceVariant: Sendable {
    case plain
    case expiring
    case almostReady
    case swap
    case ready
    case primary

    public var background: Color {
        switch self {
        case .plain: Palette.card
        case .expiring: Palette.coralWash
        case .almostReady: Palette.amberWash
        case .swap: Palette.blueWash
        case .ready: Palette.greenWash
        case .primary: Palette.green
        }
    }

    public var text: Color {
        switch self {
        case .plain: Palette.ink
        case .expiring: Palette.coralText
        case .almostReady: Palette.amberText
        case .swap: Palette.blueText
        case .ready: Palette.greenDeep
        case .primary: Palette.onGreen
        }
    }
}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

/// `DESIGN-SYSTEM.md` §1: space. A view takes a token, never a number.
public enum Space {
    public static let inset: CGFloat = 18
    public static let insetWelcome: CGFloat = 24
    public static let rhythm1: CGFloat = 3
    public static let rhythm2: CGFloat = 5
    public static let rhythm3: CGFloat = 8
    public static let rhythm4: CGFloat = 11
    public static let rhythm5: CGFloat = 14
    public static let rhythm6: CGFloat = 18
    public static let rhythm7: CGFloat = 24
    public static let stack: CGFloat = 8
    public static let tight: CGFloat = 5
    public static let tile: CGFloat = 8
    public static let section: CGFloat = 18
}

/// `DESIGN-SYSTEM.md` §2: shape and line.
public enum ShapeToken {
    public static let card: CGFloat = 15
    public static let row: CGFloat = 14
    public static let tile: CGFloat = 16
    public static let input: CGFloat = 13
    public static let search: CGFloat = 21
    public static let hero: CGFloat = 4
    public static let hair: CGFloat = 0.8
    public static let cardStroke: CGFloat = 1.0
}

/// `DESIGN-SYSTEM.md` §3: the minimums of the components.
public enum ComponentSize {
    public static let primaryButton: CGFloat = 56
    public static let secondaryButton: CGFloat = 48
    public static let field: CGFloat = 48
    public static let searchField: CGFloat = 44
    public static let chip: CGFloat = 40
    public static let pill: CGFloat = 28
    public static let categoryTile: CGFloat = 82
    public static let inventoryRow: CGFloat = 64
    public static let recipeCard: CGFloat = 140
    public static let settingsRow: CGFloat = 64
    public static let alertBanner: CGFloat = 56
    public static let checkbox: CGFloat = 22
    public static let touch: CGFloat = 44
    public static let floatingAdd: CGFloat = 56
}

/// `DESIGN-SYSTEM.md` §4: the tilt of a piece, in degrees. Positive is clockwise.
public enum Tilt {
    public static let screenTitlePool: [Double] = [-1.0, 0.85, -0.65, 0.8, -0.85, 0.75, -0.95, 0.8, -0.65, 0.9, -0.8, 0.65]
    public static let primaryButton: Double = -0.65
    public static let secondaryButton: Double = 0.55
    public static let chip: [Double] = [-0.7, 0.55, -0.35]
    public static let categoryTile: [Double] = [-0.45, 0.55, -0.35, 0.8, 0.3, -0.6, 0.55]
    public static let cardCap: Double = 0.45
    public static let field: Double = 0.25
    public static let thumbnail: Double = 0.7

    /// A card or row alternates between two values by its position in the list, and stops after the tenth.
    public static func card(_ index: Int) -> Double {
        guard index < 10 else { return 0 }
        return index.isMultiple(of: 2) ? -cardCap : cardCap
    }

    public static func screenTitle(_ index: Int) -> Double {
        guard !screenTitlePool.isEmpty else { return 0 }
        let position = ((index % screenTitlePool.count) + screenTitlePool.count) % screenTitlePool.count
        return screenTitlePool[position]
    }

    public static func chip(_ index: Int) -> Double {
        chip[index % chip.count]
    }

    public static func categoryTile(_ index: Int) -> Double {
        categoryTile[index % categoryTile.count]
    }
}
