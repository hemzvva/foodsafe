import SwiftUI

/// The five faces of `02-DESIGN/TYPOGRAPHY.md` §1, by PostScript name.
public enum Face: String, CaseIterable, Sendable {
    case patrickHand = "PatrickHand-Regular"
    case caveatBrush = "CaveatBrush-Regular"
    case kalamLight = "Kalam-Light"
    case kalamRegular = "Kalam-Regular"
    case kalamBold = "Kalam-Bold"

    public var isKalam: Bool {
        self == .kalamLight || self == .kalamRegular || self == .kalamBold
    }
}

/// The twenty-one roles of `TYPOGRAPHY.md` §3.
public enum TextRole: String, CaseIterable, Sendable {
    case wordmarkHero
    case wordmark
    case screenTitle
    case recipeTitle
    case sectionTitle
    case itemTitle
    case button
    case secondaryAction
    case label
    case body
    case reading
    case field
    case metadata
    case caption
    case tabLabel
    case note
    case tagline
    case badge
    case amountDisplay
    case timerDigits
    case timerDigitsSmall

    public var face: Face {
        switch self {
        case .wordmarkHero, .wordmark, .badge, .amountDisplay, .timerDigits, .timerDigitsSmall: .caveatBrush
        case .screenTitle, .recipeTitle, .sectionTitle, .itemTitle, .button, .secondaryAction: .kalamBold
        case .label: .kalamRegular
        case .note, .tagline: .kalamLight
        case .body, .reading, .field, .metadata, .caption, .tabLabel: .patrickHand
        }
    }

    public var size: CGFloat {
        switch self {
        case .wordmarkHero: 64
        case .wordmark: 40
        case .screenTitle: 30
        case .recipeTitle: 34
        case .sectionTitle: 21
        case .itemTitle: 18
        case .button: 18
        case .secondaryAction: 16
        case .label: 16
        case .body: 18
        case .reading: 22
        case .field: 18
        case .metadata: 15
        case .caption: 14
        case .tabLabel: 12
        case .note: 20
        case .tagline: 22
        case .badge: 18
        case .amountDisplay: 28
        case .timerDigits: 64
        case .timerDigitsSmall: 28
        }
    }

    public var style: Font.TextStyle {
        switch self {
        case .wordmarkHero, .wordmark, .recipeTitle, .timerDigits: .largeTitle
        case .screenTitle, .amountDisplay, .timerDigitsSmall: .title
        case .sectionTitle, .reading, .note, .tagline: .title3
        case .itemTitle, .button: .headline
        case .secondaryAction, .label, .badge: .callout
        case .body, .field: .body
        case .metadata: .subheadline
        case .caption, .tabLabel: .footnote
        }
    }

    /// `TYPOGRAPHY.md` §3: the colour of the role where it names one.
    public var color: Color {
        switch self {
        case .wordmarkHero, .wordmark, .tagline, .secondaryAction: Palette.greenDeep
        case .metadata, .caption, .tabLabel: Palette.inkSoft
        case .button: Palette.onGreen
        default: Palette.ink
        }
    }

    /// `TYPOGRAPHY.md` §6: a role is capped where it sits in a fixed row.
    public var maxDynamicTypeSize: DynamicTypeSize? {
        switch self {
        case .label, .badge, .tabLabel: .xxxLarge
        case .timerDigits: .accessibility2
        default: nil
        }
    }

    /// `TYPOGRAPHY.md` §6: Kalam Light is shown only at 20 pt or larger.
    public var minDynamicTypeSize: DynamicTypeSize? {
        switch self {
        case .note, .tagline: .large
        default: nil
        }
    }

    /// TY-05: a Kalam Light role is never smaller than 20 pt.
    public var isKalamLight: Bool { face == .kalamLight }

    /// TY-04: digits are never set in a Kalam face.
    public var acceptsDigits: Bool { !face.isKalam }
}

/// One text of the app, with its face, size, style and line height.
public struct FSText: View {
    private let text: String
    private let role: TextRole
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.legibilityWeight) private var legibilityWeight

    public init(_ text: String, _ role: TextRole) {
        self.text = text
        self.role = role
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.custom(faceName.rawValue, size: role.size, relativeTo: role.style))
            .foregroundStyle(color)
            .lineHeight(role.face.isKalam ? .multiple(factor: 1.25) : nil)
            .dynamicTypeSize(sizeRange)
    }

    /// `TYPOGRAPHY.md` §6: Bold Text maps Kalam Light to Kalam Regular and Kalam Regular to Kalam Bold.
    private var faceName: Face {
        if legibilityWeight != .bold { return role.face }
        switch role.face {
        case Face.kalamLight: return Face.kalamRegular
        case Face.kalamRegular: return Face.kalamBold
        default: return role.face
        }
    }

    /// With Bold Text on, the soft ink becomes ink because Patrick Hand has no bolder cut.
    private var color: Color {
        if legibilityWeight == .bold, role.color == Palette.inkSoft { return Palette.ink }
        return role.color
    }

    private var sizeRange: DynamicTypeSize {
        let lower = role.minDynamicTypeSize ?? .xSmall
        let upper = role.maxDynamicTypeSize ?? .accessibility5
        if dynamicTypeSize < lower { return lower }
        if dynamicTypeSize > upper { return upper }
        return dynamicTypeSize
    }
}

/// A screen title, turned by the tilt of its surface (`DESIGN-SYSTEM.md` §4 rule 3).
public struct ScreenTitle: View {
    private let text: String
    private let index: Int
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    public init(_ text: String, tiltIndex: Int = 0) {
        self.text = text
        self.index = tiltIndex
    }

    public var body: some View {
        Text(verbatim: text)
            .font(.custom(Face.kalamBold.rawValue, size: TextRole.screenTitle.size, relativeTo: .title))
            .foregroundStyle(Palette.ink)
            .lineHeight(.multiple(factor: 1.25))
            .rotationEffect(.degrees(dynamicTypeSize.isAccessibilitySize ? 0 : Tilt.screenTitle(index)))
            .accessibilityAddTraits(.isHeader)
    }
}
