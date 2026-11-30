//
//  QuizHubRowTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/29/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// The hub's rows at one date and at the next, as a learner who leaves the Quiz tab open overnight
/// sees them. The two dates are noon UTC a day apart, so that they fall on different days in any
/// time zone, which the challenge's key reads.
@MainActor
@Suite("The Quiz tab's rows across a day")
struct QuizHubRowTests {
  private let paris = WidgetDateHelper.gregorian(in: TimeZone(identifier: "Europe/Paris") ?? .gmt)
  private let firstDay = Date(timeIntervalSince1970: 1_795_867_200)
  private var nextDay: Date {
    firstDay.addingTimeInterval(86_400)
  }

  private func store() -> PracticeStore {
    PracticeStore(getterSetter: GetterSetterFake(), calendar: paris)
  }

  private func hub(_ practice: PracticeStore, at date: Date, level: QuizLevel = .intermediate, myVerbs: [Verb] = [], customQuiz: CustomQuiz = CustomQuiz()) -> QuizHub {
    QuizHub(date: date, level: level, practice: practice, myVerbs: myVerbs, customQuiz: customQuiz)
  }

  private func verb(_ key: String) throws -> Verb {
    try #require(Verb.verbs[key])
  }

  @Test func theDailySessionsRowSaysTodayIsDoneOnlyOnTheDayItWas() {
    let practice = store()
    #expect(hub(practice, at: firstDay).dailySession == QuizHub.DailySessionRow(detail: L.DailySession.description, showsStreak: false))

    practice.recordDailySession(at: firstDay)

    #expect(hub(practice, at: firstDay).dailySession == QuizHub.DailySessionRow(detail: L.DailySession.streakDoneToday(1), showsStreak: true))
    #expect(hub(practice, at: nextDay).dailySession == QuizHub.DailySessionRow(detail: L.DailySession.streakKeepGoing(1), showsStreak: true))
  }

  @Test func theChallengesRowSharesTodaysResultAndStartsTomorrowsChallenge() {
    let practice = store()
    let firstKey = DailyChallenge.Key(date: firstDay, level: .intermediate)
    #expect(hub(practice, at: firstDay).challenge == .start(firstKey))

    let result = DailyChallengeResult(key: firstKey, outcomes: [.right, .secondTry, .wrong, .right, .right])
    practice.recordChallenge(result, now: firstDay)

    let taken = hub(practice, at: firstDay).challenge
    #expect(taken == .share(result))
    #expect(taken.detail == L.DailyChallenge.doneToday(result.pointsLine))
    let tomorrows = hub(practice, at: nextDay).challenge
    #expect(tomorrows == .start(DailyChallenge.Key(date: nextDay, level: .intermediate)))
    #expect(tomorrows.detail == L.DailyChallenge.description)
  }

  @Test func theChallengesRowIsTheLearnersLevels() {
    let practice = store()
    practice.recordChallenge(DailyChallengeResult(key: DailyChallenge.Key(date: firstDay, level: .intermediate), outcomes: [.right]), now: firstDay)

    #expect(hub(practice, at: firstDay, level: .advanced).challenge == .start(DailyChallenge.Key(date: firstDay, level: .advanced)))
  }

  // A miss is due at the next midnight, so Review waits a day and My Mistakes does not.
  @Test func reviewOpensAtTheMidnightAfterAMiss() throws {
    let practice = store()
    #expect(hub(practice, at: firstDay).recordSession(.review) == QuizHub.SessionRow(detail: L.PracticeSession.reviewEmpty, canStart: false))
    #expect(hub(practice, at: firstDay).recordSession(.mistakes) == QuizHub.SessionRow(detail: L.PracticeSession.mistakesEmpty, canStart: false))

    practice.recordAnswer(verb: try verb("venir"), tense: .futurSimple(.thirdSingular), answer: .wrong, at: firstDay)

    #expect(hub(practice, at: firstDay).recordSession(.review) == QuizHub.SessionRow(detail: L.PracticeSession.reviewNextDue(inDays: 1), canStart: false))
    #expect(hub(practice, at: nextDay).recordSession(.review) == QuizHub.SessionRow(detail: L.PracticeSession.reviewCount(1), canStart: true))
    #expect(hub(practice, at: firstDay).recordSession(.mistakes) == QuizHub.SessionRow(detail: L.PracticeSession.mistakesCount(1), canStart: true))
    #expect(hub(practice, at: nextDay).recordSession(.mistakes) == QuizHub.SessionRow(detail: L.PracticeSession.mistakesCount(1), canStart: true))
  }

  @Test func theLastQuizsRowCountsItsDaysFromTheHubsDate() throws {
    let practice = store()
    #expect(hub(practice, at: firstDay).lastQuiz == nil)

    practice.recordResult(LastQuizResult(kind: .allVerbs, subject: nil, level: .intermediate, score: 75, correctCount: 7, secondAttemptCount: 1, questionCount: 10, date: firstDay))

    let today = try #require(hub(practice, at: firstDay).lastQuiz)
    #expect(today.title == L.QuizView.allVerbs)
    #expect(today.level == .intermediate)
    #expect(today.daysAgo == 0)
    #expect(today.resultLine == [L.ResultsView.correct(7, of: 10), L.ResultsView.secondTry(1), L.QuizView.score(75)].joined(separator: " · "))
    #expect(today.subjectLine.hasPrefix([L.QuizView.allVerbs, QuizLevel.intermediate.localizedName].joined(separator: " · ") + " · "))
    #expect(try #require(hub(practice, at: nextDay).lastQuiz).daysAgo == 1)
    #expect(try #require(hub(practice, at: firstDay.addingTimeInterval(-86_400)).lastQuiz).daysAgo == 0)
  }

