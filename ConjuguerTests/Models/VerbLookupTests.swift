//
//  VerbLookupTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/22/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
struct VerbLookupTests {
  private func lookup(_ word: String) -> VerbLookup {
    VerbLookup(word: word, verbs: Array(Verb.verbs.values))
  }

  private func verb(_ key: String) throws -> Verb {
    try #require(Verb.verbs[key])
  }

  private func conjugatedVerbs(_ found: VerbLookup) -> [String] {
    found.findings.compactMap { finding in
      if case .conjugation(_, let verb) = finding {
        return verb.infinitif
      }
      return nil
    }
  }

  @Test func testAnInfinitiveOpensItsPageUnmarked() throws {
    let found = lookup("aller")
    #expect(found.findings == [.infinitive(try verb("aller"))])
    #expect(found.destination == .verb(.key("aller"), source: .lookup, opening: .lookup))
  }

  @Test func testAnInfinitivesAnswerGivesItsKeyConjugations() {
    #expect(lookup("aller").answer(pronounGender: .masculine).hasSuffix(": va · est allé · ira"))
  }

  @Test func testAPronominalVerbIsNamedWithItsPronoun() {
    let answer = lookup("se souvenir").answer(pronounGender: .masculine)
    #expect(answer.hasPrefix("se souvenir, “"))
    #expect(answer.hasSuffix(": se souvient · s'est souvenu · se souviendra"))
  }

  @Test func testAConjugationOpensItsVerbOnTheMatch() {
    let found = lookup("vais")
    #expect(conjugatedVerbs(found) == ["aller"])
    #expect(found.destination == .verb(.key("aller"), source: .lookup, match: "vais", opening: .lookup))
  }

  @Test func testTheAnswerNamesTheCellsAndTheVerb() {
    #expect(lookup("vais").answer(pronounGender: .masculine) == "vais\u{202F}: Indicatif Présent (je) of aller")
  }

  @Test func testAConjugationOfTwoVerbsNamesBothAndOpensTheSearch() {
    let found = lookup("suis")
    #expect(Set(conjugatedVerbs(found)) == ["être", "suivre"])
    #expect(found.destination == .search(text: "suis", source: .lookup))
    #expect(found.answer(pronounGender: .masculine).components(separatedBy: "\n").count == 2)
  }

  @Test func testAFoldedConjugationAnswersInTheAppsSpelling() {
    let found = lookup("etait")
    #expect(conjugatedVerbs(found) == ["être"])
    #expect(found.destination == .verb(.key("être"), source: .lookup, match: "était", opening: .lookup))
  }

  @Test func testAPronominalCompoundOpensTheAvoirVerbOnItsCell() throws {
    let found = lookup("je me suis levé")
    #expect(conjugatedVerbs(found) == ["lever"])
    guard case .verb(_, _, let match?, _) = found.destination else {
      Issue.record("Expected a verb link with a match, found \(found.destination)")
      return
    }
    let marks = try #require(MarkedConjugations(text: match, on: try verb("lever")))
    #expect(marks.contains(.passéComposé(.firstSingular)))
  }

  @Test func testAnEnglishMeaningNamesItsFirstVerbAndOpensTheSearch() throws {
    let found = lookup("go")
    guard case .otherMatches(let first, let count) = found.findings.first else {
      Issue.record("Expected other matches, found \(found.findings)")
      return
    }
    #expect(first == (try verb("aller")))
    #expect(count > 1)
    #expect(found.destination == .search(text: "go", source: .lookup))
  }

  @Test func testAMisspellingOffersTheGuess() throws {
    #expect(lookup("venier").findings == [.guess(try verb("venir"), conjugation: nil)])
    #expect(lookup("venier").answer(pronounGender: .masculine).hasSuffix("Perhaps you meant venir."))
  }

  @Test(arguments: ["pêcher", "pécher", "brûler", "bruler", "coûter", "couter"])
  func testAnInfinitiveWithAnAccentTwinOpensItsOwnPage(infinitif: String) throws {
    let found = lookup(infinitif)
    #expect(found.findings == [.infinitive(try verb(infinitif))])
    #expect(found.destination == .verb(.key(infinitif), source: .lookup, opening: .lookup))
  }

  @Test func testAnUnaccentedSpellingOfTwoVerbsNamesBoth() throws {
    let found = lookup("pecher")
    #expect(found.findings.count == 2)
    #expect(found.findings.contains(.infinitive(try verb("pêcher"))))
    #expect(found.findings.contains(.infinitive(try verb("pécher"))))
    #expect(found.destination == .search(text: "pecher", source: .lookup))
  }

  @Test func testAConjugationOfBothEntriesOfADoubledInfinitiveTellsThemApart() {
    let lines = lookup("haïssons").answer(pronounGender: .masculine).components(separatedBy: "\n")
    #expect(lines.count == 2)
    #expect(Set(lines).count == 2)
    #expect(lines.contains { $0.hasSuffix("of haïr (France)") })
    #expect(lines.contains { $0.hasSuffix("of haïr (Québec)") })
  }

  @Test func testAPronounAloneGetsNoGuess() {
    #expect(lookup("nous").findings == [.nothing])
  }

  @Test func testNonsenseFindsNothingAndOpensTheTrimmedSearch() {
    let found = lookup("  xyzzyq ")
    #expect(found.findings == [.nothing])
    #expect(found.destination == .search(text: "xyzzyq", source: .lookup))
  }
}
