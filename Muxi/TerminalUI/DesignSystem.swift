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

// MARK: - Language metrics

/// The type sizes the design swaps when the language changes.
///
/// Chinese carries its own width and holds a line together at a smaller size;
/// English at the same metrics reads cramped, so the design relaxes it — a larger
/// body, a tighter line height, and every control scaled to match. These are the
/// design's own `LANGVARS` block (`docs/design/project/Muxi 终端.dc.html`), and they
/// are metrics rather than translations, which is why they live here and not in the
/// string catalogue.
struct LanguageMetrics: Equatable {
    /// `--fsTitle`: the home screen's own name.
    var title: CGFloat
    /// `--fsNav`: a screen header's title.
    var nav: CGFloat
    /// `--fsRow`: a row's leading label.
    var row: CGFloat
    /// `--fsLbl`: the editor's fixed-width column.
    var label: CGFloat
    /// `--fsCard`: a card's own title.
    var card: CGFloat
    /// `--fsBtn` and `--fsBtn2`: primary and secondary.
    var button: CGFloat
    var button2: CGFloat
    /// `--fsSeg`: a segmented control's segment.
    var segment: CGFloat
    /// `--fsSub`: a row's second line.
    var sub: CGFloat
    /// `--fsBody` over `--lhBody`: running prose.
    var body: CGFloat
    var bodyLineHeight: CGFloat
    /// `--fsCap` over `--lhCap`: the note under a section.
    var caption: CGFloat
    var captionLineHeight: CGFloat

    /// A control grows with the type it holds, which is what "buttons and
    /// segmented controls scaled to match" means: the design's 48pt button and
    /// 9pt segment padding are the Chinese ones.
    var buttonHeight: CGFloat { 48 + (button - 14.5) * 2 }
    var segmentPadding: CGFloat { 9 + (segment - 12.5) }

    static let chinese = LanguageMetrics(
        title: 34, nav: 15, row: 13.5, label: 13, card: 14,
        button: 14.5, button2: 14, segment: 12.5, sub: 11,
        body: 13, bodyLineHeight: 1.65, caption: 11.5, captionLineHeight: 1.6
    )

    static let english = LanguageMetrics(
        title: 34, nav: 16, row: 14.5, label: 13.5, card: 15,
        button: 15, button2: 14.5, segment: 13, sub: 11.5,
        body: 14, bodyLineHeight: 1.55, caption: 12, captionLineHeight: 1.5
    )

    static func of(_ language: AppLanguage) -> LanguageMetrics {
        switch language {
        case .chinese: return .chinese
        case .english: return .english
        }
    }
}

private struct LanguageMetricsKey: EnvironmentKey {
    static let defaultValue = LanguageMetrics.of(SettingsDefault.language)
}

extension EnvironmentValues {
    /// Injected once at the root beside `\.locale`, so a view asks the design
    /// system for its metrics rather than branching on a language code.
    var languageMetrics: LanguageMetrics {
        get { self[LanguageMetricsKey.self] }
        set { self[LanguageMetricsKey.self] = newValue }
    }
}

extension Text {
    /// A user-facing string that reached a view as a `String` rather than a
    /// literal — a model's own label, a title handed to a row helper — still has
    /// to come out of the string catalogue, and through the locale the root
    /// injected rather than the phone's.
    init(localized text: String) {
        self.init(LocalizedStringKey(text))
    }
}

extension String {
    /// A catalogue lookup in a language the caller names, for the places that
    /// hand a finished `String` to something that is not a `Text`.
    ///
    /// The `locale:` argument of `String(localized:)` decides how the numbers and
    /// dates inside the string are formatted; it does not decide which language's
    /// table is read, which follows the device. `LocalizedStringResource` is the
    /// type that takes the locale as the language to look the key up in.
    init(localized key: String.LocalizationValue, in locale: Locale) {
        self.init(localized: LocalizedStringResource(key, locale: locale))
    }
}

// MARK: - Card

