//
//  QuizFixture.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

#if DEBUG
import Foundation

/// A fixed set of questions that `-CONJUGUER_QUIZ_FIXTURE <name>` puts in place of a quiz's draw at
/// launch, for screenshots and for driving the simulator. Each applies to one kind of quiz, and
/// every round of that kind repeats it. The answers worth typing are listed in
/// docs/feature_architecture.md.
enum QuizFixture: String {
  case screenshot
  case grading
  case frames
  case corrections
  case slips
  case levels
  case diagnoses
  case choices
  case essentials
  case recognition
  case sentences
  case speedRound

  static let key = "CONJUGUER_QUIZ_FIXTURE"

  /// The fixture named at launch. It is read through the world's defaults, so that the unit tests,
  /// whose defaults are a fake, never draw a fixture that a session left in the simulator's.
  static var current: QuizFixture? {
    Current.getterSetter.get(key: key).flatMap(QuizFixture.init(rawValue:))
  }

  /// The questions of the fixture named at launch, when it applies to a quiz of `kind`.
  static func questions(for kind: QuizScope.Kind) -> [QuizQuestion]? {
    guard let current, current.applies(to: kind) else {
      return nil
    }
    return current.questions
  }

  private func applies(to kind: QuizScope.Kind) -> Bool {
    switch self {
    case .screenshot, .grading, .frames, .corrections, .slips, .levels, .diagnoses, .choices:
      switch kind {
      case .allVerbs, .daily:
        return true
      default:
        return false
      }
    case .essentials:
      if case .verbEssentials = kind {
        return true
      }
      return false
    case .recognition:
      if case .recognition = kind {
        return true
      }
      return false
    case .sentences:
      if case .sentences = kind {
        return true
      }
      return false
    case .speedRound:
      return false
    }
  }

  private var questions: [QuizQuestion] {
    switch self {
    case .screenshot:
      // Screenshot driver hook: build a deterministic quiz and export the correct answers so the
      // screenshot driver can type them. See docs/screenshot_playbook.md.
      let fixture = Self.screenshotQuestions()
      Self.exportAnswers(fixture)
      return fixture
    case .grading:
      return Self.gradingQuestions()
    case .frames:
      return Self.framesQuestions()
    case .corrections:
      return Self.correctionsQuestions()
    case .slips:
      return Self.slipsQuestions()
    case .levels:
      return Self.levelsQuestions()
    case .diagnoses:
      return Self.diagnosesQuestions()
    case .choices:
      return Self.choicesQuestions()
    case .essentials:
      return Self.verbEssentialsQuestions()
    case .recognition:
      return Self.recognitionQuestions()
    case .sentences:
      return Self.sentencesQuestions()
    case .speedRound:
      return []
    }
  }

  // A pattern of each family, manger's spelling change, an être pattern, and four irregular verbs'
  // key conjugations, which open the Speed Round whatever the record holds. The cells are listed
  // in docs/feature_architecture.md § Speed Round.
  static var speedRoundItems: [PracticeItem] {
    let plan: [(infinitif: String, tense: Tense)] = [
      ("parler", .indicatifPrésent(.firstSingular)),
      ("finir", .indicatifPrésent(.firstPlural)),
      ("rendre", .imparfait(.thirdPlural)),
      ("manger", .indicatifPrésent(.firstPlural)),
      ("arriver", .passéComposé(.thirdSingular)),
      ("venir", .indicatifPrésent(.thirdSingular)),
      ("faire", .futurSimple(.thirdSingular)),
      ("être", .indicatifPrésent(.thirdSingular))
    ]
    return plan.map { PracticeItem.exercised(by: $0.tense, of: Verb.verbForInfinitif($0.infinitif)) }
  }

  // A fixed, locale-independent ten-question plan for App Store screenshots. The
  // verbs are all common enough to exist in every build of verbs.xml, and the
  // tenses are picked to look representative (présent, passé composé, imparfait,
  // futur, conditionnel, impératif). See docs/screenshot_playbook.md.
  private static func screenshotQuestions() -> [QuizQuestion] {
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
  private static func gradingQuestions() -> [QuizQuestion] {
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
  private static func framesQuestions() -> [QuizQuestion] {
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
  private static func correctionsQuestions() -> [QuizQuestion] {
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
  private static func slipsQuestions() -> [QuizQuestion] {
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
  private static func levelsQuestions() -> [QuizQuestion] {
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
  private static func diagnosesQuestions() -> [QuizQuestion] {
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
  private static func verbEssentialsQuestions() -> [QuizQuestion] {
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
  private static func recognitionQuestions() -> [QuizQuestion] {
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
  private static func sentencesQuestions() -> [QuizQuestion] {
    let ids = sentenceIDs
    let sentences = GapSentences.all.filter { ids.contains($0.id) }
    return ids.compactMap { id in
      sentences.first { $0.id == id }.flatMap(QuizQuestion.init(sentence:))
    }
  }

  // A default round of ten choice questions, each of a different reason, used only once the
  // default quiz starts, at whatever level is set, the right sentence first and second by turns.
  // The items are listed in docs/feature_architecture.md § Choice Questions.
  private static func choicesQuestions() -> [QuizQuestion] {
    let items = ChoiceQuestions.all
    return choiceIDs.enumerated().compactMap { index, id in
      items.first { $0.id == id }.flatMap { QuizQuestion(choice: ChoicePrompt(question: $0, rightIndex: index % 2)) }
    }
  }

  static let choiceIDs = [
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

  static let sentenceIDs = [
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
  private static func exportAnswers(_ questions: [QuizQuestion]) {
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
}
#endif
