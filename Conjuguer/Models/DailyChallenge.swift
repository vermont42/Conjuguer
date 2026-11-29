//
//  DailyChallenge.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/24/26.
//

import UIKit

/// Five questions a day at each level, the same on every device that runs the same version on the
/// same date, taken once from the first answer and shared as a short text.
enum DailyChallenge {
  static let questionCount = 5

  /// Draws repeat until no verb is asked twice, since in five questions a second être would be a
  /// fifth of the challenge. The limit keeps a band that cannot comply from looping forever.
  static let distinctVerbAttempts = 20

  static var maximumScore: Int {
    questionCount * ConjugationResult.totalMatch.score
  }

  /// The revision of the draw's code. Raise it with any change to how `draw(for:)` or `QuizDraw`
  /// draws or uses the generator, which the golden test in `DailyChallengeTests` fails on, so that
  /// `contentVersion(for:)` tells a friend's link from another version.
  static let drawRevision = 1

  /// What a challenge link carries so that the app can say when a friend's link comes from a
  /// version that draws other questions: a hash of the draw's revision, the level's tenses, and the
  /// level's band in order, which a change to `verbs.xml` that moves a band's edge changes without
  /// anyone remembering to.
  @MainActor static func contentVersion(for level: QuizLevel) -> String {
    if let cached = contentVersions[level] {
      return cached
    }
    let text = ([String(drawRevision), level.rawValue] + level.slots.map { "\($0)" } + QuizDraw.verbs(in: level.band).map(\.id))
      .joined(separator: "|")
    let version = String(format: "%08x", UInt32(truncatingIfNeeded: WidgetQuizQuestion.stableSeed(for: text) >> 32))
    contentVersions[level] = version
    return version
  }

  @MainActor private static var contentVersions: [QuizLevel: String] = [:]

  /// A day's challenge at a level. The day is the learner's own calendar day, so that learners in
  /// different time zones share a challenge by date, not by instant.
  struct Key: Codable, Hashable {
    let day: String
    let levelKey: String

    var level: QuizLevel {
      QuizLevel(rawValue: levelKey) ?? Settings.quizLevelDefault
    }

    /// The challenge of `date`'s day in `calendar`'s time zone, the learner's own.
    init(date: Date, level: QuizLevel, calendar: Calendar = WidgetDateHelper.calendar) {
      day = WidgetDateHelper.dateString(for: date, in: calendar)
      levelKey = level.rawValue
    }

    /// The challenge a shared link names, or nil for a day that is not a date, such as
    /// 2026-02-30.
    init?(day: String, level: QuizLevel) {
      guard let date = WidgetDateHelper.date(fromDateString: day), WidgetDateHelper.dateString(for: date) == day else {
        return nil
      }
      self.day = day
      levelKey = level.rawValue
    }

    /// Changing this text changes every challenge on every device.
    var seedText: String {
      "challenge-\(day)-\(levelKey)"
    }

    var seed: UInt64 {
      WidgetQuizQuestion.stableSeed(for: seedText)
    }

    /// Noon of the day, which no change of time zone moves to another date.
    var date: Date {
      WidgetDateHelper.date(fromDateString: day)
        .flatMap { WidgetDateHelper.calendar.date(byAdding: .hour, value: 12, to: $0) } ?? .now
    }

    /// "November 24, 2026" or "24 novembre 2026", in the app's language.
    func longDate(locale: Locale = DailyChallenge.appLocale) -> String {
      let formatter = DateFormatter()
      formatter.locale = locale
      formatter.calendar = WidgetDateHelper.calendar
      formatter.dateStyle = .long
      formatter.timeStyle = .none
      return formatter.string(from: date)
    }

    /// Whether a link may open this challenge on `today`: yesterday's, today's, or tomorrow's by the
    /// device's date, and nothing else, so that a link cannot open a challenge to come. That spans
    /// every two time zones but the farthest, fourteen hours ahead of UTC and eleven behind, whose
    /// dates are two days apart for an hour of each day.
    func opensFromALink(on today: Date, calendar: Calendar = WidgetDateHelper.calendar) -> Bool {
      let calendar = WidgetDateHelper.gregorian(in: calendar.timeZone)
      guard
        let start = WidgetDateHelper.date(fromDateString: day, in: calendar),
        let offset = calendar.dateComponents([.day], from: calendar.startOfDay(for: today), to: start).day
      else {
        return false
      }
      return abs(offset) <= 1
    }
  }

