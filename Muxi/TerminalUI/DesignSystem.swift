import SwiftUI

/// The shapes the design repeats across every screen, built once.
///
/// The design (`docs/design/project/Muxi 终端.dc.html`) draws the same card, row,
/// chip, button, segmented control and sunken code block on nine screens. Reaching
/// for a stock SwiftUI equivalent each time is why every screen diverged the same
/// way: `List`, `Form` and `.pickerStyle(.segmented)` bring the system's own greys,
/// insets and separators, which overwrite the specification wholesale.
///
/// Every value here is copied from the design source. A CSS pixel is one point.
enum Design {
    /// `ui-monospace,'JetBrains Mono',monospace` in the design.
    static func mono(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight, design: .monospaced)
    }

    /// `-apple-system,'PingFang SC',system-ui` in the design.
    static func text(_ size: CGFloat, _ weight: Font.Weight = .regular) -> Font {
        .system(size: size, weight: weight)
    }

    /// CSS line-height is a multiple of the font size; SwiftUI's `lineSpacing` is
    /// the gap between lines. The gap is what is left after the glyphs.
    static func lineSpacing(size: CGFloat, lineHeight: CGFloat) -> CGFloat {
        max(0, size * (lineHeight - 1))
    }
}

// MARK: - Card

/// `background:var(--surface); border:1px solid var(--rule); border-radius:15px;
/// box-shadow:var(--card)`. The settings and editor groups use the 13pt variant.
struct DesignCard<Content: View>: View {
    let theme: TerminalTheme
    var cornerRadius: CGFloat = 15
    var padding: EdgeInsets = EdgeInsets(top: 13, leading: 14, bottom: 11, trailing: 14)
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(padding)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(theme.surface))
            // Rows inside a card are clipped by it, which is the design's
            // `overflow:hidden` — a full-bleed divider must not escape the corner.
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color(theme.rule), lineWidth: 1)
            )
            .themeEdge(theme, cornerRadius: cornerRadius)
            .themeCardShadow(theme)
    }
}

extension View {
    /// `--card` is two layers in day and one in night, so it cannot be a single
    /// `.shadow`.
    func themeCardShadow(_ theme: TerminalTheme) -> some View {
        theme.cardShadow.reduce(AnyView(self)) { view, shadow in
            AnyView(view.shadow(color: Color(shadow.color), radius: shadow.radius, x: shadow.x, y: shadow.y))
        }
    }

    /// The lit top edge of a raised surface: `--edge` at the top, gone by the
    /// middle, so light appears to come from above the screen rather than from
    /// everywhere at once.
    ///
    /// A hairline of uniform colour all the way round — which is what `--rule`
    /// gives a card — draws an outline, not a surface. This is the one modifier
    /// that separates something raised from something printed, and every raised
    /// shape in the app should carry it.
    func themeEdge(_ theme: TerminalTheme, cornerRadius: CGFloat) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        colors: [Color(theme.edge), .clear],
                        startPoint: .top,
                        endPoint: .center
                    ),
                    lineWidth: 1
                )
                .allowsHitTesting(false)
        )
    }
}

/// The `1px solid var(--rule)` that separates rows inside a card.
struct DesignHairline: View {
    let theme: TerminalTheme

    var body: some View {
        Rectangle()
            .fill(Color(theme.rule))
            .frame(height: 1)
    }
}

// MARK: - Row

/// A row inside a card. The design varies the metrics by screen — 56/12/14 on home,
/// 50 and `0 14` in settings, 48 and `0 14` in the editor — so they are the
/// caller's, not baked in.
///
/// `label` is the editor's fixed-width leading column: `width:64px; 400 13px` in
/// `--ink2`.
struct DesignRow<Content: View>: View {
    let theme: TerminalTheme
    var label: String?
    var labelWidth: CGFloat = 64
    var minHeight: CGFloat = 48
    var padding: EdgeInsets = EdgeInsets(top: 0, leading: 14, bottom: 0, trailing: 14)
    var spacing: CGFloat = 11
    @ViewBuilder var content: Content

