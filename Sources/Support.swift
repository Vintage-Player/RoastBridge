import Foundation
import Combine

struct SupportSchedule: Codable {
    private static let key = "support.schedule.v2"
    private static let launchThreshold = 10
    private static let reminderMonths = 1
    private static let disabledKey = "support.remindersDisabled"
    private static let shownKey = "support.hasShownReminder"
    private var since: Date
    private var launches = 0
    private var supporter: Bool

    private init(start: Date, supporter: Bool = false) {
        since = start
        self.supporter = supporter
    }

    private func save(to defaults: UserDefaults) {
        if let data = try? JSONEncoder().encode(self) { defaults.set(data, forKey: Self.key) }
    }

    static func disableReminders(defaults: UserDefaults) {
        defaults.set(true, forKey: disabledKey)
    }

    static func hasShownReminder(defaults: UserDefaults) -> Bool {
        defaults.bool(forKey: shownKey)
    }

    // A browser visit is not a donation. Only an explicit user report resets this window.
    static func reportDonation(defaults: UserDefaults = .standard, now: Date = Date()) {
        Self(start: now, supporter: true).save(to: defaults)
    }

    static func recordLaunch(defaults: UserDefaults = .standard, now: Date = Date()) -> Bool {
        guard !defaults.bool(forKey: disabledKey) else { return false }
        var state = defaults.data(forKey: key).flatMap {
            try? JSONDecoder().decode(Self.self, from: $0)
        } ?? Self(start: now)
        state.launches += 1
        let month = Calendar(identifier: .gregorian).date(byAdding: .month, value: reminderMonths, to: state.since)
        let elapsed = month.map { now >= $0 } ?? false
        let frequent = state.launches >= launchThreshold
        let due = state.supporter ? (elapsed && frequent) : (elapsed || frequent)
        if due {
            defaults.set(true, forKey: shownKey)
            state.since = now
            state.launches = 0
        }
        state.save(to: defaults)
        return due
    }
}

@MainActor final class SupportReminders: ObservableObject {
    @Published var isPresented = false
    private(set) var canDisable = false
    private var countedLaunch = false
    private let defaults: UserDefaults
    let url: URL?

    init(defaults: UserDefaults = .standard,
         profile: String? = Bundle.main.object(forInfoDictionaryKey: "SupportURL") as? String) {
        self.defaults = defaults
        url = profile.flatMap { value in
            guard let link = URL(string: value), link.scheme == "https",
                  ["buymeacoffee.com", "www.buymeacoffee.com"].contains(link.host ?? ""),
                  link.path.count > 1 else { return nil }
            return link
        }
    }

    func onLaunch(now: Date = Date()) {
        guard !countedLaunch, url != nil else { return }
        countedLaunch = true
        canDisable = SupportSchedule.hasShownReminder(defaults: defaults)
        isPresented = SupportSchedule.recordLaunch(defaults: defaults, now: now)
    }

    func reportDonation() {
        SupportSchedule.reportDonation(defaults: defaults)
        isPresented = false
    }

    func disableForever() {
        guard canDisable else { return }
        SupportSchedule.disableReminders(defaults: defaults)
        isPresented = false
    }
}
