//
//  QuizDueItems.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation

/// How a default session mixes in items the practice record says are due, so that a learner who
/// never opens a review still relearns.
extension QuizDraw {
  static let dueItemLimit = 3

  /// A question for each due item that the level asks, in the record's order, most overdue first,
  /// and at most `limit` of those that `accepts` takes. A key conjugation asks its own cell of its
  /// verb. A pattern asks its cell of a verb from the band that shares the pattern. An item the
  /// level does not ask, such as a passé simple below Advanced, or a looked-up verb beyond the band,
  /// waits, so that the default quiz stays within its level. `accepts` is asked once of each
  /// question, so that a round can place it as it is drawn.
  @MainActor static func dueQuestions(
    for items: [PracticeItem],
    level: QuizLevel,
    limit: Int = dueItemLimit, // swiftlint:disable:this function_default_parameter_at_end
    accepting accepts: (QuizQuestion) -> Bool = { _ in true },
    using generator: inout some RandomNumberGenerator
  ) -> [QuizQuestion] {
    var questions: [QuizQuestion] = []
    for item in items where questions.count < limit {
      guard let question = dueQuestion(for: item, level: level, using: &generator), accepts(question) else {
        continue
      }
      questions.append(question)
    }
    return questions
  }

  @MainActor private static func dueQuestion(for item: PracticeItem, level: QuizLevel, using generator: inout some RandomNumberGenerator) -> QuizQuestion? {
    guard let (tense, verbs) = askedVerbs(for: item, at: level) else {
      return nil
    }
    if case .keyConjugation = item {
      return verbs.first.map { QuizQuestion(verb: $0, tense: tense) }
    }
    return verbs.randomElement(using: &generator).map { QuizQuestion(verb: $0, tense: tense) }
  }

  /// Whether a default round or a daily session at `level` can ask the item, which the reminder
  /// counts.
  @MainActor static func asks(_ item: PracticeItem, at level: QuizLevel) -> Bool {
    askedVerbs(for: item, at: level) != nil
  }

  /// The item's cell and the verbs of the level's band it may be asked of: a key conjugation's own
  /// verb, or those sharing a pattern. Nil when the level asks none.
  @MainActor private static func askedVerbs(for item: PracticeItem, at level: QuizLevel) -> (tense: Tense, verbs: [Verb])? {
    guard let tense = item.tense, level.asks(tense) else {
      return nil
    }
    let (bandVerbs, bandKeys) = dueCandidates(in: level.band)
    let verbs: [Verb]
    switch item {
    case .keyConjugation:
      guard let verb = item.verb, bandKeys.contains(verb.dictionaryKey), level.asks(tense, of: verb) else {
        return nil
      }
      verbs = [verb]
    case .pattern:
      verbs = patternVerbs(for: item, tense: tense, from: bandVerbs)
    }
    return verbs.isEmpty ? nil : (tense, verbs)
  }

  @MainActor private static var dueCandidatesByBand: [FrequencyBand?: (verbs: [Verb], keys: Set<String>)] = [:]

  /// The band's askable verbs and their keys, kept, since filtering and hashing every verb cost
  /// most of an Advanced quiz's start.
  @MainActor private static func dueCandidates(in band: FrequencyBand?) -> (verbs: [Verb], keys: Set<String>) {
    if let cached = dueCandidatesByBand[band] {
      return cached
    }
    let verbs = verbs(in: band).filter { !excludedEntries.contains($0.dictionaryKey) }
    let candidates = (verbs: verbs, keys: Set(verbs.map(\.dictionaryKey)))
    dueCandidatesByBand[band] = candidates
    return candidates
  }

  /// A verb of `verbs` whose `tense` exercises the pattern `item`, drawn at random.
  static func patternVerb(
    for item: PracticeItem,
    tense: Tense,
    from verbs: [Verb],
    using generator: inout some RandomNumberGenerator
  ) -> Verb? {
    patternVerbs(for: item, tense: tense, from: verbs).randomElement(using: &generator)
  }

  /// The verbs of `verbs` whose `tense` exercises the pattern `item`. A base's own verbs share
  /// every cell of its pattern and need no conjugating to check, so the rest of its family,
  /// manger's verbs for parler's, is searched only when none fits.
  static func patternVerbs(for item: PracticeItem, tense: Tense, from verbs: [Verb]) -> [Verb] {
    guard case let .pattern(model, _, _, _) = item else {
      return []
    }
    func fits(_ verb: Verb) -> Bool {
      verb.canBeQuizzed(tense) && PracticeItem.exercised(by: tense, of: verb) == item
    }
    var fitting = verbs.filter { $0.model == model && fits($0) }
    if fitting.isEmpty, PracticeItem.patternBases.contains(model) {
      fitting = verbs.filter { $0.model != model && PracticeItem.patternBase(of: $0) == model && fits($0) }
    }
    return fitting
  }

  /// The drawn round with due items in the places of drawn questions of the same standing, one of
  /// the same tense where there is one, so that the counts the draw promises hold for the whole
  /// round. A due item waits when no unplaced question shares its standing, or when another
  /// question of the round asks its verb.
  @MainActor static func placing(_ items: [PracticeItem], level: QuizLevel, into drawn: [QuizQuestion], using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
    var round = drawn
    var placed: Set<Int> = []
    func claimsAPlace(for question: QuizQuestion) -> Bool {
      let standing = Standing(question.verb)
      let slot = QuizTenseSlot(tense: question.tense)
      let open = round.indices.filter { !placed.contains($0) && Standing(round[$0].verb) == standing }
      guard let index = open.first(where: { QuizTenseSlot(tense: round[$0].tense) == slot }) ?? open.first else {
        return false
      }
      guard !round.indices.contains(where: { $0 != index && round[$0].verb.id == question.verb.id }) else {
        return false
      }
      round[index] = question
      placed.insert(index)
      return true
    }
    _ = dueQuestions(for: items, level: level, accepting: claimsAPlace, using: &generator)
    return round
  }

  /// The drawn questions with the due ones placed among them at random.
  static func mixing(_ due: [QuizQuestion], into drawn: [QuizQuestion], using generator: inout some RandomNumberGenerator) -> [QuizQuestion] {
    var questions = drawn
    for question in due {
      questions.insert(question, at: Int.random(in: 0 ... questions.count, using: &generator))
    }
    return questions
  }
}