  @Test func aSpeedRoundsLastQuizHasNoScore() throws {
    let practice = store()
    practice.recordResult(LastQuizResult(kind: .speedRound, subject: nil, level: nil, score: 60, correctCount: 6, secondAttemptCount: 0, questionCount: 8, date: firstDay))

    let row = try #require(hub(practice, at: firstDay).lastQuiz)
    #expect(row.resultLine == L.ResultsView.correct(6, of: 8))
    #expect(row.level == nil)
  }

  @Test func theSpeedRoundOpensAtFiveMasteredForms() throws {
    let locked = hub(store(), at: firstDay).speedRound
    #expect(locked == QuizHub.SessionRow(detail: L.SpeedRound.locked(needed: SpeedRound.minimumMasteredCount, mastered: 0), canStart: false))

    var record = PracticeRecord()
    SpeedRoundTests.master(try SpeedRoundTests.items(), in: &record, from: firstDay.addingTimeInterval(-10 * 86_400), calendar: paris)
    let getterSetter = GetterSetterFake()
    getterSetter.set(key: PracticeRecord.storageKey, value: try #require(record.json))
    let practice = PracticeStore(getterSetter: getterSetter, calendar: paris)

    #expect(hub(practice, at: firstDay).speedRound == QuizHub.SessionRow(detail: L.SpeedRound.description, canStart: true))
    practice.recordSpeedRound(12)
    #expect(hub(practice, at: firstDay).speedRound == QuizHub.SessionRow(detail: L.SpeedRound.descriptionWithBest(12), canStart: true))
  }

  @Test func theMyVerbsTileCountsWhatTheListCanAsk() throws {
    let practice = store()
    let aller = try verb("aller")
    let beginner = hub(practice, at: firstDay, level: .beginner, myVerbs: [aller])

    #expect(hub(practice, at: firstDay).questionCount(for: .allVerbs) == Quiz.questionsPerRound)
    #expect(beginner.questionCount(for: .myVerbs) == QuizScope.myVerbs([aller]).askableCellCount(at: .beginner, limit: Quiz.questionsPerRound))
    #expect(beginner.questionCount(for: .myVerbs) < Quiz.questionsPerRound)
    #expect(beginner.canStart(.myVerbs))
    #expect(hub(practice, at: firstDay, myVerbs: []).questionCount(for: .myVerbs) == 0)
    #expect(!hub(practice, at: firstDay, myVerbs: []).canStart(.myVerbs))
  }

  @Test func theCustomNoteSaysWhyStartIsDisabled() throws {
    let practice = store()
    let falloirModel = try verb("falloir").model
    let tooFew = CustomQuiz(tenses: [.indicatifPrésent], verbSet: .model(falloirModel))

    #expect(hub(practice, at: firstDay).customQuizNote == L.CustomQuiz.emptyDescription)
    #expect(!hub(practice, at: firstDay).canStart(.custom))
    #expect(hub(practice, at: firstDay, customQuiz: tooFew).customQuizNote == L.CustomQuiz.tooFewCells)
    #expect(hub(practice, at: firstDay, customQuiz: CustomQuiz(verbSet: .myVerbs)).customQuizNote == L.QuizView.myVerbsEmpty)
    let imparfait = CustomQuiz(tenses: [.imparfait])
    #expect(hub(practice, at: firstDay, customQuiz: imparfait).customQuizNote == L.CustomQuiz.description)
    #expect(hub(practice, at: firstDay, customQuiz: imparfait).canStart(.custom))
  }

  @Test func aCollectionThatNoLongerResolvesIsCalledACollection() {
    let result = LastQuizResult(kind: .collection, subject: "model-nonexistent", level: .beginner, score: 0, correctCount: 0, secondAttemptCount: 0, questionCount: 10, date: firstDay)
    #expect(result.title == L.VerbCollection.fallbackTitle)
  }

  @Test func eachMarkHasItsOwnSpokenName() {
    let names = [ConjugationResult.totalMatch, .secondAttemptMatch, .noMatch].map(\.spokenName)
    #expect(Set(names).count == names.count)
  }

  @Test func theSpokenResultsLeadWithTheScore() {
    #expect(Quiz.spokenScore(score: 80, correctCount: 8, questionCount: 10) == L.QuizView.score(80) + ", " + L.ResultsView.correct(8, of: 10))
  }
}

// Nested in QuizTests, whose .testWorld trait gives each test here a world of its own.
extension QuizTests {
  @MainActor
  @Suite("The My Verbs tile and its round")
  struct MyVerbsTileTests {
    @Test func theTileSaysHowManyTheRoundAsks() throws {
      let aller = try #require(Verb.verbs["aller"])
      Current.settings.quizLevel = .beginner
      let tile = QuizHub(date: .now, level: .beginner, practice: Current.practice, myVerbs: [aller], customQuiz: CustomQuiz()).questionCount(for: .myVerbs)
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 3)
      quiz.start(scope: .myVerbs([aller]))

      #expect(quiz.questions.count == tile)
      quiz.quit()
    }
  }
}
