//
//  DefectGroupTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 6/15/26.
//

@testable import Conjuguer
import Testing

@MainActor
struct DefectGroupTests {
  private func group(doesntUse: String) -> DefectGroup {
    DefectGroup(id: "test", descriptionEn: "en", descriptionFr: "fr", usesOnly: nil, doesntUse: doesntUse)
  }

  private func group(usesOnly: String) -> DefectGroup {
    DefectGroup(id: "test", descriptionEn: "en", descriptionFr: "fr", usesOnly: usesOnly, doesntUse: nil)
  }

  @Test func aGroupWithoutTheParticipeHasNoCompoundTense() {
    let defectGroup = group(doesntUse: "pp")
    #expect(defectGroup.isDefectiveForTense(.participePassé))
    #expect(defectGroup.isDefectiveForTense(.passéComposé(.thirdSingular)))
    #expect(defectGroup.isDefectiveForTense(.impératifPassé(.secondSingular)))
    #expect(!defectGroup.isDefectiveForTense(.indicatifPrésent(.thirdSingular)))
    #expect(!defectGroup.isDefectiveForTense(.participePrésent))
  }

  /// A group that lists what it uses and leaves out the participe passé has no compound tense
  /// either, even in a person it uses.
  @Test func aGroupUsingOnlyPersonsWithoutTheParticipeHasNoCompoundTense() {
    let defectGroup = group(usesOnly: "rr,3s,3p")
    #expect(defectGroup.isDefectiveForTense(.participePassé))
    #expect(defectGroup.isDefectiveForTense(.passéComposé(.thirdSingular)))
    #expect(defectGroup.isDefectiveForTense(.plusQueParfait(.thirdPlural)))
    #expect(!defectGroup.isDefectiveForTense(.indicatifPrésent(.thirdSingular)))
    #expect(!defectGroup.isDefectiveForTense(.imparfait(.thirdPlural)))
    #expect(!defectGroup.isDefectiveForTense(.participePrésent))
  }

  // Seoir and messeoir are group 18, paître group 20, and bruire group 4, none of which uses the
  // participe passé, so "il a sis", "il avait pu", and "il a brui" are not French.
  @Test(arguments: ["seoir", "messeoir", "paître", "bruire"])
  func seoirAndPaîtreHaveNoCompoundTense(infinitif: String) throws {
    let verb = try #require(Verb.verbs[infinitif])
    let defectGroup = try #require(verb.defectGroupId.flatMap { DefectGroup.defectGroups[$0] })
    for tense in Tense.allConcreteCases where tense.isCompound {
      #expect(defectGroup.isDefectiveForTense(tense), "\(infinitif): \(tense)")
    }
    #expect(!defectGroup.isDefectiveForTense(.indicatifPrésent(.thirdSingular)))
  }

  @Test func testH2PMarksSecondPluralImpératifPassé() {
    let defectGroup = group(doesntUse: "h2p")
    #expect(
      defectGroup.isDefectiveForTense(.impératifPassé(.secondPlural)),
      "h2p must mark the second-plural (vous) impératif passé defective."
    )
    #expect(
      !defectGroup.isDefectiveForTense(.impératifPassé(.firstPlural)),
      "h2p must not mark the first-plural (nous) impératif passé — that's h1p's row."
    )
  }

  @Test func testH2PMarksSecondPluralImpératif() {
    let defectGroup = group(doesntUse: "h2p")
    #expect(defectGroup.isDefectiveForTense(.impératif(.secondPlural)))
  }

  @Test func testH1PMarksFirstPlural() {
    let defectGroup = group(doesntUse: "h1p")
    #expect(defectGroup.isDefectiveForTense(.impératif(.firstPlural)))
    #expect(defectGroup.isDefectiveForTense(.impératifPassé(.firstPlural)))
    #expect(!defectGroup.isDefectiveForTense(.impératifPassé(.secondPlural)))
  }

  @Test func testClorePatternStrikesBothImpératifPasséPlurals() {
    let defectGroup = group(doesntUse: "h1p,h2p")
    #expect(defectGroup.isDefectiveForTense(.impératifPassé(.firstPlural)))
    #expect(defectGroup.isDefectiveForTense(.impératifPassé(.secondPlural)))
  }

  @Test func testFAMarksEveryFuturSimplePerson() {
    let defectGroup = group(doesntUse: "fA")
    for personNumber in PersonNumber.allCases {
      #expect(defectGroup.isDefectiveForTense(.futurSimple(personNumber)))
    }
    #expect(!defectGroup.isDefectiveForTense(.indicatifPrésent(.firstSingular)))
  }

  @Test func testBarePersonCodeMarksEveryTenseForThatPerson() {
    let defectGroup = group(doesntUse: "1s")
    #expect(defectGroup.isDefectiveForTense(.indicatifPrésent(.firstSingular)))
    #expect(defectGroup.isDefectiveForTense(.passéComposé(.firstSingular)))
    #expect(!defectGroup.isDefectiveForTense(.indicatifPrésent(.secondSingular)))
  }

  @Test func testUsesOnlyImpératifDoesNotMirrorToPassé() {
    let defectGroup = group(usesOnly: "h2p")
    #expect(!defectGroup.isDefectiveForTense(.impératif(.secondPlural)))
    #expect(defectGroup.isDefectiveForTense(.impératifPassé(.secondPlural)))
  }
}
