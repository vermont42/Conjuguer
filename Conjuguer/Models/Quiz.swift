//
//  Quiz.swift
//  Conjuguer
//
//  Created by Josh Adams on 10/16/21.
//

import ActivityKit
import Observation
import SwiftUI
import TipKit

@Observable
class Quiz {
  /// A round's questions, re-asks not counted. Ten More adds another round to the session.
  static let questionCount = 10
  /// How many questions come between a miss and its re-ask, fewer near a round's end.
  static let reaskGap = 3

  private(set) var quizState = QuizState.notStarted
  private(set) var elapsedTime = 0
  private(set) var score = 0
  private(set) var level = QuizLevel.beginner
  private(set) var currentQuestionIndex = 0
  private(set) var questions: [QuizQuestion] = []
  private(set) var scope = QuizScope.allVerbs
  private(set) var quizResults: [QuizResult] = []
  var shouldShowResults = false
  /// A wrong answer, held on its question with the clock stopped until
  /// `continueAfterCorrection()`. A right answer advances at once.
  private(set) var correction: QuizCorrection?
  /// A slip or a diagnosed error that earned one more attempt at the current question, which waits
  /// for it with the clock running. A question gets one more attempt at most, whatever earned it.
  private(set) var firstAttempt: String?
  /// What was wrong with `firstAttempt`, nil for a slip.
  private(set) var firstAttemptDiagnosis: AnswerDiagnosis?
  private(set) var firstAttemptRecognition: RecognitionGrade?
  /// The sentence chosen in a choice question, held with its reason and the clock stopped until
  /// `continueAfterCorrection()`, right or wrong, since a choice of two can be a lucky guess and
  /// the reason is the lesson.
  private(set) var heldChoice: Int?
  /// A Speed Round's last answer when it was wrong, whose right answer the next question shows,
  /// since the round does not stop for a correction.
  private(set) var speedRoundMiss: SpeedRoundMiss?
  /// The best a finished Speed Round, or a ranked session's first round, had to beat: the most
  /// right answers in a minute, or the level's best score. Nil when there was none, and for any
  /// other results.
  private(set) var previousBest: Int?
  private(set) var isNewBest = false
  /// The streak a finished daily session left, which its results show. Nil for any other quiz.
  private(set) var dailyStreakStatus: DailyStreak.Status?
  /// A finished challenge's result, which its results show and share. Nil for any other quiz.
  private(set) var challengeResult: DailyChallengeResult?
  /// What this challenge kept at its last answer, which its next answer replaces.
  private var keptChallenge: DailyChallengeResult?
  /// Whether the challenge's first answer found it taken already, as by a quiz in another window,
  /// so that this one leaves that result as it was.
  private var challengeWasTakenBefore = false

  var speedRoundSecondsLeft: Int {
    max(SpeedRound.duration - elapsedTime, 0)
  }

  var isHeld: Bool {
    correction != nil || heldChoice != nil
  }

  /// A question waits, or a round's results show, either of which closing the quiz would lose.
  var isUnderWay: Bool {
    quizState == .inProgress || shouldShowResults
  }

  private(set) var roundCount = 0
  private var roundFirstResultIndex = 0

  /// The last answer of this round, whose mark the next question shows. A round of Ten More
  /// starts with none.
  var lastRoundResult: QuizResult? {
    quizResults.count > roundFirstResultIndex ? quizResults.last : nil
  }

  var isAwaitingSecondAttempt: Bool {
    firstAttempt != nil
  }

  /// The request for one more try: the diagnosis's line, or "Almost!" for a slip.
  var secondAttemptPrompt: String {
    if let firstAttemptRecognition {
      return firstAttemptRecognition.line + " " + L.QuizView.tryOnceMore
    }
    guard let firstAttemptDiagnosis else {
      return L.QuizView.almost
    }
    return firstAttemptDiagnosis.line + " " + L.QuizView.tryOnceMore
  }

  private var timer: Timer?
  private let gameCenter: GameCenter
  private var generator: QuizRandomNumberGenerator
  private var liveActivity: LiveActivity?
  /// The instant the clock counts from, moved later by the time it stood still, so that the clock
  /// measures time rather than timer ticks: a Speed Round's minute runs on while the app is away
  /// (Josh, 2026-11-27, D17), and every quiz's clock does too (Josh, 2026-11-29). The Live
  /// Activity's timer counts from it.
  private var clockStartDate = Date.now
  /// When the clock stopped, for a held answer or a round's results. Nil while it runs.
  private var clockStopDate: Date?
  private var sessionStartDate = Date.now
  private let now: () -> Date
  /// Names this quiz's entry in `QuizAbandonment`, since a quiz in a sheet can run beside the Quiz
  /// tab's.
  private let abandonmentID = UUID().uuidString

  var showsClock: Bool {
    Current.settings.quizClock == .show
  }

  // Elapsed time for the Live Activity, nil while the clock is hidden. Reuses Int.timeString so
  // it matches the in-app formatting past an hour (1:01:05, not 61:05) rather than diverging.
  var elapsedTimeString: String? {
    showsClock ? elapsedTime.timeString : nil
  }

  var currentQuestion: QuizQuestion? {
    questions.indices.contains(currentQuestionIndex) ? questions[currentQuestionIndex] : nil
  }

  /// The session's questions, re-asks not counted.
  var sessionQuestionCount: Int {
    questions.filter { !$0.isReask }.count
  }

  /// Right on the first attempt, re-asks not counted. A right second attempt is counted apart.
  var correctCount: Int {
    quizResults.filter { !$0.isReask && $0.conjugationResult == .totalMatch }.count
  }

  var secondAttemptCount: Int {
    quizResults.filter { !$0.isReask && $0.conjugationResult == .secondAttemptMatch }.count
  }

  var reaskCount: Int {
    quizResults.filter(\.isReask).count
  }

  var reaskCorrectCount: Int {
    quizResults.filter { $0.isReask && $0.conjugationResult != .noMatch }.count
  }

  /// The first round's points without its re-asks, so that every ranked score has the same
  /// ceiling, 100. Ten More's points are the learner's alone.
  var firstRoundScore: Int {
    quizResults.filter { !$0.isReask }.prefix(scope.questionCount).reduce(0) { $0 + $1.points }
  }

  /// Whether the results offer Ten More. Test Me's three questions do not continue, Review or My
  /// Mistakes continues only while the record has an item the session has not asked, and a quiz
  /// over chosen verbs only while they have a cell the session has not asked.
  var canContinue: Bool {
    guard shouldShowResults, quizState == .notStarted, scope.continues, !questions.isEmpty else {
      return false
    }
    if let session = scope.recordSession {
      let asked = askedItemKeys
      return session.items(from: Current.practice, at: now()).contains { $0.isAskable && !asked.contains($0.key) }
    }
    if asksListedVerbs {
      return scope.hasUnaskedCell(at: level, asked: questions)
    }
    return true
  }

  /// Whether the scope's verbs are a list, asked cell by cell, rather than a draw that reads the
  /// verbs itself.
  private var asksListedVerbs: Bool {
    switch scope.kind {
    case .myVerbs, .verbPage, .collection:
      return true
    case .custom, .practiceSet:
      return scope.verbs != nil
    case .allVerbs, .recordSession, .verbEssentials, .modelPractice, .recognition, .sentences, .speedRound, .daily, .challenge:
      return false
    }
  }

