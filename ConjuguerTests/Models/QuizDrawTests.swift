//
//  QuizDrawTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
@Suite(.serialized, .testWorld)
struct QuizDrawTests {
  private static let seeds: ClosedRange<UInt64> = 1 ... 120
  private static var quizzesByLevel: [QuizLevel: [[QuizQuestion]]] = [:]

  private func quizzes(at level: QuizLevel) -> [[QuizQuestion]] {
    if let quizzes = Self.quizzesByLevel[level] {
      return quizzes
    }
    Current.settings.quizLevel = level
    let quizzes = Self.seeds.map { seed in
      let quiz = Quiz(gameCenter: GameCenterSpy(), seed: seed)
      quiz.start()
      defer {
        quiz.quit()
      }
      return quiz.questions.filter { $0.choice == nil }
    }
    Self.quizzesByLevel[level] = quizzes
    return quizzes
  }

  private func verb(_ infinitif: String) throws -> Verb {
    try #require(Verb.verbs[infinitif])
  }

  @Test func eachLevelHasItsBand() {
    #expect(QuizLevel.allCases.map(\.band) == [.top100, .top300, .top1000, nil])
    #expect(QuizLevel.advanced.verbs.count == Verb.verbs.count)
  }

  @Test(arguments: QuizLevel.allCases)
  func theDefaultQuizAsksOnlyTheLevelsBand(level: QuizLevel) {
    let limit = level.band?.rankLimit ?? Int.max
    for quiz in quizzes(at: level) {
      #expect(quiz.count == Quiz.questionCount - (level == .beginner ? 0 : 1), "A round from Elementary up asks one choice question.")
      for question in quiz {
        #expect(question.verb.frequency <= limit, "\(question.verb.infinitif) at \(level)")
      }
    }
  }

  @Test func advancedReachesPastTheMostFrequentVerbs() {
    let ranks = quizzes(at: .advanced).flatMap { $0.map(\.verb.frequency) }
    #expect(ranks.contains { $0 > FrequencyBand.top1000.rankLimit })
  }

  @Test(arguments: QuizLevel.allCases)
  func halfOfEachQuizIsIrregular(level: QuizLevel) {
    for quiz in quizzes(at: level) {
      let irregular = quiz.filter { VerbDraw.isIrregular($0.verb) }.count
      #expect(irregular == (quiz.count + 1) / QuizDraw.irregularShareDivisor, "\(level): \(irregular)")
    }
  }

  @Test(arguments: QuizLevel.allCases)
  func eachQuizAsksTheCoreVerbs(level: QuizLevel) {
    for quiz in quizzes(at: level) {
      let core = quiz.filter { QuizDraw.isCore($0.verb) }.count
      #expect(core >= QuizDraw.minimumCoreQuestions, "\(level): \(core)")
    }
  }

  @Test(arguments: [QuizLevel.intermediate, .advanced])
  func aLevelReachingPastTheFrequentDerivativesAsksOneToThreeRareOnes(level: QuizLevel) {
    var counts: Set<Int> = []
    for quiz in quizzes(at: level) {
      let rare = quiz.filter { QuizDraw.isRareDerivative($0.verb) }.count
      #expect(QuizDraw.rareDerivativeRange.contains(rare), "\(level): \(rare)")
      counts.insert(rare)
    }
    #expect(counts == Set(QuizDraw.rareDerivativeRange))
  }

  @Test(arguments: [QuizLevel.beginner, .elementary])
  func aLevelWithinTheFrequentDerivativesAsksAtLeastOne(level: QuizLevel) {
    for quiz in quizzes(at: level) {
      #expect(quiz.contains { QuizDraw.isDerivative($0.verb) }, "\(level)")
      #expect(!quiz.contains { QuizDraw.isRareDerivative($0.verb) }, "\(level)")
    }
  }

  // A draw passes over a verb the round has asked for up to twenty tries, so a verb comes back
  // only where its pool holds a handful, as Être, avoir, and aller fill one of their own. Without
  // the tries, a round at Beginner would ask some verb twice more often than not.
  @Test(arguments: QuizLevel.allCases)
  func aQuizAsksEachVerbOnceWhereItsPoolAllows(level: QuizLevel) {
    let quizzes = quizzes(at: level)
    var roundsWithARepeat = 0
    for quiz in quizzes {
      let repeats = quiz.count - Set(quiz.map(\.verb.id)).count
      #expect(repeats <= 1, "\(level): \(repeats)")
      roundsWithARepeat += repeats > 0 ? 1 : 0
    }
    #expect(roundsWithARepeat * 10 < quizzes.count, "\(level): \(roundsWithARepeat) of \(quizzes.count) rounds")
  }