    var body: some View {
        HStack(spacing: spacing) {
            if let label {
                Text(label)
                    .font(Design.text(13))
                    .foregroundStyle(Color(theme.ink2))
                    .frame(width: labelWidth, alignment: .leading)
            }
            content
        }
        .padding(padding)
        .frame(minHeight: minHeight, alignment: .leading)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Chip

/// `font:500 10.5px/1 ui-monospace; padding:4px 6px; border-radius:5px` filled, and
/// a bordered variant at `500 10px` with `4px 5px`.
struct DesignChip: View {
    enum Style {
        /// On `--accentSoft` in `--accent`: the transport badge.
        case filled
        /// `1px solid var(--rule)` in `--ink2`: the profile row badge.
        case bordered
        /// The legacy key's warning badge.
        case warn
    }

    let text: String
    let theme: TerminalTheme
    var style: Style = .filled
    /// The keys screen's key-type chip is filled but half a point smaller than the
    /// transport chip. The design draws it that way; nothing else needs it.
    var fontSize: Double?

    var body: some View {
        Text(text)
            .font(Design.mono(fontSize ?? (style == .bordered ? 10 : 10.5), .medium))
            .foregroundStyle(Color(foreground))
            .padding(.vertical, 4)
            .padding(.horizontal, style == .bordered ? 5 : 6)
            .background(Color(background), in: RoundedRectangle(cornerRadius: 5, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 5, style: .continuous)
                    .strokeBorder(Color(style == .bordered ? theme.rule : .clear), lineWidth: 1)
            )
    }

    private var foreground: UIColor {
        switch style {
        case .filled: return theme.accent
        case .bordered: return theme.ink2
        case .warn: return theme.warn
        }
    }

    private var background: UIColor {
        switch style {
        case .filled: return theme.accentSoft
        case .bordered: return .clear
        case .warn: return theme.warn.withAlphaComponent(0.12)
        }
    }
}

// MARK: - Button

/// Primary and secondary both sit at `min-height:48px; border-radius:12px` and
/// stretch to the width they are given. The keys screen uses the 46pt variant.
struct DesignButtonStyle: ButtonStyle {
    enum Kind {
        /// `background:var(--accentGrad)` with the label in `--paper`.
        case primary
        /// `background:var(--keyGrad)` with the label in `--ink`.
        case secondary
    }

    let kind: Kind
    let theme: TerminalTheme
    var minHeight: CGFloat = 48
    /// The editor's 测试 button hugs its label rather than stretching.
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(kind == .primary ? Design.text(14.5, .semibold) : Design.text(14, .medium))
            .foregroundStyle(Color(kind == .primary ? theme.paper : theme.ink))
            .padding(.horizontal, fillsWidth ? 0 : 16)
            .frame(maxWidth: fillsWidth ? .infinity : nil)
            .frame(minHeight: minHeight)
            .background(
                Color(background(pressed: configuration.isPressed)),
                in: RoundedRectangle(cornerRadius: 12, style: .continuous)
            )
            .themeEdge(theme, cornerRadius: 12)
            .opacity(kind == .primary && configuration.isPressed ? 0.88 : 1)
            .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in
                pressed ? .impact(flexibility: .rigid, intensity: 0.55) : nil
            }
    }

    private func background(pressed: Bool) -> UIColor {
        switch kind {
        case .primary: return theme.accent
        case .secondary: return pressed ? theme.keyPress : theme.keyGrad
        }
    }
}

// MARK: - Segmented control

