//
//  LinkWaitingTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/29/26.
//

@testable import Conjuguer
import Foundation
import Testing

extension DeeplinkTests {
  /// A link waits for what showing it would close: the onboarding, a sheet's quiz (Josh,
  /// 2026-11-27, D21), and, for a page over the tabs, the Quiz tab's results.
  @MainActor
  @Suite("Links that wait")
  struct LinkWaitingTests {
    private func url(_ string: String) throws -> URL {
      try #require(URL(string: string))
    }

    private func startedQuiz(seed: UInt64 = 1) throws -> Quiz {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
      quiz.start(scope: .verbPage(try #require(Verb.verbs["venir"])))
      try #require(quiz.quizState == .inProgress)
      return quiz
    }

    @Test func aLinkDuringASheetsQuizWaitsUntilTheSheetGoes() throws {
      let router = SceneRouter()
      let quiz = try startedQuiz()
      router.sheetQuizDidAppear(quiz)

      router.handleURL(try url("conjuguer://verb/parler"))
      router.handleURL(try url("conjuguer://quiz/set?tenses=imparfait&verbs=etre"))
      #expect(router.routedSheet == nil)
      #expect(router.selectedTab == .verbs)
      #expect(router.pendingDeeplink != nil)

      quiz.finishRightly()
      #expect(quiz.shouldShowResults)
      router.drainPendingDeeplink()
      #expect(router.routedSheet == nil, "The results wait too, since closing them loses Ten More.")

      quiz.shouldShowResults = false
      router.sheetQuizDidDisappear(quiz)
      #expect(router.routedPracticeSet?.practiceSet?.custom.verbSet == .collection(.être), "The later link replaces the earlier.")
      #expect(router.pendingDeeplink == nil)
    }

    @Test func everyKindOfLinkWaitsForASheetsQuiz() throws {
      let router = SceneRouter()
      let quiz = try startedQuiz()
      router.sheetQuizDidAppear(quiz)

      router.handleURL(try url("conjuguer://quiz/daily?source=reminder"))
      #expect(router.dailySessionRequest == nil)
      router.openSearch(text: nil, source: .tab)
      #expect(router.searchRequest == nil, "Command-F is not a link, so it does nothing rather than wait.")

      quiz.quit()
      router.sheetQuizDidDisappear(quiz)
      #expect(router.dailySessionRequest != nil)
      #expect(router.selectedTab == .quiz)
    }

    @Test func aSheetThatGoesWhileAQuestionWaitsQuitsItsQuiz() throws {
      let spy = try #require(Current.analytics as? AnalyticsSpy)
      let router = SceneRouter()
      let entriesBefore = QuizAbandonment.entries(getterSetter: Current.getterSetter).count
      let quiz = try startedQuiz()
      router.sheetQuizDidAppear(quiz)
      quiz.answerRightly(count: 1)
      #expect(QuizAbandonment.entries(getterSetter: Current.getterSetter).count == entriesBefore + 1)

      router.sheetQuizDidDisappear(quiz)

      #expect(quiz.quizState == .notStarted)
      #expect(!quiz.isUnderWay)
      #expect(spy.signalNames.last == .quizQuit)
      #expect(QuizAbandonment.entries(getterSetter: Current.getterSetter).count == entriesBefore, "The next launch sends no quizAbandon for it.")
    }

    @Test func aSheetThatGoesAfterItsQuizEndedSendsNothingMore() throws {
      let spy = try #require(Current.analytics as? AnalyticsSpy)
      let router = SceneRouter()
      let quiz = try startedQuiz()
      router.sheetQuizDidAppear(quiz)
      quiz.quit()
      let signals = spy.signalNames

      router.sheetQuizDidDisappear(quiz)

      #expect(spy.signalNames == signals)
    }

    @Test func aLinkUnderTheOnboardingWaitsForItToClose() throws {
      final class Onboarding {
        var isShown = true
      }
      let onboarding = Onboarding()
      let router = SceneRouter { onboarding.isShown }

      router.handleURL(try url("conjuguer://quiz/set?tenses=imparfait"))
      router.drainPendingDeeplink()
      #expect(router.routedSheet == nil, "The verbs have loaded, but the onboarding still shows.")

      onboarding.isShown = false
      router.drainPendingDeeplink()
      #expect(router.routedPracticeSet?.practiceSet?.custom.tenses == [.imparfait])
    }

    @Test func aPageWaitsForTheQuizTabsResultsAndARequestDoesNot() throws {
      let router = SceneRouter()
      let quiz = try startedQuiz()
      router.tabQuizDidAppear(quiz)
      quiz.finishRightly()
      try #require(quiz.shouldShowResults)

      router.handleURL(try url("conjuguer://quiz/challenge?source=challengeWidget"))
      #expect(router.challengeRequest != nil, "The tab itself keeps the results and drops the request.")
      router.handleURL(try url("conjuguer://model/1-9"))
      #expect(router.routedSheet == nil)

      quiz.shouldShowResults = false
      router.drainPendingDeeplink()
      #expect(router.routedModel?.id == "1-9")
    }

    @Test func aQuizStartLinkLeavesTheResultsOnScreen() throws {
      let router = SceneRouter()
      let quiz = Current.quiz
      quiz.start()
      quiz.finishRightly()
      defer {
        quiz.shouldShowResults = false
      }
      let questions = quiz.questions.map { "\($0.verb.dictionaryKey) \($0.tense)" }
      try #require(quiz.shouldShowResults)

      router.handleURL(try url("conjuguer://quiz/start?source=control"))

      #expect(router.selectedTab == .quiz)
      #expect(quiz.shouldShowResults)
      #expect(quiz.quizState == .notStarted)
      #expect(quiz.questions.map { "\($0.verb.dictionaryKey) \($0.tense)" } == questions, "Ten More would continue this session.")
    }
  }
}
