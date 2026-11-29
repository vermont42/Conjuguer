//
//  QuizLevelTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
@Suite(.serialized, .testWorld)
struct QuizLevelTests {
  private func defaultQuizzes(level: QuizLevel, seeds: ClosedRange<UInt64>) -> [QuizQuestion] {
    Current.settings.quizLevel = level
    return seeds.flatMap { seed in
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
      quiz.start()
      defer {
        quiz.quit()
      }
      return quiz.questions.filter { $0.choice == nil }
    }
  }

  @Test func eachLevelAsksItsOwnTenses() {
    #expect(QuizLevel.beginner.slots == [.indicatifPrésent, .impératif])
    #expect(Set(QuizLevel.elementary.slots) == [
      .indicatifPrésent, .impératif, .passéComposé, .participePassé, .imparfait, .futurSimple, .conditionnelPrésent
    ])
    #expect(Set(QuizLevel.intermediate.slots) == Set(QuizLevel.elementary.slots).union([
      .subjonctifPrésent, .plusQueParfait, .conditionnelPassé, .participePrésent
    ]))
    #expect(Set(QuizLevel.advanced.slots) == Set(QuizTenseSlot.allCases))
  }

  @Test func noLevelAsksATenseTwice() {
    for level in QuizLevel.allCases {
      #expect(Set(level.slots).count == level.slots.count, "\(level)")
    }
  }

  @Test func theWeights() {
    let threes: Set<QuizTenseSlot> = [.indicatifPrésent, .passéComposé]
    let twos: Set<QuizTenseSlot> = [.impératif, .imparfait, .futurSimple, .conditionnelPrésent, .subjonctifPrésent, .passéSimple, .subjonctifImparfait]
    for slot in QuizTenseSlot.allCases {
      let expected = threes.contains(slot) ? 3 : twos.contains(slot) ? 2 : 1
      #expect(slot.weight == expected, "\(slot)")
    }
  }

  @Test func everyCellBelongsToOneSlot() {
    for slot in QuizTenseSlot.allCases {
      #expect(!slot.cells.isEmpty, "\(slot)")
      for cell in slot.cells {
        #expect(QuizTenseSlot(tense: cell) == slot, "\(cell)")
      }
    }
    #expect(QuizTenseSlot.impératif.cells.count == 3)
    #expect(QuizTenseSlot.impératifPassé.cells.count == 3)
    #expect(QuizTenseSlot(tense: .radicalFutur) == nil)
  }

  @Test(arguments: QuizLevel.allCases)
  func theDefaultQuizDrawsOnlyTheLevelsTensesAndEveryOne(level: QuizLevel) {
    let questions = defaultQuizzes(level: level, seeds: 1 ... 40)
    let asked = Set(questions.compactMap { QuizTenseSlot(tense: $0.tense) })
    #expect(questions.count == 40 * (Quiz.questionCount - (level == .beginner ? 0 : 1)), "A round from Elementary up asks one choice question.")
    #expect(asked == Set(level.slots))
  }

  @Test(arguments: QuizLevel.allCases)
  func theDefaultQuizDrawsEachTensesVerbsFromItsPools(level: QuizLevel) throws {
    for question in defaultQuizzes(level: level, seeds: 1 ... 20) {
      let slot = try #require(QuizTenseSlot(tense: question.tense))
      #expect(slot.verbPools.contains { $0.admits(question.verb) }, "\(question.verb.infinitif), \(slot)")
    }
  }

  // At Advanced the eight tenses that add only an auxiliary weigh 3 together, against the 22 of the
  // rest, which `weights(of:)` scales by eight: of 200, the présent's 24 is 12% of the draws, the
  // imparfait's 16 is 8%, the participe passé's 8 is 4%, and the eight tenses' 24 is 12% (Josh,
  // 2026-11-27, D12).
  @Test func theDefaultQuizDrawsEachTenseAtItsWeight() {
    let questions = defaultQuizzes(level: .advanced, seeds: 1 ... 600)
    let slots = QuizLevel.advanced.slots
    let weights = Dictionary(uniqueKeysWithValues: zip(slots, QuizTenseSlot.weights(of: slots)))
    let total = weights.values.reduce(0, +)
    #expect(total == 200)
    func share(_ isCounted: (QuizTenseSlot) -> Bool) -> Double {
      Double(questions.count { QuizTenseSlot(tense: $0.tense).map(isCounted) ?? false }) / Double(questions.count)
    }
    for slot in [QuizTenseSlot.indicatifPrésent, .imparfait, .participePassé] {
      let expected = Double(weights[slot] ?? 0) / Double(total)
      #expect(abs(share { $0 == slot } - expected) < expected * 0.2, "\(slot): \(share { $0 == slot }) against \(expected)")
    }
    let auxiliaryOnly = share(\.addsOnlyAnAuxiliary)
    #expect(abs(auxiliaryOnly - 0.12) < 0.12 * 0.2, "\(auxiliaryOnly)")
  }

  @Test func theTensesThatAddOnlyAnAuxiliaryWeighAsAClass() {
    let auxiliaryOnly: Set<QuizTenseSlot> = [
      .plusQueParfait, .conditionnelPassé, .futurAntérieur, .subjonctifPassé, .subjonctifPlusQueParfait, .passéAntérieur, .passéSurcomposé, .impératifPassé
    ]
    #expect(Set(QuizTenseSlot.allCases.filter(\.addsOnlyAnAuxiliary)) == auxiliaryOnly)
    let advanced = QuizLevel.advanced.slots
    let weights = QuizTenseSlot.weights(of: advanced)
    for (slot, weight) in zip(advanced, weights) {
      #expect(weight == (auxiliaryOnly.contains(slot) ? QuizTenseSlot.auxiliaryOnlyWeight : slot.weight * auxiliaryOnly.count), "\(slot)")
    }
    for level in [QuizLevel.beginner, .elementary, .intermediate] {
      #expect(QuizTenseSlot.weights(of: level.slots) == level.slots.map(\.weight), "\(level)")
    }
  }

  @Test func aStartedQuizCarriesTheLevel() {
    Current.settings.quizLevel = .intermediate
    let original = Current.analytics
    let spy = AnalyticsSpy()
    Current.analytics = spy
    defer {
      Current.analytics = original
    }

    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1)
    quiz.start()
    #expect(quiz.level == .intermediate)
    quiz.quit()

    #expect(spy.signalNames == [.quizStart, .quizQuit])
    #expect(spy.signalParameters.allSatisfy { $0[ParameterKey.level.rawValue] == "intermediate" })
  }

  @Test func eachLevelHasAName() {
    #expect(QuizLevel.allCases.map(\.localizedName) == ["Beginner", "Elementary", "Intermediate", "Advanced"])
    #expect(QuizLevel.elementary.localizedNameWithLabel == "Level: Elementary")
  }
}
