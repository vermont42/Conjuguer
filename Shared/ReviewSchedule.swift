//
//  ReviewSchedule.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import Foundation

/// When an item of the practice record is next due, and which box of the ladder it is in. This is
/// the Leitner system: an item enters the first box, a right answer moves it up one, and a wrong
/// answer or a lookup from search sends it back to the first. A revealed review card moves an item
/// up only as far as the second box, so that only a typed answer reaches the third, where an item
/// counts as mastered (Josh, 2026-11-27).
///
/// Due dates fall at the start of a day, so an item missed in the evening is due at the next
/// midnight.
nonisolated struct ReviewSchedule: Codable, Equatable, Sendable {
  // A field added later must be optional, as on `PracticeRecord.Entry`, which holds this: a
  // required one would fail to decode every record written before it.

  /// Days between reviews, box by box. The last box repeats.
  static let intervals = [1, 3, 7, 14, 30]

  let box: Int
  let due: Date

  /// An item entering the ladder, or sent back to its start: by a lookup from search, which
  /// suggests the verb was forgotten, or by a wrong answer.
  static func start(at date: Date, calendar: Calendar) -> ReviewSchedule {
    ReviewSchedule(box: 0, due: dueDate(days: intervals[0], after: date, calendar: calendar))
  }

  /// An item never practiced, which a first answer treats as due in the first box: a right one
  /// moves it to the second box, three days on, and a wrong one leaves it in the first, due
  /// tomorrow.
  static func new(at date: Date) -> ReviewSchedule {
    ReviewSchedule(box: 0, due: date)
  }

  func isDue(at date: Date) -> Bool {
    due <= date
  }

  /// The learner recalled the item, so it waits longer next time.
  func reviewed(at date: Date, calendar: Calendar) -> ReviewSchedule {
    let next = min(max(box + 1, 0), Self.intervals.count - 1)
    return ReviewSchedule(box: next, due: Self.dueDate(days: Self.intervals[next], after: date, calendar: calendar))
  }

  /// A quiz's answer. A wrong one starts the item over. A right one moves it up only when it was
  /// due, so that a pattern asked three times in one session does not climb three boxes in an
  /// afternoon, which would defeat the spacing.
  func answered(correctly: Bool, at date: Date, calendar: Calendar) -> ReviewSchedule {
    guard correctly else {
      return Self.start(at: date, calendar: calendar)
    }
    return isDue(at: date) ? reviewed(at: date, calendar: calendar) : self
  }

  /// The highest box a reveal can raise an item to.
  static let revealCeiling = 1

  /// The review card's conjugations were revealed. A reveal says nothing of whether the learner
  /// knew them, so it raises an item in the first box to the second and no further, and waits out
  /// the interval of an item already higher without moving it.
  func revealed(at date: Date, calendar: Calendar) -> ReviewSchedule {
    let next = max(box, min(box + 1, Self.revealCeiling))
    return ReviewSchedule(box: next, due: Self.dueDate(days: Self.intervals[next], after: date, calendar: calendar))
  }

  private static func dueDate(days: Int, after date: Date, calendar: Calendar) -> Date {
    let day = calendar.startOfDay(for: date)
    return calendar.date(byAdding: .day, value: days, to: day) ?? day.addingTimeInterval(Double(days) * 86_400)
  }
}