  /// How one question went, in the colors of the results' marks.
  enum Outcome: String, Codable {
    case right
    case secondTry
    case wrong

    init(_ result: ConjugationResult) {
      switch result {
      case .totalMatch:
        self = .right
      case .secondAttemptMatch:
        self = .secondTry
      case .noMatch:
        self = .wrong
      }
    }

    var conjugationResult: ConjugationResult {
      switch self {
      case .right:
        return .totalMatch
      case .secondTry:
        return .secondAttemptMatch
      case .wrong:
        return .noMatch
      }
    }

    var dot: String {
      switch self {
      case .right:
        return "🟢"
      case .secondTry:
        return "🟠"
      case .wrong:
        return "🔴"
      }
    }

    var points: Int {
      conjugationResult.score
    }
  }

  private static var cache: [Key: [QuizQuestion]] = [:]

  /// The answer each question takes, its alternate spellings apart and lowercased, out of the
  /// capitals that mark irregular letters, which the quiz widget keeps out of its own question and
  /// options.
  @MainActor static func answers(for key: Key) -> Set<String> {
    Set(questions(for: key).flatMap { question in
      (Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: question.tense, extraLetters: question.verb.extraLetters) ?? "")
        .components(separatedBy: Tense.alternateConjugationSeparator)
        .filter { !$0.isEmpty }
        .map { $0.lowercased() }
    })
  }

  static func questions(for key: Key) -> [QuizQuestion] {
    if let cached = cache[key] {
      return cached
    }
    let drawn = draw(for: key)
    if !drawn.isEmpty {
      cache[key] = drawn
    }
    return drawn
  }

  /// The default quiz's balanced draw from the level's tenses and band, and then each question's
  /// person, all from a generator seeded by the key alone, so that nothing on the device enters
  /// it: not the practice record, not My Verbs, and not the settings. Two devices agree while they
  /// run the same build and the same verbs, since `QuizDraw` uses the standard library's
  /// `randomElement` and `shuffled`, whose use of the generator a new toolchain could change.
  static func draw(for key: Key) -> [QuizQuestion] {
    let level = key.level
    var generator = SeededRandomNumberGenerator(seed: key.seed)
    let drawn = firstDrawOfDistinctVerbs {
      QuizDraw.questions(slots: level.slots, band: level.band, count: questionCount, asked: [], using: &generator)
    }
    return drawn.compactMap { question(of: $0, using: &generator) }
  }

  /// The first of `distinctVerbAttempts` draws that asks no verb twice, or the last of them if none
  /// does, so that a band that cannot comply still has a challenge.
  static func firstDrawOfDistinctVerbs(_ draw: () -> [QuizDrawnQuestion]) -> [QuizDrawnQuestion] {
    var drawn: [QuizDrawnQuestion] = []
    for _ in 0 ..< distinctVerbAttempts {
      drawn = draw()
      if Set(drawn.map(\.verb.id)).count == drawn.count {
        break
      }
    }
    return drawn
  }

  private static func question(of drawn: QuizDrawnQuestion, using generator: inout SeededRandomNumberGenerator) -> QuizQuestion? {
    guard let constructor = drawn.slot.constructor else {
      return drawn.slot.cells.first.map { QuizQuestion(verb: drawn.verb, tense: $0) }
    }
    let persons = drawn.slot.persons.filter { drawn.verb.canBeQuizzed(constructor($0)) }
    return persons.randomElement(using: &generator).map { QuizQuestion(verb: drawn.verb, tense: constructor($0)) }
  }

  /// The app's language, which can differ from the region's, for the shared date.
  static var appLocale: Locale {
    Locale(identifier: Bundle.main.preferredLocalizations.first ?? "en")
  }
}

/// A challenge's result, kept on the device from its first answer and sent nowhere, so that the hub
/// can show the day's result and share it, and so that a challenge is taken once.
struct DailyChallengeResult: Codable, Equatable {
  static let storageKey = "dailyChallengeResults"
  /// How many days before today a result is kept. A link opens only yesterday's, today's, or
  /// tomorrow's challenge, so a week keeps every result a link could ask about.
  static let keptDays = 7

  let key: DailyChallenge.Key
  let outcomes: [DailyChallenge.Outcome]

  init(key: DailyChallenge.Key, outcomes: [DailyChallenge.Outcome]) {
    self.key = key
    self.outcomes = outcomes
  }

