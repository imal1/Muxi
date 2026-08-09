import SwiftUI

/// Grouped the way a user would guess. Nothing is shown for a capability the app
/// does not have — a visible switch that does nothing is worse than an absent one.
struct SettingsView: View {
    let theme: TerminalTheme

    @Environment(\.dismiss) private var dismiss
    @AppStorage(SettingsKey.theme) private var themeChoice = SettingsDefault.theme
    @AppStorage(SettingsKey.scrollbackRows) private var scrollbackRows = SettingsDefault.scrollbackRows
    @AppStorage(SettingsKey.stickyModifiers) private var stickyModifiers = SettingsDefault.stickyModifiers
    @AppStorage(SettingsKey.optionAsMeta) private var optionAsMeta = SettingsDefault.optionAsMeta

    var body: some View {
        NavigationStack {
            Form {
                Section("Appearance") {
                    Picker("Theme", selection: $themeChoice) {
                        ForEach(AppTheme.allCases) { choice in
                            Text(choice.label).tag(choice)
                        }
                    }
                    .pickerStyle(.segmented)
                }

                Section("Terminal") {
                    NavigationLink("Font and size") {
                        FontSettingsView(theme: theme)
                    }
                    Picker("Scrollback", selection: $scrollbackRows) {
                        ForEach(SettingsDefault.scrollbackChoices, id: \.self) { rows in
                            Text("\(rows) lines").tag(rows)
                        }
                    }
                    Text("Scrollback applies to sessions started from now on.")
                        .font(.caption)
                        .foregroundStyle(Color(theme.dimForeground))
                }

                Section("Keyboard") {
                    Toggle("Sticky modifiers", isOn: $stickyModifiers)
                    Text("Off means Control and Alt must be held rather than tapped.")
                        .font(.caption)
                        .foregroundStyle(Color(theme.dimForeground))
                    Toggle("Option as Meta", isOn: $optionAsMeta)
                }
            }
            .navigationTitle("Settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
    }
}