  /// The record's items this session has asked, which a Review or My Mistakes round skips.
  private var askedItemKeys: Set<String> {
    Set(questions.map { PracticeItem.exercised(by: $0.tense, of: $0.verb).key })
  }

  private var personNumbers = CyclingDeck(PersonNumber.allCases)
  private var impératifPersonNumbers = CyclingDeck(PersonNumber.impératifPersonNumbers)

  /// A `seed` makes every quiz this instance builds repeatable, for tests, and `now` lets them set
  /// the time a quiz takes.
  init(gameCenter: GameCenter, seed: UInt64? = nil, now: @escaping () -> Date = { Date.now }) {
    self.gameCenter = gameCenter
    self.now = now
    generator = QuizRandomNumberGenerator(seeded: seed.map(SeededRandomNumberGenerator.init(seed:)))
  }

  func start(scope: QuizScope = .allVerbs) {
    self.scope = scope
    resetDecks()
    shuffleDecks()
    resetPublishedProperties()
    questions = drawQuestions()
    guard !questions.isEmpty else {
      return
    }
    roundCount = 1
    sessionStartDate = now()
    clockStartDate = sessionStartDate
    clockStopDate = nil
    quizState = .inProgress
    announcePublishedProperties()
    startLiveActivity()
    recordProgress()
    Current.soundPlayer.play(Sound.randomGun)
    var startParameters = [
      ParameterKey.level: level.rawValue,
      ParameterKey.source: scope.source.rawValue
    ]
    if let collection = scope.namedCollection {
      startParameters[ParameterKey.collection] = collection.analyticsValue
    }
    if let custom = scope.custom {
      startParameters[ParameterKey.customChoice] = custom.choiceParameter
    }
    Current.analytics.signal(name: .quizStart, parameters: startParameters)
    startTimer()
  }

  /// Ten More: another round in the same session, offered by the results. The score, the clock,
  /// and the questions so far carry on, and the new questions are a fresh draw, so that every
  /// round has the default quiz's mix of verbs.
  func continueSession() {
    guard canContinue else {
      return
    }
    let more = drawQuestions()
    guard !more.isEmpty else {
      return
    }
    questions += more
    roundCount += 1
    roundFirstResultIndex = quizResults.count
    shouldShowResults = false
    correction = nil
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    heldChoice = nil
    previousBest = nil
    isNewBest = false
    quizState = .inProgress
    startClock()
    announcePublishedProperties()
    startLiveActivity()
    recordProgress()
    Current.soundPlayer.play(Sound.randomGun)
    startTimer()
  }

  private func startTimer() {
    timer?.invalidate()
    timer = Timer.scheduledTimer(
      withTimeInterval: 1.0,
      repeats: true,
      block: { [weak self] _ in
        // Scheduled from this @MainActor method, so the block fires on the main run loop;
        // assumeIsolated bridges that known main-actor callback back to main-actor isolation
        // to mutate elapsedTime synchronously (no per-tick Task hop, identical timing).
        MainActor.assumeIsolated {
          self?.clockTicked()
        }
      }
    )
  }

  /// Reads the clock, called by the timer each second, and by tests. A Speed Round ends when its
  /// minute is up, which a learner returning from elsewhere finds at the first tick.
  func clockTicked() {
    guard clockStopDate == nil, quizState == .inProgress else {
      return
    }
    let secondsLeftBefore = speedRoundSecondsLeft
    readClock()
    guard scope.isSpeedRound else {
      return
    }
    if secondsLeftBefore > SpeedRound.warningSecondsLeft, (1 ... SpeedRound.warningSecondsLeft).contains(speedRoundSecondsLeft) {
      announceSpeedRoundWarning()
    }
    if speedRoundSecondsLeft == 0 {
      finishSpeedRound()
    }
  }

  private func readClock() {
    let seconds = max(Int(now().timeIntervalSince(clockStartDate)), 0)
    elapsedTime = scope.isSpeedRound ? min(seconds, SpeedRound.duration) : seconds
  }

  /// Stops the clock at the time it reads now, for a held answer or a round's end.
  private func stopClock() {
    guard clockStopDate == nil else {
      return
    }
    readClock()
    clockStopDate = now()
  }

  private func startClock() {
    guard let clockStopDate else {
      return
    }
    clockStartDate += now().timeIntervalSince(clockStopDate)
    self.clockStopDate = nil
  }

  /// The question reached, counted from one, re-asks not counted, which `quizQuit` and
  /// `quizAbandon` send as an index. A re-ask is inserted only after a wrong answer, so a position
  /// that counted re-asks would tell how many answers were wrong, and no signal carries accuracy.
  private var questionReached: Int {
    questions.prefix(min(currentQuestionIndex + 1, questions.count)).filter { !$0.isReask }.count
  }

  private var lastQuestionIndex: Int {
    max(questionReached - 1, 0)
  }

  /// What `quizQuit` and `quizCompletion` both carry.
  private var sessionParameters: [ParameterKey: String] {
    var parameters = [
      ParameterKey.level: level.rawValue,
      ParameterKey.source: scope.source.rawValue
    ]
    if scope.sendsDuration {
      parameters[.duration] = AnalyticsBand.quizDuration(now().timeIntervalSince(sessionStartDate))
    }
    return parameters
  }

  private var signalsThisRound: Bool {
    roundCount == 1 || scope.signalsLaterRounds
  }

  /// `playsSound` is false for a quiz whose sheet went without the learner's Quit.
  func quit(playsSound: Bool = true) {
    if playsSound {
      Current.soundPlayer.play(Sound.randomSadTrombone)
    }
    end()
  }

  /// Leaving the app quits a challenge, which keeps what its first answer began, so that a learner
  /// cannot look an answer up elsewhere and return to it. Any other quiz waits for the learner.
  func appDidEnterBackground() {
    guard quizState == .inProgress, scope.isChallenge else {
      return
    }
    end()
  }

  /// A quit challenge needs nothing more: its result, the questions not yet answered counted wrong,
  /// was kept at its last answer.
  private func end() {
    if signalsThisRound {
      var parameters = sessionParameters
      if scope.sendsQuestionCounts {
        parameters[.lastQuestionIndex] = "\(lastQuestionIndex)"
      }
      Current.analytics.signal(name: .quizQuit, parameters: parameters)
    }
    gameCenter.reportAchievements(in: Current.practice.record)
    teardown()
  }

  // Pure teardown shared by quit() and completeRound(). Completing a round must NOT
  // route through quit(), which would emit a spurious .quizQuit signal and play the
  // sad-trombone quit sound over the completion applause.
  private func teardown() {
    timer?.invalidate()
    stopClock()
    quizState = .notStarted
    correction = nil
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    heldChoice = nil
    speedRoundMiss = nil
    endLiveActivity()
    QuizAbandonment.clear(id: abandonmentID, getterSetter: Current.getterSetter)
  }

  private func recordProgress() {
    guard signalsThisRound else {
      return
    }
    QuizAbandonment.record(
      QuizAbandonment.Entry(level: level.rawValue, source: scope.source.rawValue, lastQuestionIndex: scope.sendsQuestionCounts ? lastQuestionIndex : nil),
      id: abandonmentID,
      getterSetter: Current.getterSetter
    )
  }

