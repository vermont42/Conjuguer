//
//  LocalizationTests.swift
//  ConjuguerTests
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
struct LocalizationTests {
  @Test func formatStyleStringsSubstituteValues() {
    #expect(L.QuizView.score(42) == "Score: 42")
    #expect(L.QuizView.bestScore(7) == "Best score: 7")
    #expect(L.QuizView.elapsed(seconds: 90) == "Elapsed: 90 seconds")
    #expect(L.QuizView.progress(3, of: 30) == "3 out of 30")
    #expect(L.ResultsView.correct(12, of: 30) == "Correct: 12 / 30")
    #expect(L.ResultsView.secondTry(2) == "Second Try: 2")
    #expect(L.ResultsView.time("1:23") == "Time: 1:23")
  }

  @Test func verbsUsingSelectsSingularOrPlural() {
    #expect(L.ModelView.verbsUsing(count: 1) == "Verb Using This Model")
    #expect(L.ModelView.verbsUsing(count: 0) == "Verb Using This Model")
    #expect(L.ModelView.verbsUsing(count: 2) == "Verbs Using This Model")
    #expect(L.ModelView.verbsUsing(count: 47) == "Verbs Using This Model")
  }

  @Test func elapsedAndMoreVerbsSelectTheirPluralForm() {
    #expect(L.QuizView.elapsed(seconds: 1) == "Elapsed: 1 second")
    #expect(L.QuizView.elapsed(seconds: 0) == "Elapsed: 0 seconds")
    #expect(L.PracticeSet.moreVerbs(1) == "and 1 more")
  }

  // French takes the singular for 0 and 1: "Écoulé : 0 seconde", "et 1 autre".
  @Test(arguments: [
    ("QuizView.elapsed", 0, "Écoulé\u{202F}: 0 seconde"),
    ("QuizView.elapsed", 1, "Écoulé\u{202F}: 1 seconde"),
    ("QuizView.elapsed", 2, "Écoulé\u{202F}: 2 secondes"),
    ("PracticeSet.moreVerbs", 1, "et 1 autre"),
    ("PracticeSet.moreVerbs", 13, "et 13 autres")
  ])
  func frenchPluralsFollowFrenchRules(key: String, count: Int, expected: String) throws {
    let path = try #require(Bundle.main.path(forResource: "fr", ofType: "lproj"))
    let french = try #require(Bundle(path: path))
    let format = french.localizedString(forKey: key, value: nil, table: nil)
    #expect(String(format: format, locale: Locale(identifier: "fr_FR"), count) == expected)
  }

  @Test func ratingsPluralSelectsOneOrOther() {
    #expect(L.RatingsFetcher.ratings(count: 1) == "There is one rating for this version of Conjuguer.")
    #expect(L.RatingsFetcher.ratings(count: 5) == "There are 5 ratings for this version of Conjuguer.")
  }
}
