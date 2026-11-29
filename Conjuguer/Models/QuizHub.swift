//
//  QuizHub.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import Foundation

/// What the Quiz tab shows before a quiz, row by row, worked out at one date. The daily session's,
/// the challenge's, Review's, and the last quiz's rows are today's, so `QuizHubView` moves the
/// date when the scene becomes active and when the day changes, and a tap on the challenge's row
/// asks a hub of the moment which challenge is today's.
@MainActor
struct QuizHub {
  let date: Date
  let level: QuizLevel
  let practice: PracticeStore
  let myVerbs: [Verb]
  let customQuiz: CustomQuiz

  /// A row that starts a session while it has questions, and otherwise says why it has none.
  struct SessionRow: Equatable {
    let detail: String
    let canStart: Bool
  }

  struct DailySessionRow: Equatable {
    let detail: String
    let showsStreak: Bool
  }

  /// Today's challenge at the learner's level: taken, it shares its result, and otherwise a tap
  /// starts it.
  enum ChallengeRow: Equatable {
    case start(DailyChallenge.Key)
    case share(DailyChallengeResult)

    var result: DailyChallengeResult? {
      if case .share(let result) = self {
        return result
      }
      return nil
    }

    var detail: String {
      result.map { L.DailyChallenge.doneToday($0.pointsLine) } ?? L.DailyChallenge.description
    }
  }

  struct LastQuizRow: Equatable {
    let title: String
    let level: QuizLevel?
    /// Whole days from the quiz to the hub's date, never fewer than none, since a clock set back
    /// would otherwise make the last quiz tomorrow's.
    let daysAgo: Int
    let resultLine: String

    var subjectLine: String {
      [title, level?.localizedName, Self.relativeDay(daysAgo: daysAgo)].compactMap { $0 }.joined(separator: " · ")
    }

    private static func relativeDay(daysAgo: Int) -> String {
      let formatter = RelativeDateTimeFormatter()
      formatter.dateTimeStyle = .named
      formatter.unitsStyle = .full
      // The app's language, which can differ from the region's.
      formatter.locale = Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
      return formatter.localizedString(from: DateComponents(day: -daysAgo))
    }
  }

  var dailySession: DailySessionRow {
    let streak = practice.streakStatus(at: date)
    return DailySessionRow(detail: streak.hubDetail, showsStreak: streak.length > 0)
  }

  var challenge: ChallengeRow {
    let key = DailyChallenge.Key(date: date, level: level)
    return practice.challengeResult(for: key).map(ChallengeRow.share) ?? .start(key)
  }

  func recordSession(_ session: QuizRecordSession) -> SessionRow {
    let count = session.askableCount(from: practice, at: date)
    let detail: String
    switch session {
    case .review:
      if count > 0 {
        detail = L.PracticeSession.reviewCount(count)
      } else {
        detail = practice.daysUntilNextDue(at: date).map { L.PracticeSession.reviewNextDue(inDays: $0) } ?? L.PracticeSession.reviewEmpty
      }
    case .mistakes:
      detail = count > 0 ? L.PracticeSession.mistakesCount(count) : L.PracticeSession.mistakesEmpty
    }
    return SessionRow(detail: detail, canStart: count > 0)
  }

  var masteryDetail: String {
    let mastery = Mastery(level: level, record: practice.record)
    return L.Mastery.hubSummary(
      masteredPatterns: mastery.masteredPatternCount,
      patterns: mastery.patternCount,
      masteredVerbs: mastery.masteredVerbCount,
      verbs: mastery.verbs.count
    )
  }

  var sentences: SessionRow {
    let hasSentences = !GapSentences.askable(at: level).isEmpty
    return SessionRow(detail: hasSentences ? L.Sentences.description : L.Sentences.empty, canStart: hasSentences)
  }

  /// Locked until enough forms of the level are mastered.
  var speedRound: SessionRow {
    let masteredCount = SpeedRound.openingCount(at: level, in: practice)
    guard masteredCount >= SpeedRound.minimumMasteredCount else {
      return SessionRow(detail: L.SpeedRound.locked(needed: SpeedRound.minimumMasteredCount, mastered: masteredCount), canStart: false)
    }
    let detail = practice.speedRoundBest.map { L.SpeedRound.descriptionWithBest($0) } ?? L.SpeedRound.description
    return SessionRow(detail: detail, canStart: true)
  }

  var lastQuiz: LastQuizRow? {
    guard let result = practice.lastResult else {
      return nil
    }
    var parts = [L.ResultsView.correct(result.correctCount, of: result.questionCount)]
    if result.secondAttemptCount > 0 {
      parts.append(L.ResultsView.secondTry(result.secondAttemptCount))
    }
    // A Speed Round counts right answers and scores no points.
    if result.kind != .speedRound {
      parts.append(L.QuizView.score(result.score))
    }
    return LastQuizRow(
      title: result.title,
      level: result.level,
      daysAgo: max(WidgetDateHelper.daysBetween(result.date, and: date, in: practice.calendar), 0),
      resultLine: parts.joined(separator: " · ")
    )
  }

  func scope(for tabScope: TabQuizScope) -> QuizScope {
    switch tabScope {
    case .allVerbs:
      return .allVerbs
    case .myVerbs:
      return .myVerbs(myVerbs)
    case .custom:
      return .custom(customQuiz, myVerbs: myVerbs)
    }
  }

  /// What a round of the picker's quiz asks: ten, or fewer when a list has fewer cells at the
  /// level, as My Verbs with aller alone has at Beginner.
  func questionCount(for tabScope: TabQuizScope) -> Int {
    scope(for: tabScope).askableCellCount(at: level, limit: Quiz.questionCount)
  }

  func canStart(_ tabScope: TabQuizScope) -> Bool {
    switch tabScope {
    case .allVerbs:
      return true
    case .myVerbs:
      return QuizScope.myVerbs(myVerbs).hasEnoughCells(at: level)
    case .custom:
      return customQuiz.canBeAsked(at: level, myVerbs: myVerbs)
    }
  }

  var myVerbsNote: String {
    if myVerbs.isEmpty {
      return L.QuizView.myVerbsEmpty
    }
    if !QuizScope.myVerbs(myVerbs).hasEnoughCells(at: level) {
      return L.QuizView.myVerbsTooFewCells
    }
    return L.QuizView.myVerbsCount(myVerbs.count)
  }

  /// Why Start is disabled, or what Start asks.
  var customQuizNote: String {
    customQuiz.blocker(at: level, myVerbs: myVerbs)?.line ?? L.CustomQuiz.description
  }
}

// Semantic ordering: the picker's segments, the default first.
/// What the Quiz tab's picker offers. A quiz over one verb starts from that verb's page instead.
/// The tab opens on `allVerbs` at every launch, so the default quiz stays the default.
enum TabQuizScope: CaseIterable {
  case allVerbs
  case myVerbs
  case custom

  var displayName: String {
    switch self {
    case .allVerbs:
      return L.QuizView.allVerbs
    case .myVerbs:
      return L.MyVerbs.title
    case .custom:
      return L.CustomQuiz.segment
    }
  }
}
