import SwiftUI

/// A face is not a name in a list: each is shown through the things that decide
/// the choice — easily confused characters, a coloured prompt, and full-width
/// text next to Latin — and the size is chosen against a live terminal block
/// rather than a row of repeated `M`s, which demonstrates neither colour nor line
/// height.
struct FontSettingsView: View {
    let theme: TerminalTheme

    @Environment(\.dismiss) private var dismiss
    @Environment(\.languageMetrics) private var metrics
    @AppStorage(SettingsKey.fontFace) private var fontFace = SettingsDefault.fontFace
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefault.fontSize

    var body: some View {
        VStack(spacing: 0) {
            ScreenHeader(title: "Terminal font", backTitle: "Settings", theme: theme, back: { dismiss() })

            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(TerminalFontFace.allCases) { face in
                        Button {
                            fontFace = face
                        } label: {
                            faceCard(face)
                        }
                        .buttonStyle(.plain)
                        .disabled(!face.isBundled)
                        .opacity(face.isBundled ? 1 : 0.5)
                        .padding(.bottom, 8)
                    }

                    sizes
                        .padding(.top, 14)
                        .padding(.bottom, 10)

                    preview
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 20)
            }
        }
        .background(Color(theme.paper))
    }

    private func faceCard(_ face: TerminalFontFace) -> some View {
        let selected = face == fontFace
        return DesignCard(
            theme: theme,
            cornerRadius: 13,
            padding: EdgeInsets(top: 12, leading: 13, bottom: 12, trailing: 13)
        ) {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 9) {
                    // `width:16px; 1.5px border` with an 8px fill when selected.
                    Circle()
                        .strokeBorder(Color(selected ? theme.accent : theme.rule2), lineWidth: 1.5)
                        .frame(width: 16, height: 16)
                        .overlay(
                            Circle()
                                .fill(Color(selected ? theme.accent : .clear))
                                .frame(width: 8, height: 8)
                        )

                    // A typeface's name is its own, in either language.
                    Text(verbatim: face.label)
                        .font(Design.text(metrics.label, .semibold))
                        .foregroundStyle(Color(theme.ink))

                    Spacer(minLength: 0)

                    Text(localized: face.isBundled ? face.note : "not bundled")
                        .font(Design.mono(11))
                        .foregroundStyle(Color(theme.ink3))
                }
                .padding(.bottom, 8)

                FontSample(face: face, theme: theme)
            }
        }
        .overlay(
            RoundedRectangle(cornerRadius: 13, style: .continuous)
                .strokeBorder(Color(selected ? theme.accent : .clear), lineWidth: 1)
        )
    }

    /// Five chips, not a slider: the design offers exactly these sizes, and a
    /// slider offered eleven the design never chose.
    private var sizes: some View {
        HStack(spacing: 12) {
            Text("Size")
                .font(Design.text(metrics.label))
                .foregroundStyle(Color(theme.ink2))

            HStack(spacing: 4) {
                ForEach(SettingsDefault.fontSizeChoices, id: \.self) { size in
                    let selected = Int(fontSize) == size
                    Button {
                        fontSize = Double(size)
                    } label: {
                        Text("\(size)")
                            .font(Design.mono(12, .medium))
                            .foregroundStyle(Color(selected ? theme.accent : theme.ink2))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 9)
                            .background(
                                Color(selected ? theme.accentSoft : .clear),
                                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 8, style: .continuous)
                                    .strokeBorder(Color(selected ? theme.accent : theme.rule), lineWidth: 1)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(selected ? [.isButton, .isSelected] : .isButton)
                }
            }
        }
    }

    /// The chosen face and size against real terminal output, on `--termbg`.
    private var preview: some View {
        VStack(alignment: .leading, spacing: 0) {
            line { [
                (" ❯ ", theme.color(.ansi(2))),
                ("htop", theme.ink)
            ] }
            line { [
                ("  1  [", theme.color(.ansi(8))),
                ("||||||", theme.color(.ansi(2))),
                ("      ] 42.1%", theme.color(.ansi(8)))
            ] }
            line { [
                ("  2  [", theme.color(.ansi(8))),
                ("||||||||||", theme.color(.ansi(3))),
                ("  ] 78.4%", theme.color(.ansi(8)))
            ] }
            line { [
                ("Mem[", theme.ink),
                ("|||||||", theme.color(.ansi(2))),
                ("      ] 5.8G/16G", theme.color(.ansi(8)))
            ] }
            HStack(spacing: 0) {
                Text(attributed([(" ❯ ", theme.color(.ansi(2))), ("git st", theme.ink), ("atus", theme.predict)]))
                BlinkingCaret(theme: theme, width: 7, height: fontSize)
                    .padding(.leading, 1)
                Spacer(minLength: 0)
            }
            .font(.custom(faceName, size: fontSize))
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 11)
        .padding(.horizontal, 12)
        .background(Color(theme.termbg), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: 12, style: .continuous)
                .strokeBorder(Color(theme.rule), lineWidth: 1)
        )
    }

    private func line(_ runs: () -> [(String, UIColor)]) -> some View {
        Text(attributed(runs()))
            .font(.custom(faceName, size: fontSize))
            .lineLimit(1)
            .frame(maxWidth: .infinity, alignment: .leading)
    }

    private var faceName: String {
        fontFace.font(size: fontSize, bold: false).fontName
    }

    private func attributed(_ runs: [(String, UIColor)]) -> AttributedString {
        runs.reduce(into: AttributedString()) { result, run in
            var piece = AttributedString(run.0)
            piece.foregroundColor = Color(run.1)
            result.append(piece)
        }
    }
}

private struct FontSample: View {
    let face: TerminalFontFace
    let theme: TerminalTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            // The sample is the typeface being judged, not prose: the same
            // characters have to appear whichever language the app is in.
            Text(verbatim: "il1I0O · {}[]() · <=>!==")
                .foregroundStyle(Color(theme.ink))
            HStack(spacing: 0) {
                Text(verbatim: "imali").foregroundStyle(Color(theme.color(.ansi(2))))
                Text(verbatim: "@node").foregroundStyle(Color(theme.ink))
                Text(verbatim: " ~/P/Muxi").foregroundStyle(Color(theme.color(.ansi(4))))
                Text(verbatim: " (main)").foregroundStyle(Color(theme.color(.ansi(3))))
            }
            Text(verbatim: "中文 全宽 对齐 ▍")
                .foregroundStyle(Color(theme.ink2))
        }
        .font(.custom(face.font(size: 13, bold: false).fontName, size: 13))
        .lineSpacing(Design.lineSpacing(size: 13, lineHeight: 1.6))
        .lineLimit(1)
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.vertical, 9)
        .padding(.horizontal, 10)
        .background(Color(theme.sunken), in: RoundedRectangle(cornerRadius: 9, style: .continuous))
    }
}