  private func drawn(at level: QuizLevel, seeds: ClosedRange<UInt64>) -> [QuizDrawnQuestion] {
    seeds.flatMap { seed in
      var generator = SeededRandomNumberGenerator(seed: seed)
      return QuizDraw.questions(slots: level.slots, band: level.band, count: Quiz.questionCount - 1, asked: [], using: &generator)
    }
  }

  // A pool that holds only a verb or two for some role and share would ask them in quiz after
  // quiz. The draw promises at least two core questions a round of nine among eight core verbs, so
  // a core verb is asked in about 3% of questions, and no other verb should be asked as often as
  // the core verbs are on average. Beginner's three regular -ir verbs once were: définir in 5.5%
  // of questions, before a pool listed twice counted once in so small a band.
  @Test(arguments: QuizLevel.allCases)
  func noVerbOutsideTheCoreIsAskedAsOftenAsACoreVerb(level: QuizLevel) {
    let questions = drawn(at: level, seeds: 1 ... 600)
    let core = questions.count { QuizDraw.isCore($0.verb) }
    let counts = Dictionary(grouping: questions.filter { !QuizDraw.isCore($0.verb) }, by: \.verb.id).mapValues(\.count)
    let (id, count) = counts.max { $0.value < $1.value } ?? ("", 0)
    #expect(count * QuizDraw.coreInfinitifs.count < core, "\(level): \(id) \(count) against \(core) core questions")
  }

  // Fasse, puisse, sache, veuille, doive, and vienne are the subjonctifs a learner most needs,
  // and their pool, listed twice of six, takes about a third of the tense's questions. Venir is
  // one of seventy-odd verbs of the pool in Intermediate's band, so its model stands for it.
  @Test func anIntermediateRoundAsksIrregularSubjonctifs() {
    let subjonctifs = drawn(at: .intermediate, seeds: 1 ... 600).filter { $0.slot == .subjonctifPrésent }
    let irregular = subjonctifs.filter { QuizVerbPool.irregularSubjonctifPrésent.admits($0.verb) }
    #expect(Set(irregular.map(\.verb.infinitif)).isSuperset(of: ["faire", "pouvoir", "savoir", "vouloir", "devoir"]))
    #expect(irregular.contains { $0.verb.model == Verb.verbs["venir"]?.model })
    let share = Double(irregular.count) / Double(subjonctifs.count)
    #expect(subjonctifs.count > 400)
    #expect(abs(share - 1.0 / 3.0) < 0.08, "\(share)")
  }

  @Test func thePoolsReadTheData() throws {
    let cases: [(pool: QuizVerbPool, admitted: [String], refused: [String])] = [
      (.regularEr, ["parler", "manger", "appeler", "envoyer"], ["aller", "finir", "rendre"]),
      (.regularIr, ["finir", "choisir"], ["partir", "venir", "parler"]),
      (.regularRe, ["rendre", "attendre", "perdre"], ["prendre", "mettre", "finir"]),
      (.bigThree, ["être", "avoir", "aller"], ["faire"]),
      (.indicatifPrésentStemChanger, ["venir", "partir", "faire", "pouvoir", "appeler", "manger"], ["parler", "finir", "rendre", "être"]),
      (.êtreAuxiliary, ["aller", "venir", "rester", "tomber"], ["parler", "souvenir", "avoir"]),
      (.irregularParticipePassé, ["être", "avoir", "venir", "prendre", "mettre", "voir", "ouvrir"], ["parler", "finir", "vendre", "partir", "sentir", "fiche", "maudire"]),
      (.regularRadicalFutur, ["parler", "finir", "rendre", "prendre"], ["aller", "venir", "appeler", "voir"]),
      (.irregularRadicalFutur, ["aller", "être", "faire", "venir", "appeler", "envoyer"], ["parler", "finir", "dire"]),
      (
        .irregularSubjonctifPrésent,
        ["faire", "pouvoir", "savoir", "vouloir", "devoir", "venir", "tenir", "prendre", "dire", "voir", "boire", "recevoir", "croire"],
        ["être", "avoir", "aller", "parler", "appeler", "finir", "rendre", "partir", "dormir", "ouvrir", "mettre", "courir"]
      )
    ]
    for (pool, admitted, refused) in cases {
      for infinitif in admitted {
        #expect(try pool.admits(verb(infinitif)), "\(pool) should admit \(infinitif)")
      }
      for infinitif in refused {
        #expect(try !pool.admits(verb(infinitif)), "\(pool) should refuse \(infinitif)")
      }
    }
  }

