//
//  ConjugationResultTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 6/15/26.
//

@testable import Conjuguer
import Testing

@MainActor
struct ConjugationResultTests {
  private func grade(_ infinitif: String, _ tense: Tense, _ answer: String, _ pronounGender: PronounGender = .feminine) throws -> AnswerGrade {
    let verb = try #require(Verb.verbs[infinitif])
    let correctAnswers = try #require(Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: pronounGender))
    return ConjugationResult.grade(proposedAnswer: answer, correctAnswers: correctAnswers, verb: verb, tense: tense)
  }

  @Test(arguments: [
    ("parler", Tense.indicatifPrésent(.firstSingular), "parle", ConjugationResult.totalMatch),
    ("parler", .indicatifPrésent(.firstSingular), "Parle", .totalMatch),
    ("parler", .indicatifPrésent(.firstSingular), " parle ", .totalMatch),
    ("parler", .indicatifPrésent(.firstSingular), "je parle", .totalMatch),
    ("parler", .passéComposé(.firstSingular), "j'ai parlé", .totalMatch),
    ("parler", .passéComposé(.firstSingular), "j’ai  parlé", .totalMatch),
    ("aller", .passéComposé(.firstPlural), "nous sommes allées", .totalMatch),
    ("souvenir", .indicatifPrésent(.firstSingular), "je me souviens", .totalMatch),
    ("souvenir", .impératif(.secondSingular), "souviens-toi", .totalMatch),
    ("payer", .indicatifPrésent(.firstSingular), "paie", .totalMatch),
    ("payer", .indicatifPrésent(.firstSingular), "paye", .totalMatch),
    ("acheter", .indicatifPrésent(.firstSingular), "achete", .noMatch),
    ("être", .indicatifPrésent(.secondPlural), "etes", .noMatch),
    ("payer", .indicatifPrésent(.firstSingular), "pàie", .noMatch),
    ("placer", .passéSimple(.thirdSingular), "placa", .noMatch),
    ("parler", .passéComposé(.firstSingular), "ai parle", .noMatch),
    ("parler", .indicatifPrésent(.firstSingular), "xyz", .noMatch),
    ("parler", .indicatifPrésent(.firstSingular), "tu parle", .noMatch),
    ("aller", .passéComposé(.firstPlural), "sommes allés", .noMatch),
    ("parler", .subjonctifPrésent(.firstSingular), "que je parle", .totalMatch),
    ("parler", .subjonctifPrésent(.thirdSingular), "qu’il parle", .totalMatch),
    ("parler", .subjonctifPassé(.firstSingular), "que j'aie parlé", .totalMatch),
    ("parler", .subjonctifImparfait(.firstSingular), "que je parlasse", .totalMatch),
    ("parler", .subjonctifPlusQueParfait(.thirdSingular), "qu'elle eût parlé", .totalMatch),
    ("souvenir", .subjonctifPrésent(.thirdPlural), "qu'elles se souviennent", .totalMatch),
    ("parler", .indicatifPrésent(.firstSingular), "que je parle", .noMatch),
    ("aller", .impératif(.secondSingular), "va !", .totalMatch),
    ("parler", .impératif(.secondSingular), "parle!", .totalMatch),
    ("parler", .indicatifPrésent(.firstSingular), "je parle.", .totalMatch),
    ("dissoudre", .indicatifPrésent(.firstSingular), "dissout", .noMatch),
    ("absoudre", .indicatifPrésent(.secondSingular), "absout", .noMatch),
    ("dissoudre", .impératif(.secondSingular), "dissout", .noMatch),
    ("aller", .passéComposé(.secondPlural), "vous êtes allée", .totalMatch),
    ("aller", .passéComposé(.secondPlural), "vous êtes allées", .totalMatch),
    ("aller", .passéComposé(.secondPlural), "vous êtes allé", .noMatch),
    ("aller", .participePassé, "allée", .totalMatch),
    ("aller", .participePassé, "allées", .totalMatch),
    ("manœuvrer", .indicatifPrésent(.firstSingular), "je manoeuvre", .totalMatch),
    ("monter", .passéComposé(.firstSingular), "j'ai monté", .totalMatch),
    ("monter", .passéComposé(.firstSingular), "j'ai montée", .noMatch),
    ("demeurer", .passéComposé(.firstSingular), "j'ai demeuré", .totalMatch),
    ("sortir exit", .futurAntérieur(.thirdPlural), "elles auront sorti", .totalMatch),
    ("remonter", .passéComposé(.firstSingular), "j'ai remonté", .totalMatch),
    ("entrer", .passéComposé(.firstSingular), "j'ai entré", .noMatch),
    ("être", .participePassé, "étée", .noMatch),
    ("plaire", .participePassé, "plues", .noMatch),
    ("parler", .passéComposé(.firstSingular), "je ai parlé", .noMatch),
    ("parler", .indicatifPrésent(.firstSingular), "j'parle", .noMatch),
    ("parler", .indicatifPrésent(.firstSingular), "j’ parle", .noMatch),
    ("haïr France", .indicatifPrésent(.firstSingular), "j'hais", .noMatch),
    ("haïr France", .indicatifPrésent(.firstSingular), "je hais", .totalMatch),
    ("habiter", .indicatifPrésent(.firstSingular), "j'habite", .totalMatch),
    ("habiter", .indicatifPrésent(.firstSingular), "je habite", .noMatch),
    ("yodler", .indicatifPrésent(.firstSingular), "je yodle", .totalMatch),
    ("souvenir", .indicatifPrésent(.firstSingular), "je souviens", .noMatch),
    ("souvenir", .indicatifPrésent(.firstSingular), "souviens", .totalMatch),
    ("souvenir", .passéComposé(.thirdSingular), "elle se est souvenue", .noMatch),
    ("absenter", .indicatifPrésent(.firstSingular), "je me absente", .noMatch),
    ("absenter", .indicatifPrésent(.firstSingular), "je m'absente", .totalMatch),
    ("parler", .subjonctifPrésent(.thirdSingular), "que il parle", .noMatch),
    ("parler", .subjonctifPrésent(.firstSingular), "qu'je parle", .noMatch),
    ("complaire", .passéComposé(.thirdPlural), "elles se sont complu", .totalMatch),
    ("complaire", .passéComposé(.thirdPlural), "elles se sont complues", .noMatch),
    ("entre-nuire", .plusQueParfait(.thirdPlural), "s'étaient entre-nui", .totalMatch),
    ("arroger", .passéComposé(.firstSingular), "je me suis arrogé", .totalMatch)
  ])
  func gradesAnswer(infinitif: String, tense: Tense, answer: String, expected: ConjugationResult) throws {
    #expect(try grade(infinitif, tense, answer).result == expected)
  }

