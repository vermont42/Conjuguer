//
//  PracticeStore.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation
import Observation

/// The app's view of `PracticeRecord`: it maps questions and lookups to items, saves each change
/// to the App Group's defaults, and answers in verbs for the review card.
@Observable
final class PracticeStore {
  private(set) var record: PracticeRecord
  private(set) var lastResult: LastQuizResult?
  /// The most right answers in one Speed Round, kept on the device and sent nowhere.
  private(set) var speedRoundBest: Int?
  /// Kept on the device and sent only as a band.
  private(set) var dailyStreak = DailyStreak()
  /// The challenges taken in the last week, the newest last, kept on the device and sent nowhere.
  /// Reset Practice keeps them, since each is a day's result rather than a record of what is known,
  /// and forgetting one would let its challenge be taken again.
  private(set) var challengeResults: [DailyChallengeResult] = []
  /// When the review card was last dismissed before its reveal, which hides the card for the rest
  /// of that day. Kept beside the record rather than in it, since it leaves the items due.
  private(set) var cardDismissal: Date?
  private let getterSetter: GetterSetter
  // Autoupdating by default: a stored `Calendar.current` keeps the time zone of the moment it was
  // read, so a learner who flies across zones would see items fall due at the old midnight until
  // the app relaunched.
  let calendar: Calendar

  struct CardOffer: Equatable {
    let verb: Verb
    /// The verb's due key conjugations among those the card shows.
    let items: [PracticeItem]
    /// Whole days since a key conjugation of the verb was last looked up or answered.
    let daysSinceActivity: Int?
    /// Whether that was a lookup rather than a quiz answer.
    let wasLookedUp: Bool
  }

  init(getterSetter: GetterSetter, calendar: Calendar = .autoupdatingCurrent) {
    self.getterSetter = getterSetter
    self.calendar = calendar
    record = Self.storedRecord(in: getterSetter)
    lastResult = getterSetter.get(key: LastQuizResult.storageKey).flatMap(LastQuizResult.init(json:))
    speedRoundBest = getterSetter.get(key: Self.speedRoundBestKey).flatMap { Int($0) }
    dailyStreak = getterSetter.getCodable(key: DailyStreak.storageKey) ?? DailyStreak()
    challengeResults = getterSetter.getCodable(key: DailyChallengeResult.storageKey) ?? []
    cardDismissal = getterSetter.getCodable(key: Self.cardDismissalKey)
  }

  static let speedRoundBestKey = "speedRoundBest"
  static let cardDismissalKey = "reviewCardDismissal"
  /// A stored record that this build could not decode, kept as it was written.
  static let unreadableRecordKey = "practiceRecordUnreadable"

  /// The stored record, or an empty one when there is none or it cannot be decoded. One that
  /// cannot is copied aside first, since the next save overwrites it: a build that added a
  /// required field, or one malformed entry, would otherwise erase the learner's whole history
  /// with nothing kept. A copy already aside stays, since it holds the older history.
  private static func storedRecord(in getterSetter: GetterSetter) -> PracticeRecord {
    guard let json = getterSetter.get(key: PracticeRecord.storageKey) else {
      return PracticeRecord()
    }
    if let record = PracticeRecord(json: json) {
      return record
    }
    if getterSetter.get(key: unreadableRecordKey) == nil {
      getterSetter.set(key: unreadableRecordKey, value: json)
    }
    return PracticeRecord()
  }

  var isEmpty: Bool {
    record.isEmpty
  }

  func recordAnswer(verb: Verb, tense: Tense, answer: PracticeRecord.Answer, at date: Date = .now) {
    let item = PracticeItem.exercised(by: tense, of: verb)
    let cell: String?
    if case .keyConjugation = item {
      cell = tense.cellKey
    } else {
      cell = nil
    }
    record.recordAnswer(
      item,
      answer: answer,
      at: date,
      cell: cell,
      canRaise: PracticeItem.answerCanRaise(tense, of: verb),
      showsSecondStem: tense == Verb.secondStemTense && verb.hasSecondPrésentStem,
      calendar: calendar
    )
    save()
  }

  /// The cell Review and My Mistakes ask of the item: a key conjugation's cell last missed, while
  /// its verb still has it, and otherwise the item's own.
  func cell(of item: PracticeItem) -> Tense? {
    guard
      let verb = item.verb,
      let key = record.entry(for: item)?.missedCell,
      let missed = Tense(cellKey: key),
      verb.canBeQuizzed(missed),
      PracticeItem.exercised(by: missed, of: verb) == item
    else {
      return item.tense
    }
    return missed
  }

  /// A verb page was opened. Only a lookup, an open from search, sends the verb's key
  /// conjugations back to the first box; any other open enters those not yet in the record.
  func recordLookup(_ verb: Verb, opening: VerbOpening, at date: Date = .now) {
    let items = PracticeItem.keyConjugations(of: verb)
    guard !items.isEmpty else {
      return
    }
    record.recordLookup(items, at: date, reschedules: opening.restartsKeyConjugations, calendar: calendar)
    save()
  }

  /// The items due at `date`, the longest overdue first.
  func dueItems(at date: Date = .now) -> [PracticeItem] {
    record.dueItems(at: date)
  }

  func missedItems() -> [PracticeItem] {
    record.missedItems()
  }

  /// Whole days until Review next has an item to ask: 1 for tomorrow. Nil when nothing is
  /// scheduled.
  func daysUntilNextDue(at date: Date = .now) -> Int? {
    record.nextDue(after: date).map { WidgetDateHelper.daysBetween(date, and: $0, in: calendar) }
  }