  /// The questions answered, and the rest counted wrong, since a challenge quit or left is taken.
  init(key: DailyChallenge.Key, results: [QuizResult]) {
    let answered = results.filter { !$0.isReask }.prefix(DailyChallenge.questionCount).map { DailyChallenge.Outcome($0.conjugationResult) }
    self.init(key: key, outcomes: answered + Array(repeating: .wrong, count: DailyChallenge.questionCount - answered.count))
  }

  var score: Int {
    outcomes.reduce(0) { $0 + $1.points }
  }

  var dots: String {
    outcomes.map(\.dot).joined()
  }

  var pointsLine: String {
    "\(score) / \(DailyChallenge.maximumScore)"
  }

  /// What VoiceOver reads for the dots, which it would otherwise read as five circles.
  var spokenSummary: String {
    L.DailyChallenge.spokenResult(
      right: outcomes.filter { $0 == .right }.count,
      secondTry: outcomes.filter { $0 == .secondTry }.count,
      count: outcomes.count,
      score: score,
      maximum: DailyChallenge.maximumScore
    )
  }

  func shareText(locale: Locale = DailyChallenge.appLocale) -> String {
    L.DailyChallenge.shareText(
      date: key.longDate(locale: locale),
      level: key.level.localizedName,
      tally: "\(dots)  \(pointsLine)",
      link: Deeplink.challenge(day: key.day, level: key.level, version: DailyChallenge.contentVersion(for: key.level), source: .challengeLink).url.absoluteString,
      appStoreLink: URL.appStore.absoluteString
    )
  }

  /// `tapShareChallenge` names the level, never the result, since no signal carries accuracy.
  func signalShare() {
    Current.analytics.signal(name: .tapShareChallenge, parameters: [ParameterKey.level: key.levelKey])
  }

  func share(anchorRect: CGRect?) {
    signalShare()
    ShareSheet.present(
      text: shareText(),
      title: L.DailyChallenge.title,
      icon: UIImage(named: Current.settings.appIcon.previewAssetName),
      anchorLabel: L.DailyChallenge.share,
      anchorRect: anchorRect
    )
  }
}

extension QuizScope {
  /// A day's challenge at the key's level, whatever the learner's, since a challenge opened from a
  /// friend's link must ask the friend's questions. Never ranked, continued, or re-asked, so that
  /// the results show what the shared text says.
  static func challenge(_ key: DailyChallenge.Key, source: AnalyticsSource = .challenge) -> QuizScope {
    QuizScope(verbs: nil, questionCount: DailyChallenge.questionCount, source: source, kind: .challenge(key))
  }
}

/// A request, from a shared link or the quiz widget, that the Quiz tab start a challenge.
struct DailyChallengeRequest: Equatable {
  let id = UUID()
  /// Nil asks for today's at the learner's level.
  let key: DailyChallenge.Key?
  /// The sender's `DailyChallenge.contentVersion(for:)`, which an older link and the widget lack.
  var version: String?
  let source: AnalyticsSource

  /// What the Quiz tab does with the request on `today`.
  enum Outcome: Equatable {
    /// Starts the challenge, after a note when the link comes from a version that may ask other
    /// questions.
    case start(DailyChallenge.Key, isFromAnotherVersion: Bool)
    /// Shows the result, since a challenge is taken once.
    case taken(DailyChallengeResult)
    /// Says that a link opens only yesterday's, today's, or tomorrow's challenge.
    case closed(DailyChallenge.Key)
  }

  /// A taken challenge shows its result whatever its date, and a challenge a link may not open
  /// starts nothing.
  @MainActor func outcome(today: Date, level: QuizLevel, practice: PracticeStore) -> Outcome {
    let key = key ?? DailyChallenge.Key(date: today, level: level)
    if let result = practice.challengeResult(for: key) {
      return .taken(result)
    }
    guard key.opensFromALink(on: today) else {
      return .closed(key)
    }
    return .start(key, isFromAnotherVersion: version.map { $0 != DailyChallenge.contentVersion(for: key.level) } ?? false)
  }
}

/// What the Quiz tab says of a challenge link that does not simply start its challenge.
struct DailyChallengeNote: Equatable {
  let outcome: DailyChallengeRequest.Outcome
  let source: AnalyticsSource

  var message: String {
    switch outcome {
    case .start:
      return L.DailyChallenge.otherVersion
    case .taken(let result):
      return L.DailyChallenge.taken(date: result.key.longDate(), level: result.key.level.localizedName, result: result.spokenSummary)
    case .closed(let key):
      return L.DailyChallenge.closed(date: key.longDate())
    }
  }
}
