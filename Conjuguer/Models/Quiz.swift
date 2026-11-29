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
    if scope.asksListedVerbs {
      return scope.hasUnaskedCell(at: level, asked: questions)
    }
    return true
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
    #if DEBUG
    if let fixture = QuizFixture.questions(for: scope.kind) {
      return fixture
    }
    #endif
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
      return mixedQuestions()
    case .myVerbs, .verbPage, .collection:
      return listedQuestions()
    case .custom, .practiceSet:
      return scope.asksListedVerbs ? listedQuestions() : mixedQuestions()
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
    let slots = scope.slots(at: level)
    return QuizDraw.questions(slots: slots, band: scope.band(at: level), count: scope.questionCount, asked: Set(questions.map(\.verb.id)), using: &generator)
      .map(question(of:))
      .map { QuizQuestion.recognizing($0, slots: slots) }
  }

  private func sentenceQuestions() -> [QuizQuestion] {
    QuizDraw.sentences(
      from: GapSentences.askable(at: level),
      count: scope.questionCount,
      excluded: Set(questions.compactMap(\.sentence?.id)),
      using: &generator
    )
    .compactMap(QuizQuestion.init(sentence:))
  }

  /// The question of the drawn slot for its verb, in the next person from the deck, or in the next
  /// person after it that the verb's defect group has: falloir is asked only in the third-person
  /// singular. `QuizDraw` never draws a verb without the whole tense, such as faillir in the
  /// impératif.
  private func question(of drawn: QuizDrawnQuestion) -> QuizQuestion {
    let slot = drawn.slot
    guard let constructor = slot.constructor else {
      return QuizQuestion(verb: drawn.verb, tense: slot.cells.first ?? .participePassé)
    }
    let next = slot.isImpératif ? impératifPersonNumbers.next() : personNumbers.next()
    let persons = slot.persons
    let start = persons.firstIndex(of: next) ?? 0
    let rotated = persons[start...] + persons[..<start]
    let personNumber = rotated.first { drawn.verb.canBeQuizzed(constructor($0)) } ?? next
    return QuizQuestion(verb: drawn.verb, tense: constructor(personNumber))
  }

  /// Grades a typed answer. An answer with nothing in it, as a hardware keyboard's repeated Return
  /// sends, is no answer and changes nothing.
  func process(proposedAnswer: String) {
    guard !scope.isSpeedRound else {
      processSpeedRoundAnswer(proposedAnswer)
      return
    }
    guard let question = typedQuestion(answering: proposedAnswer) else {
      return
    }
    let verb = question.verb
    let tense = question.tense
    let correctAnswers = Self.correctAnswers(to: question)
    let grade = ConjugationResult.grade(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense)
    let isSecondAttempt = firstAttempt != nil
    let diagnosis = grade.result == .noMatch
      ? AnswerDiagnosis.diagnose(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense, pronounGender: question.pronounGender)
      : nil
    // A diagnosis is checked before a slip, since it says more: suis allé for suis allée is one
    // letter off, and the agreement is what to fix.
    if grade.result == .noMatch, !isSecondAttempt,
      diagnosis != nil || AnswerSlip.isSlip(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: verb, tense: tense) {
      firstAttempt = proposedAnswer
      firstAttemptDiagnosis = diagnosis
      Current.soundPlayer.play(.chirp)
      announceSecondAttempt()
      return
    }

    let conjugationResult: ConjugationResult = grade.result == .totalMatch && isSecondAttempt ? .secondAttemptMatch : grade.result
    playSound(for: conjugationResult)
    let result = typedResult(of: question, answer: proposedAnswer, correctAnswers: correctAnswers, grade: grade, conjugationResult: conjugationResult)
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

  /// A Speed Round's answer never holds the round: no diagnosis, no second attempt, no correction,
  /// no re-ask, and nothing recorded. A miss's right answer rides on the next question.
  private func processSpeedRoundAnswer(_ proposedAnswer: String) {
    // An answer typed in the moment between a return to the app and the timer's next tick finds
    // the minute over.
    clockTicked()
    guard let question = typedQuestion(answering: proposedAnswer) else {
      return
    }
    let correctAnswers = Self.correctAnswers(to: question)
    let grade = ConjugationResult.grade(proposedAnswer: proposedAnswer, correctAnswers: correctAnswers, verb: question.verb, tense: question.tense)
    playSound(for: grade.result)
    let result = typedResult(of: question, answer: proposedAnswer, correctAnswers: correctAnswers, grade: grade, conjugationResult: grade.result)
    score += result.points
    quizResults.append(result)
    speedRoundMiss = grade.result == .noMatch ? SpeedRoundMiss(question: question, correctAnswers: correctAnswers) : nil
    advanceSpeedRound()
  }

  /// The question waiting for a typed answer: none while an answer is held, or when the answer has
  /// nothing in it.
  private func typedQuestion(answering proposedAnswer: String) -> QuizQuestion? {
    guard
      quizState == .inProgress,
      !isHeld,
      let question = currentQuestion,
      question.isTyped,
      !AnswerSpelling.normalized(proposedAnswer).isEmpty
    else {
      return nil
    }
    return question
  }

  private static func correctAnswers(to question: QuizQuestion) -> String {
    let verb = question.verb
    guard let answers = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: question.tense, extraLetters: verb.extraLetters, pronounGender: question.pronounGender) else {
      // Unreachable with today's data; degrade to an empty correct answer (scored as
      // incorrect) so the quiz still advances instead of crashing mid-run.
      assertionFailure("Conjugation failed.")
      return ""
    }
    return answers
  }

  private func typedResult(
    of question: QuizQuestion,
    answer: String,
    correctAnswers: String,
    grade: AnswerGrade,
    conjugationResult: ConjugationResult
  ) -> QuizResult {
    QuizResult(
      infinitif: question.verb.infinitifWithPossibleExtraLetters,
      tense: question.tense,
      conjugationResult: conjugationResult,
      correctAnswer: correctAnswers,
      actualAnswer: answer,
      shownSpelling: grade.shownSpelling,
      firstAttempt: firstAttempt,
      isReask: question.isReask,
      pronounGender: question.pronounGender,
      sentence: question.sentence?.completed,
      verbKey: question.verb.dictionaryKey
    )
  }

  /// A round's last right answer is left to the results' applause.
  private func playSound(for result: ConjugationResult) {
    if result == .noMatch || currentQuestionIndex != questions.count - 1 {
      Current.soundPlayer.play(result.sound)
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
    playSound(for: conjugationResult)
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
    playSound(for: conjugationResult)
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
    if currentQuestionIndex == questions.count {
      completeRound()
    } else {
      showCurrentQuestion()
    }
  }

  /// A Speed Round draws its next batch as it reaches the last question of this one, so it ends
  /// only when the draw finds nothing to ask.
  private func advanceSpeedRound() {
    currentQuestionIndex += 1
    if currentQuestionIndex >= questions.count - 1 {
      questions += drawQuestions()
    }
    if currentQuestionIndex == questions.count {
      finishSpeedRound()
    } else {
      showCurrentQuestion()
    }
  }

  private func showCurrentQuestion() {
    announcePublishedProperties()
    updateLiveActivity()
    recordProgress()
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
}

private struct QuizRandomNumberGenerator: RandomNumberGenerator {
  var seeded: SeededRandomNumberGenerator?
  private var system = SystemRandomNumberGenerator()

  init(seeded: SeededRandomNumberGenerator?) {
    self.seeded = seeded
  }

  mutating func next() -> UInt64 {
    seeded?.next() ?? system.next()
  }
}
