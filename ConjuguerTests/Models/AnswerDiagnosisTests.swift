//
//  AnswerDiagnosisTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
@Suite(.serialized, .testWorld)
struct AnswerDiagnosisTests {
  private func diagnosis(_ key: String, _ tense: Tense, _ answer: String, gender: PronounGender = .feminine) throws -> AnswerDiagnosis? {
    let verb = try #require(Verb.verbs[key])
    let correctAnswers = try #require(Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: gender))
    return AnswerDiagnosis.diagnose(proposedAnswer: answer, correctAnswers: correctAnswers, verb: verb, tense: tense, pronounGender: gender)
  }

  @Test(arguments: [
    ("aller", Tense.passéComposé(.firstSingular), "suis allé", AnswerDiagnosis.agreement(isFeminine: true, isPlural: false)),
    ("aller", .passéComposé(.firstPlural), "nous sommes allés", .agreement(isFeminine: true, isPlural: true)),
    ("souvenir", .passéComposé(.firstSingular), "je me suis souvenu", .agreement(isFeminine: true, isPlural: false)),
    ("partir", .plusQueParfait(.thirdPlural), "étaient partis", .agreement(isFeminine: true, isPlural: true)),
    ("parler", .passéComposé(.firstSingular), "j'ai parlée", .agreementWithAvoir),
    ("passer", .passéComposé(.firstSingular), "j'ai passée", .agreementWithAvoir),
    ("aller", .passéComposé(.firstSingular), "j'ai allé", .wrongAuxiliary(infinitif: "aller", expected: .être)),
    ("venir", .futurAntérieur(.thirdSingular), "aura venue", .wrongAuxiliary(infinitif: "venir", expected: .être)),
    ("manger", .passéComposé(.thirdSingular), "elle est mangée", .wrongAuxiliary(infinitif: "manger", expected: .avoir)),
    ("souvenir", .passéComposé(.firstSingular), "je m'ai souvenu", .pronominalAuxiliary),
    ("entrer", .passéComposé(.thirdSingular), "a entré", .auxiliaryWithoutObject(infinitif: "entrer")),
    ("tomber", .passéComposé(.firstSingular), "j'ai tombé", .auxiliaryWithoutObject(infinitif: "tomber")),
    ("monter", .passéComposé(.firstSingular), "j'ai montée", .agreementWithAvoir),
    ("aller", .passéComposé(.secondPlural), "vous êtes allé", .agreement(isFeminine: true, isPlural: false)),
    ("aller", .passéComposé(.secondPlural), "êtes allés", .agreement(isFeminine: true, isPlural: false)),
    ("complaire", .passéComposé(.thirdPlural), "elles se sont complues", .participleDoesNotAgree(citation: "se complaire")),
    ("complaire", .passéComposé(.firstSingular), "je me suis complue", .participleDoesNotAgree(citation: "se complaire")),
    ("arroger", .plusQueParfait(.thirdSingular), "s'était arrogée", .participleDoesNotAgree(citation: "s'arroger")),
    ("parler", .passéComposé(.firstSingular), "je ai parlé", .unelided(pronoun: "je", elided: "j'")),
    ("aimer", .indicatifPrésent(.firstSingular), "je aime", .unelided(pronoun: "je", elided: "j'")),
    ("souvenir", .passéComposé(.thirdSingular), "elle se est souvenue", .unelided(pronoun: "se", elided: "s'")),
    ("parler", .subjonctifPrésent(.thirdSingular), "que elle parle", .unelided(pronoun: "que", elided: "qu'")),
    ("parler", .indicatifPrésent(.firstSingular), "j'parle", .elidedBeforeConsonant(pronoun: "je", elided: "j'")),
    ("souvenir", .indicatifPrésent(.firstSingular), "je m'souviens", .elidedBeforeConsonant(pronoun: "me", elided: "m'")),
    ("haïr France", .indicatifPrésent(.firstSingular), "j'hais", .elidedBeforeAspiratedH(infinitif: "haïr", pronoun: "je")),
    ("souvenir", .indicatifPrésent(.firstSingular), "je souviens", .droppedReflexive(citation: "se souvenir")),
    ("absenter", .passéComposé(.thirdPlural), "elles sont absentées", .droppedReflexive(citation: "s'absenter")),
    ("aller", .passéComposé(.firstSingular), "je ai allé", .wrongAuxiliary(infinitif: "aller", expected: .être)),
    ("aller", .passéComposé(.firstSingular), "allée", .missingAuxiliary),
    ("prendre", .passéComposé(.firstPlural), "pris", .missingAuxiliary),
    ("sortir exit", .indicatifPrésent(.thirdPlural), "sortissent", .otherEntry(given: "sortir (obtain)", asked: "sortir (exit)")),
    ("manger", .indicatifPrésent(.firstPlural), "nous mangons", .spellingChange(infinitif: "manger", .softG)),
    ("commencer", .imparfait(.thirdSingular), "commencait", .spellingChange(infinitif: "commencer", .cedilla)),
    ("appeler", .indicatifPrésent(.firstSingular), "j'appele", .spellingChange(infinitif: "appeler", .doubledConsonant("l"))),
    ("appeler", .futurSimple(.firstSingular), "appelerai", .spellingChange(infinitif: "appeler", .doubledConsonant("l"))),
    ("jeter", .subjonctifPrésent(.thirdPlural), "jetent", .spellingChange(infinitif: "jeter", .doubledConsonant("t"))),
    ("acheter", .indicatifPrésent(.firstSingular), "achete", .spellingChange(infinitif: "acheter", .graveForE)),
    ("céder", .indicatifPrésent(.thirdPlural), "cédent", .spellingChange(infinitif: "céder", .graveForEAcute)),
    ("employer", .indicatifPrésent(.firstSingular), "employe", .spellingChange(infinitif: "employer", .yToI)),
    ("venir", .futurSimple(.firstSingular), "je venirai", .futurStem(infinitif: "venir")),
    ("envoyer", .futurSimple(.firstSingular), "envoyerai", .futurStem(infinitif: "envoyer")),
    ("voir", .conditionnelPrésent(.firstPlural), "voirions", .futurStem(infinitif: "voir")),
    ("aller", .futurSimple(.thirdPlural), "alleront", .futurStem(infinitif: "aller")),
    ("faire", .indicatifPrésent(.secondPlural), "vous faisez", .vousTes(infinitif: "faire")),
    ("dire", .indicatifPrésent(.secondPlural), "disez", .vousTes(infinitif: "dire")),
    ("finir", .indicatifPrésent(.secondPlural), "finissons", .otherPerson(pronouns: ["nous"])),
    ("finir", .indicatifPrésent(.thirdSingular), "finis", .otherPerson(pronouns: ["je", "tu"])),
    ("connaître", .indicatifPrésent(.secondSingular), "connaît", .otherPerson(pronouns: ["elle"])),
    ("connaître", .indicatifPrésent(.secondSingular), "connait", .otherPerson(pronouns: ["elle"])),
    ("plaire", .indicatifPrésent(.firstSingular), "plait", .otherPerson(pronouns: ["elle"])),
    ("finir", .passéComposé(.firstSingular), "ai finit", .participleAsPasséSimple(form: "finit")),
    ("finir", .passéComposé(.firstSingular), "j'ai finis", .agreementWithAvoir),
    ("placer", .passéSimple(.thirdSingular), "placa", .spellingChange(infinitif: "placer", .cedilla)),
    ("dire", .passéComposé(.firstSingular), "j'ai dis", .participleAsPasséSimple(form: "dis")),
    ("prendre", .passéComposé(.thirdSingular), "a prit", .participleAsPasséSimple(form: "prit")),
    ("avoir", .futurAntérieur(.firstPlural), "aurons eut", .participleAsPasséSimple(form: "eut")),
    ("partir", .passéComposé(.firstSingular), "je suis partit", .participleAsPasséSimple(form: "partit")),
    ("finir", .participePassé, "finit", .participleAsPasséSimple(form: "finit")),
    ("venir", .passéSimple(.thirdSingular), "venait", .otherTense(.imparfait(.thirdSingular), pronouns: [])),
    ("venir", .passéSimple(.firstPlural), "venait", .otherTense(.imparfait(.thirdSingular), pronouns: ["elle"])),
    ("parler", .passéComposé(.firstSingular), "j'avais parlé", .otherTense(.plusQueParfait(.firstSingular), pronouns: [])),
    ("parler", .participePassé, "parle", .otherTense(.indicatifPrésent(.firstSingular), pronouns: ["je", "elle"])),
    ("prendre", .participePassé, "prendu", .regularForm(infinitif: "prendre", exemplar: "rendre")),
    ("prendre", .indicatifPrésent(.thirdPlural), "ils prendent", .regularForm(infinitif: "prendre", exemplar: "rendre")),
    ("ouvrir", .passéComposé(.thirdSingular), "a ouvri", .regularForm(infinitif: "ouvrir", exemplar: "finir")),
    ("aller", .indicatifPrésent(.thirdPlural), "allent", .regularForm(infinitif: "aller", exemplar: "parler")),
    ("finir", .indicatifPrésent(.thirdPlural), "finent", .otherGroup(infinitif: "finir", exemplar: "parler", tense: .indicatifPrésent(.thirdPlural))),
    ("rendre", .passéSimple(.firstPlural), "rendâmes", .otherGroup(infinitif: "rendre", exemplar: "parler", tense: .passéSimple(.firstPlural))),
    ("mettre", .passéComposé(.thirdSingular), "a metté", .otherGroup(infinitif: "mettre", exemplar: "parler", tense: .passéComposé(.thirdSingular))),
    ("ouvrir", .passéSimple(.thirdSingular), "ouvra", .otherGroup(infinitif: "ouvrir", exemplar: "parler", tense: .passéSimple(.thirdSingular)))
  ])
  func namesTheError(key: String, tense: Tense, answer: String, expected: AnswerDiagnosis) throws {
    #expect(try diagnosis(key, tense, answer) == expected)
  }