  @Test(arguments: [
    ("connaître", Tense.indicatifPrésent(.thirdSingular), "il connait", "connaÎt"),
    ("céder", .futurSimple(.firstSingular), "je cèderai", "céderai"),
    ("étiqueter", .indicatifPrésent(.firstSingular), "j'étiquète", "étiquetTe"),
    ("léguer", .futurSimple(.firstSingular), "je lèguerai", "léguerai"),
    ("hypothéquer", .conditionnelPrésent(.firstPlural), "nous hypothèquerions", "hypothéquerions"),
    ("aller", .participePassé, "allées", "allé"),
    ("manœuvrer", .indicatifPrésent(.firstSingular), "manoeuvre", "manœuvre")
  ])
  func showsTheAppsSpellingOfAVariant(infinitif: String, tense: Tense, answer: String, shown: String) throws {
    #expect(try grade(infinitif, tense, answer) == AnswerGrade(result: .totalMatch, shownSpelling: shown))
  }

  /// The vous singular and the six verbs with avoir are shown in the app's spelling too, whose
  /// letters the conjugator may mark: êtes allées, suis montée.
  @Test(arguments: [
    ("aller", Tense.passéComposé(.secondPlural), "vous êtes allée", "êtes allées"),
    ("monter", .passéComposé(.firstSingular), "j'ai monté", "suis montée"),
    ("demeurer", .passéComposé(.firstSingular), "j'ai demeuré", "suis demeurée")
  ])
  func showsTheAppsSpellingInLowercase(infinitif: String, tense: Tense, answer: String, shown: String) throws {
    #expect(try grade(infinitif, tense, answer).shownSpelling?.lowercased() == shown)
  }

  /// Agreement follows the pronoun-gender setting, and under "both" the singular persons are
  /// feminine and the plural masculine. Vous, which may address one person, takes the singular of
  /// the gender the setting gives it.
  @Test(arguments: [
    ("aller", PronounGender.masculine, Tense.passéComposé(.firstSingular), "je suis allé", ConjugationResult.totalMatch),
    ("aller", .masculine, .passéComposé(.firstSingular), "je suis allée", .noMatch),
    ("aller", .masculine, .passéComposé(.firstPlural), "nous sommes allés", .totalMatch),
    ("aller", .masculine, .passéComposé(.firstPlural), "nous sommes allées", .noMatch),
    ("aller", .masculine, .passéComposé(.secondPlural), "vous êtes allé", .totalMatch),
    ("aller", .masculine, .passéComposé(.secondPlural), "vous êtes allée", .noMatch),
    ("aller", .masculine, .passéComposé(.thirdSingular), "il est allé", .totalMatch),
    ("aller", .masculine, .passéComposé(.thirdPlural), "ils sont allés", .totalMatch),
    ("aller", .both, .passéComposé(.firstSingular), "je suis allée", .totalMatch),
    ("aller", .both, .passéComposé(.firstSingular), "je suis allé", .noMatch),
    ("aller", .both, .passéComposé(.thirdSingular), "elle est allée", .totalMatch),
    ("aller", .both, .passéComposé(.firstPlural), "nous sommes allés", .totalMatch),
    ("aller", .both, .passéComposé(.firstPlural), "nous sommes allées", .noMatch),
    ("aller", .both, .passéComposé(.secondPlural), "vous êtes allés", .totalMatch),
    ("aller", .both, .passéComposé(.secondPlural), "vous êtes allé", .totalMatch),
    ("aller", .both, .passéComposé(.secondPlural), "vous êtes allée", .noMatch),
    ("parler", .masculine, .passéComposé(.firstSingular), "j'ai parlé", .totalMatch),
    ("parler", .both, .passéComposé(.firstPlural), "nous avons parlé", .totalMatch),
    ("complaire", .masculine, .passéComposé(.thirdPlural), "ils se sont complu", .totalMatch),
    ("souvenir", .both, .passéComposé(.firstSingular), "je me suis souvenue", .totalMatch),
    ("monter", .masculine, .passéComposé(.firstSingular), "j'ai monté", .totalMatch)
  ])
  func gradesUnderEveryGenderSetting(infinitif: String, pronounGender: PronounGender, tense: Tense, answer: String, expected: ConjugationResult) throws {
    #expect(try grade(infinitif, tense, answer, pronounGender).result == expected)
  }

  @Test func showsNoSpellingForTheAppsOwn() throws {
    #expect(try grade("connaître", .indicatifPrésent(.thirdSingular), "connaît").shownSpelling == nil)
  }
}
