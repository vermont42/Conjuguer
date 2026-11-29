//
//  TestWorld.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/28/26.
//

@testable import Conjuguer
import Testing

/// The trait of every suite whose tests start a quiz or change the quiz's settings. Each test, and
/// each case of a parameterized one, gets an empty practice record, an analytics spy of its own,
/// and the default quiz level and pronoun gender, and `Current` gets back what it held when the
/// test ends. A test fails if its spy saw a value outside its key's closed set. Nested suites
/// inherit it.
struct TestWorld: SuiteTrait, TestTrait, TestScoping {
  let isRecursive = true

  func provideScope(for test: Test, testCase: Test.Case?, performing function: @concurrent @Sendable () async throws -> Void) async throws {
    try await Self.scope {
      try await function()
    }
  }

  // The tests that hold the trait take turns. Swift Testing runs suites in parallel, and between
  // one test's setup and its body another's setup could swap `Current` under it.
  private static let turnstile = Turnstile()
  @TaskLocal private static var isInScope = false

  /// Runs `body` as the trait runs a test. Called inside a test, it gives `body` a world of its own
  /// and gives the test's back afterward.
  @MainActor
  static func scope(_ body: @Sendable () async throws -> Void) async throws {
    guard !isInScope else {
      try await installed(body)
      return
    }
    await turnstile.enter()
    do {
      try await $isInScope.withValue(true) {
        try await installed(body)
      }
    } catch {
      await turnstile.leave()
      throw error
    }
    await turnstile.leave()
  }

  @MainActor
  private static func installed(_ body: @Sendable () async throws -> Void) async throws {
    let practice = Current.practice
    let analytics = Current.analytics
    let level = Current.settings.quizLevel
    let gender = Current.settings.pronounGender
    defer {
      Current.practice = practice
      Current.analytics = analytics
      Current.settings.quizLevel = level
      Current.settings.pronounGender = gender
    }
    Current.practice = PracticeStore(getterSetter: GetterSetterFake())
    Current.analytics = AnalyticsSpy()
    Current.settings.quizLevel = Settings.quizLevelDefault
    Current.settings.pronounGender = Settings.pronounGenderDefault
    try await body()
    if let spy = Current.analytics as? AnalyticsSpy {
      #expect(spy.inadmissibleValues.isEmpty, "Each value a signal carries comes from its key's closed set (ParameterKey.admits).")
    }
  }
}

extension Trait where Self == TestWorld {
  static var testWorld: Self {
    Self()
  }
}

private actor Turnstile {
  private var isHeld = false
  private var waiting: [CheckedContinuation<Void, Never>] = []

  func enter() async {
    guard isHeld else {
      isHeld = true
      return
    }
    await withCheckedContinuation { waiting.append($0) }
  }

  func leave() {
    if waiting.isEmpty {
      isHeld = false
    } else {
      waiting.removeFirst().resume()
    }
  }
}
