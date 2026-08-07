import UIKit

/// The monospace faces offered in settings. Each falls back to the system
/// monospace font if the device does not have it.
enum TerminalFontFace: String, CaseIterable, Identifiable {
    case system
    case menlo
    case courier

    var id: String { rawValue }

    var label: String {
        switch self {
        case .system: return "System Mono"
        case .menlo: return "Menlo"
        case .courier: return "Courier"
        }
    }

    private var familyName: String? {
        switch self {
        case .system: return nil
        case .menlo: return "Menlo"
        case .courier: return "Courier New"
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
