import SwiftUI

/// The way back to the front door, on all three lists.
///
/// Two halves, and both are needed: the gesture alone is invisible to anyone who
/// has not been told about it, and a row alone is a link pretending to be a
/// gesture. See `docs/adr/0007-a-front-door-above-the-tab-bar.md`.
///
/// The scroll view keeps owning the drag — `onScrollGeometryChange` reads how far
/// past the top the content has been pulled and `onScrollPhaseChange` fires on
/// release, so there is no `DragGesture` to arbitrate with and a pull can be
/// abandoned halfway.
extension View {
    /// - Parameters:
    ///   - past: whether the pull is past the threshold. The row reads it, this
    ///     writes it; it is the call site's state because the row sits inside the
    ///     scrolled content and cannot be placed there by a modifier.
    ///   - isActive: off for the search sheet's copy of the Sessions list, which
    ///     must not dismiss into a layer behind the sheet it is inside.
    func pullToWelcome(past: Binding<Bool>, isActive: Bool = true, open: @escaping () -> Void) -> some View {
        modifier(PullToWelcome(past: past, isActive: isActive, open: open))
    }
}

extension EnvironmentValues {
    /// Raises the front door. Injected by `RootView`, which owns the layer; the
    /// three lists that offer the way back are too deep inside the tab view for a
    /// binding to reach them without four initialisers changing shape.
    @Entry var openWelcome: () -> Void = {}
}

private struct PullToWelcome: ViewModifier {
    @Binding var past: Bool
    let isActive: Bool
    let open: () -> Void

    /// A starting number, not a measured one: whether it feels tight or loose is
    /// a device question.
    private let threshold: CGFloat = 80

    func body(content: Content) -> some View {
        content
            // The content inset is the bar's, so the offset has to be read
            // relative to where the list sits at rest rather than to zero.
            .onScrollGeometryChange(for: Bool.self) { geometry in
                geometry.contentOffset.y + geometry.contentInsets.top < -threshold
            } action: { _, crossed in
                guard isActive else { return }
                past = crossed
            }
            .onScrollPhaseChange { previous, phase in
                guard isActive, previous == .interacting, phase != .interacting else { return }
                guard past else { return }
                past = false
                open()
            }
            // One haptic, at the crossing rather than at the release: the release
            // opens a whole screen, which says more than a tap could.
            .sensoryFeedback(trigger: past) { _, crossed in
                crossed ? .impact(flexibility: .soft, intensity: 0.7) : nil
            }
    }
}

/// The visible half, at the top of the scrolled content. One stage: the wording
/// changes at the threshold, and nothing rotates or fills.
struct PullToWelcomeRow: View {
    let past: Bool
    let theme: TerminalTheme
    let open: () -> Void

    var body: some View {
        Button(action: open) {
            HStack(spacing: 6) {
                Image(systemName: "arrow.down")
                    .font(.system(size: 11, weight: .semibold))
                Text(past ? "Release for the welcome screen" : "Keep pulling for the welcome screen")
                    .font(Design.mono(11))
            }
            .foregroundStyle(Color(theme.ink3))
            .frame(maxWidth: .infinity)
            .padding(.bottom, 12)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
