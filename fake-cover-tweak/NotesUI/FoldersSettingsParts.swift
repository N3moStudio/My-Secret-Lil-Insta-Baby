import SwiftUI
import UIKit

extension FoldersSettingsView {
    // MARK: Settings tab (secret trigger, invisible everywhere else)
    var settingsTab: some View {
        VStack(alignment: .leading, spacing: 14) {
            Text("Settings")
                .font(.notesLargeTitle)
                .tracking(-0.68)

            Text("SECRET TRIGGER")
                .font(.notesLabel)
                .tracking(0.13)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 0) {
                settingHeader("Unlock phrase", "Type this in a note to unlock · 3+ characters")
                SecureField("Unlock phrase", text: $phraseDraft)
                    .font(.notesBody)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .padding(.horizontal, 12)
                    .frame(height: 42)
                    .background(Color(uiColor: .secondarySystemFill), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .accessibilityIdentifier("settings.phrase")
                    .onChange(of: phraseDraft) { _, value in
                        engine.updatePhrase(value)
                    }
                    .padding(.bottom, 14)

                settingHeader("Trigger mode", "How the secret is armed")
                Picker("Trigger mode", selection: configBinding(\.mode)) {
                    ForEach(TriggerMode.allCases) { mode in
                        Text(mode == .phraseAndGesture ? "Phrase+gesture" : mode.rawValue).tag(mode)
                    }
                }
                .pickerStyle(.segmented)
                .labelsHidden()
                .padding(.bottom, 14)

                settingHeader("Confirmation gesture", "Invisible · haptic tick only")
                Picker("Confirmation gesture", selection: configBinding(\.gesture)) {
                    ForEach(ConfirmGesture.allCases) { gesture in
                        Text(gesture.rawValue).tag(gesture)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .padding(.bottom, 10)

                settingHeader("Match rule", "How typed text is compared")
                Picker("Match rule", selection: configBinding(\.match)) {
                    ForEach(MatchRule.allCases) { rule in
                        Text(rule.rawValue).tag(rule)
                    }
                }
                .pickerStyle(.menu)
                .labelsHidden()
                .padding(.bottom, 10)

                Divider()

                Toggle("Case sensitive", isOn: configBinding(\.isCaseSensitive))
                    .font(.notesBody)
                    .padding(.vertical, 10)
            }
            .padding(16)
            .glassSurface(AnyShape(.rect(cornerRadius: 18, style: .continuous)))

            Text("PRIVACY & FEEL")
                .font(.notesLabel)
                .tracking(0.13)
                .foregroundStyle(.secondary)
                .padding(.top, 4)

            VStack(alignment: .leading, spacing: 0) {
                Toggle("Erase phrase on unlock", isOn: configBinding(\.erasePhraseOnUnlock))
                    .font(.notesBody)
                    .padding(.vertical, 10)
                Divider()
                Toggle("Success haptic", isOn: configBinding(\.successHaptic))
                    .font(.notesBody)
                    .padding(.vertical, 10)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 6)
            .glassSurface(AnyShape(.rect(cornerRadius: 18, style: .continuous)))

            Text("The phrase is stored in the iOS Keychain, never in plain preferences, and erased from the note on unlock when enabled. Trigger options stay on this device and move to the shared App Group container when that entitlement exists.")
                .font(.notesSmall)
                .tracking(0.13)
                .foregroundStyle(.secondary)
                .padding(.top, 2)
        }
    }

    func settingHeader(_ title: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(title).font(.system(size: 15, weight: .medium))
            Text(subtitle).font(.system(size: 11)).foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.bottom, 6)
    }

    /// Writes every picker / toggle change straight through
    /// engine.updateConfiguration so options persist immediately.
    func configBinding<T>(_ keyPath: WritableKeyPath<TriggerConfiguration, T>) -> Binding<T> {
        Binding(
            get: { engine.configuration[keyPath: keyPath] },
            set: { newValue in
                var updated = engine.configuration
                updated[keyPath: keyPath] = newValue
                engine.updateConfiguration(updated)
            }
        )
    }
}
