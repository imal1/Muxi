import SwiftUI

/// The way back to the front door, on all three lists.
///
/// Two halves, and both are needed: the gesture alone is invisible to anyone who
/// has not been told about it, and a row sitting at the top of every list is
/// chrome the lists have to pay for at rest. So the row lives in the band the
/// overscroll itself opens — nothing until the pull starts, then a line that says
/// what the pull is for. See `docs/adr/0007-a-front-door-above-the-tab-bar.md`.
///
/// The scroll view keeps owning the drag — `onScrollGeometryChange` reads how far
/// past the top the content has been pulled and `onScrollPhaseChange` fires on
/// release, so there is no `DragGesture` to arbitrate with and a pull can be
/// abandoned halfway.
extension View {
    /// - Parameters:
    ///   - isActive: off for the search sheet's copy of the Sessions list, which
    ///     must not dismiss into a layer behind the sheet it is inside.
    func pullToWelcome(theme: TerminalTheme, isActive: Bool = true, open: @escaping () -> Void) -> some View {
        modifier(PullToWelcome(theme: theme, isActive: isActive, open: open))
    }

    /// An empty state has nothing to scroll, and so no overscroll to pull — which
    /// is the screen someone is most likely to want the way back from. This gives
    /// it a scroll view of its own to bounce in.
    func pullableEmptyState(theme: TerminalTheme, open: @escaping () -> Void) -> some View {
        ScrollView { containerRelativeFrame(.vertical) }
            .pullToWelcome(theme: theme, open: open)
    }
}

extension EnvironmentValues {
    /// Raises the front door. Injected by `RootView`, which owns the layer; the
    /// three lists that offer the way back are too deep inside the tab view for a
    /// binding to reach them without four initialisers changing shape.
    @Entry var openWelcome: () -> Void = {}
}

private struct PullToWelcome: ViewModifier {
    let theme: TerminalTheme
    let isActive: Bool
    let open: () -> Void

    /// How far past the top the content currently sits.
    @State private var pull: CGFloat = 0

    /// Measured on a device rather than guessed: 80 fired while scrolling back to
    /// the top of a short list.
    private let threshold: CGFloat = 100
    /// Below this the pull is indistinguishable from a bouncy scroll, so the row
    /// stays away.
    private let reveal: CGFloat = 8

    private var past: Bool { pull >= threshold }

    func body(content: Content) -> some View {
        content
            // The content inset is the bar's, so the offset has to be read
            // relative to where the list sits at rest rather than to zero.
            .onScrollGeometryChange(for: CGFloat.self) { geometry in
                -(geometry.contentOffset.y + geometry.contentInsets.top)
            } action: { _, distance in
                guard isActive else { return }
                pull = max(0, distance)
            }
            .onScrollPhaseChange { previous, phase in
                guard isActive, previous == .interacting, phase != .interacting else { return }
                guard past else { return }
                pull = 0
                open()
            }
            // One haptic, at the crossing rather than at the release: the release
            // opens a whole screen, which says more than a tap could.
            .sensoryFeedback(trigger: past) { _, crossed in
                crossed ? .impact(flexibility: .soft, intensity: 0.7) : nil
            }
            .overlay(alignment: .top) { row }
    }

    /// One stage: the wording changes at the threshold, and nothing rotates or
    /// fills. It rides down the middle of the band the pull opens, and never takes
    /// the touch — the gesture underneath it is the control.
    private var row: some View {
        HStack(spacing: 6) {
            Image(systemName: "arrow.down")
                .font(.system(size: 11, weight: .semibold))
            Text(past ? "Release for the home screen" : "Keep pulling for the home screen")
                .font(Design.mono(11))
        }
        .foregroundStyle(Color(theme.ink3))
        .opacity(min(1, max(0, (pull - reveal) / 24)))
        .offset(y: max(6, pull / 2 - 9))
        .allowsHitTesting(false)
    }
}