  @Test func theAgreementFollowsTheGenderSetting() throws {
    #expect(try diagnosis("aller", .passéComposé(.firstSingular), "suis allée", gender: .masculine) == .agreement(isFeminine: false, isPlural: false))
    #expect(try diagnosis("aller", .passéComposé(.firstPlural), "sommes allées", gender: .masculine) == .agreement(isFeminine: false, isPlural: true))
    #expect(try diagnosis("aller", .passéComposé(.firstPlural), "sommes allées", gender: .both) == .agreement(isFeminine: false, isPlural: true))
  }

  // Right answers, a slip, nonsense, and errors for which no line would be certain: demeurer
  // and accourir take either auxiliary in some sense, and il prena belongs to no construction.
  @Test(arguments: [
    ("parler", Tense.indicatifPrésent(.firstSingular), "je parle"),
    ("passer", .passéComposé(.firstSingular), "j'ai passé"),
    ("connaître", .indicatifPrésent(.thirdSingular), "il connait"),
    ("aller", .passéComposé(.firstSingular), "je suis allée"),
    ("parler", .indicatifPrésent(.firstSingular), "parlle"),
    ("être", .indicatifPrésent(.secondPlural), "etes"),
    ("parler", .indicatifPrésent(.firstSingular), "xyz"),
    ("parler", .indicatifPrésent(.firstSingular), ""),
    ("demeurer", .passéComposé(.thirdSingular), "a demeuré"),
    ("monter", .passéComposé(.firstSingular), "j'ai monté"),
    ("remonter", .passéComposé(.firstSingular), "j'ai remonté"),
    ("aller", .passéComposé(.secondPlural), "vous êtes allée"),
    ("complaire", .passéComposé(.thirdPlural), "elles se sont complu"),
    ("aller", .participePassé, "allée"),
    ("souvenir", .indicatifPrésent(.firstPlural), "nous souvenons"),
    ("accourir", .passéComposé(.thirdSingular), "est accourue"),
    ("prendre", .passéSimple(.thirdSingular), "prena"),
    ("voir", .passéComposé(.firstSingular), "ai vis")
  ])
  func saysNothingUncertain(key: String, tense: Tense, answer: String) throws {
    #expect(try diagnosis(key, tense, answer) == nil)
  }