  private func startLiveActivity() {
    endLiveActivity()
    guard scope.startsLiveActivity else {
      return
    }
    liveActivity = Current.liveActivities.start(
      attributes: QuizActivityAttributes(level: scope.sessionTitle ?? level.localizedName),
      initialState: liveActivityState(isFinished: false)
    )
  }

  private func updateLiveActivity() {
    guard let liveActivity else {
      return
    }
    Current.liveActivities.update(liveActivity, state: liveActivityState(isFinished: false))
  }

  private func endLiveActivity() {
    guard let liveActivity else {
      return
    }
    Current.liveActivities.end(liveActivity, finalState: liveActivityState(isFinished: true))
    self.liveActivity = nil
  }

  /// The Lock Screen's timer cannot pause, so while the clock stands still the activity shows
  /// the time it stopped at instead.
  private func liveActivityState(isFinished: Bool) -> QuizActivityAttributes.ContentState {
    QuizActivityAttributes.ContentState(
      currentQuestion: isFinished ? min(currentQuestionIndex, questions.count) : min(currentQuestionIndex + 1, questions.count),
      totalQuestions: questions.count,
      score: score,
      startDate: showsClock && !isFinished && clockStopDate == nil ? clockStartDate : nil,
      elapsedTime: elapsedTimeString,
      isFinished: isFinished
    )
  }

  private func resetDecks() {
    personNumbers.reset()
    impératifPersonNumbers.reset()
  }

  private func shuffleDecks() {
    personNumbers.shuffle(using: &generator)
    impératifPersonNumbers.shuffle(using: &generator)
  }

  private func resetPublishedProperties() {
    elapsedTime = 0
    score = 0
    level = scope.level ?? Current.settings.quizLevel
    currentQuestionIndex = 0
    roundCount = 0
    roundFirstResultIndex = 0
    questions = []
    quizResults = []
    correction = nil
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    heldChoice = nil
    speedRoundMiss = nil
    previousBest = nil
    isNewBest = false
    dailyStreakStatus = nil
    challengeResult = nil
    keptChallenge = nil
    challengeWasTakenBefore = false
    shouldShowResults = false
  }

  /// A round's questions, a fixture's in DEBUG, which Ten More repeats.
  private func drawQuestions() -> [QuizQuestion] {
    switch scope.kind {
    case .challenge(let key):
      return DailyChallenge.questions(for: key)
    case .speedRound:
      return QuizDraw.speedRoundQuestions(
        for: SpeedRound.items(from: Current.practice),
        slots: level.slots,
        band: level.band,
        count: SpeedRound.batchSize,
        after: questions.last.map { PracticeItem.exercised(by: $0.tense, of: $0.verb) },
        using: &generator
      )
    case .modelPractice(let session, _):
      return QuizDraw.modelPracticeQuestions(for: session, record: Current.practice.record, asked: questions, using: &generator)
    case .verbEssentials:
      #if DEBUG
      if Self.fixtureName == "essentials" {
        return generateVerbEssentialsFixture()
      }
      #endif
      return QuizDraw.verbEssentialsSteps(
        verbs: scope.verbs ?? QuizDraw.verbs(in: scope.band(at: level)),
        count: QuizScope.verbEssentialsVerbCount,
        asked: Set(questions.map(\.verb.id)),
        using: &generator
      )
      .flatMap { $0 }
    case .recognition:
      return recognitionQuestions()
    case .sentences:
      return sentenceQuestions()
    case .recordSession(let session):
      return QuizDraw.sessionQuestions(
        for: session.items(from: Current.practice, at: now()),
        band: scope.band(at: level),
        excluded: askedItemKeys,
        limit: scope.questionCount,
        cell: Current.practice.cell(of:),
        using: &generator
      )
    case .allVerbs, .daily:
      #if DEBUG
      if let fixture = fixtureQuestions() {
        return fixture
      }
      #endif
      return mixedQuestions()
    case .myVerbs, .verbPage, .collection:
      return listedQuestions()
    case .custom, .practiceSet:
      return asksListedVerbs ? listedQuestions() : mixedQuestions()
    }
  }

  /// A list's questions, none a cell the session has asked.
  private func listedQuestions() -> [QuizQuestion] {
    scope.questions(level: level, asked: questions, using: &generator)
  }

  /// The default quiz's draw: the level's or the chosen tenses over a band, due items where the
  /// scope mixes them into the round, and a choice question where the scope asks one. A daily
  /// session asks its due items first and draws the rest. Ten More draws a full round and puts its
  /// due items in the places of questions of the same standing, so that the mix holds.
  private func mixedQuestions() -> [QuizQuestion] {
    let slots = scope.slots(at: level)
    let band = scope.band(at: level)
    let choices = scope.mixesChoiceQuestions ? ChoiceQuestions.askable(at: level) : []
    let count = scope.questionCount - (choices.isEmpty ? 0 : 1)
    let dueItems = scope.mixesDueItems(isFirstRound: questions.isEmpty) ? Current.practice.dueItems(at: now()) : []
    var round: [QuizQuestion]
    if scope.isDaily {
      let due = QuizDraw.dueQuestions(for: dueItems, level: level, limit: scope.dueItemLimit, using: &generator)
      let drawn = QuizDraw.questions(slots: slots, band: band, count: count - due.count, asked: Set((questions + due).map(\.verb.id)), using: &generator)
        .map(question(of:))
      round = QuizDraw.mixing(due, into: drawn, using: &generator)
    } else {
      let drawn = QuizDraw.questions(slots: slots, band: band, count: count, asked: Set(questions.map(\.verb.id)), using: &generator)
        .map(question(of:))
      round = dueItems.isEmpty ? drawn : QuizDraw.placing(dueItems, level: level, into: drawn, using: &generator)
    }
    // Drawn after the typed questions, so that they come from the generator as a round without a
    // choice would draw them.
    let choice = QuizDraw.choice(from: choices, excluded: Set(questions.compactMap(\.choice?.question.id)), using: &generator)
      .flatMap(QuizQuestion.init(choice:))
    if let choice {
      round.insert(choice, at: QuizDraw.choicePosition(in: round.count, using: &generator))
    }
    return round
  }

  /// The default quiz's draw from the level's tenses and band, with no due items, so that the
  /// prompts are the conjugations the learner is asked to produce at the level.
  private func recognitionQuestions() -> [QuizQuestion] {
    #if DEBUG
    if Self.fixtureName == "recognition" {
      return generateRecognitionFixture()
    }
    #endif
    let slots = scope.slots(at: level)
    return QuizDraw.questions(slots: slots, band: scope.band(at: level), count: scope.questionCount, asked: Set(questions.map(\.verb.id)), using: &generator)
      .map(question(of:))
      .map { QuizQuestion.recognizing($0, slots: slots) }
  }

  private func sentenceQuestions() -> [QuizQuestion] {
    #if DEBUG
    if Self.fixtureName == "sentences" {
      return generateSentencesFixture()
    }
    #endif
    return QuizDraw.sentences(
      from: GapSentences.askable(at: level),
      count: scope.questionCount,
      excluded: Set(questions.compactMap(\.sentence?.id)),
      using: &generator
    )
    .compactMap(QuizQuestion.init(sentence:))
  }

