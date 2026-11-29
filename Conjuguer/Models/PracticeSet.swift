//
//  PracticeSet.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation

/// A custom quiz shared as a link or a QR code, so that a teacher can hand a class one practice
/// set without accounts or a server. Opening one shows the set with Start rather than starting a
/// quiz unasked.
struct PracticeSet: Equatable {
  var custom: CustomQuiz

  /// The sharer's level, carried while a part of the choice is left to the level, and while the
  /// verbs are a collection, whose quiz asks the level's band first (Josh, 2026-11-27, D19), so
  /// that everyone who opens the set is asked the same tenses and verbs.
  var level: QuizLevel?

  /// What a link named that this version could not open, which the set's page says above Start.
  var leftOut: LeftOut?

  enum LeftOut: Equatable {
    /// Some of a list's verbs: this version lacks them, or the list was longer than a link
    /// carries.
    case someVerbs
    /// The whole list, or the model.
    case verbs

    var line: String {
      switch self {
      case .someVerbs:
        return L.PracticeSet.someVerbsLeftOut
      case .verbs:
        return L.PracticeSet.verbsLeftOut
      }
    }
  }

  init(custom: CustomQuiz, level: QuizLevel?) {
    self.custom = custom
    self.level = level
  }

  /// The set a learner shares from the Quiz tab, or nil when it would ask nothing. Their My Verbs
  /// are their own, so the link carries the verbs themselves, and only the starred ones, which the
  /// learner chose, not the verbs they happened to look up (Josh, 2026-11-27, D20).
  init?(sharing custom: CustomQuiz, level: QuizLevel, starredVerbs: [Verb]) {
    var shared = custom
    switch custom.verbSet {
    case .myVerbs:
      guard let starred = QuizVerbSet(verbKeys: starredVerbs.prefix(Self.maximumListCount).map(\.dictionaryKey)) else {
        return nil
      }
      shared.verbSet = starred
    case .list(let verbKeys):
      shared.verbSet = QuizVerbSet(verbKeys: Array(verbKeys.prefix(Self.maximumListCount)))
    default:
      break
    }
    self.custom = shared
    self.level = shared.tenses.isEmpty || shared.verbSet == nil || shared.verbSet?.collection != nil ? level : nil
    guard canBeAsked(levelFallback: level) else {
      return nil
    }
  }

  /// The most verbs a link carries, and a received list keeps.
  static let maximumListCount = 100

  /// The most verbs a QR code carries (Josh, 2026-11-27, D20). Every é or ï of an infinitive takes
  /// six bytes percent-encoded. The thirty longest infinitives, with every tense, make a code of
  /// version 27 at medium error correction, 125 modules a side, and fifty make version 33. A
  /// hundred fit no code.
  static let maximumQRCodeListCount = 30

  /// The set a QR code carries: a list's first `maximumQRCodeListCount` verbs.
  var carriedByQRCode: PracticeSet {
    guard case .list(let verbKeys) = custom.verbSet, verbKeys.count > Self.maximumQRCodeListCount else {
      return self
    }
    var carried = self
    carried.custom.verbSet = .list(Array(verbKeys.prefix(Self.maximumQRCodeListCount)))
    return carried
  }

  /// Says that the QR code carries only the first verbs of a longer list, or nil when it carries
  /// them all.
  var qrCodeNote: String? {
    guard case .list(let verbKeys) = custom.verbSet, verbKeys.count > Self.maximumQRCodeListCount else {
      return nil
    }
    return L.PracticeSet.qrCodeCarries(Self.maximumQRCodeListCount, of: verbKeys.count)
  }

  /// The set a `quiz/set` link names, or nil when it names no tense or verb set this version
  /// knows. Verbs this version lacks are dropped from a list, which then keeps its first
  /// `maximumListCount`, and a model this version lacks is dropped; `leftOut` says which. A link
  /// naming My Verbs would ask the opener's own, which no sharer means, so that part is dropped.
  /// The verbs must have loaded.
  init?(linked custom: CustomQuiz, level: QuizLevel?) {
    var custom = custom
    var leftOut: LeftOut?
    switch custom.verbSet {
    case .myVerbs:
      custom.verbSet = nil
    case .list(let verbKeys):
      let known = verbKeys.filter { Verb.verbs[$0] != nil }
      custom.verbSet = QuizVerbSet(verbKeys: Array(known.prefix(Self.maximumListCount)))
      if custom.verbSet == nil {
        leftOut = .verbs
      } else if known.count < verbKeys.count || known.count > Self.maximumListCount {
        leftOut = .someVerbs
      }
    case .collection(.model(let id)) where VerbModel.models[id] == nil:
      custom.verbSet = nil
      leftOut = .verbs
    default:
      break
    }
    guard !custom.isEmpty else {
      return nil
    }
    self.custom = custom
    self.level = level
    self.leftOut = leftOut
  }

  /// `source` is `sharedLink` in shared text and `qrCode` in a QR code, so that `quizStart` can
  /// tell which reached the learner.
  func deeplink(source: AnalyticsSource) -> URL {
    Deeplink.practiceSet(custom, level: level, source: source).url
  }

  /// What a quiz over this set asks: the custom quiz's rules, at the set's level.
  func scope(source: AnalyticsSource) -> QuizScope {
    QuizScope(
      verbs: custom.verbSet?.listedVerbs(myVerbs: []),
      questionCount: Quiz.questionCount,
      source: source,
      kind: .practiceSet(custom, level: level)
    )
  }

  func canBeAsked(levelFallback: QuizLevel) -> Bool {
    custom.canBeAsked(at: level ?? levelFallback, myVerbs: [])
  }

  /// The tenses on one line and the verbs on the next, for the share text and the QR code's
  /// caption.
  func summary(levelFallback: QuizLevel) -> String {
    let level = level ?? levelFallback
    let tenses = custom.tenses.isEmpty
      ? L.PracticeSet.byLevel(level.localizedName)
      : custom.orderedTenses.map(\.name).joined(separator: ", ")
    let verbs = custom.verbSet?.title ?? L.PracticeSet.byLevel(CustomQuiz.levelVerbsDescription(level))
    return [
      L.PracticeSet.summaryLine(label: L.CustomQuiz.tenses, value: tenses),
      L.PracticeSet.summaryLine(label: L.CustomQuiz.verbs, value: verbs)
    ].joined(separator: "\n")
  }

  /// The summary, a link that opens the set for someone who has the app, and the App Store link
  /// for someone who does not. There is no web domain, so there is no universal link.
  func shareText(levelFallback: QuizLevel) -> String {
    L.PracticeSet.shareText(
      summary: summary(levelFallback: levelFallback),
      link: deeplink(source: .sharedLink).absoluteString,
      appStoreLink: URL.appStore.absoluteString
    )
  }

  static let linkMethod = "link"
  static let qrCodeMethod = "qrCode"

  func signalShare(method: String) {
    Current.analytics.signal(name: .tapSharePracticeSet, parameters: [
      ParameterKey.customChoice.rawValue: custom.choiceParameter,
      ParameterKey.method.rawValue: method
    ])
  }
}

/// A practice-set link to show, from `SceneRouter`. A nil set is a `quiz/set` link that names
/// nothing, which shows a sheet saying so rather than doing nothing.
struct PracticeSetRequest: Identifiable {
  let id = UUID()
  let practiceSet: PracticeSet?
  let source: AnalyticsSource
}