  @Test func theLinesReadInEnglish() {
    #expect(AnswerDiagnosis.agreement(isFeminine: true, isPlural: true).line == "With être, the participle agrees with the subject, here feminine plural.")
    #expect(AnswerDiagnosis.agreementWithAvoir.line == "With avoir, the participle does not agree with the subject.")
    #expect(AnswerDiagnosis.wrongAuxiliary(infinitif: "aller", expected: .être).line == "Aller takes être, not avoir, in its compound tenses.")
    #expect(AnswerDiagnosis.wrongAuxiliary(infinitif: "manger", expected: .avoir).line == "Manger takes avoir, not être, in its compound tenses.")
    #expect(AnswerDiagnosis.auxiliaryWithoutObject(infinitif: "monter").line == "Without a direct object, monter takes être, not avoir.")
    #expect(AnswerDiagnosis.otherEntry(given: "sortir (obtain)", asked: "sortir (exit)").line == "That is sortir (obtain). The question asks sortir (exit).")
    #expect(AnswerDiagnosis.spellingChange(infinitif: "appeler", .doubledConsonant("l")).line == "Before a silent e, appeler doubles its l.")
    #expect(AnswerDiagnosis.spellingChange(infinitif: "céder", .graveForEAcute).line == "Before a silent e, céder changes é to è.")
    #expect(AnswerDiagnosis.futurStem(infinitif: "envoyer").line == "Envoyer has an irregular futur stem, shared by the conditionnel.")
    #expect(AnswerDiagnosis.vousTes(infinitif: "faire").line == "With vous, faire ends in -tes in the présent.")
    #expect(AnswerDiagnosis.otherPerson(pronouns: ["je", "tu"]).line == "That is the conjugation for je and tu.")
    #expect(AnswerDiagnosis.otherTense(.imparfait(.thirdSingular), pronouns: []).line == "That is the imparfait.")
    #expect(AnswerDiagnosis.otherTense(.passéSimple(.thirdSingular), pronouns: ["il"]).line == "That is the passé simple, for il.")
    #expect(AnswerDiagnosis.regularForm(infinitif: "prendre", exemplar: "rendre").line == "That is the regular form, as rendre has it. Prendre is irregular here.")
    #expect(AnswerDiagnosis.otherGroup(infinitif: "ouvrir", exemplar: "parler", tense: .passéSimple(.thirdSingular)).line == "That is how verbs like parler form the passé simple, and ouvrir forms it otherwise.")
    #expect(AnswerDiagnosis.otherGroup(infinitif: "finir", exemplar: "parler", tense: .imparfait(.thirdPlural)).line == "That is how verbs like parler form the imparfait, and finir forms it otherwise.")
    #expect(AnswerDiagnosis.participleAsPasséSimple(form: "finit").line == "Finit is the passé simple, not the participe passé.")
    #expect(AnswerDiagnosis.agreement(isFeminine: true, isPlural: false).line == "With être, the participle agrees with the subject, here feminine.")
    #expect(AnswerDiagnosis.unelided(pronoun: "je", elided: "j'").line == "Before a vowel or a mute h, je becomes j’.")
    #expect(AnswerDiagnosis.elidedBeforeConsonant(pronoun: "je", elided: "j'").line == "Je becomes j’ only before a vowel or a mute h.")
    #expect(AnswerDiagnosis.elidedBeforeAspiratedH(infinitif: "haïr", pronoun: "je").line == "The h of haïr is aspirated, so je does not elide.")
    #expect(AnswerDiagnosis.droppedReflexive(citation: "se souvenir").line == "Se souvenir is pronominal, so its reflexive pronoun cannot be left out.")
    #expect(AnswerDiagnosis.participleDoesNotAgree(citation: "s'arroger").line == "The participle of s’arroger does not agree with the subject.")
  }