  #if DEBUG
  /// The fixture that `-CONJUGUER_QUIZ_FIXTURE <name>` names at launch. It is read through the
  /// world's defaults, so that the unit tests, whose defaults are a fake, never draw a fixture
  /// that a session left in the simulator's.
  static var fixtureName: String? {
    Current.getterSetter.get(key: fixtureKey)
  }

  static let fixtureKey = "CONJUGUER_QUIZ_FIXTURE"

  private func fixtureQuestions() -> [QuizQuestion]? {
    // Screenshot driver hook: when launched with `-CONJUGUER_QUIZ_FIXTURE screenshot`,
    // build a deterministic 30-question quiz and export the correct answers so the
    // screenshot driver can type them. See docs/screenshot_playbook.md.
    switch Self.fixtureName {
    case "screenshot":
      let fixture = generateScreenshotFixture()
      exportFixtureAnswers(fixture)
      return fixture
    case "grading":
      return generateGradingFixture()
    case "frames":
      return generateFramesFixture()
    case "corrections":
      return generateCorrectionsFixture()
    case "slips":
      return generateSlipsFixture()
    case "levels":
      return generateLevelsFixture()
    case "diagnoses":
      return generateDiagnosesFixture()
    case "choices":
      return generateChoicesFixture()
    default:
      return nil
    }
  }
  #endif

  /// The question of `tense` for `verb` in the next person from the deck, or in the next person
  /// after it that the verb's defect group has: falloir is asked only in the third-person
  /// singular. `QuizDraw` never draws a verb without the whole tense, such as faillir in the
  /// impératif.
  private func question(verb: Verb, tense: (PersonNumber) -> Tense) -> QuizQuestion {
    let drawn = tense(.secondSingular).isImpératif ? impératifPersonNumber : personNumber
    return question(verb: verb, tense: tense, drawn: drawn)
  }

  private func question(verb: Verb, tense: (PersonNumber) -> Tense, drawn: PersonNumber) -> QuizQuestion {
    let persons = tense(.secondSingular).isImpératif ? PersonNumber.impératifPersonNumbers : PersonNumber.allCases
    let start = persons.firstIndex(of: drawn) ?? 0
    let rotated = persons[start...] + persons[..<start]
    let personNumber = rotated.first { verb.canBeQuizzed(tense($0)) } ?? drawn
    return QuizQuestion(verb: verb, tense: tense(personNumber))
  }

  private func question(of drawn: QuizDrawnQuestion) -> QuizQuestion {
    guard let constructor = drawn.slot.constructor else {
      return QuizQuestion(verb: drawn.verb, tense: drawn.slot.cells.first ?? .participePassé)
    }
    return question(verb: drawn.verb, tense: constructor)
  }

