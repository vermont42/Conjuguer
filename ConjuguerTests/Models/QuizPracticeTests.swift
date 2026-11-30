//
//  QuizPracticeTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Foundation
import Testing

// Nested in QuizTests, whose .testWorld trait gives each test here a world of its own.
extension QuizTests {
  @MainActor
  @Suite("Practice record")
  struct PracticeTests {
    private let tenDaysAgo = Date.now.addingTimeInterval(-10 * 86_400)

    private func verb(_ key: String) throws -> Verb {
      try #require(Verb.verbs[key])
    }

    private func item(of question: QuizQuestion) -> PracticeItem {
      .exercised(by: question.tense, of: question.verb)
    }

    @Test func answersAreRecordedAsGivenAndKeptOnQuit() throws {
      let practice = Current.practice
      Current.settings.quizLevel = .elementary
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 11)
      quiz.start()
      let first = try #require(quiz.currentQuestion)
      quiz.process(proposedAnswer: first.rightAnswer)
      let second = try #require(quiz.currentQuestion)
      quiz.process(proposedAnswer: "definitelywrong")
      quiz.continueAfterCorrection()

      quiz.quit()

      #expect(practice.record.entry(for: item(of: first))?.lastAnswerWasRight == true)
      #expect(practice.record.entry(for: item(of: second))?.lastAnswerWasRight == false)
      #expect(practice.record.entries.count <= 2)
    }