/// Track `background:var(--sunken); padding:3px; gap:3px; border-radius:10px`, with
/// the selected chip on `--paper` at `border-radius:8px; 600 12.5px` in `--accent`.
/// This is what replaces `.pickerStyle(.segmented)`, whose greys and metrics are the
/// system's rather than the design's.
struct DesignSegmentedControl<Value: Hashable>: View {
    let theme: TerminalTheme
    @Binding var selection: Value
    let options: [(value: Value, label: String)]
    /// The transport picker is monospaced; the auth picker is not.
    var monospaced = false
    /// Some options exist so the shape of the app is honest but cannot be picked —
    /// Mosh, private keys, agent credentials. A `Picker` cannot disable one of its
    /// segments, which is why the app was not using one.
    var isEnabled: (Value) -> Bool = { _ in true }

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(option.label)
                        .font(
                            monospaced
                                ? Design.mono(12.5, selected ? .semibold : .medium)
                                : Design.text(12.5, selected ? .semibold : .medium)
                        )
                        .foregroundStyle(Color(selected ? theme.accent : theme.ink2))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 9)
                        .background(
                            Color(selected ? theme.paper : .clear),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                }
                .buttonStyle(.plain)
                .disabled(!isEnabled(option.value))
                .opacity(isEnabled(option.value) ? 1 : 0.4)
                .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
            }
        }
        .padding(3)
        .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
    }
}

// MARK: - Sunken code block

/// `background:var(--sunken); border:1px solid var(--rule); border-radius:11px;
/// padding:11px 13px; font:400 12px ui-monospace`. The environment editor, the
/// failure log and the known-hosts list are all this shape; only the line height
/// differs (1.7–1.8), so it is the caller's.
struct SunkenBlock<Content: View>: View {
    let theme: TerminalTheme
    var fontSize: CGFloat = 12
    var lineHeight: CGFloat = 1.75
    @ViewBuilder var content: Content

    var body: some View {
        content
            .font(Design.mono(fontSize))
            .lineSpacing(Design.lineSpacing(size: fontSize, lineHeight: lineHeight))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, 11)
            .padding(.horizontal, 13)
            .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 11, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 11, style: .continuous)
                    .strokeBorder(Color(theme.rule), lineWidth: 1)
            )
    }
}

// MARK: - Caret

/// `animation:mxCaret 1.1s steps(1)` — full opacity for the first 48% of the cycle,
/// `.05` for the rest, stepped rather than eased.
///
/// The timeline is scoped to the caret so a blinking preview does not redraw the
/// card around it.
struct BlinkingCaret: View {
    let theme: TerminalTheme
    var width: CGFloat = 6
    var height: CGFloat = 12

    static let period: TimeInterval = 1.1
    static let onFraction = 0.48

    /// Twenty ticks a cycle: enough to land on the 48% boundary within a frame.
    private static let tick = period / 20

    var body: some View {
        TimelineView(.periodic(from: .now, by: Self.tick)) { context in
            Rectangle()
                .fill(Color(theme.accent))
                .frame(width: width, height: height)
                .opacity(Self.opacity(at: context.date))
        }
        .accessibilityHidden(true)
    }

    static func opacity(at date: Date) -> Double {
        let phase = date.timeIntervalSinceReferenceDate.truncatingRemainder(dividingBy: period) / period
        return phase < onFraction ? 1 : 0.05
    }
}

// MARK: - Latency bars

/// Latency is bars, never a number — the design draws it that way on the home card
/// (12 bars in a 13pt box) and in the terminal's top bar (10 bars in a 33.5×12 box),
/// and gives no numeric readout anywhere.
///
/// The design's own heights are a mock. Real samples decide the heights here, and a
/// sample that stands out against the rest is the bar drawn in `--warn`. With no
/// samples the bars sit flat on the floor in `--ink3`: no data is a thing to show,
/// not a thing to invent (ADR-0002).
struct LatencyBars: View {
    let samples: [Double]
    let theme: TerminalTheme
    var barCount = 12
    var maxHeight: CGFloat = 13
    var barWidth: CGFloat = 2
    var spacing: CGFloat = 1.5
    /// The design shows one bar of twelve standing well clear of the rest.
    var spikeFactor: Double = 1.6

    private var floorHeight: CGFloat { 5 }

