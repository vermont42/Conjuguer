//
//  VerbOpeningTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/28/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// Which ways to a verb's page restart its key conjugations: only search's (Josh, 2026-11-27).
@MainActor
@Suite(.serialized, .testWorld)
struct VerbOpeningTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    return calendar
  }()

  /// Day `day` of 2026-11, at noon UTC.
  private func date(_ day: Int) -> Date {
    Self.calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: 12)) ?? .distantPast
  }

  private func verb(_ key: String) throws -> Verb {
    try #require(Verb.verbs[key])
  }

  private func url(_ string: String) throws -> URL {
    try #require(URL(string: string))
  }

  /// venir's three key conjugations answered right on the 1st, 4th, 11th, and 25th, which leaves
  /// each in the fifth box, due on December 25th.
  private func practiceWithVenirInTheFifthBox() throws -> PracticeStore {
    let practice = PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
    let venir = try verb("venir")
    for day in [1, 4, 11, 25] {
      for tense in [Tense.indicatifPrésent(.thirdSingular), .passéComposé(.thirdSingular), .futurSimple(.thirdSingular)] {
        practice.recordAnswer(verb: venir, tense: tense, answer: .right, at: date(day))
      }
    }
    return practice
  }

  /// Drives the page's first appearance as `VerbView` does, and performs the open it records.
  private func open(_ destination: VerbDestination, in practice: PracticeStore, at day: Int) {
    let tracker = VerbVisitTracker(source: destination.source, opening: destination.opening) { self.date(day) }
    for case .recordOpen(let opening) in tracker.pageAppeared() {
      practice.recordLookup(destination.verb, opening: opening, at: date(day))
    }
  }

  private func boxes(of verb: Verb, in practice: PracticeStore) -> [Int?] {
    PracticeItem.keyConjugations(of: verb).map { practice.record.entry(for: $0)?.schedule.box }
  }

  @Test(arguments: [
    (AnalyticsSource.quizCorrection, VerbOpening.visit, [4, 4, 4]),
    (.reviewCard, .visit, [4, 4, 4]),
    (.myVerbs, .visit, [4, 4, 4]),
    (.related, .visit, [4, 4, 4]),
    (.list, .visit, [4, 4, 4]),
    (.modelPage, .visit, [4, 4, 4]),
    (.infoLink, .visit, [4, 4, 4]),
    (.mastery, .visit, [4, 4, 4]),
    (.recent, .visit, [4, 4, 4]),
    (.browse, .visit, [4, 4, 4]),
    (.widget, .visit, [4, 4, 4]),
    (.spotlight, .visit, [4, 4, 4]),
    (.sharedLink, .visit, [4, 4, 4]),
    (.search, .lookup, [0, 0, 0]),
    (.searchGuess, .lookup, [0, 0, 0]),
    (.lookup, .lookup, [0, 0, 0])
  ])
  func onlyALookupRestartsAVerbInTheFifthBox(source: AnalyticsSource, opening: VerbOpening, boxes expected: [Int]) throws {
    let practice = try practiceWithVenirInTheFifthBox()
    let venir = try verb("venir")
    #expect(boxes(of: venir, in: practice) == [4, 4, 4])

    open(VerbDestination(verb: venir, source: source, opening: opening), in: practice, at: 27)

    #expect(boxes(of: venir, in: practice) == expected)
  }

  @Test func aVisitEntersANewVerbInTheFirstBox() throws {
    let practice = PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
    let prendre = try verb("prendre")

    open(VerbDestination(verb: prendre, source: .widget, opening: .visit), in: practice, at: 1)

    #expect(boxes(of: prendre, in: practice) == [0, 0, 0])
    #expect(practice.dueItems(at: date(2)).count == 3)
  }

  /// A miss of il viendra, then the correction's link: the two stems not missed keep their box.
  @Test func aCorrectionsLinkLeavesTheStemsThatWereNotMissed() throws {
    let practice = try practiceWithVenirInTheFifthBox()
    let venir = try verb("venir")
    practice.recordAnswer(verb: venir, tense: .futurSimple(.thirdSingular), answer: .wrong, at: date(26))

    open(VerbDestination(verb: venir, source: .quizCorrection, opening: .visit, marks: MarkedConjugations(tenses: [.futurSimple(.thirdSingular)])), in: practice, at: 26)

    #expect(boxes(of: venir, in: practice) == [4, 4, 0])
  }

  @Test func aReturnToThePageRecordsNothing() throws {
    let tracker = VerbVisitTracker(source: .search, opening: .lookup)
    #expect(tracker.pageAppeared().contains(.recordOpen(.lookup)))
    _ = tracker.pageDisappeared()
    #expect(!tracker.pageAppeared().contains { if case .recordOpen = $0 { true } else { false } })
  }

  @Test func searchsResultIsALookupAndARecentVerbAVisit() throws {
    let verbs = Verb.verbs.values.sorted { ($0.frequency, $0.id) < ($1.frequency, $1.id) }
    let search = VerbSearchModel(verbs: verbs, analytics: AnalyticsSpy(), soundPlayer: SoundPlayerDummy())
    search.text = "venir"
    let result = try #require(search.results.first)

    #expect(search.open(result).opening == .lookup)
    #expect(search.openForReturn(recents: [try verb("aller")])?.opening == .lookup)

    let empty = VerbSearchModel(verbs: verbs, analytics: AnalyticsSpy(), soundPlayer: SoundPlayerDummy())
    #expect(empty.openForReturn(recents: [try verb("aller")]) == VerbDestination(verb: try verb("aller"), source: .recent, opening: .visit))
  }

  @Test func theReviewCardsOpenIsAVisit() throws {
    let practice = PracticeStore(getterSetter: GetterSetterFake(), calendar: Self.calendar)
    practice.recordLookup(try verb("venir"), opening: .lookup, at: date(1))
    let card = ReviewCardModel(practice: practice, analytics: AnalyticsSpy()) { self.date(3) }
    card.listAppeared(isSuppressed: false)

    #expect(card.open()?.opening == .visit)
  }

  /// Look Up a Verb reaches the page through a link, which says that the open is a lookup.
  @Test func lookUpAVerbsLinkIsALookupAndEveryOtherLinkAVisit() throws {
    let lookup = VerbLookup(word: "vais", verbs: Array(Verb.verbs.values))
    #expect(lookup.destination.url.absoluteString == "conjuguer://verb/aller?source=lookup&match=vais&opening=lookup")
    let router = SceneRouter()
    router.handleURL(lookup.destination.url)
    #expect(router.routedVerb?.opening == .lookup)

    for link in ["conjuguer://verb/aller?source=widget", "conjuguer://verb/aller?source=spotlight", "conjuguer://verb/aller", "conjuguer://verb/aller?opening=bogus"] {
      router.handleURL(try url(link))
      #expect(router.routedVerb?.opening == .visit, "\(link)")
    }
  }
}

private struct SoundPlayerDummy: SoundPlayer {
  func setup() {}
  func play(_ sound: Sound, shouldDebounce: Bool, volume: Float) {}
  func warmUpSounds() {}
  func startMusic() {}
  func stopMusic() {}
}