  @Test func theDefaultQuizNeverAsksSortirToObtain() throws {
    let obtain = try #require(Verb.verbs.values.first { $0.dictionaryKey == "sortir obtain" })
    #expect(QuizDraw.excludedEntries.contains(obtain.dictionaryKey))
    #expect(obtain.isIn(.top100))
    for level in QuizLevel.allCases {
      #expect(!quizzes(at: level).joined().contains { $0.verb.dictionaryKey == obtain.dictionaryKey }, "\(level)")
    }
  }

  @Test func theCoreVerbsAreIrregularAndAmongTheMostFrequent() throws {
    for infinitif in QuizDraw.coreInfinitifs {
      let core = try verb(infinitif)
      #expect(VerbDraw.isIrregular(core), "\(infinitif)")
      #expect(core.isIn(.top100), "\(infinitif)")
    }
  }

  @Test func aDerivativeIsRareOutsideTheFrequentBand() throws {
    #expect(try QuizDraw.isDerivative(verb("revenir")))
    #expect(try !QuizDraw.isRareDerivative(verb("revenir")))
    #expect(try !QuizDraw.isDerivative(verb("venir")))
    let redécouvrir = try verb("redécouvrir")
    #expect(!redécouvrir.isIn(QuizDraw.frequentDerivativeBand))
    #expect(QuizDraw.isRareDerivative(redécouvrir))
  }

  /// Every pattern the Mastery page shows has a verb the default quiz can draw for it: one of the
  /// band, not set aside, that a pool of the pattern's tense admits and that has the cell. Mastering
  /// all of a level's patterns, which an achievement asks, is otherwise out of reach. Each pattern
  /// looks first among its model's verbs, and then among every verb of the band.
  @Test(arguments: QuizLevel.allCases)
  func everyPatternTheMasteryPageShowsCanBeDrawn(level: QuizLevel) {
    let bandVerbs = level.verbs.filter { !QuizDraw.excludedEntries.contains($0.dictionaryKey) }
    var admittedByPool: [QuizVerbPool: Set<String>] = [:]
    func admitted(by pool: QuizVerbPool) -> Set<String> {
      if let admitted = admittedByPool[pool] {
        return admitted
      }
      let admitted = Set(bandVerbs.filter(pool.admits).map(\.id))
      admittedByPool[pool] = admitted
      return admitted
    }
    func draws(_ item: PracticeItem, of verb: Verb) -> Bool {
      guard let cell = item.tense, let slot = QuizTenseSlot(tense: cell), level.slots.contains(slot), verb.canBeQuizzed(cell) else {
        return false
      }
      return slot.verbPools.contains { admitted(by: $0).contains(verb.id) } && PracticeItem.exercised(by: cell, of: verb) == item
    }
    for item in Mastery.patterns(at: level) {
      guard case let .pattern(model, _, _, _) = item else {
        continue
      }
      let ownVerbs = (VerbModel.models[model]?.entriesByFrequency ?? []).filter(level.holds)
      if !ownVerbs.contains(where: { draws(item, of: $0) }), !bandVerbs.contains(where: { draws(item, of: $0) }) {
        Issue.record("\(level): no verb the quiz can draw asks \(item.key).")
      }
    }
  }

  /// Acquérir and émouvoir are irregular and beyond Beginner's band, so a list of them is asked
  /// whole only if the band and the irregular share are both set aside.
  @Test func aScopedQuizIgnoresTheBandAndTheShare() throws {
    Current.settings.quizLevel = .beginner
    let verbs = try [verb("acquérir"), verb("émouvoir")]
    try #require(verbs.allSatisfy { VerbDraw.isIrregular($0) && !$0.isIn(.top100) })
    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 5)
    quiz.start(scope: .myVerbs(verbs))
    defer {
      quiz.quit()
    }
    #expect(quiz.questions.count == Quiz.questionCount)
    #expect(Set(quiz.questions.map(\.verb.infinitif)) == ["acquérir", "émouvoir"])
    #expect(quiz.questions.allSatisfy { VerbDraw.isIrregular($0.verb) })
  }
}
