//
//  DailyChallengeTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/24/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// Noon of the `offset`th day after 24 November 2026, in the test machine's own calendar, as a
/// learner's day is.
@MainActor private func day(_ offset: Int) -> Date {
  let start = WidgetDateHelper.calendar.date(from: DateComponents(year: 2026, month: 11, day: 24, hour: 12)) ?? .now
  return WidgetDateHelper.calendar.date(byAdding: .day, value: offset, to: start) ?? start
}

@MainActor private func cells(_ questions: [QuizQuestion]) -> [String] {
  questions.map { "\($0.verb.id)|\($0.tense)" }
}

@MainActor private var approvedKey: DailyChallenge.Key? {
  DailyChallenge.Key(day: "2026-11-24", level: .elementary)
}

@MainActor
@Suite("Daily Challenge")
struct DailyChallengeTests {
  /// Changing either changes every challenge on every device.
  @Test func theSeedIsPinned() throws {
    let key = try #require(approvedKey)
    #expect(key.seedText == "challenge-2026-11-24-elementary")
    #expect(key.seed == 10_065_244_829_978_648_830)
  }

  @Test func aDayRoundTrips() throws {
    let key = DailyChallenge.Key(date: day(0), level: .advanced)
    #expect(key.day == "2026-11-24")
    #expect(key.level == .advanced)
    let parsed = try #require(DailyChallenge.Key(day: key.day, level: .advanced))
    #expect(parsed == key)
    #expect(WidgetDateHelper.dateString(for: parsed.date) == key.day)
  }

  @Test(arguments: ["2026-02-30", "2026-13-01", "2026-1-5", "2026-11-24x", "yesterday", ""])
  func aDayThatIsNotADateNamesNoChallenge(_ text: String) {
    #expect(DailyChallenge.Key(day: text, level: .beginner) == nil)
  }

  /// A link opens yesterday's, today's, or tomorrow's challenge by the device's date, and nothing
  /// else, across a change of month.
  @Test(arguments: [(-30, false), (-2, false), (-1, true), (0, true), (1, true), (2, false), (7, false)])
  func aLinkOpensOnlyYesterdaysTodaysOrTomorrows(offset: Int, opens: Bool) {
    let key = DailyChallenge.Key(date: day(offset), level: .elementary)
    #expect(key.opensFromALink(on: day(0)) == opens)
    let evening = WidgetDateHelper.calendar.date(byAdding: .hour, value: 11, to: day(0)) ?? day(0)
    #expect(key.opensFromALink(on: evening) == opens)
  }

  /// A draw that repeats a verb is drawn again, twenty times at most, and the twentieth stands if
  /// every one repeats.
  @Test func aDrawThatRepeatsAVerbIsRedrawnTwentyTimesAtMost() throws {
    let être = try #require(Verb.verbs["être"])
    let avoir = try #require(Verb.verbs["avoir"])
    let repeating = [QuizDrawnQuestion(verb: être, slot: .indicatifPrésent), QuizDrawnQuestion(verb: être, slot: .imparfait)]
    let distinct = [QuizDrawnQuestion(verb: être, slot: .indicatifPrésent), QuizDrawnQuestion(verb: avoir, slot: .imparfait)]

    var calls = 0
    let settled = DailyChallenge.firstDrawOfDistinctVerbs {
      calls += 1
      return calls < 3 ? repeating : distinct
    }
    #expect(settled == distinct)
    #expect(calls == 3)

    calls = 0
    let unsettled = DailyChallenge.firstDrawOfDistinctVerbs {
      calls += 1
      return calls == DailyChallenge.distinctVerbAttempts ? [QuizDrawnQuestion(verb: avoir, slot: .imparfait), QuizDrawnQuestion(verb: avoir, slot: .futurSimple)] : repeating
    }
    #expect(calls == DailyChallenge.distinctVerbAttempts)
    #expect(unsettled.map(\.verb.id) == [avoir.id, avoir.id])
  }

