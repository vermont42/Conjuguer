//
//  StandardVariantsTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/22/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
struct StandardVariantsTests {
  private func variants(_ infinitif: String, _ tense: Tense) throws -> [String] {
    let verb = try #require(Verb.verbs[infinitif])
    let conjugations = try #require(Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: .feminine))
    return conjugations
      .components(separatedBy: Tense.alternateConjugationSeparator)
      .flatMap { StandardVariants.variants(of: $0.lowercased(), verb: verb, tense: tense) }
  }

  @Test(arguments: [
    ("connaître", Tense.indicatifPrésent(.thirdSingular), "connait"),
    ("connaître", .futurSimple(.firstSingular), "connaitrai"),
    ("plaire", .indicatifPrésent(.thirdSingular), "plait"),
    ("gésir", .indicatifPrésent(.thirdSingular), "git"),
    ("accroître", .indicatifPrésent(.thirdSingular), "accroit"),
    ("mouvoir", .participePassé, "mu"),
    ("mouvoir", .passéComposé(.firstSingular), "ai mu"),
    ("redevoir", .participePassé, "redu"),
    ("traîner", .indicatifPrésent(.firstSingular), "traine"),
    ("traîner", .passéSimple(.firstPlural), "trainâmes"),
    ("étiqueter", .indicatifPrésent(.firstSingular), "étiquète"),
    ("étiqueter", .futurSimple(.thirdSingular), "étiquètera"),
    ("amonceler", .indicatifPrésent(.firstSingular), "amoncèle"),
    ("ruisseler", .conditionnelPrésent(.thirdPlural), "ruisselleraient"),
    ("ensorceler", .indicatifPrésent(.firstSingular), "ensorcelle"),
    ("cacheter", .futurSimple(.firstSingular), "cachetterai"),
    ("pelleter", .indicatifPrésent(.thirdSingular), "pellète"),
    ("céder", .futurSimple(.firstSingular), "cèderai"),
    ("léguer", .futurSimple(.firstSingular), "lèguerai"),
    ("déléguer", .conditionnelPrésent(.thirdSingular), "délèguerait"),
    ("hypothéquer", .futurSimple(.firstSingular), "hypothèquerai"),
    ("disséquer", .conditionnelPrésent(.firstPlural), "dissèquerions"),
    ("préférer", .conditionnelPrésent(.firstSingular), "préfèrerais"),
    ("régler", .conditionnelPrésent(.thirdPlural), "règleraient"),
    ("abréger", .futurSimple(.firstSingular), "abrègerai"),
    ("surseoir", .futurSimple(.firstSingular), "sursoirai"),
    ("absoudre", .participePassé, "absout"),
    ("dissoudre", .passéComposé(.thirdSingular), "a dissout"),
    ("interpeller", .indicatifPrésent(.firstPlural), "interpelons"),
    ("interpeller", .participePassé, "interpelé"),
    ("arguer", .indicatifPrésent(.firstSingular), "argüe"),
    ("caqueter", .indicatifPrésent(.thirdSingular), "caquette"),
    ("vouloir", .impératif(.firstPlural), "veuillons"),
    ("vouloir", .subjonctifPrésent(.secondPlural), "veuilliez"),
    ("éclore", .indicatifPrésent(.thirdSingular), "éclôt"),
    ("enclore", .indicatifPrésent(.thirdSingular), "enclôt"),
    ("passer", .passéComposé(.firstSingular), "ai passé"),
    ("passer", .plusQueParfait(.thirdPlural), "avaient passé"),
    ("passer", .passéSurcomposé(.firstPlural), "avons eu passé"),
    ("passer", .impératifPassé(.secondSingular), "aie passé")
  ])
  func acceptsVariant(infinitif: String, tense: Tense, variant: String) throws {
    #expect(try variants(infinitif, tense).contains(variant))
  }

