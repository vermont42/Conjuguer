//
//  VerbEssentials.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation

/// Verb Essentials: given an irregular verb, the learner supplies its three key conjugations, the
/// il or elle présent, passé composé, and futur simple, and the ils présent too when its stem is
/// one the il form does not show (plaignent beside plaint). Each is its own question, graded
/// alone, but they are shown together as one step, so the learner sees the verb's pattern
/// assemble.
extension QuizScope {
  /// Five verbs make fifteen to twenty blanks, about the default quiz's two or three minutes,
  /// since a verb's later blanks come quickly.
  static let verbEssentialsVerbCount = 5

  /// The most blanks five verbs can make. The round's own length is its verbs'.
  static let verbEssentialsQuestionCount = verbEssentialsVerbCount * (PracticeItem.Stem.shown.count + 1)

  /// Nil asks the irregular verbs of the learner's band.
  static func verbEssentials(_ verbs: [Verb]? = nil) -> QuizScope {
    QuizScope(
      verbs: verbs,
      questionCount: verbEssentialsQuestionCount,
      source: .verbEssentials,
      kind: .verbEssentials
    )
  }

  /// What the title bar and the Live Activity call a session whose questions look like any
  /// quiz's: Review, My Mistakes, Verb Essentials, a model's practice, Name the Conjugation,
  /// Phrases à trous, the Speed Round, the daily session, or the daily challenge.
  var sessionTitle: String? {
    switch kind {
    case .challenge:
      return L.DailyChallenge.title
    case .daily:
      return L.DailySession.title
    case .speedRound:
      return L.SpeedRound.title
    case .sentences:
      return L.Sentences.title
    case .recognition:
      return L.Recognition.title
    case .modelPractice(let session, _):
      return session.title
    case .verbEssentials:
      return L.VerbEssentials.title
    case .recordSession(let session):
      return session.title
    case .allVerbs, .myVerbs, .verbPage, .collection, .custom, .practiceSet:
      return nil
    }
  }
}

extension Verb {
  /// Whether Verb Essentials asks the verb: one learned verb by verb, whose three key
  /// conjugations the record keeps, and which has all three. Rendre's verbs are learned by their
  /// pattern, and gésir has only its présent.
  var isAskedByVerbEssentials: Bool {
    !PracticeItem.isLearnedByPattern(self)
      && !QuizDraw.excludedEntries.contains(dictionaryKey)
      && PracticeItem.keyConjugations(of: self).count == PracticeItem.Stem.shown.count
  }

  /// The ils présent, which Verb Essentials and a model's practice add for a verb whose présent
  /// has a second stem (Josh, 2026-11-27, D7, and the list of verbs, 2026-11-28).
  static let secondStemTense = Tense.indicatifPrésent(.thirdPlural)

  /// Whether the ils présent is built on a stem the il form does not show: plaignent beside
  /// plaint, boivent beside boit, dorment beside dort, and font, vont, and sont. A stem the il form
  /// gives once its t, d, or e is dropped is shown, as partent's, rendent's, and ouvrent's are, but
  /// prennent's is not, since prend gives pren. Croient beside croit is shown, though croyons is
  /// not, since the blank is the ils form. Each form's first spelling is compared.
  var hasSecondPrésentStem: Bool {
    guard
      canBeQuizzed(Self.secondStemTense),
      let il = firstSpelling(of: PracticeItem.Stem.présent.keyTense),
      let ils = firstSpelling(of: Self.secondStemTense)
    else {
      return false
    }
    guard ils.hasSuffix(Self.thirdPluralEnding) else {
      return true
    }
    let stem = ils.dropLast(Self.thirdPluralEnding.count)
    return !Self.thirdSingularEndings.contains { stem + $0 == il }
  }

  /// What a step of Verb Essentials asks, in its order: the key conjugations, with the ils présent
  /// after the il's for a verb whose présent has a second stem, so that the two stems stand side
  /// by side (Josh, 2026-11-28).
  var essentialsTenses: [Tense] {
    guard hasSecondPrésentStem else {
      return Self.keyTenses
    }
    var tenses = Self.keyTenses
    tenses.insert(Self.secondStemTense, at: 1)
    return tenses
  }

  private func firstSpelling(of tense: Tense) -> String? {
    Conjugator.conjugatedString(infinitif: infinitif, tense: tense, extraLetters: extraLetters, pronounGender: .masculine)?
      .lowercased()
      .components(separatedBy: Tense.alternateConjugationSeparator)
      .first
  }

  private static let thirdPluralEnding = "ent"
  private static let thirdSingularEndings = ["", "t", "d", "e"]
}

