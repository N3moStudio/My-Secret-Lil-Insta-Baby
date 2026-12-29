import Foundation
import Observation
import UIKit

/// Silently watches typed text and quiet tap events. No visible affordance
/// anywhere: the confirmation targets are the note's date, title and header.
/// Fires exactly one light haptic and a single unlock callback on commit.
@MainActor
@Observable
final class SecretGestureEngine {
    var configuration: TriggerConfiguration
    private(set) var phrase: String
    /// Bumped once on commit so the editor can erase the phrase from the note.
    private(set) var commitCount = 0
    private var phraseArmed = false
    private var recentTaps: [(gesture: ConfirmGesture, time: Date)] = []
    @ObservationIgnored var onUnlock: (() -> Void)?

    init(configuration: TriggerConfiguration? = nil, phrase: String? = nil) {
        self.configuration = configuration ?? TriggerStore.loadConfiguration()
        self.phrase = phrase ?? TriggerStore.loadPhrase()
    }

    func updatePhrase(_ newValue: String) {
        phrase = newValue
        TriggerStore.savePhrase(newValue)
    }

    func updateConfiguration(_ newValue: TriggerConfiguration) {
        configuration = newValue
        TriggerStore.saveConfiguration(newValue)
    }

    /// Shortest phrase that may arm the trigger. Very short phrases would
    /// unlock on almost any typing and erase letters from the note.
    static let minimumPhraseLength = 3

    /// Call on every editor text change with the combined title + body.
    func noteTextDidChange(_ text: String) {
        let trimmedPhrase = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedPhrase.count >= Self.minimumPhraseLength else {
            phraseArmed = false
            return
        }
        let haystack = configuration.isCaseSensitive ? text : text.lowercased()
        let needle = configuration.isCaseSensitive ? phrase : phrase.lowercased()
        phraseArmed = configuration.match == .exact
            ? haystack.trimmingCharacters(in: .whitespacesAndNewlines) == needle.trimmingCharacters(in: .whitespacesAndNewlines)
            : haystack.contains(needle)
        if phraseArmed && configuration.mode == .phrase {
            commit()
        }
    }

    /// Call from quiet, unlabelled tap targets (date, title, header).
    func register(_ gesture: ConfirmGesture) {
        let now = Date()
        recentTaps.removeAll { now.timeIntervalSince($0.time) > 2.0 }
        recentTaps.append((gesture, now))

        let isConfirmed: Bool
        switch gesture {
        case .fiveTapHeader:
            isConfirmed = recentTaps.filter {
                $0.gesture == .fiveTapHeader && now.timeIntervalSince($0.time) <= 2.0
            }.count >= 5
        default:
            // Double-tap arrives from a double-tap recognizer; single-tap
            // targets (date, long press) are confirmed on the first event.
            isConfirmed = true
        }
        guard isConfirmed else { return }

        if configuration.mode == .gesture, gesture == configuration.gesture {
            commit()
        } else if configuration.mode == .phraseAndGesture, phraseArmed, gesture == configuration.gesture {
            commit()
        }
    }

    /// Removes the phrase from note text after unlock so the secret is not left behind.
    func erasePhrase(from text: String) -> String {
        let trimmed = phrase.trimmingCharacters(in: .whitespacesAndNewlines)
        guard configuration.erasePhraseOnUnlock, trimmed.count >= Self.minimumPhraseLength else { return text }
        return text.replacingOccurrences(
            of: NSRegularExpression.escapedPattern(for: phrase),
            with: "",
            options: configuration.isCaseSensitive ? [.regularExpression] : [.regularExpression, .caseInsensitive]
        )
    }

    /// Quick cover gestures: triple-tap the Notes title, or hold the top-right corner.
    func forceUnlock() {
        commit()
    }

    private func commit() {
        guard commitCount == 0 else { return }
        if configuration.successHaptic {
            UIImpactFeedbackGenerator(style: .light).impactOccurred()
        }
        commitCount += 1
        onUnlock?()
    }
}
