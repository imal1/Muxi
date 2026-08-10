import SwiftUI

/// Settings live in user defaults and reach the terminal through the
/// representable's update path; there is no settings model object.
enum SettingsKey {
    static let theme = "settings.theme"
    static let scrollbackRows = "settings.scrollbackRows"
    static let fontFace = "settings.fontFace"
    static let fontSize = "settings.fontSize"
    static let stickyModifiers = "settings.stickyModifiers"
    static let optionAsMeta = "settings.optionAsMeta"
}

enum SettingsDefault {
    static let theme = AppTheme.day
    static let scrollbackRows = 5000
    static let fontFace = TerminalFontFace.system
    static let fontSize = 14.0
    static let stickyModifiers = true
    static let optionAsMeta = true
    static let scrollbackChoices = [1000, 5000, 10_000, 50_000]
    /// The five the design offers, not a slider's eleven.
    static let fontSizeChoices = [12, 13, 14, 16, 18]
}