  #if DEBUG
  // A fixed, locale-independent ten-question plan for App Store screenshots. The
  // verbs are all common enough to exist in every build of verbs.xml, and the
  // tenses are picked to look representative (présent, passé composé, imparfait,
  // futur, conditionnel, impératif). See docs/screenshot_playbook.md.
  private func generateScreenshotFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("parler", .indicatifPrésent(.firstSingular)),
      ("avoir", .indicatifPrésent(.thirdSingular)),
      ("être", .indicatifPrésent(.firstSingular)),
      ("aller", .futurSimple(.thirdSingular)),
      ("finir", .indicatifPrésent(.secondSingular)),
      ("faire", .passéComposé(.firstSingular)),
      ("prendre", .passéComposé(.thirdSingular)),
      ("venir", .passéComposé(.thirdSingular)),
      ("voir", .indicatifPrésent(.thirdSingular)),
      ("manger", .imparfait(.firstPlural))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // Seventeen questions whose right answers the grading accepts only since it reads pronouns and
  // standard variants, unshuffled. The answers to type are in
  // docs/feature_architecture.md § Grading and Scoring.
  private func generateGradingFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("connaître", .indicatifPrésent(.thirdSingular)),
      ("parler", .indicatifPrésent(.firstSingular)),
      ("parler", .passéComposé(.firstSingular)),
      ("aller", .passéComposé(.firstPlural)),
      ("étiqueter", .indicatifPrésent(.firstSingular)),
      ("céder", .futurSimple(.firstSingular)),
      ("souvenir", .indicatifPrésent(.firstSingular)),
      ("souvenir", .impératif(.secondSingular)),
      ("être", .indicatifPrésent(.secondPlural)),
      ("plaire", .indicatifPrésent(.thirdSingular)),
      ("passer", .passéComposé(.firstSingular)),
      ("parler", .subjonctifPrésent(.thirdSingular)),
      ("aller", .passéComposé(.secondPlural)),
      ("manœuvrer", .indicatifPrésent(.firstSingular)),
      ("monter", .passéComposé(.firstSingular)),
      ("aller", .participePassé),
      ("complaire", .passéComposé(.thirdPlural))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // One question for each kind of answer frame, unshuffled. The frames are
  // listed in docs/feature_architecture.md § Quiz.
  private func generateFramesFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("parler", .indicatifPrésent(.firstSingular)),
      ("aimer", .indicatifPrésent(.firstSingular)),
      ("haïr France", .indicatifPrésent(.firstSingular)),
      ("parler", .indicatifPrésent(.thirdSingular)),
      ("parler", .futurSimple(.thirdPlural)),
      ("parler", .passéComposé(.firstSingular)),
      ("aller", .passéComposé(.firstPlural)),
      ("souvenir", .indicatifPrésent(.firstSingular)),
      ("absenter", .indicatifPrésent(.firstSingular)),
      ("souvenir", .passéComposé(.secondSingular)),
      ("souvenir", .impératif(.secondSingular)),
      ("finir", .impératif(.firstPlural)),
      ("aller", .impératifPassé(.secondPlural)),
      ("parler", .participePrésent),
      ("venir", .participePassé)
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // Eight questions, unshuffled, each with a wrong answer to type that shows a kind of marking.
  // The answers are listed in docs/feature_architecture.md § Quiz.
  private func generateCorrectionsFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("parler", .passéComposé(.firstSingular)),
      ("être", .indicatifPrésent(.secondPlural)),
      ("finir", .indicatifPrésent(.firstPlural)),
      ("aller", .futurSimple(.firstSingular)),
      ("venir", .passéComposé(.thirdSingular)),
      ("prendre", .indicatifPrésent(.thirdPlural)),
      ("souvenir", .indicatifPrésent(.firstSingular)),
      ("écrire", .imparfait(.secondSingular))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // Twenty-one questions, unshuffled, each with an answer to type. The answers, and which of
  // them earn one more try, are listed in docs/feature_architecture.md § Quiz.
  private func generateSlipsFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("être", .indicatifPrésent(.secondPlural)),
      ("acheter", .indicatifPrésent(.firstSingular)),
      ("finir", .futurSimple(.firstPlural)),
      ("placer", .passéSimple(.thirdSingular)),
      ("parler", .passéComposé(.firstSingular)),
      ("aller", .passéComposé(.firstSingular)),
      ("prendre", .indicatifPrésent(.thirdPlural)),
      ("parler", .participePassé),
      ("prendre", .subjonctifImparfait(.thirdSingular)),
      ("avoir", .subjonctifImparfait(.thirdSingular)),
      ("venir", .indicatifPrésent(.thirdSingular)),
      ("vouloir", .indicatifPrésent(.firstSingular)),
      ("prendre", .passéComposé(.thirdSingular)),
      ("finir", .passéComposé(.firstSingular)),
      ("connaître", .indicatifPrésent(.secondSingular)),
      ("dissoudre", .indicatifPrésent(.firstSingular)),
      ("faire", .passéSimple(.firstPlural)),
      ("connaître", .futurSimple(.thirdPlural)),
      ("parler", .subjonctifPrésent(.firstSingular)),
      ("aller", .impératif(.secondSingular)),
      ("léguer", .futurSimple(.firstSingular))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // One question in each tense that only Advanced asks, unshuffled. The answers are listed in
  // docs/feature_architecture.md § Quiz.
  private func generateLevelsFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("finir", .futurAntérieur(.firstPlural)),
      ("venir", .subjonctifPassé(.secondSingular)),
      ("prendre", .passéSimple(.thirdPlural)),
      ("être", .subjonctifImparfait(.thirdSingular)),
      ("partir", .subjonctifPlusQueParfait(.firstSingular)),
      ("voir", .passéAntérieur(.thirdSingular)),
      ("parler", .passéSurcomposé(.firstSingular)),
      ("rentrer", .impératifPassé(.secondPlural))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense)
    }
  }

  // One question for each class of diagnosis, unshuffled, each with a wrong answer to type. The
  // answers are listed in docs/feature_architecture.md § Quiz.
  private func generateDiagnosesFixture() -> [QuizQuestion] {
    let plan: [(key: String, tense: Tense)] = [
      ("aller", .passéComposé(.firstSingular)),
      ("parler", .passéComposé(.firstSingular)),
      ("venir", .passéComposé(.thirdSingular)),
      ("souvenir", .passéComposé(.firstSingular)),
      ("entrer", .passéComposé(.thirdSingular)),
      ("partir", .passéComposé(.firstPlural)),
      ("sortir exit", .indicatifPrésent(.thirdPlural)),
      ("manger", .indicatifPrésent(.firstPlural)),
      ("appeler", .indicatifPrésent(.firstSingular)),
      ("venir", .futurSimple(.firstSingular)),
      ("faire", .indicatifPrésent(.secondPlural)),
      ("finir", .indicatifPrésent(.secondPlural)),
      ("venir", .passéSimple(.thirdSingular)),
      ("prendre", .participePassé),
      ("finir", .indicatifPrésent(.thirdPlural)),
      ("aimer", .indicatifPrésent(.firstSingular)),
      ("parler", .indicatifPrésent(.firstSingular)),
      ("haïr France", .indicatifPrésent(.firstSingular)),
      ("souvenir", .indicatifPrésent(.firstSingular)),
      ("complaire", .passéComposé(.thirdPlural))
    ]
    return plan.map { spec in
      QuizQuestion(verb: Verb.verbForInfinitif(spec.key), tense: spec.tense)
    }
  }

  // Five verbs for Verb Essentials, used only when it is started: venir (être, an irregular
  // futur), se souvenir (pronominal), faire (an irregular futur), prendre, and aller (être, and a
  // futur on another stem). The wrong answers worth typing are listed in
  // docs/feature_architecture.md § Verb Essentials.
  private func generateVerbEssentialsFixture() -> [QuizQuestion] {
    ["venir", "souvenir", "faire", "prendre", "aller"].flatMap { infinitif in
      QuizDraw.verbEssentialsStep(verb: Verb.verbForInfinitif(infinitif))
    }
  }

  // Ten prompts for Name the Conjugation, used only once it is started, each offered every tense
  // of Advanced, most with more than one right answer: fûmes (être alone), suis (être's je, or
  // suivre's je, tu, and impératif), vis (vivre's or voir's), parle (five cells of parler), fait
  // (the participe passé or the présent), est allée or est allé (the setting's gender), me
  // souviens, souviens-toi, finissons (the présent or the impératif), and avions pris. The answers
  // worth trying are listed in docs/feature_architecture.md § Name the Conjugation.
  private func generateRecognitionFixture() -> [QuizQuestion] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("être", .passéSimple(.firstPlural)),
      ("suivre", .indicatifPrésent(.firstSingular)),
      ("vivre", .indicatifPrésent(.firstSingular)),
      ("parler", .subjonctifPrésent(.thirdSingular)),
      ("faire", .participePassé),
      ("aller", .passéComposé(.thirdSingular)),
      ("souvenir", .indicatifPrésent(.firstSingular)),
      ("souvenir", .impératif(.secondSingular)),
      ("finir", .indicatifPrésent(.firstPlural)),
      ("prendre", .plusQueParfait(.firstPlural))
    ]
    return plan.map { spec in
      QuizQuestion.recognizing(QuizQuestion(verb: Verb.verbForInfinitif(spec.infinitif), tense: spec.tense), slots: QuizLevel.advanced.slots)
    }
  }

  // Phrases à trous, used only once it is started: one sentence for each kind of frame. The
  // answers worth typing are listed in docs/feature_architecture.md § Phrases à trous.
  private func generateSentencesFixture() -> [QuizQuestion] {
    let ids = Self.sentencesFixtureIDs
    let sentences = GapSentences.all.filter { ids.contains($0.id) }
    return ids.compactMap { id in
      sentences.first { $0.id == id }.flatMap(QuizQuestion.init(sentence:))
    }
  }

  // A default round of ten choice questions, each of a different reason, used only once the
  // default quiz starts, at whatever level is set, the right sentence first and second by turns.
  // The items are listed in docs/feature_architecture.md § Choice Questions.
  private func generateChoicesFixture() -> [QuizQuestion] {
    let items = ChoiceQuestions.all
    return Self.choicesFixtureIDs.enumerated().compactMap { index, id in
      items.first { $0.id == id }.flatMap { QuizQuestion(choice: ChoicePrompt(question: $0, rightIndex: index % 2)) }
    }
  }

  static let choicesFixtureIDs = [
    "avoir.imparfait.2",
    "voir.passéComposé.1",
    "travailler.imparfait.1",
    "vouloir.conditionnelPrésent.1",
    "aller.futurSimple.1",
    "faire.subjonctifPrésent.1",
    "venir.futurSimple.2",
    "savoir.plusQueParfait.1",
    "naître.passéSimple.1",
    "tomber.passéComposé.1"
  ]

  static let sentencesFixtureIDs = [
    "venir.impératif.1",
    "aller.passéComposé.1",
    "avoir.passéComposé.1",
    "aller.subjonctifPrésent.1",
    "prendre.participePrésent.1",
    "écouter.impératif.1",
    "falloir.passéComposé.1",
    "faire.passéSimple.1",
    "venir.passéComposé.1",
    "rester.passéComposé.1"
  ]

  // Write the correct answers for the fixture to Documents/screenshot_fixture_answers.json
  // so the driver can read and type them. The exported answer is the first of any
  // slash-separated alternates, which the quiz scores as a total match.
  //
  // Lowercased on the way out. Conjugator's mixed case is correct output, not a defect —
  // uppercase marks irregular characters for red highlighting (see ConjugationText.swift) —
  // but the answer field in a screenshot depicts what a *user* typed, and no human types
  // "SUIS". Scoring is unaffected: ConjugationResult.grade lowercases both sides, and the
  // app grades against its own in-memory value, never this file. Lowercasing must happen
  // here rather than in the driver, because shell `tr '[:upper:]' '[:lower:]'` works on
  // bytes and silently skips every accented capital.
  private func exportFixtureAnswers(_ questions: [QuizQuestion]) {
    let payload = questions.map { question -> [String: String] in
      let conjugated = Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: question.tense, extraLetters: nil) ?? ""
      let answer = conjugated.components(separatedBy: Tense.alternateConjugationSeparator).first ?? conjugated
      return [
        "infinitif": question.verb.infinitif,
        "tense": "\(question.tense)",
        "answer": answer.lowercased()
      ]
    }
    guard
      let data = try? JSONSerialization.data(withJSONObject: payload, options: .prettyPrinted),
      let docs = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask).first
    else {
      return
    }
    try? data.write(to: docs.appendingPathComponent("screenshot_fixture_answers.json"))
  }
  #endif

  private var personNumber: PersonNumber {
    personNumbers.next()
  }

  private var impératifPersonNumber: PersonNumber {
    impératifPersonNumbers.next()
  }

  /// Grades a typed answer. An answer with nothing in it, as a hardware keyboard's repeated Return
  /// sends, is no answer and changes nothing.
  func process(proposedAnswer: String) {
    if scope.isSpeedRound {
      // An answer typed in the moment between a return to the app and the timer's next tick
      // finds the minute over.
      clockTicked()
    }
    guard
      quizState == .inProgress,
      !isHeld,
      currentQuestionIndex < questions.count,
      questions[currentQuestionIndex].choice == nil,
      !AnswerSpelling.normalized(proposedAnswer).isEmpty
    else {
      return
    }
    let question = questions[currentQuestionIndex]
    let verb = question.verb
    let tense = question.tense
    let pronounGender = question.pronounGender
    let correctAnswers: String
    if let answers = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: pronounGender) {
      correctAnswers = answers
    } else {
      // Unreachable with today's data; degrade to an empty correct answer (scored as
      // incorrect) so the quiz still advances instead of crashing mid-run.
      assertionFailure("Conjugation failed.")
      correctAnswers = ""
    }
    let grade = ConjugationResult.grade(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense)
    let isSecondAttempt = firstAttempt != nil
    let diagnosis = grade.result == .noMatch && !scope.isSpeedRound
      ? AnswerDiagnosis.diagnose(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense, pronounGender: pronounGender)
      : nil
    // A diagnosis is checked before a slip, since it says more: suis allé for suis allée is one
    // letter off, and the agreement is what to fix.
    if grade.result == .noMatch, !isSecondAttempt, !scope.isSpeedRound,
      diagnosis != nil || AnswerSlip.isSlip(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense) {
      firstAttempt = proposedAnswer
      firstAttemptDiagnosis = diagnosis
      Current.soundPlayer.play(.chirp)
      announceSecondAttempt()
      return
    }

    let conjugationResult: ConjugationResult = grade.result == .totalMatch && isSecondAttempt ? .secondAttemptMatch : grade.result
    if conjugationResult == .noMatch || currentQuestionIndex != questions.count - 1 {
      Current.soundPlayer.play(conjugationResult.sound)
    }
    let result = QuizResult(
      infinitif: verb.infinitifWithPossibleExtraLetters,
      tense: tense,
      conjugationResult: conjugationResult,
      correctAnswer: correctAnswers,
      actualAnswer: proposedAnswer,
      shownSpelling: grade.shownSpelling,
      firstAttempt: firstAttempt,
      isReask: question.isReask,
      pronounGender: pronounGender,
      sentence: question.sentence?.completed,
      verbKey: verb.dictionaryKey
    )
    if scope.isSpeedRound {
      finishSpeedRoundAnswer(result)
      return
    }
    Current.practice.recordAnswer(
      verb: verb,
      tense: tense,
      answer: Self.practiceAnswer(conjugationResult, isReask: question.isReask, afterDiagnosis: firstAttemptDiagnosis != nil),
      at: now()
    )
    finish(result) { willBeReasked in
      QuizCorrection(
        difference: AnswerDifference.nearest(
          answer: proposedAnswer,
          correctAnswers: correctAnswers,
          verb: verb,
          tense: tense
        ),
        diagnosis: diagnosis,
        willBeReasked: willBeReasked
      )
    }
  }

  /// What a typed answer's final result tells the practice record. A repaired diagnosis counts
  /// against the item even on a re-ask, since its line gave the error away.
  static func practiceAnswer(_ result: ConjugationResult, isReask: Bool, afterDiagnosis: Bool) -> PracticeRecord.Answer {
    guard result != .noMatch else {
      return .wrong
    }
    if result == .secondAttemptMatch, afterDiagnosis {
      return .repairedDiagnosis
    }
    if isReask {
      return .rightReask
    }
    return result == .secondAttemptMatch ? .repairedSlip : .right
  }

  /// A Name the Conjugation answer. An answer with any part right earns one more try at half
  /// points, its line saying which parts to check; otherwise it goes to the correction, which
  /// lists every right answer. Recognizing fûmes is not evidence of producing it, so the answer
  /// moves nothing in the practice record.
  func submitRecognition(_ answer: RecognitionAnswer) {
    guard
      quizState == .inProgress,
      !isHeld,
      currentQuestionIndex < questions.count,
      let recognition = questions[currentQuestionIndex].recognition
    else {
      return
    }
    let question = questions[currentQuestionIndex]
    let grade = recognition.grade(answer)
    let isSecondAttempt = firstAttempt != nil
    if grade.earnsSecondAttempt, !isSecondAttempt {
      firstAttempt = answer.summary
      firstAttemptRecognition = grade
      Current.soundPlayer.play(.chirp)
      announceSecondAttempt()
      return
    }

    let conjugationResult: ConjugationResult = grade.isCorrect ? (isSecondAttempt ? .secondAttemptMatch : .totalMatch) : .noMatch
    if conjugationResult == .noMatch || currentQuestionIndex != questions.count - 1 {
      Current.soundPlayer.play(conjugationResult.sound)
    }
    let result = QuizResult(
      infinitif: question.verb.infinitifWithPossibleExtraLetters,
      tense: question.tense,
      conjugationResult: conjugationResult,
      correctAnswer: recognition.answerLines.joined(separator: "\n"),
      actualAnswer: answer.summary,
      shownSpelling: grade.isCorrect ? recognition.preferredSpelling(of: answer.infinitif) : nil,
      firstAttempt: firstAttempt,
      isReask: question.isReask,
      pronounGender: question.verb.pronounGender,
      recognitionPrompt: recognition.prompt,
      verbKey: question.verb.dictionaryKey
    )
    finish(result) { willBeReasked in
      QuizCorrection(
        difference: AnswerDifference.between(
          given: AnswerSpelling.normalized(answer.infinitif),
          expected: recognition.nearestInfinitive(to: answer.infinitif)
        ),
        willBeReasked: willBeReasked,
        recognitionAnswer: answer,
        recognitionGrade: grade
      )
    }
  }

  /// A choice question's answer, which holds the card with its reason, right or wrong. A choice of
  /// two gets no second attempt and no re-ask, since the learner would then know the answer, and
  /// choosing a sentence is not evidence of producing its conjugation, so the practice record is
  /// untouched.
  func submitChoice(_ index: Int) {
    guard
      quizState == .inProgress,
      !isHeld,
      currentQuestionIndex < questions.count,
      let choice = questions[currentQuestionIndex].choice,
      choice.options.indices.contains(index)
    else {
      return
    }
    let question = questions[currentQuestionIndex]
    let right = choice.question.rightSentence
    let conjugationResult: ConjugationResult = index == choice.rightIndex ? .totalMatch : .noMatch
    if conjugationResult == .noMatch || currentQuestionIndex != questions.count - 1 {
      Current.soundPlayer.play(conjugationResult.sound)
    }
    let result = QuizResult(
      infinitif: question.verb.infinitifWithPossibleExtraLetters,
      tense: question.tense,
      conjugationResult: conjugationResult,
      correctAnswer: right.answer,
      actualAnswer: choice.options[index].answer,
      pronounGender: right.pronounGender ?? question.verb.pronounGender,
      sentence: right.completed,
      verbKey: question.verb.dictionaryKey
    )
    score += result.points
    quizResults.append(result)
    heldChoice = index
    holdClock()
  }

  /// A held answer stops the clock while its correction or reason is read.
  private func holdClock() {
    stopClock()
    updateLiveActivity()
  }

  private func finish(_ result: QuizResult, correction makeCorrection: (_ willBeReasked: Bool) -> QuizCorrection) {
    let question = questions[currentQuestionIndex]
    score += result.points
    quizResults.append(result)
    keepChallengeProgress()
    firstAttempt = nil
    firstAttemptDiagnosis = nil
    firstAttemptRecognition = nil
    guard result.conjugationResult == .noMatch else {
      advance()
      return
    }
    // A re-ask is not asked a third time, whatever its answer, so that one stubborn question
    // cannot fill a round. A challenge asks none, so that its results are the five questions its
    // shared text reports.
    let willBeReasked = !question.isReask && !scope.isChallenge && Self.isReasked(missAt: currentQuestionIndex, in: questions)
    if willBeReasked {
      let placement = Self.reaskPlacement(of: currentQuestionIndex, in: questions)
      questions.insert(question.reasked(stepID: placement.stepID), at: placement.position)
    }
    correction = makeCorrection(willBeReasked)
    holdClock()
  }

  func continueAfterCorrection() {
    guard isHeld else {
      return
    }
    correction = nil
    heldChoice = nil
    startClock()
    advance()
  }

  /// A Speed Round's answer never holds the round: no second attempt, no correction, no re-ask,
  /// and nothing recorded. A miss's right answer rides on the next question.
  private func finishSpeedRoundAnswer(_ result: QuizResult) {
    score += result.points
    quizResults.append(result)
    speedRoundMiss = result.conjugationResult == .noMatch ? SpeedRoundMiss(question: questions[currentQuestionIndex], correctAnswers: result.correctAnswer) : nil
    advance()
  }

  /// Time is up. The question on screen, unanswered, and the rest of the batch are dropped, so that
  /// the results list what was answered, and the right answers are measured against the best.
  private func finishSpeedRound() {
    questions = Array(questions.prefix(currentQuestionIndex))
    speedRoundMiss = nil
    previousBest = Current.practice.speedRoundBest
    isNewBest = Current.practice.recordSpeedRound(correctCount)
    announceSpeedRoundEnd()
    completeRound()
  }

  /// Where a question missed at `index` returns: after `reaskGap` others, or at the round's end,
  /// before the results, when fewer remain.
  static func reaskPosition(after index: Int, in count: Int) -> Int {
    min(index + 1 + reaskGap, count)
  }

  /// How many of the round's questions must follow a miss for it to be asked again in the round.
  static let reaskMinimumFollowing = 2

  /// A question shown alone and missed in the round's last two waits for the record, which makes
  /// it due, since its re-ask would follow its correction at once or after one question (Josh,
  /// 2026-11-27, D16). A Verb Essentials blank returns in a step of its own wherever it falls.
  static func isReasked(missAt index: Int, in questions: [QuizQuestion]) -> Bool {
    guard questions[index].stepID == nil else {
      return true
    }
    return questions.dropFirst(index + 1).count { !$0.isReask } >= reaskMinimumFollowing
  }

  private func advance() {
    currentQuestionIndex += 1
    if scope.isSpeedRound, currentQuestionIndex >= questions.count - 1 {
      questions += drawQuestions()
    }

    if currentQuestionIndex == questions.count {
      if scope.isSpeedRound {
        finishSpeedRound()
      } else {
        completeRound()
      }
    } else {
      announcePublishedProperties()
      updateLiveActivity()
      recordProgress()
    }
  }

  /// Each round ends in its results and a `quizCompletion`, whose question count shows how far
  /// Ten More carried the session, a Review or My Mistakes session's first round alone excepted.
  /// Only the first round ranks.
  private func completeRound() {
    announceScore()
    if roundCount == 1, scope.isRanked {
      let best = Current.settings.bestScore(at: level)
      previousBest = best > 0 ? best : nil
      isNewBest = Current.settings.recordScore(firstRoundScore, at: level)
      ChangeLevelTip.quizCompleted.sendDonation()
      gameCenter.reportScore(firstRoundScore, level: level)
      announceRankedBest()
    }
    gameCenter.reportAchievements(in: Current.practice.record)
    shouldShowResults = true
    Current.soundPlayer.play(Sound.randomApplause)
    var parameters = sessionParameters
    if scope.sendsQuestionCounts {
      parameters[.questionCount] = "\(sessionQuestionCount)"
    }
    if scope.isDaily {
      // The day it began, so that a session begun before midnight counts for the day practiced.
      let status = Current.practice.recordDailySession(at: sessionStartDate)
      dailyStreakStatus = status
      parameters[.streak] = AnalyticsBand.streak(status.length)
      Current.rescheduleReminders(now: now())
      announceDailyStreak()
    }
    if let challenge = scope.challenge {
      challengeResult = keptChallenge ?? Current.practice.recordChallenge(DailyChallengeResult(key: challenge, results: quizResults), now: now())
      announceChallengeResult()
    }
    if signalsThisRound {
      Current.analytics.signal(name: .quizCompletion, parameters: parameters)
    }
    Current.practice.recordResult(LastQuizResult(quiz: self, date: now()))
    teardown()
  }

  /// A challenge is taken from its first answer: each answer keeps its result so far, with the
  /// questions not yet answered counted wrong, so that a quit, a departure from the app, or a crash
  /// leaves it taken.
  private func keepChallengeProgress() {
    guard let challenge = scope.challenge, !challengeWasTakenBefore else {
      return
    }
    // Decided by what was kept before the first answer, not by comparing results, since this
    // quiz's first result can equal the one kept.
    if keptChallenge == nil, let taken = Current.practice.challengeResult(for: challenge) {
      challengeWasTakenBefore = true
      keptChallenge = taken
      return
    }
    keptChallenge = Current.practice.recordChallenge(DailyChallengeResult(key: challenge, results: quizResults), replacing: keptChallenge, now: now())
  }

  private var currentLocaleString: String {
    let currentRegion = Locale.current.region?.identifier ?? "none"
    let currentLanguage = Locale.current.language.languageCode?.identifier ?? "none"
    return currentLanguage == "fr" ? Utterer.frenchLocaleString : currentLanguage + "-" + currentRegion
  }

  /// The score and the right answers, spoken before the best, the streak, or the challenge's line,
  /// which would mean little without them. A Speed Round's time-up line says its right answers.
  private func announceScore() {
    guard UIAccessibility.isVoiceOverRunning, !scope.isSpeedRound else {
      return
    }
    Utterer.utter(Self.spokenScore(score: score, correctCount: correctCount, questionCount: sessionQuestionCount), localeString: currentLocaleString)
  }

  static func spokenScore(score: Int, correctCount: Int, questionCount: Int) -> String {
    [L.QuizView.score(score), L.ResultsView.correct(correctCount, of: questionCount)].joined(separator: ", ")
  }

  private func announceDailyStreak() {
    guard UIAccessibility.isVoiceOverRunning, let line = dailyStreakStatus?.resultsLine else {
      return
    }
    Utterer.utter(line, localeString: currentLocaleString)
  }

  private func announceChallengeResult() {
    guard UIAccessibility.isVoiceOverRunning, let challengeResult else {
      return
    }
    Utterer.utter(challengeResult.spokenSummary, localeString: currentLocaleString)
  }

  private func announceRankedBest() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    if isNewBest {
      Utterer.utter(L.ResultsView.newBest, localeString: currentLocaleString)
    } else if let previousBest {
      Utterer.utter(L.ResultsView.best(previousBest), localeString: currentLocaleString)
    }
  }

  private func announceSpeedRoundWarning() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    Utterer.utter(L.SpeedRound.announceWarning, localeString: currentLocaleString)
  }

  private func announceSpeedRoundEnd() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    var announcement = L.SpeedRound.announceTimeUp(correctCount)
    if isNewBest {
      announcement += " " + L.SpeedRound.newBest
    } else if let previousBest {
      announcement += " " + L.SpeedRound.best(previousBest)
    }
    Utterer.utter(announcement, localeString: currentLocaleString)
  }

  // The first attempt stays in the field for the learner to edit, and VoiceOver's focus with it.
  private func announceSecondAttempt() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    Utterer.utter(secondAttemptPrompt, localeString: currentLocaleString)
  }

  private func announcePublishedProperties() {
    if UIAccessibility.isVoiceOverRunning {
      let announcementDelay = 1.0
      Task { @MainActor in
        try? await Task.sleep(for: .seconds(announcementDelay))
        let currentLocaleString = self.currentLocaleString
        guard let question = currentQuestion else {
          return
        }
        if let miss = speedRoundMiss {
          Utterer.utter(L.SpeedRound.missedWithColon, localeString: currentLocaleString)
          Utterer.utter(miss.answer.lowercased(), localeString: Utterer.frenchLocaleString)
        }
        if let shownSpelling = lastRoundResult?.shownSpelling {
          Utterer.utter(L.QuizView.alsoSpelledWithColon, localeString: currentLocaleString)
          Utterer.utter(shownSpelling.lowercased(), localeString: Utterer.frenchLocaleString)
        }
        // A step's later blanks name only their tense, since the verb is already on screen.
        guard isFirstQuestionOfStep else {
          Utterer.utter(L.QuizView.tenseWithColon, localeString: currentLocaleString)
          Utterer.utter(question.tense.titleCaseName, localeString: Utterer.frenchLocaleString)
          return
        }
        if question.isReask {
          Utterer.utter(L.QuizView.askedAgain, localeString: currentLocaleString)
        }
        // A recognition question speaks its prompt alone, since the verb and the cell are what it
        // asks for.
        if let recognition = question.recognition {
          Utterer.utter(L.Recognition.promptWithColon, localeString: currentLocaleString)
          Utterer.utter(recognition.prompt.lowercased(), localeString: Utterer.frenchLocaleString)
          announceProgress(localeString: currentLocaleString)
          return
        }
        // A choice question speaks its setting and asks which sentence fits. Its two sentences are
        // buttons, each read with its tense.
        if let setting = question.choice?.question.setting {
          Utterer.utter(setting.french, localeString: Utterer.frenchLocaleString)
          Utterer.utter(setting.english, localeString: Utterer.englishLocaleString)
          Utterer.utter(L.Choice.prompt, localeString: currentLocaleString)
          announceProgress(localeString: currentLocaleString)
          return
        }
        Utterer.utter(L.QuizView.verbWithColon, localeString: currentLocaleString)
        Utterer.utter(question.verb.infinitif, localeString: Utterer.frenchLocaleString)
        Utterer.utter(L.QuizView.translationWithColon, localeString: currentLocaleString)
        Utterer.utter(question.verb.translation, localeString: Utterer.englishLocaleString)
        // A sentence speaks itself in place of the pronoun, with the blank where the answer goes,
        // and then its English.
        if let sentence = question.sentence {
          Utterer.utter(L.Sentences.sentenceWithColon, localeString: currentLocaleString)
          Utterer.utter(question.answerFrame.spokenPrompt, localeString: Utterer.frenchLocaleString)
          Utterer.utter(sentence.english, localeString: Utterer.englishLocaleString)
        } else {
          Utterer.utter(L.QuizView.pronounWithColon, localeString: currentLocaleString)
          Utterer.utter(question.tense.pronoun(pronounGender: question.pronounGender), localeString: Utterer.frenchLocaleString)
          if question.tense.isCompound {
            Utterer.utter(question.tense.gender(pronounGender: question.pronounGender), localeString: currentLocaleString)
          }
        }
        Utterer.utter(L.QuizView.tenseWithColon, localeString: currentLocaleString)
        Utterer.utter(question.tense.titleCaseName, localeString: Utterer.frenchLocaleString)
        announceProgress(localeString: currentLocaleString)
      }
    }
  }

  private func announceProgress(localeString: String) {
    if scope.isSpeedRound {
      Utterer.utter(L.SpeedRound.rightAnswers(correctCount), localeString: localeString)
      Utterer.utter(L.SpeedRound.secondsLeft(speedRoundSecondsLeft), localeString: localeString)
      return
    }
    Utterer.utter(L.QuizView.progressWithColon, localeString: localeString)
    Utterer.utter(L.QuizView.progress(currentQuestionIndex + 1, of: questions.count), localeString: localeString)
    Utterer.utter(L.QuizView.score(score), localeString: localeString)
    if showsClock {
      Utterer.utter(L.QuizView.elapsed(seconds: elapsedTime), localeString: localeString)
    }
  }
}

private extension Tense {
  var isImpératif: Bool {
    switch self {
    case .impératif, .impératifPassé:
      return true
    default:
      return false
    }
  }
}

struct QuizCorrection: Equatable {
  /// For a recognition question, the typed infinitive against the nearest right one.
  let difference: AnswerDifference
  /// What was wrong with the final answer, which may differ from the first attempt's.
  var diagnosis: AnswerDiagnosis?
  var willBeReasked = false
  var recognitionAnswer: RecognitionAnswer?
  var recognitionGrade: RecognitionGrade?
}

private struct QuizRandomNumberGenerator: RandomNumberGenerator {
  var seeded: SeededRandomNumberGenerator?
  private var system = SystemRandomNumberGenerator()

  init(seeded: SeededRandomNumberGenerator?) {
    self.seeded = seeded
  }

  mutating func next() -> UInt64 {
    if seeded != nil {
      return seeded!.next()
    }
    return system.next()
  }
}