  @Test(arguments: [
    ("venir", Tense.passéSimple(.firstPlural), "vinmes"),
    ("passer", .passéComposé(.firstSingular), "ai passée"),
    ("passer", .indicatifPrésent(.firstSingular), "ai passé"),
    ("monter", .passéComposé(.firstSingular), "ai monté"),
    ("aller", .passéComposé(.firstSingular), "ai allé"),
    ("venir", .subjonctifImparfait(.thirdSingular), "vint"),
    ("être", .subjonctifImparfait(.thirdSingular), "fut"),
    ("dire", .passéSimple(.secondPlural), "dites"),
    ("avoir", .subjonctifPlusQueParfait(.thirdSingular), "eut parlé"),
    ("devoir", .participePassé, "du"),
    ("devoir", .passéComposé(.firstSingular), "ai du"),
    ("croître", .indicatifPrésent(.thirdSingular), "croit"),
    ("croître", .participePassé, "cru"),
    ("jeûner", .indicatifPrésent(.firstSingular), "jeune"),
    ("être", .indicatifPrésent(.secondPlural), "etes"),
    ("clore", .indicatifPrésent(.thirdSingular), "clot"),
    ("appeler", .indicatifPrésent(.firstSingular), "appèle"),
    ("rappeler", .futurSimple(.firstSingular), "rappèlerai"),
    ("jeter", .indicatifPrésent(.firstSingular), "jète"),
    ("projeter", .indicatifPrésent(.firstSingular), "projète"),
    ("interpeller", .indicatifPrésent(.firstSingular), "interpele"),
    ("interpeller", .futurSimple(.firstSingular), "interpelerai"),
    ("créer", .futurSimple(.firstSingular), "crèerai"),
    ("réserver", .futurSimple(.firstSingular), "rèserverai"),
    ("céder", .indicatifPrésent(.firstPlural), "cèdons"),
    ("harceler", .indicatifPrésent(.firstSingular), "harcelle"),
    ("acheter", .indicatifPrésent(.firstSingular), "achette"),
    ("geler", .futurSimple(.firstSingular), "gellerai"),
    ("vouloir", .indicatifPrésent(.firstPlural), "veuillons"),
    ("dissoudre", .indicatifPrésent(.firstSingular), "dissout"),
    ("dissoudre", .indicatifPrésent(.secondSingular), "dissout"),
    ("dissoudre", .impératif(.secondSingular), "dissout"),
    ("absoudre", .indicatifPrésent(.firstSingular), "absout"),
    ("absoudre", .indicatifPrésent(.secondSingular), "absout"),
    ("absoudre", .impératif(.secondSingular), "absout")
  ])
  func rejectsNonVariant(infinitif: String, tense: Tense, nonVariant: String) throws {
    #expect(try !variants(infinitif, tense).contains(nonVariant))
  }

  @Test func passerIsRightWithAvoirAndShowsItsÊtreSpelling() throws {
    let verb = try #require(Verb.verbs["passer"])
    let tense = Tense.passéComposé(.firstSingular)
    let correctAnswers = try #require(Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: nil, pronounGender: .feminine))
    let grade = ConjugationResult.grade(proposedAnswer: "j'ai passé", correctAnswers: correctAnswers, verb: verb, tense: tense)
    #expect(grade.result == .totalMatch)
    #expect(grade.shownSpelling == correctAnswers)
  }

  /// A misspelled or renamed infinitive in these lists drops no variant. It makes one: the verb
  /// leaves `traditionallyOpenE`, and il achette is accepted.
  @Test func everyNamedInfinitiveIsAVerb() {
    let infinitives = Set(Verb.verbs.values.map(\.infinitif))
    let named = StandardVariants.namedInfinitives.union(AnswerDiagnosis.namedInfinitives)
    #expect(named.count > 40)
    #expect(named.subtracting(infinitives).isEmpty, "\(named.subtracting(infinitives).sorted())")
  }
}