/// `background:var(--surface); border-radius:15px`. The settings and editor groups
/// use the 13pt variant.
///
/// No border and no shadow: a card is separated from the paper behind it by its
/// fill and by `themeEdge`'s two rims, which is the whole of the depth the design
/// allows (ADR-0006). The `1px solid var(--rule)` this used to draw sat directly
/// under those rims, and a uniform hairline plus a directional one reads as an
/// outline traced over a surface — which is what showed on the editor's field and
/// tmux groups.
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
            .themeEdge(theme, cornerRadius: cornerRadius)
    }
}

extension View {

    /// The two rims of a raised surface: `--edge` bright along the top, nothing
    /// across the middle, `--edgeLow` faint along the bottom.
    ///
    /// A hairline of uniform colour all the way round — which is what `--rule`
    /// gives a card — draws an outline, not a surface. Light has a direction, and
    /// two rims are what state it: the top catches it, the bottom returns a little
    /// of what bounced back. This is the one modifier that separates something
    /// raised from something printed, and every raised shape in the app carries it.
    ///
    /// iOS 27 arrived at the same pair. It dropped the gyroscopic specular
    /// highlight of iOS 26 — the one that tilted with the device — and replaced it
    /// with a subtler highlight at the top and the bottom of a glass element, for
    /// the same reason: a single moving stroke reads as a trick, two still ones
    /// read as a surface.
    ///
    /// Half a point each. A full point is a border, and a border is the thing this
    /// exists to avoid.
    /// The theme is optional so a caller with a surface that is only sometimes
    /// raised — the segmented control's selected chip — can ask for the rims
    /// without a second copy of the gradient.
    func themeEdge(_ theme: TerminalTheme?, cornerRadius: CGFloat) -> some View {
        overlay(
            RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                .strokeBorder(
                    LinearGradient(
                        stops: [
                            .init(color: Color(theme?.edge ?? .clear), location: 0),
                            .init(color: .clear, location: 0.5),
                            .init(color: Color(theme?.edgeLow ?? .clear), location: 1)
                        ],
                        startPoint: .top,
                        endPoint: .bottom
                    ),
                    lineWidth: 0.5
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

    @Environment(\.languageMetrics) private var metrics

    var body: some View {
        HStack(spacing: spacing) {
            if let label {
                Text(localized: label)
                    .font(Design.text(metrics.label))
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
        /// On `--sunken` in `--ink2`: the profile row badge. The design draws it as
        /// a hairline box, which was the whole of it; under ADR-0006 a chip is told
        /// apart by its fill like every other surface, so the outline became the
        /// well the filled chip's accent tint sits opposite.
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
        case .bordered: return theme.sunken
        case .warn: return theme.warn.withAlphaComponent(0.12)
        }
    }
}

// MARK: - Button

/// Primary and secondary both sit at `min-height:48px; border-radius:12px` and
/// stretch to the width they are given. The keys screen uses the 46pt variant.
struct DesignButtonStyle: ButtonStyle {
    enum Kind {
        /// The accent-weighted one. The material spec's `--accentGrad` is a three
        /// percent vertical shift; the system's tint produces its own, so the token
        /// describes the intended weight rather than a value to reproduce.
        case primary
        /// The quieter one: plain glass, label in `--ink`.
        case secondary
    }

    let kind: Kind
    let theme: TerminalTheme
    /// Nil takes the height the language metrics ask for; the keys screen pins its
    /// own 46.
    var minHeight: CGFloat?
    /// The editor's 测试 button hugs its label rather than stretching.
    var fillsWidth = true

    func makeBody(configuration: Configuration) -> some View {
        // A `ButtonStyle` is not a `View`, so the environment has to be read from
        // inside one.
        StyledLabel(style: self, configuration: configuration)
    }

    private struct StyledLabel: View {
        let style: DesignButtonStyle
        let configuration: Configuration
        @Environment(\.languageMetrics) private var metrics

        var body: some View {
            configuration.label
                .font(
                    style.kind == .primary
                        ? Design.text(metrics.button, .semibold)
                        : Design.text(metrics.button2, .medium)
                )
                .foregroundStyle(Color(style.kind == .primary ? style.theme.paper : style.theme.ink))
                .padding(.horizontal, style.fillsWidth ? 0 : 16)
                .frame(maxWidth: style.fillsWidth ? .infinity : nil)
                .frame(minHeight: style.minHeight ?? metrics.buttonHeight)
                // Glass rather than a hand-laid fill, and `.interactive()` rather
                // than the spec's own opacity-and-0.97 press: the system's press
                // is the more physical of the two, and it is the one thing this
                // material does that a fill cannot be made to do. No rim and no
                // shadow here — glass carries its own highlight and illumination.
                .glassEffect(style.glass, in: .capsule)
                .sensoryFeedback(trigger: configuration.isPressed) { _, pressed in
                    pressed ? .impact(flexibility: .rigid, intensity: 0.55) : nil
                }
        }
    }

    fileprivate var glass: Glass {
        switch kind {
        case .primary: return .regular.tint(Color(theme.accent)).interactive()
        case .secondary: return .regular.interactive()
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

    @Environment(\.languageMetrics) private var metrics

    var body: some View {
        HStack(spacing: 3) {
            ForEach(options, id: \.value) { option in
                let selected = option.value == selection
                Button {
                    selection = option.value
                } label: {
                    Text(localized: option.label)
                        .font(
                            monospaced
                                ? Design.mono(metrics.segment, selected ? .semibold : .medium)
                                : Design.text(metrics.segment, selected ? .semibold : .medium)
                        )
                        .foregroundStyle(Color(selected ? theme.accent : theme.ink2))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, metrics.segmentPadding)
                        // `--segLift` is `0 0 0 transparent`: the selection is a
                        // raised surface like any other, so it is a fill difference
                        // and the two rims, and nothing is lifted off the track.
                        .background(
                            Color(selected ? theme.paper : .clear),
                            in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                        )
                        .themeEdge(selected ? theme : nil, cornerRadius: 8)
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

/// `background:var(--sunken); border-radius:11px; padding:11px 13px;
/// font:400 12px ui-monospace`. The environment editor, the failure log and the
/// known-hosts list are all this shape; only the line height differs (1.7–1.8),
/// so it is the caller's.
///
/// No border: a sunken block is recessed, and what recesses it is `--sunken`
/// sitting darker than the surface around it, not an outline drawn at its
/// perimeter (ADR-0006).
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
    /// The terminal's own caret is the accent; the front door's greeting blinks in
    /// the palette's green, which is what the design draws there.
    var color: Color?

    static let period: TimeInterval = 1.1
    static let onFraction = 0.48

    /// Twenty ticks a cycle: enough to land on the 48% boundary within a frame.
    private static let tick = period / 20

    var body: some View {
        TimelineView(.periodic(from: .now, by: Self.tick)) { context in
            Rectangle()
                .fill(color ?? Color(theme.accent))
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

// MARK: - Screen title

/// A tab root's own name: `font:700 var(--fsTitle)/1; letter-spacing:-.024em`, with
/// its meta on the same baseline 9pt away — `font:400 12px mono; color:var(--ink3)`,
/// one line, clipped.
///
/// The three roots draw the identical header in the design, so they share one here:
/// three copies is how the size and the stacked layout drifted from it in the first
/// place.
struct ScreenTitle: View {
    let title: String
    let meta: Text
    let theme: TerminalTheme

    @Environment(\.languageMetrics) private var metrics

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 9) {
            Text(localized: title)
                .font(Design.text(metrics.title, .bold))
                .tracking(-metrics.title * 0.024)
                .foregroundStyle(Color(theme.ink))
                .fixedSize()
            meta
                .font(Design.mono(12))
                .foregroundStyle(Color(theme.ink3))
                .lineLimit(1)
                .truncationMode(.tail)
                .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
}

// MARK: - Section header

/// `font:600 10.5px/1 ui-monospace; letter-spacing:.14em; text-transform:uppercase;
/// color:var(--ink3)`.
struct SectionHeader: View {
    let title: String
    let theme: TerminalTheme

    var body: some View {
        // Uppercased by the modifier rather than by `String.uppercased()`, which
        // would case the key before the catalogue ever saw it.
        Text(localized: title)
            .textCase(.uppercase)
            .font(Design.mono(10.5, .semibold))
            // .14em of 10.5px.
            .tracking(10.5 * 0.14)
            .foregroundStyle(Color(theme.ink3))
            .frame(maxWidth: .infinity, alignment: .leading)
    }
}

