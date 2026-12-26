import Domain
import Foundation
import Testing
import UserNotifications

@testable import DeckSmash

@MainActor @Suite struct ReminderModelTests {
    /// iOS, without its questions.
    @MainActor private final class Centre {
        var isAllowed = false
        var answer = true
        var questions = 0
        /// While this is set, the question stays open.
        var isQuestionOpen = false
        var pending: [String: PlannedNotification] = [:]
        /// Runs once, before the next notification is added.
        var beforeAdding: (() -> Void)?

        var times: Set<Int> {
            Set(
                pending.values.compactMap {
                    guard case .clock(let parts) = $0.time else { return nil }
                    return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
                })
        }

        var closures: NotificationCentre {
            NotificationCentre(
                isAllowed: { self.isAllowed },
                ask: {
                    self.questions += 1
                    while self.isQuestionOpen { await Task.yield() }
                    self.isAllowed = self.answer
                    return self.answer
                },
                pending: { Array(self.pending.keys) },
                add: {
                    let action = self.beforeAdding
                    self.beforeAdding = nil
                    action?()
                    await Task.yield()
                    self.pending[$0.id] = $0
                },
                remove: { for id in $0 { self.pending[id] = nil } })
        }
    }

    private let sample: SampleDeck
    private let centre = Centre()
    private let defaults: UserDefaults

    init() async throws {
        sample = try await SampleDeck()
        let name = "test-\(UUID().uuidString)"
        defaults = try #require(UserDefaults(suiteName: name))
        defaults.removePersistentDomain(forName: name)
    }

    /// As after opening the app. Expires in some days, or never.
    private func open(expiresIn days: Double? = nil) async -> AppModel {
        let sample = sample
        let app = AppModel(
            open: { sample.services }, startFresh: {},
            expiry: days.map { .now.addingTimeInterval($0 * 86_400) },
            reminder: ReminderModel(centre: centre.closures, defaults: defaults))
        await app.start()
        await app.reminder.loadPermission()
        return app
    }

    private func leave(_ app: AppModel, until isDone: () -> Bool) async {
        app.moved(toFront: false)
        for _ in 0..<1_000 where !isDone() { try? await Task.sleep(for: .milliseconds(5)) }
        #expect(isDone())
        await app.reminder.finish()
    }

    @Test func startsOffAndAsksOnlyWhenTurnedOn() async {
        let app = await open(expiresIn: 5)
        #expect(!app.reminder.isOn && app.reminder.minutes == 480)
        #expect(Words.reminder(app.reminder) == "Off")
        app.reminder.choose(minutes: 540)
        await app.reminder.finish()
        #expect(centre.questions == 0 && centre.pending.isEmpty)

        await app.reminder.turn(on: true)
        await app.reminder.finish()
        #expect(centre.questions == 1 && !app.reminder.needsPermission)
        #expect(centre.times == [540] && centre.pending["expiry"] != nil)
        #expect(Words.reminder(app.reminder) != "Off")

        // The warning does not need the reminder.
        await app.reminder.turn(on: false)
        await app.reminder.finish()
        #expect(centre.questions == 1 && Array(centre.pending.keys) == ["expiry"])
    }

    @Test func refusedThenChangedInIOS() async {
        centre.answer = false
        let app = await open(expiresIn: 5)
        await app.reminder.turn(on: true)
        await app.reminder.finish()
        #expect(app.reminder.isOn && app.reminder.needsPermission && centre.pending.isEmpty)
        #expect(Words.reminder(app.reminder) == "Off")

        centre.isAllowed = true
        app.moved(toFront: true)
        for _ in 0..<1_000 where app.reminder.needsPermission { await Task.yield() }
        #expect(!app.reminder.needsPermission)
        await leave(app) { !centre.pending.isEmpty }
        #expect(centre.times == [480] && centre.pending["expiry"] != nil)

        centre.isAllowed = false
        await leave(app) { centre.pending.isEmpty }
        #expect(app.reminder.needsPermission)
    }

    @Test func leavingWhileTheQuestionIsOpen() async {
        let app = await open(expiresIn: 5)
        centre.isQuestionOpen = true
        let turning = Task { await app.reminder.turn(on: true) }
        for _ in 0..<1_000 where centre.questions == 0 { await Task.yield() }
        // No message under the question.
        #expect(!app.reminder.needsPermission)
        app.moved(toFront: false)
        app.reminder.choose(minutes: 600)
        await app.reminder.finish()
        #expect(centre.pending.isEmpty)
        centre.isQuestionOpen = false
        await turning.value
        await app.reminder.finish()
        #expect(centre.times == [600])
    }

    @Test func aChangeDuringAReplacementWins() async {
        let app = await open(expiresIn: 5)
        await app.reminder.turn(on: true)
        await app.reminder.finish()
        for minutes in 500...520 { app.reminder.choose(minutes: minutes) }
        await app.reminder.finish()
        #expect(centre.times == [520])

        centre.beforeAdding = { app.reminder.choose(minutes: 700) }
        app.reminder.choose(minutes: 600)
        await app.reminder.finish()
        #expect(centre.times == [700])
    }

    @Test func aNewInstallReplacesTheWarning() async throws {
        let old = await open(expiresIn: 5)
        await old.reminder.turn(on: true)
        await old.reminder.finish()
        old.reminder.choose(minutes: 555)
        await old.reminder.finish()
        let first = try #require(centre.pending["expiry"])

        // The switch and the time survive.
        let new = await open(expiresIn: 7)
        #expect(new.reminder.isOn && new.reminder.minutes == 555)
        await leave(new) { centre.pending["expiry"] != first }
        #expect(centre.pending["expiry"] != nil && centre.times == [555])

        let unknown = await open()
        await leave(unknown) { centre.pending["expiry"] == nil }
        #expect(centre.times == [555])
    }

    @Test func countsATypedLimitAndKeepsThePlanIfTheDecksCannotBeRead() async throws {
        let app = await open(expiresIn: 5)
        await app.newCards.load()
        await app.reminder.turn(on: true)
        await app.reminder.finish()
        let before = centre.pending
        #expect(before.count > 1)

        try sample.lock(true)
        app.reminder.replace()
        await app.reminder.finish()
        #expect(centre.pending == before)
        try sample.lock(false)

        // All cards are new, so no day has cards any more.
        app.newCards.type("0")
        await leave(app) { Array(centre.pending.keys) == ["expiry"] }
    }

    @Test func requestsForIOS() throws {
        let soon = PlannedNotification(
            id: "a", time: .instant(.now.addingTimeInterval(100)), title: "T", text: "B")
        let request = NotificationCentre.request(for: soon)
        #expect(request.identifier == "a" && request.content.title == "T")
        #expect(request.content.body == "B" && request.content.sound == .default)
        let interval = try #require(request.trigger as? UNTimeIntervalNotificationTrigger)
        #expect(!interval.repeats && abs(interval.timeInterval - 100) < 5)

        // iOS must find the same time in the date parts.
        let first = StudyDay(number: 0)
        let plan = ReminderPlan.notifications(
            at: .now, calendar: .current, minutes: 720, firstDay: first, expiry: nil)
        let dates = plan.compactMap {
            (NotificationCentre.request(for: $0).trigger as? UNCalendarNotificationTrigger)?
                .nextTriggerDate()
        }
        #expect(dates.count == 7 && dates == dates.sorted())
        #expect(dates.allSatisfy { $0 > .now && $0.timeIntervalSinceNow < 8 * 86_400 })
    }
}