  /// The irregular verb whose shown key conjugation is longest overdue, with each of its due key
  /// conjugations that the card shows. A passé simple, which the card does not show, waits for a
  /// quiz. Nothing on a day the card was dismissed unrevealed.
  func cardOffer(at date: Date = .now) -> CardOffer? {
    if let cardDismissal, calendar.isDate(cardDismissal, inSameDayAs: date) {
      return nil
    }
    let due = dueItems(at: date)
    guard let verb = due.lazy.compactMap(Self.cardVerb(of:)).first(where: { !$0.keyConjugations().isEmpty }) else {
      return nil
    }
    let items = due.filter { Self.cardVerb(of: $0) == verb }
    let entries = PracticeItem.Stem.shown.compactMap { stem in
      record.entry(for: .keyConjugation(verb: verb.dictionaryKey, stem: stem))
    }
    let latest = entries.max { ($0.lastActivity ?? .distantPast) < ($1.lastActivity ?? .distantPast) }
    return CardOffer(
      verb: verb,
      items: items,
      daysSinceActivity: latest?.lastActivity.map { WidgetDateHelper.daysBetween($0, and: date, in: calendar) },
      wasLookedUp: latest?.wasLastLookedUp ?? true
    )
  }

  /// Whether each of the offer's items is still due. A lookup of the verb elsewhere, a quiz
  /// answer, or Reset Practice can end an offer that the card still holds.
  func holds(_ offer: CardOffer, at date: Date = .now) -> Bool {
    Set(offer.items).isSubset(of: dueItems(at: date))
  }

  func recordReview(_ offer: CardOffer, at date: Date = .now) {
    record.recordReview(offer.items, at: date, calendar: calendar)
    save()
  }

  /// The card was dismissed before its reveal: "not now, not here", not "not today". Its items
  /// stay due for Review and the daily session, and no card is offered again that day, the next
  /// verb's included, since offering one at once would undo the dismissal (Josh, 2026-11-27).
  func dismissCard(at date: Date = .now) {
    cardDismissal = date
    getterSetter.setCodable(key: Self.cardDismissalKey, value: date)
  }

  var hasAnythingToReset: Bool {
    !isEmpty || lastResult != nil || speedRoundBest != nil || !dailyStreak.isEmpty
  }

  func recordResult(_ result: LastQuizResult) {
    lastResult = result
    if let json = result.json {
      getterSetter.set(key: LastQuizResult.storageKey, value: json)
    }
  }

  /// A finished Speed Round's right answers, kept when they beat the best. Returns whether they
  /// did. A round with none right sets no best.
  @discardableResult
  func recordSpeedRound(_ correctCount: Int) -> Bool {
    guard correctCount > (speedRoundBest ?? 0) else {
      return false
    }
    speedRoundBest = correctCount
    getterSetter.set(key: Self.speedRoundBestKey, value: "\(correctCount)")
    return true
  }

  func challengeResult(for key: DailyChallenge.Key) -> DailyChallengeResult? {
    challengeResults.last { $0.key == key }
  }

  /// A challenge's result as it stands, which a challenge keeps from its first answer. It replaces
  /// `previous`, what the same challenge kept at its last answer, and nothing else, since a
  /// challenge is taken once. Results more than a week before `now` go. Returns the result the
  /// challenge keeps.
  @discardableResult
  func recordChallenge(_ result: DailyChallengeResult, replacing previous: DailyChallengeResult? = nil, now: Date = .now) -> DailyChallengeResult {
    if let kept = challengeResult(for: result.key), kept != previous {
      return kept
    }
    let calendar = WidgetDateHelper.calendar
    let oldest = calendar.date(byAdding: .day, value: -DailyChallengeResult.keptDays, to: calendar.startOfDay(for: now)) ?? now
    challengeResults = challengeResults.filter { $0.key != result.key && $0.key.date >= oldest } + [result]
    getterSetter.setCodable(key: DailyChallengeResult.storageKey, value: challengeResults)
    return result
  }

  /// Returns the streak the session leaves.
  @discardableResult
  func recordDailySession(at date: Date = .now) -> DailyStreak.Status {
    dailyStreak.recordSession(at: date, calendar: calendar)
    getterSetter.setCodable(key: DailyStreak.storageKey, value: dailyStreak)
    return dailyStreak.status(at: date, calendar: calendar)
  }

  func streakStatus(at date: Date = .now) -> DailyStreak.Status {
    dailyStreak.status(at: date, calendar: calendar)
  }

  /// Settings' Reset Practice, which forgets the last result, the Speed Round's best, the daily
  /// streak, the card's dismissal, and a record copied aside too, but keeps the challenges'
  /// results.
  func reset() {
    record.reset()
    save()
    getterSetter.remove(key: Self.unreadableRecordKey)
    lastResult = nil
    getterSetter.remove(key: LastQuizResult.storageKey)
    speedRoundBest = nil
    getterSetter.remove(key: Self.speedRoundBestKey)
    dailyStreak = DailyStreak()
    getterSetter.remove(key: DailyStreak.storageKey)
    cardDismissal = nil
    getterSetter.remove(key: Self.cardDismissalKey)
  }

  private static func cardVerb(of item: PracticeItem) -> Verb? {
    guard case let .keyConjugation(_, stem) = item, stem.isShown else {
      return nil
    }
    return item.verb
  }

  private func save() {
    if let json = record.json {
      getterSetter.set(key: PracticeRecord.storageKey, value: json)
    }
  }
}
