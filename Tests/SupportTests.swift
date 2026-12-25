import Foundation

@main struct SupportTests {
    @MainActor static func main() {
        let id = "RoastBridgeTests." + UUID().uuidString
        let store = UserDefaults(suiteName: id)!
        defer { store.removePersistentDomain(forName: id) }
        let calendar = Calendar(identifier: .gregorian)
        func date(_ month: Int, _ day: Int) -> Date {
            calendar.date(from: DateComponents(year: 2027, month: month, day: day, hour: 12))!
        }
        func launch(_ month: Int, _ day: Int) -> Bool {
            SupportSchedule.recordLaunch(defaults: store, now: date(month, day))
        }
        for _ in 1...9 { precondition(!launch(1, 1)) }
        precondition(launch(1, 1))
        for _ in 1...9 { precondition(!launch(1, 2)) }
        precondition(launch(1, 2))
        precondition(!launch(2, 1))
        precondition(launch(2, 2))
        store.removePersistentDomain(forName: id)
        precondition(!launch(1, 31))
        precondition(!launch(2, 27))
        precondition(launch(2, 28))
        for _ in 1...9 { precondition(!launch(3, 1)) }
        SupportSchedule.reportDonation(defaults: store, now: date(3, 1))
        for _ in 1...8 { precondition(!launch(7, 1)) }
        precondition(!launch(7, 2))
        precondition(launch(7, 2))
        for _ in 1...15 { precondition(!launch(8, 1)) }
        precondition(launch(8, 2))
        precondition(!launch(9, 2))
        SupportSchedule.reportDonation(defaults: store, now: date(9, 3))
        for _ in 1...10 { precondition(!launch(10, 2)) }
        precondition(launch(10, 3))
        store.removePersistentDomain(forName: id)
        let profile = "https://buymeacoffee.com/lukis"
        func start(_ month: Int) -> SupportReminders {
            let model = SupportReminders(defaults: store, profile: profile)
            model.onLaunch(now: date(month, 1))
            return model
        }
        let initial = start(1)
        for _ in 1...12 { initial.onLaunch(now: date(2, 1)) }
        precondition(!initial.isPresented)
        let first = start(2)
        precondition(first.isPresented && !first.canDisable)
        first.disableForever()
        precondition(first.isPresented)
        first.isPresented = false
        let second = start(3)
        precondition(second.isPresented && second.canDisable)
        second.disableForever()
        precondition(!second.isPresented)
        for _ in 1...20 {
            let later = start(10)
            precondition(!later.isPresented && later.url?.absoluteString == profile)
        }
        SupportSchedule.reportDonation(defaults: store, now: date(10, 1))
        for _ in 1...15 { precondition(!start(12).isPresented) }
        print("PASS: one count per launch, second reminder opt-out persists, coffee link retained")
        print("PASS: OR before support, AND after support, repeat gifts, month end and 8 starts in 4 months")
    }
}
