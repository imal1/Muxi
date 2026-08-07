import SwiftUI

/// A face is not a name in a list: each is shown through the things that decide
/// the choice — easily confused characters, a coloured prompt, and full-width
/// text next to Latin.
struct FontSettingsView: View {
    let theme: TerminalTheme

    @AppStorage(SettingsKey.fontFace) private var fontFace = SettingsDefault.fontFace
    @AppStorage(SettingsKey.fontSize) private var fontSize = SettingsDefault.fontSize

    var body: some View {
        Form {
            Section("Face") {
                ForEach(TerminalFontFace.allCases) { face in
                    Button {
                        fontFace = face
                    } label: {
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(face.label)
                                Spacer()
                                if face == fontFace {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color(theme.accent))
                                }
                            }
                            FontSample(face: face, size: fontSize, theme: theme)
                        }
                    }
                    .buttonStyle(.plain)
                }
            }

            Section("Size") {
                Slider(
                    value: $fontSize,
                    in: SettingsDefault.fontSizeRange,
                    step: 1
                ) {
                    Text("Size")
                } minimumValueLabel: {
                    Text("10").font(.caption2)
                } maximumValueLabel: {
                    Text("24").font(.caption2)
                }

                // Reflows as the size changes, so the column count is known
                // before committing.
                SizePreview(face: fontFace, size: fontSize, theme: theme)
            }
        }
        .navigationTitle("Font")
        .navigationBarTitleDisplayMode(.inline)
    }
}

private struct FontSample: View {
    let face: TerminalFontFace
    let size: Double
    let theme: TerminalTheme

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("Il1| O0Q oc {} ,.;: `'\u{22}")
            HStack(spacing: 0) {
                Text("user@host").foregroundStyle(Color(theme.palette[2]))
                Text(":").foregroundStyle(Color(theme.dimForeground))
                Text("~/src").foregroundStyle(Color(theme.palette[4]))
                Text("$ ").foregroundStyle(Color(theme.dimForeground))
                Text("git status")
            }
            Text("中文全角 next to Latin")
        }
        .font(.custom(uiFontName, size: size))
        .foregroundStyle(Color(theme.foreground))
        .padding(6)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(theme.background), in: RoundedRectangle(cornerRadius: 6))
    }

    private var uiFontName: String {
        face.font(size: size, bold: false).fontName
    }
}

private struct SizePreview: View {
    let face: TerminalFontFace
    let size: Double
    let theme: TerminalTheme

    var body: some View {
        GeometryReader { geometry in
            let font = face.font(size: size, bold: false)
            let cellWidth = ceil(("M" as NSString).size(withAttributes: [.font: font]).width)
            let columns = max(1, Int(geometry.size.width / max(cellWidth, 1)))
            VStack(alignment: .leading, spacing: 4) {
                Text(String(repeating: "M", count: columns))
                    .font(.custom(font.fontName, size: size))
                    .lineLimit(1)
                Text("\(columns) columns at this width")
                    .font(.caption2)
                    .foregroundStyle(Color(theme.dimForeground))
            }
        }
        .frame(height: size + 24)
    }
}
