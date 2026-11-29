//
//  AnalyticsPrivacyTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/29/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// What the quiz signals may carry. Decision 5: no answer, score, count of right or wrong answers,
/// or verb, nor anything from which one follows.
@MainActor
@Suite(.serialized, .testWorld)
struct AnalyticsPrivacyTests {
  private var spy: AnalyticsSpy {
    get throws {
      try #require(Current.analytics as? AnalyticsSpy)
    }
  }

  private func signals(_ name: AnalyticsName) throws -> [[String: String]] {
    let spy = try spy
    return zip(spy.signalNames, spy.signalParameters).filter { $0.0 == name }.map(\.1)
  }

  /// A round over one verb is as long as that verb's cells allow, so a count would name the model,
  /// and so the verb: five questions at Beginner is clore's model and no other (P1).
  @Test func aOneVerbModelsQuizSendsNoCountAtAnyLevel() throws {
    let models = VerbModel.models.keys.sorted().filter { VerbCollection.model($0).verbs.count == 1 }
    try #require(models.count > 10)
    for level in QuizLevel.allCases {
      Current.settings.quizLevel = level
      for id in models {
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1)
        quiz.start(scope: .collection(.model(id)))
        guard quiz.quizState == .inProgress else {
          continue
        }
        let entry = QuizAbandonment.entries(getterSetter: Current.getterSetter).values.first { $0.source == "list" }
        #expect(entry?.lastQuestionIndex == nil, "\(id) at \(level)")
        quiz.answerRightly()
        if quiz.quizState == .inProgress {
          quiz.quit()
          #expect(try signals(.quizQuit).last?[ParameterKey.lastQuestionIndex.rawValue] == nil, "\(id) at \(level)")
        }
        quiz.start(scope: .collection(.model(id)))
        quiz.finishRightly()
        #expect(try signals(.quizCompletion).last?[ParameterKey.questionCount.rawValue] == nil, "\(id) at \(level)")
      }
    }
  }

  /// My Verbs, Test Me, and a custom quiz or practice set over chosen verbs ask as many questions
  /// as their verbs have cells. A quiz whose verbs are drawn from a band still says how long it
  /// ran.
  @Test func aQuizOverAListOfVerbsSendsNoCount() throws {
    let clore = try #require(Verb.verbs["clore"])
    let list = CustomQuiz(verbSet: .list(["clore"]))
    let scopes: [QuizScope] = [
      .myVerbs([clore]),
      .verbPage(clore),
      .custom(list, myVerbs: []),
      PracticeSet(custom: list, level: .beginner).scope(source: .sharedLink),
      .custom(CustomQuiz(verbSet: .collection(.être)), myVerbs: []),
      .modelPractice(ModelPracticeSession(modelID: "6-7", mode: .alone))
    ]
    Current.settings.quizLevel = .beginner
    for scope in scopes {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 2)
      quiz.start(scope: scope)
      try #require(quiz.quizState == .inProgress, "\(scope.source)")
      quiz.finishRightly()
      #expect(try signals(.quizCompletion).last?[ParameterKey.questionCount.rawValue] == nil, "\(scope.source)")
    }

    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 2)
    quiz.start(scope: .custom(CustomQuiz(tenses: [.imparfait]), myVerbs: []))
    quiz.finishRightly()
    #expect(try signals(.quizCompletion).last?[ParameterKey.questionCount.rawValue] == "10")
  }

  @Test func theSpyFlagsAValueOutsideItsKeysSet() {
    let spy = AnalyticsSpy()
    spy.signal(name: .quizStart, parameters: [
      .level: "expert",
      .source: "tab",
      .questionCount: "ten",
      .collection: "model-1-9",
      .viewName: "aller"
    ])
    #expect(Set(spy.inadmissibleValues) == ["quizStart level=expert", "quizStart questionCount=ten", "quizStart collection=model-1-9", "quizStart viewName=aller"])
  }

  @Test func eachKeyAdmitsWhatTheAppSends() {
    let admitted: [(ParameterKey, [String])] = [
      (.viewName, ["VerbView", "\(QuizView.self)", "\(CustomQuizEditor.self)"]),
      (.level, QuizLevel.allCases.map(\.rawValue)),
      (.lastQuestionIndex, ["0", "19"]),
      (.questionCount, ["3", "20"]),
      (.duration, [0, 3, 15, 40, 120].map(AnalyticsBand.quizDuration)),
      (.source, AnalyticsSource.allCases.map(\.rawValue)),
      (.outcome, SearchOutcome.allCases.map(\.rawValue) + PracticeSetOutcome.allCases.map(\.rawValue)),
      (.queryLength, [1, 4, 7, 12].map(AnalyticsBand.queryLength)),
      (.resultCount, [0, 1, 5, 20].map(AnalyticsBand.resultCount)),
      (.matchKind, SearchMatchKind.allCases.map(\.rawValue)),
      (.resultPosition, [nil, 0, 3, 9].map(AnalyticsBand.resultPosition)),
      (.deepestSection, VerbPageSection.allCases.map(\.rawValue)),
      (.dwell, [0, 5, 15, 60].map(AnalyticsBand.dwell)),
      (.starred, ["true", "false"]),
      (.collection, VerbCollection.featured.map(\.analyticsValue) + [VerbCollection.model("1-9").analyticsValue]),
      (.customChoice, [CustomQuiz(tenses: [.imparfait]), CustomQuiz(verbSet: .myVerbs), CustomQuiz(tenses: [.imparfait], verbSet: .myVerbs)].map(\.choiceParameter)),
      (.method, PracticeSetShareMethod.allCases.map(\.rawValue)),
      (.enabled, ["true", "false", SettingsView.deniedValue]),
      (.streak, [1, 3, 10, 40].map(AnalyticsBand.streak))
    ]
    for (key, values) in admitted {
      for value in values {
        #expect(key.admits(value), "\(key) \(value)")
      }
    }
    let rejected: [(ParameterKey, String)] = [
      (.viewName, "aller"), (.lastQuestionIndex, "-1"), (.questionCount, ""), (.duration, "17s"), (.source, "bogus"),
      (.collection, "model-1-9"), (.streak, "12"), (.enabled, "maybe"), (.level, "expert")
    ]
    for (key, value) in rejected {
      #expect(!key.admits(value), "\(key) \(value)")
    }
  }

  /// One session of every kind of quiz, begun, answered, finished or quit, and Ten More where it
  /// is offered, with every value the quiz signals carry checked against its key's set.
  @Test func aSessionOfEveryKindSendsOnlyAdmittedValues() throws {
    var record = PracticeRecord()
    let items = try SpeedRoundTests.items()
    SpeedRoundTests.master(items, in: &record, from: Date.now.addingTimeInterval(-10 * 86_400))
    let parler = try #require(Verb.verbs["parler"])
    let getterSetter = GetterSetterFake()
    getterSetter.set(key: PracticeRecord.storageKey, value: try #require(record.json))
    Current.practice = PracticeStore(getterSetter: getterSetter)
    Current.practice.recordAnswer(verb: parler, tense: .imparfait(.firstSingular), answer: .wrong, at: Date.now.addingTimeInterval(-86_400))
    Current.practice.recordAnswer(verb: parler, tense: .futurSimple(.firstPlural), answer: .right, at: Date.now.addingTimeInterval(-30 * 86_400))
    Current.settings.quizLevel = .elementary
    let aller = try #require(Verb.verbs["aller"])
    let tenses = CustomQuiz(tenses: [.imparfait])
    // The record sessions come first, before another quiz answers their items.
    let scopes: [QuizScope] = [
      .recordSession(.mistakes),
      .recordSession(.review),
      .allVerbs,
      .myVerbs([aller, parler]),
      .verbPage(aller),
      .collection(.être),
      .custom(tenses, myVerbs: []),
      PracticeSet(custom: tenses, level: .advanced).scope(source: .qrCode),
      .verbEssentials(),
      .modelPractice(ModelPracticeSession(modelID: "6-7", mode: .alone)),
      .modelPractice(ModelPracticeSession(modelID: "1-2B", mode: .mixed)),
      .recognition,
      .sentences,
      .speedRound,
      .daily(),
      .challenge(DailyChallenge.Key(date: Date(timeIntervalSince1970: 1_800_000_000), level: .intermediate))
    ]
    #expect(Set(scopes.map { kindName($0.kind) }).count == 14, "Every kind of quiz has a session here.")

    for scope in scopes {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 4)
      quiz.start(scope: scope)
      try #require(quiz.quizState == .inProgress, "\(scope.source)")
      quiz.answerRightly()
      if scope.isSpeedRound {
        quiz.quit()
        continue
      }
      quiz.finishRightly()
      if quiz.canContinue {
        quiz.continueSession()
        quiz.answerRightly()
        quiz.quit()
      }
      quiz.start(scope: scope)
      quiz.quit()
    }
    QuizAbandonment.reportAndClear(getterSetter: Current.getterSetter, analytics: Current.analytics)

    let spy = try spy
    #expect(spy.inadmissibleValues.isEmpty)
    #expect(spy.signalNames.contains(.quizCompletion))
    let quizKeys = Set([ParameterKey.level, .source, .duration, .collection, .customChoice, .lastQuestionIndex, .questionCount, .streak].map(\.rawValue))
    for parameters in spy.signalParameters {
      #expect(Set(parameters.keys).isSubset(of: quizKeys), "\(parameters)")
    }
  }

  /// A new kind fails to compile here until it is named, and then fails the count above until it
  /// has a session there.
  private func kindName(_ kind: QuizScope.Kind) -> String {
    switch kind {
    case .allVerbs:
      return "allVerbs"
    case .myVerbs:
      return "myVerbs"
    case .verbPage:
      return "verbPage"
    case .collection:
      return "collection"
    case .custom:
      return "custom"
    case .practiceSet:
      return "practiceSet"
    case .recordSession:
      return "recordSession"
    case .verbEssentials:
      return "verbEssentials"
    case .modelPractice:
      return "modelPractice"
    case .recognition:
      return "recognition"
    case .sentences:
      return "sentences"
    case .speedRound:
      return "speedRound"
    case .daily:
      return "daily"
    case .challenge:
      return "challenge"
    }
  }
}