  private func startedQuiz() -> Quiz {
    Current.settings.quizLevel = .elementary
    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1)
    quiz.start()
    return quiz
  }

  private func diagnosis(of answer: String, for question: QuizQuestion) -> AnswerDiagnosis? {
    let correctAnswers = Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: question.tense, extraLetters: question.verb.extraLetters) ?? ""
    return AnswerDiagnosis.diagnose(proposedAnswer: answer, correctAnswers: correctAnswers, verb: question.verb, tense: question.tense, pronounGender: Current.settings.pronounGender)
  }

  private func diagnosableAnswer(for question: QuizQuestion) throws -> String {
    for tense in TenseTable.allTenses {
      let conjugation = Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: tense, extraLetters: question.verb.extraLetters) ?? ""
      let answer = (conjugation.components(separatedBy: Tense.alternateConjugationSeparator).first ?? "").lowercased()
      if !answer.isEmpty, diagnosis(of: answer, for: question) != nil {
        return answer
      }
    }
    throw NoDiagnosableAnswer()
  }

  private struct NoDiagnosableAnswer: Error {}

  @Test func aDiagnosedErrorWaitsOnItsQuestion() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.currentQuestion)
    let answer = try diagnosableAnswer(for: question)
    let expected = try #require(diagnosis(of: answer, for: question))
    quiz.process(proposedAnswer: answer)

    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.firstAttemptDiagnosis == expected)
    #expect(quiz.secondAttemptPrompt == expected.line + " " + L.QuizView.tryOnceMore)
    #expect(quiz.correction == nil)
    #expect(quiz.quizResults.isEmpty)
    #expect(quiz.currentQuestionIndex == 0)
    quiz.quit()
  }

  @Test func aRightRepairEarnsHalfPoints() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.currentQuestion)
    quiz.process(proposedAnswer: try diagnosableAnswer(for: question))
    quiz.process(proposedAnswer: question.rightAnswer)

    #expect(quiz.score == ConjugationResult.secondAttemptMatch.score)
    #expect(quiz.secondAttemptCount == 1)
    #expect(quiz.quizResults.last?.conjugationResult == .secondAttemptMatch)
    #expect(quiz.firstAttemptDiagnosis == nil)
    #expect(quiz.currentQuestionIndex == 1)
    quiz.quit()
  }

  @Test func aRepairedDiagnosisCountsAsAMissInTheRecord() throws {
    let aller = try #require(Verb.verbs["aller"])
    Current.settings.quizLevel = .elementary
    let quiz = Quiz(gameCenter: GameCenterSpy(), seed: 1)
    quiz.start(scope: .custom(CustomQuiz(tenses: [.passéComposé], verbSet: .myVerbs), myVerbs: [aller]))
    let question = try #require(quiz.currentQuestion)
    let person = try #require(question.tense.personNumber)
    let avoir = ["fs": "ai", "ss": "as", "ts": "a", "fp": "avons", "sp": "avez", "tp": "ont"][person.rawValue] ?? ""

    quiz.process(proposedAnswer: "\(avoir) allé")
    #expect(quiz.firstAttemptDiagnosis == .wrongAuxiliary(infinitif: "aller", expected: .être))
    quiz.process(proposedAnswer: question.rightAnswer)

    let item = PracticeItem.keyConjugation(verb: "aller", stem: .passéComposé)
    #expect(quiz.score == ConjugationResult.secondAttemptMatch.score, "The half points stay.")
    #expect(Current.practice.record.entry(for: item)?.schedule.box == 0)
    #expect(Current.practice.missedItems() == [item])
    quiz.quit()
  }

  @Test func aWrongRepairShowsTheCorrectionWithItsOwnDiagnosis() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.currentQuestion)
    quiz.process(proposedAnswer: try diagnosableAnswer(for: question))
    quiz.process(proposedAnswer: "x")

    let correction = try #require(quiz.correction)
    #expect(correction.difference.given == "x")
    #expect(correction.diagnosis == nil)
    #expect(!quiz.isAwaitingSecondAttempt)
    #expect(quiz.quizResults.last?.conjugationResult == .noMatch)
    quiz.quit()
  }

  @Test func aDiagnosedErrorOnTheLastAttemptIsShownInTheCorrection() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.currentQuestion)
    let answer = try diagnosableAnswer(for: question)
    quiz.process(proposedAnswer: answer)
    quiz.process(proposedAnswer: answer)

    let correction = try #require(quiz.correction)
    #expect(correction.diagnosis == diagnosis(of: answer, for: question))
    #expect(correction.diagnosis != nil)
    quiz.quit()
  }

  /// One more attempt at most, whatever earned it: a slip after a diagnosis is not given a third.
  @Test func aSlipAfterADiagnosisGoesToTheCorrection() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.currentQuestion)
    quiz.process(proposedAnswer: try diagnosableAnswer(for: question))
    try #require(quiz.isAwaitingSecondAttempt)
    let slip = question.rightAnswer + "q"
    let correctAnswers = try #require(Conjugator.conjugatedString(infinitif: question.verb.infinitif, tense: question.tense, extraLetters: question.verb.extraLetters))
    try #require(AnswerSlip.isSlip(proposedAnswer: slip, correctAnswers: correctAnswers, verb: question.verb, tense: question.tense))
    quiz.process(proposedAnswer: slip)

    #expect(quiz.correction != nil)
    #expect(quiz.quizResults.last?.conjugationResult == .noMatch)
    quiz.quit()
  }

  @Test func aSlipSaysAlmost() throws {
    let quiz = startedQuiz()
    let question = try #require(quiz.questions.first { $0.choice == nil && $0.rightAnswer.filter(\.isLetter).count >= AnswerSlip.minimumLetterCount })
    while quiz.currentQuestion?.rightAnswer != question.rightAnswer {
      if quiz.currentQuestion?.choice != nil {
        quiz.skipChoice()
        continue
      }
      quiz.process(proposedAnswer: try #require(quiz.currentQuestion).rightAnswer)
    }
    quiz.process(proposedAnswer: question.rightAnswer + "q")

    #expect(quiz.isAwaitingSecondAttempt)
    #expect(quiz.firstAttemptDiagnosis == nil)
    #expect(quiz.secondAttemptPrompt == L.QuizView.almost)
    quiz.quit()
  }
}
