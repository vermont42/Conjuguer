//
//  AnswerSpellingTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/22/26.
//

@testable import Conjuguer
import Testing

@MainActor
struct AnswerSpellingTests {
  @Test(arguments: [
    ("  parle ", "parle"),
    ("J’ai   parlé", "j'ai parlé"),
    ("SUIS\tallée", "suis allée"),
    ("va !", "va"),
    ("parle!", "parle"),
    ("je parle .", "je parle"),
    (" ! ", "")
  ])
  func normalizes(answer: String, expected: String) {
    #expect(AnswerSpelling.normalized(answer) == expected)
  }

  @Test(arguments: [
    ("je parle", Tense.indicatifPrésent(.firstSingular), "parler", "parle"),
    ("j'ai parlé", .passéComposé(.firstSingular), "parler", "ai parlé"),
    ("j' ai parlé", .passéComposé(.firstSingular), "parler", "ai parlé"),
    ("on parle", .indicatifPrésent(.thirdSingular), "parler", "parle"),
    ("elles parlent", .indicatifPrésent(.thirdPlural), "parler", "parlent"),
    ("nous sommes allés", .passéComposé(.firstPlural), "aller", "sommes allés"),
    ("je me souviens", .indicatifPrésent(.firstSingular), "souvenir", "souviens"),
    ("me souviens", .indicatifPrésent(.firstSingular), "souvenir", "souviens"),
    ("nous nous souvenons", .indicatifPrésent(.firstPlural), "souvenir", "souvenons"),
    ("il s'est souvenu", .passéComposé(.thirdSingular), "souvenir", "est souvenu"),
    ("souviens-toi", .impératif(.secondSingular), "souvenir", "souviens"),
    ("que je parle", .subjonctifPrésent(.firstSingular), "parler", "parle"),
    ("qu'il parle", .subjonctifPrésent(.thirdSingular), "parler", "parle"),
    ("qu’il parle", .subjonctifPrésent(.thirdSingular), "parler", "parle"),
    ("que j'aie parlé", .subjonctifPassé(.firstSingular), "parler", "aie parlé"),
    ("qu'elles se souviennent", .subjonctifPrésent(.thirdPlural), "souvenir", "souviennent")
  ])
  func stripsPronounsOfTheAskedPerson(answer: String, tense: Tense, key: String, expected: String) throws {
    let verb = try #require(Verb.verbs[key])
    #expect(AnswerSpelling.candidates(for: answer, tense: tense, verb: verb).contains(expected))
  }

  @Test(arguments: [
    ("tu parles", Tense.indicatifPrésent(.firstSingular), "parler", "parles"),
    ("je me parle", .indicatifPrésent(.firstSingular), "parler", "parle"),
    ("tu parle", .impératif(.secondSingular), "parler", "parle"),
    ("je parlé", .participePassé, "parler", "parlé"),
    ("parle-toi", .impératif(.secondSingular), "parler", "parle"),
    ("que je parle", .indicatifPrésent(.firstSingular), "parler", "parle")
  ])
  func keepsOtherPronouns(answer: String, tense: Tense, key: String, unexpected: String) throws {
    let verb = try #require(Verb.verbs[key])
    #expect(!AnswerSpelling.candidates(for: answer, tense: tense, verb: verb).contains(unexpected))
  }

  /// A pronoun French would not write is not stripped, and the reading records why, for the
  /// diagnosis to name.
  @Test(arguments: [
    ("je ai parlé", Tense.passéComposé(.firstSingular), "parler", "ai parlé", PronounReading.Error.unelided(pronoun: "je", elided: "j'")),
    ("j'parle", .indicatifPrésent(.firstSingular), "parler", "parle", .elidedBeforeConsonant(pronoun: "je", elided: "j'")),
    ("j'hais", .indicatifPrésent(.firstSingular), "haïr France", "hais", .elidedBeforeAspiratedH(pronoun: "je")),
    ("je me absente", .indicatifPrésent(.firstSingular), "absenter", "absente", .unelided(pronoun: "me", elided: "m'")),
    ("tu t'souviens", .indicatifPrésent(.secondSingular), "souvenir", "souviens", .elidedBeforeConsonant(pronoun: "te", elided: "t'")),
    ("il se est souvenu", .passéComposé(.thirdSingular), "souvenir", "est souvenu", .unelided(pronoun: "se", elided: "s'")),
    ("que il parle", .subjonctifPrésent(.thirdSingular), "parler", "parle", .unelided(pronoun: "que", elided: "qu'")),
    ("qu'je parle", .subjonctifPrésent(.firstSingular), "parler", "parle", .elidedBeforeConsonant(pronoun: "que", elided: "qu'")),
    ("je souviens", .indicatifPrésent(.firstSingular), "souvenir", "souviens", .droppedReflexive),
    ("elles souviennent", .subjonctifPrésent(.thirdPlural), "souvenir", "souviennent", .droppedReflexive)
  ])
  func readsAWrongPronounAsAnError(answer: String, tense: Tense, key: String, text: String, error: PronounReading.Error) throws {
    let verb = try #require(Verb.verbs[key])
    #expect(AnswerSpelling.readings(of: answer, tense: tense, verb: verb).contains(PronounReading(text: text, error: error)))
    #expect(!AnswerSpelling.candidates(for: answer, tense: tense, verb: verb).contains(text))
  }

  /// Nous and vous are both subject and reflexive, so "nous souvenons" may be the reflexive alone.
  @Test func nousAloneIsReadAsTheReflexive() throws {
    let verb = try #require(Verb.verbs["souvenir"])
    #expect(AnswerSpelling.candidates(for: "nous souvenons", tense: .indicatifPrésent(.firstPlural), verb: verb).contains("souvenons"))
  }
}
