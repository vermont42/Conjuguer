//
//  QuizTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 6/15/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
@Suite(.serialized, .testWorld)
struct QuizTests {
  // A seeded quiz is deterministic, so a test can read the built questions, conjugate each
  // itself, and feed the correct answer back.
  private func makeDeterministicQuiz(level: QuizLevel = .elementary, clock: TestClock = TestClock()) -> Quiz {
    Current.settings.quizLevel = level
    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1, now: clock.now)
    quiz.start()
    return quiz
  }

  @Test func testQuizLifecycle() {
    Current.settings.quizLevel = .elementary
    let quiz = Current.quiz

    quiz.start()
    #expect(quiz.quizState == .inProgress)
    #expect(quiz.questions.count == 10)

    quiz.finishWrongly()

    // Every miss is asked again but the round's choice question and the last two questions, so
    // seven or eight, as the choice falls.
    let reasked = quiz.questions.filter { !$0.isReask }.dropLast(Quiz.reaskMinimumFollowing).filter { $0.choice == nil }.count
    #expect([7, 8].contains(reasked))
    #expect(quiz.quizResults.count == 10 + reasked)
    #expect(quiz.sessionQuestionCount == 10)
    #expect(quiz.reaskCount == reasked)
    #expect(quiz.currentQuestionIndex == 10 + reasked)
    #expect(quiz.shouldShowResults)
    #expect(quiz.quizState == .notStarted)
  }

  @Test func testAllIncorrectAnswersScoreZero() {
    Current.settings.quizLevel = .elementary
    let quiz = Current.quiz

    quiz.start()
    quiz.finishWrongly()

    #expect(quiz.score == 0)
  }

  // The timer does not advance during a synchronous test, so this is the quickest quiz possible,
  // and speed adds nothing.
  @Test(arguments: QuizLevel.allCases)
  func everyLevelScoresTenARightAnswerAndNothingElse(level: QuizLevel) {
    let quiz = makeDeterministicQuiz(level: level)
    quiz.finishRightly()

    #expect(quiz.currentQuestionIndex == 10)
    #expect(quiz.shouldShowResults)
    #expect(quiz.elapsedTime == 0)
    #expect(quiz.score == 100)
  }

  @Test func testBestScoreWriteBack() {
    let winningQuiz = makeDeterministicQuiz()
    winningQuiz.finishRightly()
    #expect(Current.settings.bestScore(at: .elementary) == 100)

    let losingQuiz = makeDeterministicQuiz()
    losingQuiz.finishWrongly()
    #expect(losingQuiz.score == 0)
    #expect(Current.settings.bestScore(at: .elementary) == 100, "A lower score must not overwrite the stored best.")
  }

  @Test(arguments: QuizLevel.allCases)
  func noSeededQuizAsksADefectiveCell(level: QuizLevel) {
    Current.settings.quizLevel = level
    for seed in UInt64(0) ..< 100 {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
      quiz.start()
      #expect(quiz.questions.count == 10)
      for question in quiz.questions where !question.verb.canBeQuizzed(question.tense) {
        Issue.record("Seed \(seed) asked \(question.verb.infinitif), \(question.tense.titleCaseName)\(question.tense.pronounDecorator).")
      }
      quiz.quit()
    }
  }

  /// What the draw asks, `canBeQuizzed`, checked against what each cell is built from rather than
  /// against the defect group's own list: a compound tense needs the participe passé, and the
  /// conjugator must build the cell. Seoir's and bruire's compound tenses once passed `hasCell`.
  @Test func noCellAQuizMayAskLacksWhatItIsBuiltOn() {
    for verb in Verb.verbs.values where verb.defectGroupId != nil {
      for tense in Tense.allConcreteCases where verb.canBeQuizzed(tense) {
        if tense.isCompound, !verb.hasCell(.participePassé) {
          Issue.record("\(verb.infinitif) may be asked \(tense) but has no participe passé.")
        }
        if Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters) == nil {
          Issue.record("\(verb.infinitif) may be asked \(tense), which the conjugator does not build.")
        }
      }
    }
  }

  @Test func aSeedRepeatsItsQuiz() {
    Current.settings.quizLevel = .advanced
    func questions(seed: UInt64) -> [String] {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
      quiz.start()
      defer {
        quiz.quit()
      }
      return quiz.questions.map { "\($0.verb.id) \($0.tense)" }
    }
    let first = questions(seed: 7)
    #expect(questions(seed: 7) == first)
    #expect(questions(seed: 8) != first)
  }

  /// Connaître's first question in Verb Essentials is il connaît, which the 1990 rectifications
  /// spell connait.
  @Test func recordsTheAppsSpellingOfAVariant() throws {
    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1)
    quiz.start(scope: .verbEssentials([try #require(Verb.verbs["connaître"])]))
    defer {
      quiz.quit()
    }
    let question = try #require(quiz.currentQuestion)
    #expect(question.tense == .indicatifPrésent(.thirdSingular))
    #expect(question.rightAnswer.lowercased() == "connaît")
    #expect(StandardVariants.variants(of: "connaît", verb: question.verb, tense: question.tense).contains("connait"))

    quiz.process(proposedAnswer: "connait")

    let result = try #require(quiz.quizResults.first)
    #expect(result.conjugationResult == .totalMatch)
    #expect(result.shownSpelling == question.rightAnswer)
  }

  @Test func aWrongAnswerHoldsItsQuestionUntilContinue() throws {
    let quiz = makeDeterministicQuiz()
    let first = try #require(quiz.questions.first)

    quiz.process(proposedAnswer: "x")
    let correction = try #require(quiz.correction)
    #expect(correction.difference.given == "x")
    #expect(quiz.currentQuestionIndex == 0)
    #expect(quiz.quizResults.count == 1)

    quiz.process(proposedAnswer: first.rightAnswer)
    #expect(quiz.quizResults.count == 1, "An answer typed while a correction is held is not graded.")

    quiz.continueAfterCorrection()
    #expect(quiz.correction == nil)
    #expect(quiz.currentQuestionIndex == 1)
    quiz.quit()
  }

  @Test func aRightAnswerAdvancesAtOnce() throws {
    let quiz = makeDeterministicQuiz()
    let first = try #require(quiz.questions.first)
    quiz.process(proposedAnswer: first.rightAnswer)
    #expect(quiz.correction == nil)
    #expect(quiz.currentQuestionIndex == 1)
    quiz.quit()
  }

  /// Answers every question right until one whose answer has four letters or more, and returns
  /// that answer with a letter added, which is one slip from it.
  private func reachASlip(_ quiz: Quiz) throws -> (slip: String, answer: String) {
    for question in quiz.questions {
      if question.choice != nil {
        quiz.skipChoice()
        continue
      }
      let answer = question.rightAnswer.lowercased()
      if answer.filter(\.isLetter).count >= AnswerSlip.minimumLetterCount {
        return (answer + "q", answer)
      }
      quiz.process(proposedAnswer: answer)
    }
    throw SlipNotFound()
  }

  private struct SlipNotFound: Error {}

  @Test func aSlipEarnsOneMoreAttempt() throws {
    let quiz = makeDeterministicQuiz()
    let (slip, answer) = try reachASlip(quiz)
    let index = quiz.currentQuestionIndex
    let resultCount = quiz.quizResults.count
    let score = quiz.score

    quiz.process(proposedAnswer: slip)
    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.firstAttempt == slip)
    #expect(quiz.correction == nil)
    #expect(quiz.currentQuestionIndex == index)
    #expect(quiz.quizResults.count == resultCount)

    quiz.process(proposedAnswer: answer)
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(quiz.currentQuestionIndex == index + 1)
    #expect(quiz.score == score + 5)
    let result = try #require(quiz.quizResults.last)
    #expect(result.conjugationResult == .secondAttemptMatch)
    #expect(result.firstAttempt == slip)
    #expect(result.actualAnswer == answer)
    #expect(quiz.secondAttemptCount == 1)
    #expect(quiz.correctCount == index)
    quiz.quit()
  }

  @Test func aQuestionGetsOneMoreAttemptAtMost() throws {
    let quiz = makeDeterministicQuiz()
    let (slip, _) = try reachASlip(quiz)
    let index = quiz.currentQuestionIndex

    quiz.process(proposedAnswer: slip)
    quiz.process(proposedAnswer: slip)
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(quiz.correction != nil)
    #expect(quiz.currentQuestionIndex == index)
    let result = try #require(quiz.quizResults.last)
    #expect(result.conjugationResult == .noMatch)
    #expect(result.firstAttempt == slip)

    quiz.continueAfterCorrection()
    #expect(quiz.currentQuestionIndex == index + 1)
    #expect(quiz.firstAttempt == nil)
    quiz.quit()
  }

  @Test func theClockRunsDuringASecondAttempt() throws {
    let clock = TestClock()
    let quiz = makeDeterministicQuiz(clock: clock)
    let (slip, _) = try reachASlip(quiz)
    quiz.process(proposedAnswer: slip)
    clock.tick(quiz, seconds: 1)
    #expect(quiz.elapsedTime == 1)
    quiz.quit()
    #expect(!quiz.isAwaitingSecondAttempt)
  }

  @Test func aRightSecondAttemptEarnsHalfPointsAtAdvanced() throws {
    let quiz = makeDeterministicQuiz(level: .advanced)
    let (slip, answer) = try reachASlip(quiz)
    let score = quiz.score
    quiz.process(proposedAnswer: slip)
    quiz.process(proposedAnswer: answer)
    #expect(quiz.score == score + 5)
    quiz.quit()
  }

  /// A Return with nothing typed, as a hardware keyboard's second press after a correction sends
  /// it, is no answer.
  @Test func anEmptyReturnChangesNothing() throws {
    let quiz = makeDeterministicQuiz()
    while quiz.currentQuestion?.choice != nil {
      quiz.skipChoice()
    }
    let index = quiz.currentQuestionIndex
    let score = quiz.score
    let resultCount = quiz.quizResults.count
    for answer in ["", "   ", " ! "] {
      quiz.process(proposedAnswer: answer)
      #expect(quiz.correction == nil, "\(answer)")
      #expect(!quiz.isAwaitingSecondAttempt, "\(answer)")
      #expect(quiz.currentQuestionIndex == index)
      #expect(quiz.quizResults.count == resultCount)
      #expect(quiz.score == score)
    }
    quiz.process(proposedAnswer: try #require(quiz.currentQuestion).rightAnswer)
    #expect(quiz.quizResults.last?.conjugationResult == .totalMatch)
    quiz.quit()
  }

  @Test func theClockStandsStillWhileACorrectionIsHeld() {
    let clock = TestClock()
    let quiz = makeDeterministicQuiz(clock: clock)
    clock.tick(quiz, seconds: 1)
    #expect(quiz.elapsedTime == 1)

    quiz.process(proposedAnswer: "x")
    clock.tick(quiz, seconds: 2)
    clock.advance(by: 30)
    #expect(quiz.elapsedTime == 1)

    quiz.continueAfterCorrection()
    clock.tick(quiz, seconds: 1)
    #expect(quiz.elapsedTime == 2)
    quiz.quit()
  }

  /// The clock measures time, not its timer's ticks, which a suspended app does not fire (Josh,
  /// 2026-11-29).
  @Test func timeAwayFromTheAppCounts() {
    let clock = TestClock()
    let quiz = makeDeterministicQuiz(clock: clock)
    clock.tick(quiz, seconds: 2)
    clock.advance(by: 90)
    clock.tick(quiz, seconds: 1)
    #expect(quiz.elapsedTime == 93)
    quiz.quit()
  }

  /// A miss on the last question is not asked again in the round (Josh, 2026-11-27, D16).
  @Test func aWrongLastAnswerShowsItsCorrectionBeforeTheResults() throws {
    let quiz = makeDeterministicQuiz()
    for question in quiz.questions.dropLast() {
      if question.choice != nil {
        quiz.skipChoice()
        continue
      }
      quiz.process(proposedAnswer: question.rightAnswer)
    }
    quiz.process(proposedAnswer: "x")
    #expect(quiz.correction != nil)
    #expect(quiz.quizState == .inProgress)
    #expect(!quiz.shouldShowResults)

    #expect(quiz.correction?.willBeReasked == false)
    quiz.continueAfterCorrection()
    #expect(quiz.shouldShowResults)
    #expect(quiz.quizState == .notStarted)
    #expect(quiz.quizResults.count == 10)
  }

  @Test func quittingReleasesAHeldCorrection() {
    let quiz = makeDeterministicQuiz()
    quiz.process(proposedAnswer: "x")
    #expect(quiz.correction != nil)
    quiz.quit()
    #expect(quiz.correction == nil)

    quiz.start()
    #expect(quiz.correction == nil)
    #expect(quiz.currentQuestionIndex == 0)
    quiz.quit()
  }
}
