//
//  Analytics.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/24/18.
//  Copyright © 2018 Josh Adams. All rights reserved.
//

import Foundation

enum ParameterKey: String {
  case viewName
  case level
  case lastQuestionIndex
  case duration
  case questionCount
  case source
  case outcome
  case queryLength
  case resultCount
  case matchKind
  case resultPosition
  case deepestSection
  case dwell
  case starred
  case collection
  case customChoice
  case method
  case enabled
  case streak
}

enum AnalyticsName: String {
  case viewAppeared
  case quizStart
  case quizQuit
  case quizCompletion
  case quizAbandon
  case gameCenterAuthSucceeded
  case gameCenterAuthFailed
  case tapPlayGame
  case tapShowOnboarding
  case finishSearch
  case leaveVerbView
  case tapTenseArticle
  case tapShareVerb
  case tapStarVerb
  case viewReviewCard
  case tapRevealReviewCard
  case viewCollection
  case tapShareCollection
  case tapSharePracticeSet
  case viewPracticeSet
  case tapKeepPracticeSet
  case tapResetPractice
  case tapViewLeaderboard
  case tapViewAchievements
  case tapDailyReminder
  case tapShareChallenge
}

/// How the learner reached a verb page or began a quiz. One vocabulary serves every signal that
/// carries `source`, so that a page and a quiz reached from the same surface carry the same
/// value, and the names match Konjugieren's and Conjugar's so that the three apps can be read
/// side by side. `docs/feature_architecture.md` § Analytics says which signals send which values.
enum AnalyticsSource: String, CaseIterable {
  case browse
  case challenge
  case challengeLink
  case challengeWidget
  case control
  case custom
  case daily
  case deeplink
  case infoLink
  case list
  case lookup
  case mastery
  case mistakes
  case modelAlone
  case modelMixed
  case modelPage
  case myVerbs
  case qrCode
  case quickAction
  case quizCorrection
  case recent
  case recognition
  case related
  case reminder
  case resume
  case review
  case reviewCard
  case search
  case searchGuess
  case sentences
  case sharedLink
  case shortcut
  case speedRound
  case spotlight
  case tab
  case verbEssentials
  case verbPage
  case widget
}

enum SearchOutcome: String, CaseIterable {
  case abandoned
  case noResult
  case opened
}

enum SearchMatchKind: String, CaseIterable {
  case conjugation
  case exactFoldedInfinitive
  case exactInfinitive
  case foldedConjugation
  case foldedInfinitivePrefix
  case foldedInfinitiveSubstring
  case glossMeaning
  case glossSubstring
  case guess
  case infinitivePrefix
  case infinitiveSubstring
  case none
  case wholeWordGloss
}

// Semantic ordering: top of the verb page to bottom.
enum VerbPageSection: String, CaseIterable, Comparable {
  case header
  case simple
  case compound
  case etymology
  case example
  case related

  nonisolated static func < (lhs: VerbPageSection, rhs: VerbPageSection) -> Bool {
    let order = allCases
    return (order.firstIndex(of: lhs) ?? 0) < (order.firstIndex(of: rhs) ?? 0)
  }
}

/// Coarse bands for counts and durations. The privacy policy promises that nothing typed is
/// sent, and an exact query length or dwell time would come closer to identifying what was
/// typed or read than a band does.
enum AnalyticsBand {
  nonisolated static let noPosition = "none"

  nonisolated static func queryLength(_ length: Int) -> String {
    switch length {
    case ...2:
      return "1-2"
    case 3...5:
      return "3-5"
    case 6...9:
      return "6-9"
    default:
      return "10+"
    }
  }

  nonisolated static func resultCount(_ count: Int) -> String {
    switch count {
    case ...0:
      return "0"
    case 1:
      return "1"
    case 2...10:
      return "2-10"
    default:
      return "11+"
    }
  }

  /// `index` counts from zero, as the list does. The band counts from one, as a reader does.
  nonisolated static func resultPosition(_ index: Int?) -> String {
    guard let index else {
      return noPosition
    }
    switch index {
    case ...0:
      return "1"
    case 1...4:
      return "2-5"
    default:
      return "6+"
    }
  }

