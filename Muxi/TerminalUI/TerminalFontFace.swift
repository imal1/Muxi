import UIKit

/// The monospace faces the design offers, with the design's own notes.
///
/// Only SF Mono ships on iOS. JetBrains Mono, IBM Plex Mono and Space Mono are all
/// third-party files that would have to be bundled with the app, and none of them is
/// in the repository — so they are listed, described, and marked unavailable rather
/// than quietly dropped or silently aliased onto something else. `isBundled` is what
/// the font picker disables a row on.
enum TerminalFontFace: String, CaseIterable, Identifiable {
    case system
    case jetBrainsMono
    case ibmPlexMono
    case spaceMono

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "SF Mono"
        case .jetBrainsMono: return "JetBrains Mono"
        case .ibmPlexMono: return "IBM Plex Mono"
        case .spaceMono: return "Space Mono"
        }
    }

    /// The design's note for each face (lines 447-460).
    var note: String {
        switch self {
        case .system: return "System native"
        case .jetBrainsMono: return "Tall x-height"
        case .ibmPlexMono: return "Slightly rounded"
        case .spaceMono: return "Wide"
        }
    }

    /// The design's default is JetBrains Mono. Until it is bundled, the default is
    /// the one face that is actually on the device.
    var isBundled: Bool {
        familyName == nil || UIFont.familyNames.contains(familyName ?? "")
    }

    private var familyName: String? {
        switch self {
        case .system: return nil
        case .jetBrainsMono: return "JetBrains Mono"
        case .ibmPlexMono: return "IBM Plex Mono"
        case .spaceMono: return "Space Mono"
        }
    }

    func font(size: CGFloat, bold: Bool) -> UIFont {
        guard let familyName else {
            return UIFont.monospacedSystemFont(ofSize: size, weight: bold ? .semibold : .regular)
        }
        let descriptor = UIFontDescriptor(fontAttributes: [.family: familyName])
        let traits: UIFontDescriptor.SymbolicTraits = bold ? [.traitBold, .traitMonoSpace] : [.traitMonoSpace]
        guard let resolved = descriptor.withSymbolicTraits(traits) else {
            return UIFont.monospacedSystemFont(ofSize: size, weight: bold ? .semibold : .regular)
        }
        return UIFont(descriptor: resolved, size: size)
    }
}