extension QuizDraw {
  /// One step of Verb Essentials: the verb's `essentialsTenses`. `PracticeItem.exercised` maps
  /// each back to its key conjugation in the record, the ils présent to the présent's.
  static func verbEssentialsStep(verb: Verb) -> [QuizQuestion] {
    let stepID = UUID()
    return verb.essentialsTenses.map { QuizQuestion(verb: verb, tense: $0, stepID: stepID) }
  }

  /// A round of Verb Essentials: `count` distinct verbs drawn from `verbs` that it can ask. Verbs
  /// whose IDs are in `asked` are drawn only once every other verb has been, so that five more
  /// verbs are new for as long as the band lasts.
  static func verbEssentialsSteps(
    verbs: [Verb],
    count: Int,
    asked: Set<String>,
    using generator: inout some RandomNumberGenerator
  ) -> [[QuizQuestion]] {
    let askable = verbs.filter(\.isAskedByVerbEssentials)
    let fresh = askable.filter { !asked.contains($0.id) }.shuffled(using: &generator)
    let repeated = askable.filter { asked.contains($0.id) }.shuffled(using: &generator)
    return (fresh + repeated).prefix(count).map(verbEssentialsStep)
  }
}

extension Quiz {
  struct EssentialsRow: Identifiable {
    enum Content {
      /// Asked earlier in the step, and answered.
      case answered(QuizResult)
      case current
      /// A re-ask asks only the missed key conjugations, and shows the others as hints.
      case given(String)
      case pending
    }

    let question: QuizQuestion
    let content: Content

    var id: String {
      question.tense.cellKey
    }
  }

  /// The questions of the current step, which a Verb Essentials verb's blanks share. Any other
  /// question is a step of its own.
  var currentStepRange: Range<Int> {
    let index = currentQuestionIndex
    guard index < questions.count, let stepID = questions[index].stepID else {
      return index ..< (index + 1)
    }
    var lower = index
    while lower > 0, questions[lower - 1].stepID == stepID {
      lower -= 1
    }
    var upper = index + 1
    while upper < questions.count, questions[upper].stepID == stepID {
      upper += 1
    }
    return lower ..< upper
  }

  var isFirstQuestionOfStep: Bool {
    currentStepRange.lowerBound == currentQuestionIndex
  }

  /// The current verb's rows, in its step's order. Nil unless the question belongs to a step of
  /// Verb Essentials. Each answered question has its result at the same index, since a
  /// re-ask is only ever inserted after the current question.
  var essentialsRows: [EssentialsRow]? {
    guard scope.isVerbEssentials, let question = currentQuestion, question.stepID != nil else {
      return nil
    }
    let step = currentStepRange
    return question.verb.essentialsTenses.map { tense in
      let row = QuizQuestion(verb: question.verb, tense: tense)
      guard let index = step.first(where: { questions[$0].tense == tense }) else {
        let given = Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: tense, extraLetters: question.verb.extraLetters) ?? ""
        return EssentialsRow(question: row, content: .given(given))
      }
      let content: EssentialsRow.Content
      if index < currentQuestionIndex, quizResults.indices.contains(index) {
        content = .answered(quizResults[index])
      } else if index == currentQuestionIndex {
        content = .current
      } else {
        content = .pending
      }
      return EssentialsRow(question: row, content: content)
    }
  }

  /// Where a missed question returns, and the step it joins.
  ///
  /// A question shown alone returns after `reaskGap` others. A Verb Essentials blank returns after
  /// the next verb's step, as a step of its own whose other rows are given, so that a re-ask never
  /// lands among another verb's blanks. A second miss in the same verb joins the first's re-ask,
  /// after it, which keeps the step's order.
  static func reaskPlacement(of index: Int, in questions: [QuizQuestion]) -> (position: Int, stepID: UUID?) {
    let question = questions[index]
    guard let stepID = question.stepID else {
      return (reaskPosition(after: index, in: questions.count), nil)
    }
    let later = questions.indices.dropFirst(index + 1)
    if
      let joined = later.first(where: { questions[$0].isReask && questions[$0].verb.id == question.verb.id }),
      let joinedStep = questions[joined].stepID {
      return (stepEnd(from: joined, in: questions, stepID: joinedStep), joinedStep)
    }
    let nextStart = stepEnd(from: index, in: questions, stepID: stepID)
    guard nextStart < questions.count else {
      return (questions.count, UUID())
    }
    return (stepEnd(from: nextStart, in: questions, stepID: questions[nextStart].stepID), UUID())
  }

  /// The index after the last question of the step that holds `index`.
  private static func stepEnd(from index: Int, in questions: [QuizQuestion], stepID: UUID?) -> Int {
    guard stepID != nil else {
      return index + 1
    }
    return questions.indices.dropFirst(index + 1).first { questions[$0].stepID != stepID } ?? questions.count
  }
}