  /// A challenge is the learner's own day's: a second before midnight in Paris and the second after
  /// are two challenges. A link sent in Tokyo just after its midnight opens in Honolulu, where it
  /// is still the morning before, and a link back opens in Tokyo. Kiritimati and Pago Pago, the
  /// farthest apart, are two days apart for an hour, and a link between them then opens nothing.
  @Test func aKeyIsTheLearnersDayAndALinkCrossesTimeZones() throws {
    func calendar(_ identifier: String) throws -> Calendar {
      WidgetDateHelper.gregorian(in: try #require(TimeZone(identifier: identifier)))
    }
    func instant(_ identifier: String, _ day: Int, _ hour: Int, _ minute: Int, _ second: Int = 0) throws -> Date {
      try #require(try calendar(identifier).date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour, minute: minute, second: second)))
    }
    let paris = try calendar("Europe/Paris")
    #expect(DailyChallenge.Key(date: try instant("Europe/Paris", 24, 23, 59, 59), level: .elementary, calendar: paris).day == "2026-11-24")
    #expect(DailyChallenge.Key(date: try instant("Europe/Paris", 25, 0, 0), level: .elementary, calendar: paris).day == "2026-11-25")

    let tokyo = try calendar("Asia/Tokyo")
    let honolulu = try calendar("Pacific/Honolulu")
    let afterTokyosMidnight = try instant("Asia/Tokyo", 25, 0, 30)
    let sentFromTokyo = DailyChallenge.Key(date: afterTokyosMidnight, level: .elementary, calendar: tokyo)
    let sentFromHonolulu = DailyChallenge.Key(date: afterTokyosMidnight, level: .elementary, calendar: honolulu)
    #expect(sentFromTokyo.day == "2026-11-25")
    #expect(sentFromHonolulu.day == "2026-11-24")
    #expect(sentFromTokyo.opensFromALink(on: afterTokyosMidnight, calendar: honolulu))
    #expect(sentFromHonolulu.opensFromALink(on: afterTokyosMidnight, calendar: tokyo))

    let kiritimati = try calendar("Pacific/Kiritimati")
    let pagoPago = try calendar("Pacific/Pago_Pago")
    let farthest = try instant("Pacific/Kiritimati", 26, 0, 30)
    let sentFromKiritimati = DailyChallenge.Key(date: farthest, level: .elementary, calendar: kiritimati)
    #expect(sentFromKiritimati.day == "2026-11-26")
    #expect(DailyChallenge.Key(date: farthest, level: .elementary, calendar: pagoPago).day == "2026-11-24")
    #expect(!sentFromKiritimati.opensFromALink(on: farthest, calendar: pagoPago))
    #expect(sentFromKiritimati.opensFromALink(on: farthest.addingTimeInterval(3_600), calendar: pagoPago))
  }

  /// The day after tomorrow's challenge and last month's start nothing, tomorrow's starts, and a
  /// taken one shows its result whatever its date.
  @Test func aRequestStartsOnlyAChallengeALinkMayOpenAndNotTakenYet() throws {
    let practice = PracticeStore(getterSetter: GetterSetterFake())
    func outcome(_ offset: Int?, version: String? = nil) -> DailyChallengeRequest.Outcome {
      let key = offset.map { DailyChallenge.Key(date: day($0), level: .elementary) }
      return DailyChallengeRequest(key: key, version: version, source: .challengeLink).outcome(today: day(0), level: .elementary, practice: practice)
    }
    let ownVersion = DailyChallenge.contentVersion(for: .elementary)
    #expect(outcome(2) == .closed(DailyChallenge.Key(date: day(2), level: .elementary)))
    #expect(outcome(-31) == .closed(DailyChallenge.Key(date: day(-31), level: .elementary)))
    #expect(outcome(1) == .start(DailyChallenge.Key(date: day(1), level: .elementary), isFromAnotherVersion: false))
    #expect(outcome(nil) == .start(DailyChallenge.Key(date: day(0), level: .elementary), isFromAnotherVersion: false))
    #expect(outcome(0, version: ownVersion) == .start(DailyChallenge.Key(date: day(0), level: .elementary), isFromAnotherVersion: false))
    #expect(outcome(0, version: "00000000") == .start(DailyChallenge.Key(date: day(0), level: .elementary), isFromAnotherVersion: true))

    let taken = practice.recordChallenge(DailyChallengeResult(key: DailyChallenge.Key(date: day(-1), level: .elementary), outcomes: [.right]), now: day(0))
    #expect(outcome(-1) == .taken(taken))
    #expect(outcome(-1, version: "00000000") == .taken(taken))
  }

  @Test func theNotesNameTheChallenge() throws {
    let key = try #require(approvedKey)
    let result = DailyChallengeResult(key: key, outcomes: [.right, .secondTry, .wrong, .right, .right])
    #expect(DailyChallengeNote(outcome: .taken(result), source: .challengeLink).message == "You have already taken the Elementary challenge of \(key.longDate()). \(result.spokenSummary)")
    #expect(DailyChallengeNote(outcome: .closed(key), source: .challengeLink).message == "A link opens only yesterday’s, today’s, or tomorrow’s challenge, and this one is for \(key.longDate()).")
    #expect(key.longDate(locale: Locale(identifier: "en_US")) == "November 24, 2026")
    #expect(!DailyChallengeNote(outcome: .start(key, isFromAnotherVersion: true), source: .challengeLink).message.isEmpty)
  }

  @Test(arguments: QuizLevel.allCases)
  func theSameKeyDrawsTheSameFive(_ level: QuizLevel) {
    let key = DailyChallenge.Key(date: day(0), level: level)
    let first = DailyChallenge.draw(for: key)
    #expect(first.count == DailyChallenge.questionCount)
    #expect(cells(DailyChallenge.draw(for: key)) == cells(first))
    #expect(cells(DailyChallenge.questions(for: key)) == cells(first))
  }

  @Test func daysAndLevelsDiffer() {
    let days = (0 ..< 10).map { cells(DailyChallenge.questions(for: DailyChallenge.Key(date: day($0), level: .intermediate))) }
    #expect(Set(days).count == days.count)
    let levels = QuizLevel.allCases.map { cells(DailyChallenge.questions(for: DailyChallenge.Key(date: day(0), level: $0))) }
    #expect(Set(levels).count == levels.count)
  }

  /// Each of twenty days asks five cells of the level's tenses, of verbs in its band that have
  /// them, with no verb twice, at least two core verbs, and the irregular share of the default
  /// quiz.
  @Test(arguments: QuizLevel.allCases)
  func everyDayIsABalancedChallengeAtItsLevel(_ level: QuizLevel) {
    let levelCells = Set(level.slots.flatMap(\.cells))
    for offset in 0 ..< 20 {
      let questions = DailyChallenge.questions(for: DailyChallenge.Key(date: day(offset), level: level))
      #expect(questions.count == DailyChallenge.questionCount)
      #expect(questions.allSatisfy { levelCells.contains($0.tense) && $0.verb.hasCell($0.tense) })
      if let band = level.band {
        #expect(questions.allSatisfy { $0.verb.isIn(band) })
      }
      #expect(Set(questions.map(\.verb.id)).count == questions.count)
      #expect(questions.filter { QuizDraw.isCore($0.verb) }.count >= QuizDraw.minimumCoreQuestions)
      #expect(questions.filter { VerbDraw.isIrregular($0.verb) }.count >= 3)
      #expect(questions.allSatisfy { !$0.isReask && $0.choice == nil && $0.sentence == nil && $0.recognition == nil })
    }
  }

  @Test func aResultCountsItsOutcomes() throws {
    let key = try #require(approvedKey)
    let result = DailyChallengeResult(key: key, outcomes: [.right, .secondTry, .wrong, .right, .right])
    #expect(result.score == 35)
    #expect(result.dots == "🟢🟠🔴🟢🟢")
    #expect(result.pointsLine == "35 / 50")
    #expect(result.spokenSummary == "Right on the first try: 3 of 5. On the second: 1. Score: 35 of 50.")
  }

  @Test func theSharedTextIsTheApprovedOne() throws {
    let key = try #require(approvedKey)
    let result = DailyChallengeResult(key: key, outcomes: [.right, .secondTry, .wrong, .right, .right])
    #expect(result.shareText(locale: Locale(identifier: "en_US")) == """
      Conjuguer · Daily Challenge
      November 24, 2026 · Elementary
      🟢🟠🔴🟢🟢  35 / 50

      Take this challenge in Conjuguer:
      conjuguer://quiz/challenge?date=2026-11-24&level=elementary&version=\(DailyChallenge.contentVersion(for: .elementary))&source=challengeLink

      Get Conjuguer on the App Store:
      https://apps.apple.com/app/conjuguer/id1588624373
      """)
  }

  @Test func theSharedDateFollowsTheLocale() throws {
    let result = DailyChallengeResult(key: try #require(approvedKey), outcomes: [.right])
    #expect(result.shareText(locale: Locale(identifier: "fr_FR")).contains("24 novembre 2026"))
  }

  /// For forty days at each level, the widget asks another cell of the challenge's first verb,
  /// and neither its answer nor its options are an answer the challenge asks.
  @Test(arguments: QuizLevel.allCases)
  func theWidgetAsksAnotherCellOfTheChallengesFirstVerb(_ level: QuizLevel) throws {
    let fallback = try #require(Verb.verbs["parler"])
    for offset in 0 ..< 40 {
      let key = DailyChallenge.Key(date: day(offset), level: level)
      let first = try #require(DailyChallenge.questions(for: key).first)
      let answers = DailyChallenge.answers(for: key)
      let widget = WidgetSnapshotWriter.quizQuestion(on: day(offset), level: level, fallbackVerb: fallback)
      let cell = try #require(WidgetSnapshotWriter.otherCell(of: first, key: key, avoiding: answers))

      #expect(cell.verb.id == first.verb.id)
      #expect(cell.tense != first.tense)
      #expect(level.asks(cell.tense, of: cell.verb))
      #expect(widget.infinitif == first.verb.infinitifWithPossibleExtraLetters)
      #expect(widget.tenseDisplay == cell.tense.titleCaseName)
      #expect(widget.questionID == "\(key.day)-\(level.rawValue)-\(first.verb.dictionaryKey)")
      let options = [widget.correctAnswer] + widget.wrongAnswers
      #expect(options.flatMap { $0.lowercased().components(separatedBy: Tense.alternateConjugationSeparator) }.allSatisfy { !answers.contains($0) }, "\(key.day) \(level): \(options) shows one of \(answers)")
      #expect(widget.wrongAnswers.count == 3)
      #expect(Set(widget.wrongAnswers).count == 3)
      #expect(!widget.wrongAnswers.contains(widget.correctAnswer))
    }
  }

  // A tripwire. These pin what every device draws. A change to `verbs.xml` that moves a band's edge, to how
  // `QuizDraw` uses the generator, to SplitMix64, or to the standard library's random APIs fails
  // them. Such a change gives every day another challenge and a link from an older version other
  // questions, so make it on purpose: raise `DailyChallenge.drawRevision` if the code changed,
  // then repin.

  @Test func theGeneratorIsPinned() {
    var zero = SeededRandomNumberGenerator(seed: 0)
    #expect([zero.next(), zero.next(), zero.next()] == [16_294_208_416_658_607_535, 7_960_286_522_194_355_700, 487_617_019_471_545_679])
    var approved = SeededRandomNumberGenerator(seed: 10_065_244_829_978_648_830)
    #expect([approved.next(), approved.next(), approved.next()] == [16_964_908_784_141_000_478, 18_202_730_253_966_728_298, 6_347_583_229_022_516_294])
  }

  @Test(arguments: QuizLevel.allCases)
  func theDrawIsPinned(_ level: QuizLevel) throws {
    let key = try #require(DailyChallenge.Key(day: "2026-11-24", level: level))
    let golden = try #require(Self.goldenDraws[level])
    #expect(cells(DailyChallenge.draw(for: key)) == golden.cells)
    #expect(DailyChallenge.contentVersion(for: level) == golden.version)
  }

  @Test func theWidgetsOptionsArePinned() throws {
    let fallback = try #require(Verb.verbs["parler"])
    let widget = WidgetSnapshotWriter.quizQuestion(on: day(0), level: .elementary, fallbackVerb: fallback)
    #expect(widget.correctAnswer == Self.goldenWidget.correctAnswer)
    #expect(widget.wrongAnswers == Self.goldenWidget.wrongAnswers)
  }

  private static let goldenDraws: [QuizLevel: (cells: [String], version: String)] = [
    .beginner: (
      [
        "retrouver|impératif(Conjuguer.PersonNumber.secondPlural)",
        "être|indicatifPrésent(Conjuguer.PersonNumber.thirdPlural)",
        "rechercher|indicatifPrésent(Conjuguer.PersonNumber.thirdSingular)",
        "avoir|impératif(Conjuguer.PersonNumber.firstPlural)",
        "voir|indicatifPrésent(Conjuguer.PersonNumber.firstPlural)"
      ],
      "8b02f14c"
    ),
    .elementary: (
      [
        "accepter|conditionnelPrésent(Conjuguer.PersonNumber.thirdPlural)",
        "bénéficier|conditionnelPrésent(Conjuguer.PersonNumber.firstSingular)",
        "être|passéComposé(Conjuguer.PersonNumber.secondSingular)",
        "vouloir|conditionnelPrésent(Conjuguer.PersonNumber.firstPlural)",
        "devenir|indicatifPrésent(Conjuguer.PersonNumber.firstSingular)"
      ],
      "11211923"
    ),
    .intermediate: (
      [
        "contracter|futurSimple(Conjuguer.PersonNumber.secondPlural)",
        "implanter|impératif(Conjuguer.PersonNumber.secondPlural)",
        "savoir|passéComposé(Conjuguer.PersonNumber.thirdSingular)",
        "vouloir|impératif(Conjuguer.PersonNumber.secondPlural)",
        "consentir|futurSimple(Conjuguer.PersonNumber.secondSingular)"
      ],
      "6b385292"
    ),
    .advanced: (
      [
        "latiniser|conditionnelPrésent(Conjuguer.PersonNumber.thirdSingular)",
        "céder|passéComposé(Conjuguer.PersonNumber.thirdSingular)",
        "entretenir|futurSimple(Conjuguer.PersonNumber.thirdPlural)",
        "devoir|participePassé",
        "faire|passéSimple(Conjuguer.PersonNumber.firstPlural)"
      ],
      "fbf88cf9"
    )
  ]

  /// The widget on 2026-11-24 at Elementary: accepter, whose conditionnel the challenge asks, in
  /// the impératif.
  private static let goldenWidget: (correctAnswer: String, wrongAnswers: [String]) = ("acceptez", ["acceptons", "accepteriez", "As accepté"])

  @Test func theSnapshotCarriesTheChallengesQuestion() throws {
    let verb = try #require(Verb.verbs["venir"])
    let snapshot = WidgetSnapshotWriter.generateSnapshot(verb: verb, date: day(0), level: .beginner)
    #expect(snapshot.quizQuestion == WidgetSnapshotWriter.quizQuestion(on: day(0), level: .beginner, fallbackVerb: verb))
    #expect(snapshot.infinitif == "venir")
  }

  @Test func theStableSeedIsFNV1a() {
    #expect(WidgetQuizQuestion.stableSeed(for: "") == 0xcbf2_9ce4_8422_2325)
    #expect(WidgetQuizQuestion.stableSeed(for: "a") == 0xaf63_dc4c_8601_ec8c)
  }
}

// Nested in QuizTests, whose .testWorld trait gives each test here a world of its own.
extension QuizTests {
  @MainActor
  @Suite("A daily challenge in a quiz")
  struct ChallengeQuizTests {
    private func correctAnswer(_ quiz: Quiz) throws -> String {
      let question = try #require(quiz.currentQuestion)
      let conjugated = try #require(Conjugator.conjugatedString(
        infinitif: question.verb.infinitif,
        tense: question.tense,
        extraLetters: question.verb.extraLetters,
        pronounGender: question.pronounGender
      ))
      return (conjugated.components(separatedBy: Tense.alternateConjugationSeparator).first ?? conjugated).lowercased()
    }

    private func key(_ level: QuizLevel = .intermediate) -> DailyChallenge.Key {
      DailyChallenge.Key(date: day(0), level: level)
    }

    /// The uncached draw, under two settings and two records, so that a draw that came to read
    /// either would fail here, and every quiz asks what the draw gives.
    @Test func everyQuizAsksTheSameFiveWhateverTheSeedTheLevelAndTheRecord() throws {
      let practice = Current.practice
      let expected = cells(DailyChallenge.draw(for: key()))
      let parler = try #require(Verb.verbs["parler"])
      let être = try #require(Verb.verbs["être"])
      for (seed, level, gender, verb) in [(UInt64(1), QuizLevel.beginner, PronounGender.masculine, parler), (2, .advanced, .feminine, être)] {
        Current.settings.quizLevel = level
        Current.settings.pronounGender = gender
        for offset in 1 ... 3 {
          practice.recordAnswer(verb: verb, tense: .imparfait(.firstPlural), answer: .wrong, at: day(-offset))
        }
        #expect(cells(DailyChallenge.draw(for: key())) == expected)
        let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed, now: { day(0) })
        quiz.start(scope: .challenge(key()))
        #expect(cells(quiz.questions) == expected)
        #expect(quiz.level == .intermediate)
        quiz.quit()
      }
    }

    @Test func aFinishedChallengeIsKeptOnceAndNeverRanked() throws {
      let practice = Current.practice
      Current.settings.quizLevel = .intermediate
      let bestBefore = Current.settings.bestScore(at: .intermediate)
      let gameCenter = GameCenterSpy(isAuthenticated: true)
      let quiz = Quiz(gameCenter: gameCenter, seed: 3, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      #expect(!quiz.scope.isRanked)
      while quiz.quizState == .inProgress {
        quiz.process(proposedAnswer: try correctAnswer(quiz))
      }

      let result = try #require(quiz.challengeResult)
      #expect(result.outcomes == Array(repeating: .right, count: 5))
      #expect(result.score == 50)
      #expect(practice.challengeResult(for: key()) == result)
      #expect(gameCenter.reports.isEmpty)
      #expect(Current.settings.bestScore(at: .intermediate) == bestBefore)
      #expect(!quiz.canContinue)
      #expect(practice.lastResult?.kind == .challenge)

      let again = Quiz(gameCenter: GameCenterSpy(), seed: 4, now: { day(0) })
      again.start(scope: .challenge(key()))
      while again.quizState == .inProgress {
        again.process(proposedAnswer: "x")
        again.continueAfterCorrection()
      }
      #expect(again.challengeResult == result)
      #expect(practice.challengeResults.count == 1)
    }

    /// A miss is held for its correction but never re-asked, so that the results are the five
    /// questions the shared text reports.
    @Test func aMissIsNotReasked() throws {
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 5, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      quiz.process(proposedAnswer: "x")
      #expect(quiz.correction?.willBeReasked == false)
      #expect(quiz.questions.count == DailyChallenge.questionCount)
      quiz.continueAfterCorrection()
      while quiz.quizState == .inProgress {
        quiz.process(proposedAnswer: try correctAnswer(quiz))
      }
      #expect(quiz.challengeResult?.outcomes == [.wrong, .right, .right, .right, .right])
      #expect(quiz.challengeResult?.score == 40)
    }

    @Test func aChallengeQuitBeforeItsFirstAnswerIsNotTaken() {
      let practice = Current.practice
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 6, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      quiz.quit()
      #expect(quiz.challengeResult == nil)
      #expect(practice.challengeResult(for: key()) == nil)
      #expect(DailyChallengeRequest(key: key(), source: .challenge).outcome(today: day(0), level: .intermediate, practice: practice) == .start(key(), isFromAnotherVersion: false))
    }

    /// A challenge is taken from its first answer, so a quit after one keeps five outcomes, the
    /// four unanswered wrong, and the challenge cannot be started again.
    @Test func aChallengeQuitAfterOneAnswerIsTakenWithTheRestWrong() throws {
      let practice = Current.practice
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 6, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      quiz.answerRightly(count: 1)
      quiz.quit()

      let kept = try #require(practice.challengeResult(for: key()))
      #expect(kept.outcomes == [.right, .wrong, .wrong, .wrong, .wrong])
      #expect(kept.score == 10)
      #expect(DailyChallengeRequest(key: key(), source: .challenge).outcome(today: day(0), level: .intermediate, practice: practice) == .taken(kept))

      let again = Quiz(gameCenter: GameCenterSpy(), seed: 7, now: { day(0) })
      again.start(scope: .challenge(key()))
      again.finishRightly()
      #expect(again.challengeResult == kept)
      #expect(practice.challengeResult(for: key()) == kept)
    }

    /// Each answer keeps the result so far, so that a crash leaves the challenge taken too.
    @Test func theResultIsKeptAsItGoes() throws {
      let practice = Current.practice
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 8, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      quiz.answerRightly(count: 1)
      #expect(practice.challengeResult(for: key())?.outcomes == [.right, .wrong, .wrong, .wrong, .wrong])
      quiz.miss()
      quiz.answerRightly(count: 1)
      #expect(practice.challengeResult(for: key())?.outcomes == [.right, .wrong, .right, .wrong, .wrong])
      #expect(practice.challengeResults.count == 1)
      quiz.finishRightly()
      #expect(quiz.challengeResult?.outcomes == [.right, .wrong, .right, .right, .right])
      #expect(practice.challengeResult(for: key()) == quiz.challengeResult)
    }

    /// Leaving the app quits a challenge, taken if it was answered, and leaves any other quiz be.
    @Test func leavingTheAppQuitsAChallenge() throws {
      let original = Current.analytics
      let spy = AnalyticsSpy()
      Current.analytics = spy
      defer {
        Current.analytics = original
      }
      let practice = Current.practice
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 9, now: { day(0) })
      quiz.start(scope: .challenge(key()))
      quiz.answerRightly(count: 2)
      quiz.appDidEnterBackground()
      #expect(quiz.quizState == .notStarted)
      #expect(!quiz.shouldShowResults)
      #expect(practice.challengeResult(for: key())?.outcomes == [.right, .right, .wrong, .wrong, .wrong])
      #expect(spy.signalNames.contains(.quizQuit))

      let other = Quiz(gameCenter: GameCenterSpy(), seed: 10, now: { day(0) })
      other.start(scope: .allVerbs)
      other.answerRightly(count: 1)
      other.appDidEnterBackground()
      #expect(other.quizState == .inProgress)
    }

    /// A week of results is kept, all four levels' included, across a launch and a reset.
    @Test func theStoreKeepsAWeekAcrossALaunchAndAReset() {
      let getterSetter = GetterSetterFake()
      let practice = PracticeStore(getterSetter: getterSetter)
      for offset in 0 ..< 12 {
        for level in QuizLevel.allCases {
          practice.recordChallenge(DailyChallengeResult(key: DailyChallenge.Key(date: day(offset), level: level), outcomes: [.right]), now: day(offset))
        }
      }
      #expect(practice.challengeResults.count == (DailyChallengeResult.keptDays + 1) * QuizLevel.allCases.count)
      #expect(practice.challengeResults.first?.key == DailyChallenge.Key(date: day(11 - DailyChallengeResult.keptDays), level: .beginner))
      #expect(QuizLevel.allCases.allSatisfy { practice.challengeResult(for: DailyChallenge.Key(date: day(11), level: $0)) != nil })
      #expect(practice.challengeResult(for: DailyChallenge.Key(date: day(11 - DailyChallengeResult.keptDays - 1), level: .beginner)) == nil)

      let relaunched = PracticeStore(getterSetter: getterSetter)
      #expect(relaunched.challengeResults == practice.challengeResults)
      relaunched.reset()
      #expect(relaunched.challengeResults == practice.challengeResults)
      #expect(PracticeStore(getterSetter: getterSetter).challengeResults == practice.challengeResults)
    }

    /// The signals name the challenge and its length, and sharing names only the level.
    @Test func theSignalsCarryTheSourceAndNeverTheResult() throws {
      let original = Current.analytics
      let spy = AnalyticsSpy()
      Current.analytics = spy
      defer {
        Current.analytics = original
      }
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 7, now: { day(0) })
      quiz.start(scope: .challenge(key(), source: .challengeLink))
      while quiz.quizState == .inProgress {
        quiz.process(proposedAnswer: try correctAnswer(quiz))
      }
      try #require(quiz.challengeResult).signalShare()

      let start = try #require(spy.signalNames.firstIndex(of: .quizStart))
      #expect(spy.signalParameters[start][ParameterKey.source.rawValue] == AnalyticsSource.challengeLink.rawValue)
      let completion = try #require(spy.signalNames.firstIndex(of: .quizCompletion))
      #expect(spy.signalParameters[completion][ParameterKey.questionCount.rawValue] == "5")
      let share = try #require(spy.signalNames.firstIndex(of: .tapShareChallenge))
      #expect(spy.signalParameters[share] == [ParameterKey.level.rawValue: QuizLevel.intermediate.rawValue])
    }
  }
}