  /// The time from a quiz's start to its quit or its results. Under three seconds is exploration,
  /// and over forty a struggle.
  nonisolated static func quizDuration(_ seconds: TimeInterval) -> String {
    switch seconds {
    case ..<3:
      return "0-3s"
    case ..<15:
      return "3-15s"
    case ..<40:
      return "15-40s"
    case ..<120:
      return "40s-2m"
    default:
      return "2m+"
    }
  }

  /// The daily sessions finished on consecutive days, a repair's bridged day not counted.
  nonisolated static func streak(_ length: Int) -> String {
    switch length {
    case ...1:
      return "1"
    case 2...6:
      return "2-6"
    case 7...29:
      return "7-29"
    default:
      return "30+"
    }
  }

  nonisolated static func dwell(_ seconds: TimeInterval) -> String {
    switch seconds {
    case ..<5:
      return "0-5s"
    case ..<15:
      return "5-15s"
    case ..<60:
      return "15-60s"
    default:
      return "60s+"
    }
  }
}

/// What `viewPracticeSet` says of the link it opened.
enum PracticeSetOutcome: String, CaseIterable {
  case invalid
  case opened
}

/// How `tapSharePracticeSet` shared the set.
enum PracticeSetShareMethod: String, CaseIterable {
  case link
  case qrCode
}

extension ParameterKey {
  /// Whether `value` is one this key may carry: a case of its enum, an output of its band, or for
  /// the two counts, digits. Decision 5 forbids a signal to carry an answer, a score, a count of
  /// right or wrong answers, or a verb, and a closed set per key holds that by construction rather
  /// than by audit. `AnalyticsSpy` asks it of every value, and the test trait fails a test that
  /// sent one outside it. A new key must name its values here.
  func admits(_ value: String) -> Bool {
    switch self {
    case .viewName:
      return value.first?.isUppercase == true && value.allSatisfy { $0.isASCII && ($0.isLetter || $0.isNumber) }
    case .lastQuestionIndex, .questionCount:
      return !value.isEmpty && value.allSatisfy { $0.isASCII && $0.isNumber }
    case .level:
      return QuizLevel(rawValue: value) != nil
    case .source:
      return AnalyticsSource(rawValue: value) != nil
    case .outcome:
      return SearchOutcome(rawValue: value) != nil || PracticeSetOutcome(rawValue: value) != nil
    case .matchKind:
      return SearchMatchKind(rawValue: value) != nil
    case .deepestSection:
      return VerbPageSection(rawValue: value) != nil
    case .collection:
      return VerbCollection.analyticsValues.contains(value)
    case .customChoice:
      return CustomQuiz.Choice(rawValue: value) != nil
    case .method:
      return PracticeSetShareMethod(rawValue: value) != nil
    case .starred:
      return ["true", "false"].contains(value)
    case .enabled:
      return ["true", "false", SettingsView.deniedValue].contains(value)
    case .duration, .queryLength, .resultCount, .resultPosition, .dwell, .streak:
      return AnalyticsBand.outputs(of: self).contains(value)
    }
  }
}

extension AnalyticsBand {
  /// Every value a band can return, found by feeding it inputs across and past its edges.
  static func outputs(of key: ParameterKey) -> Set<String> {
    let counts = Array(-1 ... 100)
    let seconds = stride(from: -1.0, through: 600, by: 0.5)
    switch key {
    case .duration:
      return Set(seconds.map(quizDuration))
    case .queryLength:
      return Set(counts.map(queryLength))
    case .resultCount:
      return Set(counts.map(resultCount))
    case .resultPosition:
      return Set(counts.map(resultPosition) + [resultPosition(nil)])
    case .dwell:
      return Set(seconds.map(dwell))
    case .streak:
      return Set(counts.map(streak))
    case .viewName, .level, .lastQuestionIndex, .questionCount, .source, .outcome, .matchKind, .deepestSection, .starred, .collection, .customChoice, .method, .enabled:
      return []
    }
  }
}

/// `parameters` is keyed by `ParameterKey`, so that no call site can send a key the vocabulary
/// does not name.
protocol Analytics {
  func initialize(appID: String)
  func signal(name: AnalyticsName, parameters: [ParameterKey: String])
}

extension Analytics {
  func signal(name: AnalyticsName) {
    signal(name: name, parameters: [:])
  }
}
