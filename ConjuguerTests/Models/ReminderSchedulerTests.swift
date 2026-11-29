//
//  ReminderSchedulerTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/29/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// `UNUserNotificationCenter` is out of a unit test's reach, so these test what the real
/// scheduler hands it: the order of its work, what it removes, and its triggers' dates.
@MainActor
@Suite("Reminder Scheduler")
struct ReminderSchedulerTests {
  /// The second piece of work waits for the first, which suspends partway, as a reschedule
  /// does at each call to the notification center.
  @Test func serialTasksRunOneAfterAnother() async {
    let tasks = SerialTasks()
    var steps: [String] = []
    tasks.enqueue {
      steps.append("first begins")
      for _ in 0 ..< 10 {
        await Task.yield()
      }
      steps.append("first ends")
    }
    await tasks.enqueue {
      steps.append("second")
    }.value

    #expect(steps == ["first begins", "first ends", "second"])
  }

  /// A reminder kept is replaced by its new request rather than removed first, and only the
  /// app's own reminders are removed.
  @Test func onlyRemindersNotRescheduledAreRemoved() {
    let prefix = DailyReminderPlan.identifierPrefix
    let pending = [prefix + "2026-11-02", prefix + "2026-11-03", prefix + "2026-11-04", "someoneElse"]
    let kept = [prefix + "2026-11-03", prefix + "2026-11-04", prefix + "2026-11-05"]

    #expect(ReminderSchedulerReal.staleIdentifiers(pending: pending, kept: kept) == [prefix + "2026-11-02"])
  }

  /// Components read in the learner's Chinese calendar named no leap month, so a trigger in 2028's
  /// leap month matched a day a month away. The trigger's components are Gregorian and name
  /// their calendar.
  @Test func aTriggerMatchesItsDateInAChineseLeapMonth() throws {
    let paris = try #require(TimeZone(identifier: "Europe/Paris"))
    let gregorian = WidgetDateHelper.gregorian(in: paris)
    let date = try #require(gregorian.date(from: DateComponents(year: 2028, month: 7, day: 1, hour: 18, minute: 0)))
    var chinese = Calendar(identifier: .chinese)
    chinese.timeZone = paris
    #expect(chinese.dateComponents([.month], from: date).isLeapMonth == true)

    let components = ReminderSchedulerReal.triggerComponents(for: date, timeZone: paris)
    #expect(components.calendar?.identifier == .gregorian)
    #expect(components.month == 7)
    #expect(components.day == 1)
    #expect(components.date == date)
  }
}
