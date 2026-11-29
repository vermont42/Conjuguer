//
//  TestWorldTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/28/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
struct TestWorldTests {
  @Test func aQuitAt1970LeavesTheRecordItFoundEmpty() async throws {
    try await TestWorld.scope { @MainActor in
      let record = Current.practice
      try await TestWorld.scope { @MainActor in
        QuizSessionTests().aQuitSendsTheQuestionReachedWithoutReasksAndTheDurationInABand()
        #expect(!Current.practice.dueItems().isEmpty, "The quit's miss falls due in 1970.")
      }
      #expect(Current.practice === record)
      #expect(record.dueItems().isEmpty)
    }
  }

  /// Decision 5 is held by the trait, not by each test remembering to look.
  @Test func aValueOutsideItsKeysSetFailsTheTest() async {
    await withKnownIssue {
      try await TestWorld.scope { @MainActor in
        Current.analytics.signal(name: .quizStart, parameters: [.level: "expert", .source: "tab"])
      }
    }
  }

  @Test func eachScopeStartsAtTheDefaultsAndPutsBackWhatItFound() async throws {
    try await TestWorld.scope { @MainActor in
      #expect(Current.settings.quizLevel == Settings.quizLevelDefault)
      #expect(Current.settings.pronounGender == Settings.pronounGenderDefault)
      Current.settings.quizLevel = .advanced
      Current.settings.pronounGender = .masculine
      let analytics = try #require(Current.analytics as? AnalyticsSpy)
      try await TestWorld.scope { @MainActor in
        #expect(Current.settings.quizLevel == Settings.quizLevelDefault)
        #expect(Current.settings.pronounGender == Settings.pronounGenderDefault)
        #expect(Current.analytics as? AnalyticsSpy !== analytics)
        Current.settings.quizLevel = .intermediate
        Current.settings.pronounGender = .both
        Current.analytics = AnalyticsSpy()
      }
      #expect(Current.settings.quizLevel == .advanced)
      #expect(Current.settings.pronounGender == .masculine)
      #expect(Current.analytics as? AnalyticsSpy === analytics)
    }
  }

  @Test func aFixtureLeftInTheSimulatorsDefaultsIsNeverDrawn() async throws {
    try await TestWorld.scope { @MainActor in
      UserDefaults.standard.set("speedRound", forKey: QuizFixture.key)
      defer {
        UserDefaults.standard.removeObject(forKey: QuizFixture.key)
      }
      #expect(QuizFixture.current == nil)
      #expect(SpeedRound.items(from: Current.practice).isEmpty)

      Current.getterSetter.set(key: QuizFixture.key, value: "speedRound")
      defer {
        Current.getterSetter.remove(key: QuizFixture.key)
      }
      #expect(SpeedRound.items(from: Current.practice) == QuizFixture.speedRoundItems, "A test may still name one.")
    }
  }

  @Test func scopesStartedTogetherTakeTurns() async throws {
    try await withThrowingTaskGroup(of: Void.self) { group in
      for _ in 0 ..< 4 {
        group.addTask {
          try await TestWorld.scope { @MainActor in
            let practice = Current.practice
            await Task.yield()
            #expect(Current.practice === practice)
          }
        }
      }
      try await group.waitForAll()
    }
  }
}