    @Test func everyScopeWritesToTheRecord() throws {
      let practice = Current.practice
      let parler = try verb("parler")
      for scope in [QuizScope.verbPage(parler), .myVerbs([parler])] {
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 3)
        quiz.start(scope: scope)
        let question = try #require(quiz.currentQuestion)

        quiz.process(proposedAnswer: question.rightAnswer)

        #expect(practice.record.entry(for: item(of: question))?.lastAnswerWasRight == true)
        quiz.quit()
      }
    }

    @Test func dueItemsAreLimitedToTheLevelAndTheBandInTheRecordsOrder() throws {
      let venir = try verb("venir")
      let rare = try #require(Verb.verbs.values.sorted { $0.dictionaryKey < $1.dictionaryKey }.first { verb in
        !PracticeItem.isLearnedByPattern(verb) && !verb.isIn(.top1000) && !verb.keyConjugations().isEmpty
      })
      let items: [PracticeItem] = [
        .keyConjugation(verb: venir.dictionaryKey, stem: .passéSimple),
        .keyConjugation(verb: rare.dictionaryKey, stem: .présent),
        .pattern(model: "1-1", tense: "subjonctif_present", person: "fs", takesÊtre: false),
        .keyConjugation(verb: venir.dictionaryKey, stem: .futur),
        .pattern(model: "1-2B", tense: "indicatif_present", person: "fp", takesÊtre: false),
        .pattern(model: "1-1", tense: "passe_compose", person: "ts", takesÊtre: true),
        .pattern(model: "2-1", tense: "imparfait", person: "sp", takesÊtre: false)
      ]
      var generator = SeededRandomNumberGenerator(seed: 5)

      let questions = QuizDraw.dueQuestions(for: items, level: .elementary, using: &generator)

      // Elementary asks no passé simple and no subjonctif, and the rare verb is beyond its band.
      #expect(questions.map(\.tense) == [.futurSimple(.thirdSingular), .indicatifPrésent(.firstPlural), .passéComposé(.thirdSingular)])
      #expect(questions[0].verb == venir)
      #expect(questions.map(item(of:)) == [items[3], items[4], items[5]])
      #expect(questions.allSatisfy { $0.verb.isIn(.top300) })
    }

    @Test func tenMoreMixesInDueItems() throws {
      let practice = Current.practice
      let venir = try verb("venir")
      practice.recordAnswer(verb: venir, tense: .imparfait(.secondSingular), answer: .wrong, at: tenDaysAgo)
      let venirPrésent = PracticeItem.exercised(by: .indicatifPrésent(.thirdSingular), of: venir)
      Current.settings.quizLevel = .elementary
      var checked = 0
      var placed = 0

      for seed in UInt64(1) ... 8 {
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
        quiz.start()
        quiz.finishRightly()
        guard practice.dueItems().contains(venirPrésent) else {
          quiz.quit()
          continue
        }
        let firstRound = quiz.questions.count
        quiz.continueSession()
        #expect(quiz.questions.count - firstRound == Quiz.questionsPerRound)
        // A due item takes the place of a question of its standing, and waits when there is none.
        let round = quiz.questions[firstRound...]
        let asksVenir = round.contains { $0.verb == venir && $0.tense == .indicatifPrésent(.thirdSingular) }
        #expect(asksVenir || !round.contains { QuizDraw.Standing($0.verb) == QuizDraw.Standing(venir) }, "seed \(seed)")
        placed += asksVenir ? 1 : 0
        checked += 1
        quiz.quit()
      }
      #expect(checked >= 4)
      #expect(placed >= 2)
    }

    // The ranked round is the same for every learner of a level: whatever the record holds, a
    // seed draws the questions it draws for an empty record (Josh, 2026-11-27).
    @Test(arguments: [QuizLevel.elementary, .advanced])
    func theFirstRoundHoldsNoDueItem(level: QuizLevel) throws {
      Current.settings.quizLevel = level
      let seeds = UInt64(1) ... 30
      func firstRounds() -> [[String]] {
        seeds.map { seed in
          let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
          quiz.start()
          defer {
            quiz.quit()
          }
          return quiz.questions.map { $0.choice?.question.id ?? "\($0.verb.id) \($0.tense)" }
        }
      }
      let empty = firstRounds()
      let practice = Current.practice
      for infinitif in ["venir", "faire", "parler", "redonner", "finir"] {
        let verb = try verb(infinitif)
        for tense in [Tense.indicatifPrésent(.thirdSingular), .passéComposé(.thirdSingular), .futurSimple(.firstPlural), .imparfait(.secondSingular)] {
          practice.recordAnswer(verb: verb, tense: tense, answer: .wrong, at: tenDaysAgo)
        }
      }
      #expect(practice.dueItems().count >= 10)
      #expect(firstRounds() == empty)
    }

    // Due items take the places of drawn questions of the same standing, so a round that holds
    // regular due items still asks half of its typed questions of irregular verbs, and its core
    // and prefixed verbs as an unmixed round does.
    @Test func aRoundWithDueItemsKeepsItsMix() throws {
      let practice = Current.practice
      let parler = try verb("parler")
      for tense in [Tense.indicatifPrésent(.firstSingular), .indicatifPrésent(.secondSingular), .indicatifPrésent(.firstPlural), .imparfait(.firstSingular), .imparfait(.secondPlural), .futurSimple(.thirdPlural)] {
        practice.recordAnswer(verb: parler, tense: tense, answer: .wrong, at: tenDaysAgo)
      }
      let dueKeys = Set(practice.dueItems().map(\.key))
      Current.settings.quizLevel = .elementary
      var placed = 0

      for seed in UInt64(1) ... 30 {
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
        quiz.start()
        quiz.finishRightly()
        let firstRound = quiz.questions.count
        quiz.continueSession()
        let typed = quiz.questions[firstRound...].filter { $0.choice == nil }
        #expect(typed.count == Quiz.questionsPerRound - 1)
        #expect(typed.filter { VerbDraw.isIrregular($0.verb) }.count == (typed.count + 1) / QuizDraw.irregularShareDivisor, "seed \(seed)")
        #expect(typed.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions, "seed \(seed)")
        #expect(typed.contains { QuizDraw.isDerivative($0.verb) }, "seed \(seed)")
        placed += typed.filter { dueKeys.contains(item(of: $0).key) }.count
        quiz.quit()
      }
      #expect(placed >= 30)
    }

    @Test func aTenMoreRoundTakesAtMostThreeDueItems() throws {
      let practice = Current.practice
      let parler = try verb("parler")
      for tense in [Tense.indicatifPrésent(.firstSingular), .indicatifPrésent(.secondSingular), .indicatifPrésent(.firstPlural), .imparfait(.firstSingular), .imparfait(.secondPlural)] {
        practice.recordAnswer(verb: parler, tense: tense, answer: .wrong, at: tenDaysAgo)
      }
      Current.settings.quizLevel = .elementary
      var generator = SeededRandomNumberGenerator(seed: 1)
      let due = QuizDraw.dueQuestions(for: practice.dueItems(), level: .elementary, using: &generator)
      #expect(due.count == QuizDraw.dueItemLimit)

      let dueKeys = Set(practice.dueItems().map(\.key))
      let drawn = try ["chanter", "donner", "garder", "porter"].map { QuizQuestion(verb: try verb($0), tense: .conditionnelPrésent(.thirdSingular)) }
      let round = QuizDraw.placing(practice.dueItems(), level: .elementary, into: drawn, using: &generator)
      #expect(round.count == drawn.count)
      #expect(round.filter { dueKeys.contains(item(of: $0).key) }.count == QuizDraw.dueItemLimit)
    }

    @Test func aScopedQuizMixesInNothing() throws {
      let practice = Current.practice
      let venir = try verb("venir")
      practice.recordAnswer(verb: venir, tense: .imparfait(.secondSingular), answer: .wrong, at: tenDaysAgo)
      let parler = try verb("parler")

      for scope in [QuizScope.myVerbs([parler]), .verbPage(parler)] {
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 2)
        quiz.start(scope: scope)
        #expect(quiz.questions.allSatisfy { $0.verb == parler })
        quiz.quit()
      }
      #expect(!QuizScope.myVerbs([parler]).mixesDueItems(isFirstRound: false))
      #expect(QuizScope.allVerbs.mixesDueItems(isFirstRound: false))
      let practiceSetScope = PracticeSet(custom: CustomQuiz(verbSet: .band(.top100)), level: .beginner).scope(source: .sharedLink)
      #expect(!practiceSetScope.mixesDueItems(isFirstRound: false))
    }
  }
}
