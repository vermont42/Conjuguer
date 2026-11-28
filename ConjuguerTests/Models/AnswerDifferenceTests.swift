//
//  AnswerDifferenceTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Testing

@MainActor
struct AnswerDifferenceTests {
  @Test func aMissingAccentIsMarkedOnBothSides() {
    let difference = AnswerDifference.between(given: "parle", expected: "parlé")
    #expect(difference.givenMarks == [false, false, false, false, true])
    #expect(difference.expectedMarks == [false, false, false, false, true])
    #expect(difference.expectedMarkedLetters == ["é"])
  }

  @Test func aMissingLetterIsMarkedOnlyInTheRightAnswer() {
    let difference = AnswerDifference.between(given: "finisons", expected: "finissons")
    #expect(!difference.givenMarks.contains(true))
    #expect(difference.expectedMarkedLetters == ["s"])
  }

  @Test func anExtraLetterIsMarkedOnlyInTheLearnersAnswer() {
    let difference = AnswerDifference.between(given: "parlee", expected: "parle")
    #expect(difference.givenMarks.filter { $0 }.count == 1)
    #expect(!difference.expectedMarks.contains(true))
  }

  @Test func aSwapMarksBothLettersOnBothSides() {
    let difference = AnswerDifference.between(given: "ecrivias", expected: "écrivais")
    #expect(difference.givenMarks == [true, false, false, false, false, true, true, false])
    #expect(difference.expectedMarkedLetters == ["é", "a", "i"])
  }

  @Test func aRedLetterIsNotADifference() {
    let difference = AnswerDifference.between(given: "suis allée", expected: "SUis allée")
    #expect(!difference.givenMarks.contains(true))
    #expect(!difference.expectedMarks.contains(true))
    #expect(difference.expected == "SUis allée")
  }

  @Test func anEmptyAnswerMarksEveryLetter() {
    let difference = AnswerDifference.between(given: "", expected: "irai")
    #expect(difference.givenMarks.isEmpty)
    #expect(difference.expectedMarks == [true, true, true, true])
  }

  @Test func theTypedPronounIsDropped() throws {
    let difference = AnswerDifference.nearest(answer: "Je parlais", correctAnswers: "parle", verb: try #require(Verb.verbs["parler"]), tense: .indicatifPrésent(.firstSingular))
    #expect(difference.given == "parlais")
    #expect(difference.expected == "parle")
  }

  @Test func aPronominalVerbsReflexivePronounIsDropped() throws {
    let souvenir = try #require(Verb.verbs["souvenir"])
    let present = AnswerDifference.nearest(answer: "je me souvient", correctAnswers: "souviens", verb: souvenir, tense: .indicatifPrésent(.firstSingular))
    #expect(present.given == "souvient")
    #expect(present.expectedMarkedLetters == ["s"])

    let imperative = AnswerDifference.nearest(answer: "souvient-toi", correctAnswers: "souviens", verb: souvenir, tense: .impératif(.secondSingular))
    #expect(imperative.given == "souvient")
  }

  @Test func theNearestAlternateIsShown() throws {
    let difference = AnswerDifference.nearest(answer: "payes", correctAnswers: "paie/paye", verb: try #require(Verb.verbs["payer"]), tense: .indicatifPrésent(.firstSingular))
    #expect(difference.expected == "paye")
  }

  @Test func theFirstAlternateWinsATie() throws {
    let difference = AnswerDifference.nearest(answer: "x", correctAnswers: "paie/paye", verb: try #require(Verb.verbs["payer"]), tense: .indicatifPrésent(.firstSingular))
    #expect(difference.expected == "paie")
  }

  /// A spelling that grading accepts is no part of the error: connaitrons for connaîtront has
  /// only its s marked, and j'ai passées for je suis passée only its agreement.
  @Test func anAcceptedSpellingIsNotMarked() throws {
    let connaître = try #require(Verb.verbs["connaître"])
    let futur = Tense.futurSimple(.thirdPlural)
    let connaîtront = try #require(Conjugator.conjugatedString(infinitif: "connaître", tense: futur, extraLetters: nil, pronounGender: .feminine))
    let difference = AnswerDifference.nearest(answer: "connaitrons", correctAnswers: connaîtront, verb: connaître, tense: futur)
    #expect(difference.givenMarks == Array(repeating: false, count: 10) + [true])
    #expect(difference.expectedMarkedLetters == ["t"])

    let passer = try #require(Verb.verbs["passer"])
    let passéComposé = Tense.passéComposé(.firstSingular)
    let suisPassée = try #require(Conjugator.conjugatedString(infinitif: "passer", tense: passéComposé, extraLetters: nil, pronounGender: .feminine))
    let agreement = AnswerDifference.nearest(answer: "j'ai passées", correctAnswers: suisPassée, verb: passer, tense: passéComposé)
    #expect(agreement.given == "ai passées")
    #expect(agreement.givenMarks.filter { $0 }.count == 2)
    #expect(agreement.expectedMarkedLetters.isEmpty)
  }
}
