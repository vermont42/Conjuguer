//
//  QuizActivityAttributes.swift
//  Conjuguer
//
//  Shared between the app and the widget extension.
//

import ActivityKit
import Foundation

// Live Activity payload for an in-progress quiz (Lock Screen + Dynamic Island).
nonisolated struct QuizActivityAttributes: ActivityAttributes {
  /// The quiz's level, or the name of a Review or My Mistakes session, which asks by none.
  let level: String

  struct ContentState: Codable, Hashable, Sendable {
    let currentQuestion: Int
    // In the state, not the attributes, since a re-ask lengthens the round while it runs. It
    // counts the session so far, so the second round of ten reads 11/20.
    let totalQuestions: Int
    let score: Int
    // The instant the quiz clock counts from, so the Lock Screen / Dynamic Island can render
    // `Text(_, style: .timer)` and let the OS animate the elapsed time between updates
    // instead of freezing on a String pushed per answer. Nil while the quiz clock is hidden,
    // and while it stands still, since the OS's timer cannot pause.
    let startDate: Date?
    // The elapsed time when the update was sent, shown while the clock stands still, for a held
    // correction or once the quiz is finished. Nil while the quiz clock is hidden.
    let elapsedTime: String?
    let isFinished: Bool
  }
}
