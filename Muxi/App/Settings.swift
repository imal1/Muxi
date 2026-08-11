import SwiftUI

/// Settings live in user defaults and reach the terminal through the
/// representable's update path; there is no settings model object.
enum SettingsKey {
    static let language = "settings.language"
    static let theme = "settings.theme"
    static let scrollbackRows = "settings.scrollbackRows"
    static let fontFace = "settings.fontFace"
    static let fontSize = "settings.fontSize"
    static let stickyModifiers = "settings.stickyModifiers"
    static let optionAsMeta = "settings.optionAsMeta"
    static let appLock = "settings.appLock"
    static let keyPresence = "settings.keyPresence"
}

enum SettingsDefault {
    static let language = AppLanguage.chinese
    static let theme = AppTheme.day
    static let scrollbackRows = 5000
    static let fontFace = TerminalFontFace.system
    static let fontSize = 14.0
    static let stickyModifiers = true
    static let optionAsMeta = true
    /// Off: the app opens without a check. The door is worth offering, but it is
    /// the weaker half of the two and pretending otherwise would be the point of
    /// the ticket that asked for both.
    static let appLock = false
    /// On: the Keychain itself refuses to hand over a private key until the user
    /// is present. This is the boundary, so it holds unless the user turns it off.
    static let keyPresence = true
    static let scrollbackChoices = [1000, 5000, 10_000, 50_000]
    /// The five the design offers, not a slider's eleven.
    static let fontSizeChoices = [12, 13, 14, 16, 18]
}

/// The app's language, chosen here rather than inherited from the phone. A user
/// whose device is in English may still want Muxi in Chinese, which is why the
/// design draws a control for it at all.
///
/// The raw values are the localisation identifiers, so the choice is also the
/// `Locale` the root injects.
enum AppLanguage: String, CaseIterable, Identifiable {
    case chinese = "zh-Hans"
    case english = "en"

    var id: String { rawValue }

    /// Each name is written in its own language: a user who cannot read the
    /// current one still has to find the other.
    var label: String {
        switch self {
        case .chinese: return "中文"
        case .english: return "English"
        }
    }

    var locale: Locale { Locale(identifier: rawValue) }

    /// For the two places that are not views and still put words in front of the
    /// user: the Face ID prompts. Neither can read the environment the root
    /// injects, and a catalogue lookup on its own follows the device rather than
    /// the app.
    static var stored: AppLanguage {
        UserDefaults.standard.string(forKey: SettingsKey.language)
            .flatMap(AppLanguage.init(rawValue:)) ?? SettingsDefault.language
    }
}