    /// The most recent `barCount` samples, oldest first.
    private var window: [Double] { Array(samples.suffix(barCount)) }

    var body: some View {
        HStack(alignment: .bottom, spacing: spacing) {
            if window.isEmpty {
                ForEach(0..<barCount, id: \.self) { _ in
                    bar(height: floorHeight, color: theme.ink3)
                }
            } else {
                let peak = window.max() ?? 0
                ForEach(Array(window.enumerated()), id: \.offset) { _, sample in
                    bar(
                        height: height(of: sample, peak: peak),
                        color: Self.isSpike(sample, in: window, factor: spikeFactor) ? theme.warn : theme.accent
                    )
                }
            }
        }
        .frame(height: maxHeight, alignment: .bottom)
        .accessibilityHidden(true)
    }

    private func bar(height: CGFloat, color: UIColor) -> some View {
        RoundedRectangle(cornerRadius: 1, style: .continuous)
            .fill(Color(color))
            .frame(width: barWidth, height: height)
    }

    private func height(of sample: Double, peak: Double) -> CGFloat {
        guard peak > 0 else { return floorHeight }
        return floorHeight + (maxHeight - floorHeight) * CGFloat(min(1, sample / peak))
    }

    /// The bar the design draws in `--warn`: a round trip that stands clear of the
    /// rest of the window. A steady connection has no spike and no warn bar, which
    /// is the point — a permanently amber bar would say nothing.
    static func isSpike(_ sample: Double, in window: [Double], factor: Double = 1.6) -> Bool {
        let typical = median(window)
        return typical > 0 && sample >= typical * factor
    }

    static func median(_ values: [Double]) -> Double {
        guard !values.isEmpty else { return 0 }
        let sorted = values.sorted()
        return sorted[sorted.count / 2]
    }
}

// MARK: - Section header

/// `font:600 10.5px/1 ui-monospace; letter-spacing:.14em; text-transform:uppercase;
/// color:var(--ink3)`.
struct SectionHeader: View {
    let title: String
    let theme: TerminalTheme

    var body: some View {
        Text(title.uppercased())
            .font(Design.mono(10.5, .semibold))
            // .14em of 10.5px.
            .tracking(10.5 * 0.14)
            .foregroundStyle(Color(theme.ink3))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

// MARK: - Screen header

/// 44pt tall: a leading `‹` back control at `400 14px` in `--accent`, a centred title
/// at `600 15px`, and an optional trailing action. Without a trailing action the row
/// carries `padding-right:44px` so the title stays centred.
struct ScreenHeader<Trailing: View>: View {
    let title: String
    let backTitle: String
    let theme: TerminalTheme
    let back: () -> Void
    @ViewBuilder var trailing: Trailing

    var body: some View {
        HStack(spacing: 4) {
            Button(action: back) {
                HStack(spacing: 3) {
                    Text("‹")
                        .font(Design.text(19))
                        .padding(.bottom, 2)
                    Text(backTitle)
                        .font(Design.text(14))
                }
                .foregroundStyle(Color(theme.accent))
                .padding(.horizontal, 8)
                .frame(minHeight: 44)
            }
            .buttonStyle(.plain)

            Text(title)
                .font(Design.text(15, .semibold))
                .foregroundStyle(Color(theme.ink))
                .frame(maxWidth: .infinity)

            // The stack, not the content: an `EmptyView` trailing slot takes no
            // space at all, and the title needs the design's 44pt counterweight
            // whether or not a screen puts a control there.
            ZStack { trailing }
                .frame(minWidth: 44, minHeight: 44)
        }
        .padding(.horizontal, 12)
        .frame(minHeight: 44)
    }
}

extension ScreenHeader where Trailing == EmptyView {
    init(title: String, backTitle: String, theme: TerminalTheme, back: @escaping () -> Void) {
        self.init(title: title, backTitle: backTitle, theme: theme, back: back) { EmptyView() }
    }
}
