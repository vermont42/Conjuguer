//
//  PracticeRecordTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/23/26.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
struct PracticeRecordTests {
  private static let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
    return calendar
  }()

  private var calendar: Calendar {
    Self.calendar
  }

  /// Day `day` of 2026-11, at `hour` UTC.
  private func date(_ day: Int, hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: 2026, month: 11, day: day, hour: hour)) ?? .distantPast
  }

  private func startOf(_ day: Int) -> Date {
    date(day, hour: 0)
  }

  private let imparfaitTu = PracticeItem.pattern(model: "1-1", tense: "imparfait", person: "ss", takesÊtre: false)
  private let participePassé = PracticeItem.pattern(model: "1-1", tense: "participe_passe", person: nil, takesÊtre: false)

  private func keys(_ verb: String) -> [PracticeItem] {
    PracticeItem.Stem.shown.map { .keyConjugation(verb: verb, stem: $0) }
  }

  private func verb(_ key: String) throws -> Verb {
    try #require(Verb.verbs[key])
  }

  private func store(_ getterSetter: GetterSetter = GetterSetterFake()) -> PracticeStore {
    PracticeStore(getterSetter: getterSetter, calendar: calendar)
  }

  @Test func anAnswerClimbsWhenDueAndStartsOverWhenWrong() {
    var record = PracticeRecord()

    record.recordAnswer(imparfaitTu, answer: .right, at: date(1), calendar: calendar)
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 1, due: startOf(4)))

    record.recordAnswer(imparfaitTu, answer: .right, at: date(2), calendar: calendar)
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 1, due: startOf(4)))

    record.recordAnswer(imparfaitTu, answer: .right, at: date(4), calendar: calendar)
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 2, due: startOf(11)))

    record.recordAnswer(imparfaitTu, answer: .wrong, at: date(5), calendar: calendar)
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 0, due: startOf(6)))
    #expect(record.entry(for: imparfaitTu)?.lastAnswerWasRight == false)
    #expect(record.entry(for: imparfaitTu)?.lastAnswered == date(5))
  }

  @Test func dueItemsComeLongestOverdueFirst() {
    var record = PracticeRecord()
    record.recordAnswer(imparfaitTu, answer: .wrong, at: date(3), calendar: calendar)
    record.recordAnswer(participePassé, answer: .wrong, at: date(1), calendar: calendar)
    record.recordLookup(keys("venir"), at: date(2), calendar: calendar)
    record.recordAnswer(.pattern(model: "2-1", tense: "imperatif", person: "sp", takesÊtre: false), answer: .right, at: date(9), calendar: calendar)

    #expect(record.dueItems(at: date(9)) == [participePassé] + keys("venir").sorted { $0.key < $1.key } + [imparfaitTu])
    #expect(record.dueItems(at: date(1)).isEmpty)
  }

  @Test func aLookupSendsKeyConjugationsBackToTheFirstBox() {
    var record = PracticeRecord()
    let futur = PracticeItem.keyConjugation(verb: "venir", stem: .futur)
    record.recordAnswer(futur, answer: .right, at: date(1), calendar: calendar)
    record.recordAnswer(futur, answer: .right, at: date(4), calendar: calendar)

    record.recordLookup(keys("venir"), at: date(6), calendar: calendar)

    for item in keys("venir") {
      #expect(record.entry(for: item)?.schedule == ReviewSchedule(box: 0, due: startOf(7)))
      #expect(record.entry(for: item)?.lastLookedUp == date(6))
    }
  }

  @Test func aLookupFromTheCardKeepsTheSchedule() {
    var record = PracticeRecord()
    record.recordLookup(keys("venir"), at: date(1), calendar: calendar)
    record.recordReview(keys("venir"), at: date(2), calendar: calendar)
    let reviewed = record.entry(for: keys("venir")[0])?.schedule

    record.recordLookup(keys("venir"), at: date(2), reschedules: false, calendar: calendar)

    #expect(reviewed == ReviewSchedule(box: 1, due: startOf(5)))
    #expect(record.entry(for: keys("venir")[0])?.schedule == reviewed)
  }

  @Test func aReviewMovesOnlyDueItemsAndNoneToMastery() {
    var record = PracticeRecord()
    let présent = keys("venir")[0]
    let passéComposé = keys("venir")[1]
    record.recordAnswer(présent, answer: .wrong, at: date(1), calendar: calendar)
    record.recordAnswer(passéComposé, answer: .right, at: date(1), calendar: calendar)

    record.recordReview([présent, passéComposé], at: date(2), calendar: calendar)
    #expect(record.entry(for: présent)?.schedule == ReviewSchedule(box: 1, due: startOf(5)))
    #expect(record.entry(for: passéComposé)?.schedule == ReviewSchedule(box: 1, due: startOf(4)))

    record.recordReview([présent, passéComposé], at: date(4), calendar: calendar)
    #expect(record.entry(for: présent)?.schedule == ReviewSchedule(box: 1, due: startOf(5)), "Not yet due, so it keeps its place.")
    #expect(record.entry(for: passéComposé)?.schedule == ReviewSchedule(box: 1, due: startOf(7)), "Due in the second box, so it waits out that box again.")
    #expect(record.masteryState(of: passéComposé) == .learning)
  }

  @Test func aRightReaskOrARepairedSlipLeavesAMissOnTheList() {
    var record = PracticeRecord()
    record.recordAnswer(imparfaitTu, answer: .wrong, at: date(1), calendar: calendar)

    record.recordAnswer(imparfaitTu, answer: .rightReask, at: date(1, hour: 13), calendar: calendar)
    #expect(record.missedItems() == [imparfaitTu])
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 0, due: startOf(2)))

    record.recordAnswer(imparfaitTu, answer: .repairedSlip, at: date(2), calendar: calendar)
    #expect(record.missedItems() == [imparfaitTu])
    #expect(record.entry(for: imparfaitTu)?.schedule == ReviewSchedule(box: 1, due: startOf(5)), "A slip's repair still raises the item.")

    record.recordAnswer(imparfaitTu, answer: .right, at: date(3), calendar: calendar)
    #expect(record.missedItems().isEmpty)
  }

  @Test func aRepairedDiagnosisStartsTheItemOverAsAMiss() {
    var record = PracticeRecord()
    let passéComposé = keys("aller")[1]
    record.recordAnswer(passéComposé, answer: .right, at: date(1), calendar: calendar)

    record.recordAnswer(passéComposé, answer: .repairedDiagnosis, at: date(4), calendar: calendar)

    #expect(record.entry(for: passéComposé)?.schedule == ReviewSchedule(box: 0, due: startOf(5)))
    #expect(record.missedItems() == [passéComposé])
  }

  @Test func aMissedCellIsClearedOnlyByARightFirstAnswerOnIt() {
    var record = PracticeRecord()
    let présent = keys("faire")[0]
    let vousFaites = Tense.indicatifPrésent(.secondPlural).cellKey
    record.recordAnswer(présent, answer: .wrong, at: date(1), cell: vousFaites, calendar: calendar)
    #expect(record.entry(for: présent)?.missedCell == vousFaites)

    record.recordAnswer(présent, answer: .right, at: date(2), cell: Tense.indicatifPrésent(.firstSingular).cellKey, calendar: calendar)
    record.recordAnswer(présent, answer: .repairedSlip, at: date(3), cell: vousFaites, calendar: calendar)
    record.recordAnswer(présent, answer: .rightReask, at: date(3), cell: vousFaites, calendar: calendar)
    #expect(record.missedItems() == [présent], "Only vous faites, answered right at the first attempt, clears the miss (Josh, 2026-11-28).")
    #expect(record.entry(for: présent)?.missedCell == vousFaites)

    record.recordAnswer(présent, answer: .right, at: date(4), cell: vousFaites, calendar: calendar)
    #expect(record.missedItems().isEmpty)
    #expect(record.entry(for: présent)?.missedCell == nil)
  }

  @Test func aRightAnswerThatCannotRaiseKeepsTheBox() {
    var record = PracticeRecord()
    let présent = keys("aller")[0]

    record.recordAnswer(présent, answer: .right, at: date(1), canRaise: false, calendar: calendar)
    #expect(record.entry(for: présent)?.schedule == ReviewSchedule(box: 0, due: startOf(2)))
    record.recordAnswer(présent, answer: .right, at: date(4), canRaise: false, calendar: calendar)
    #expect(record.entry(for: présent)?.schedule == ReviewSchedule(box: 0, due: startOf(2)))

    record.recordAnswer(présent, answer: .wrong, at: date(5), canRaise: false, calendar: calendar)
    #expect(record.entry(for: présent)?.schedule == ReviewSchedule(box: 0, due: startOf(6)))
  }

  @Test func jallaisAndThenAllantDoNotRaiseIlVa() throws {
    let practice = store()
    let aller = try verb("aller")
    let présent = keys("aller")[0]

    practice.recordAnswer(verb: aller, tense: .imparfait(.firstSingular), answer: .right, at: date(1))
    practice.recordAnswer(verb: aller, tense: .participePrésent, answer: .right, at: date(4))
    #expect(practice.record.entry(for: présent)?.schedule.box == 0)

    practice.recordAnswer(verb: aller, tense: .impératif(.secondSingular), answer: .right, at: date(5))
    #expect(practice.record.entry(for: présent)?.schedule.box == 1)
  }

  /// A record that an earlier build wrote, before entries remembered a missed cell, as JSON.
  @Test func aRecordWrittenBeforeTheMissedCellStillDecodes() throws {
    let json = #"{"entries":{"key:faire:present":{"schedule":{"box":1,"due":817776000},"lastAnswered":817700000,"lastAnswerWasRight":false,"lastLookedUp":817600000}}}"#
    let record = try #require(PracticeRecord(json: json))
    let présent = keys("faire")[0]
    let entry = try #require(record.entry(for: présent))

    #expect(entry.schedule == ReviewSchedule(box: 1, due: Date(timeIntervalSinceReferenceDate: 817_776_000)))
    #expect(entry.lastAnswered == Date(timeIntervalSinceReferenceDate: 817_700_000))
    #expect(entry.lastLookedUp == Date(timeIntervalSinceReferenceDate: 817_600_000))
    #expect(entry.missedCell == nil)
    #expect(entry.secondStemRight == nil)
    #expect(record.missedItems() == [présent])
  }

  @Test func aRightIlsFormIsRememberedUntilItsItemStartsOver() throws {
    let practice = store()
    let plaindre = try verb("plaindre")
    let présent = keys("plaindre")[0]
    let secondStem = { practice.record.entry(for: présent)?.secondStemRight }

    practice.recordAnswer(verb: plaindre, tense: .indicatifPrésent(.firstPlural), answer: .right, at: date(1))
    #expect(secondStem() == nil, "Nous plaignons shows the stem but is not the ils blank.")
    practice.recordAnswer(verb: plaindre, tense: .indicatifPrésent(.thirdPlural), answer: .repairedSlip, at: date(1))
    #expect(secondStem() == true)

    practice.recordAnswer(verb: plaindre, tense: .passéComposé(.thirdSingular), answer: .wrong, at: date(2))
    #expect(secondStem() == true, "The passé composé is an item of its own.")
    practice.recordAnswer(verb: plaindre, tense: .indicatifPrésent(.thirdSingular), answer: .wrong, at: date(2))
    #expect(secondStem() == nil)

    practice.recordAnswer(verb: plaindre, tense: .indicatifPrésent(.thirdPlural), answer: .right, at: date(3))
    #expect(secondStem() == true)
    practice.recordAnswer(verb: plaindre, tense: .indicatifPrésent(.thirdPlural), answer: .rightReask, at: date(3))
    practice.recordLookup(plaindre, opening: .visit, at: date(4))
    #expect(secondStem() == true, "A visit leaves the item where it was.")
    practice.recordLookup(plaindre, opening: .lookup, at: date(4))
    #expect(secondStem() == nil)

    let ouvrir = try verb("ouvrir")
    practice.recordAnswer(verb: ouvrir, tense: .indicatifPrésent(.thirdPlural), answer: .right, at: date(5))
    #expect(practice.record.entry(for: keys("ouvrir")[0])?.secondStemRight == nil, "Ouvrent shows no stem that ouvre does not.")
  }

  @Test func aMissedCellIsStoredByItsKey() throws {
    var record = PracticeRecord()
    record.recordAnswer(keys("faire")[0], answer: .wrong, at: Date(timeIntervalSinceReferenceDate: 0), cell: Tense.indicatifPrésent(.secondPlural).cellKey, calendar: calendar)

    let json = try #require(record.json)
    #expect(json.contains(#""missedCell":"indicatif_present:sp""#))
    #expect(PracticeRecord(json: json) == record)
  }

  @Test func theRecordSurvivesTheJSONRoundTrip() throws {
    var record = PracticeRecord()
    record.recordAnswer(imparfaitTu, answer: .wrong, at: date(1), calendar: calendar)
    record.recordLookup(keys("haïr France"), at: date(2), calendar: calendar)

    let json = try #require(record.json)
    #expect(PracticeRecord(json: json) == record)
  }

  @Test(arguments: [(10, 23, 0), (11, 0, 1), (13, 7, 3)])
  func daysBetweenCountsCalendarDays(day: Int, hour: Int, expected: Int) {
    #expect(WidgetDateHelper.daysBetween(date(10, hour: 22), and: date(day, hour: hour), in: calendar) == expected)
  }

  @Test func everyAnswerUpdatesItsItemAndSurvivesARelaunch() throws {
    let getterSetter = GetterSetterFake()
    let practice = store(getterSetter)
    practice.recordAnswer(verb: try verb("chanter"), tense: .imparfait(.secondSingular), answer: .wrong, at: date(1))

    let relaunched = store(getterSetter)
    let entry = relaunched.record.entry(for: imparfaitTu)
    #expect(entry?.schedule == ReviewSchedule(box: 0, due: startOf(2)))
    #expect(entry?.lastAnswerWasRight == false)
  }

  @Test func aLookupOfARegularVerbSchedulesNothing() throws {
    let practice = store()
    practice.recordLookup(try verb("parler"), opening: .visit, at: date(1))
    practice.recordLookup(try verb("attendre"), opening: .lookup, at: date(1))

    #expect(practice.isEmpty)
  }

  @Test func theCardOffersTheIrregularVerbLongestOverdueAndSaysHowItGotThere() throws {
    let practice = store()
    let venir = try verb("venir")
    practice.recordAnswer(verb: try verb("parler"), tense: .indicatifPrésent(.firstSingular), answer: .wrong, at: date(1))
    practice.recordLookup(venir, opening: .lookup, at: date(2))

    let offer = try #require(practice.cardOffer(at: date(5)))
    #expect(offer.verb == venir)
    #expect(offer.items == keys("venir").sorted { $0.key < $1.key })
    #expect(offer.daysSinceActivity == 3)
    #expect(offer.wasLookedUp)

    practice.recordAnswer(verb: venir, tense: .plusQueParfait(.firstSingular), answer: .wrong, at: date(6))
    let practiced = try #require(practice.cardOffer(at: date(8)))
    #expect(practiced.daysSinceActivity == 2)
    #expect(!practiced.wasLookedUp)
  }

  @Test func revealingTheCardRaisesItsVerbAndDismissingItHidesTheCardForTheDay() throws {
    let getterSetter = GetterSetterFake()
    let practice = store(getterSetter)
    let venir = try verb("venir")
    let prendre = try verb("prendre")
    practice.recordLookup(venir, opening: .lookup, at: date(1))
    practice.recordLookup(prendre, opening: .lookup, at: date(2))

    practice.recordReview(try #require(practice.cardOffer(at: date(3))), at: date(3))
    #expect(practice.cardOffer(at: date(3))?.verb == prendre)

    let due = practice.dueItems(at: date(3))
    practice.dismissCard(at: date(3))
    #expect(practice.cardOffer(at: date(3, hour: 23)) == nil)
    #expect(store(getterSetter).cardOffer(at: date(3, hour: 23)) == nil, "The dismissal survives a relaunch.")
    #expect(practice.dueItems(at: date(3)) == due, "Its items stay due for Review and the daily session.")
    #expect(Set(keys("prendre")).isSubset(of: practice.dueItems(at: date(3))))

    let next = try #require(practice.cardOffer(at: date(4)))
    #expect(next.verb == prendre)
    practice.recordReview(next, at: date(4))
    #expect(practice.cardOffer(at: date(5)) == nil)
    #expect(practice.cardOffer(at: date(6))?.verb == venir)
  }

  @Test func aResetForgetsTheCardsDismissal() throws {
    let practice = store()
    practice.recordLookup(try verb("venir"), opening: .lookup, at: date(1))
    practice.dismissCard(at: date(2))
    practice.reset()
    practice.recordLookup(try verb("venir"), opening: .lookup, at: date(1))

    #expect(practice.cardOffer(at: date(2))?.verb == (try verb("venir")))
  }

  @Test func aPatternOrAPasséSimpleIsDueButNeverOnTheCard() throws {
    let practice = store()
    practice.recordAnswer(verb: try verb("chanter"), tense: .participePassé, answer: .wrong, at: date(1))
    practice.recordAnswer(verb: try verb("venir"), tense: .passéSimple(.firstPlural), answer: .wrong, at: date(1))

    #expect(practice.dueItems(at: date(5)) == [.keyConjugation(verb: "venir", stem: .passéSimple), participePassé].sorted { $0.key < $1.key })
    #expect(practice.cardOffer(at: date(5)) == nil)
  }

  /// sortir's two entries keep their own items, and only the irregular one reaches the card.
  @Test func theDoubledEntriesHaveTheirOwnItems() throws {
    let practice = store()
    practice.recordLookup(try verb("sortir exit"), opening: .visit, at: date(1))
    practice.recordLookup(try verb("sortir obtain"), opening: .visit, at: date(1))

    #expect(practice.cardOffer(at: date(3))?.verb == (try verb("sortir exit")))
    #expect(practice.record.entries.keys.allSatisfy { !$0.contains("obtain") })
  }

  @Test func aResetSurvivesARelaunch() throws {
    let getterSetter = GetterSetterFake()
    let practice = store(getterSetter)
    practice.recordLookup(try verb("venir"), opening: .visit, at: date(1))
    #expect(!store(getterSetter).isEmpty)

    practice.reset()

    #expect(practice.isEmpty)
    #expect(store(getterSetter).isEmpty)
  }

  @Test func aRecordThatCannotBeDecodedIsKeptAsideBeforeAnythingSaves() throws {
    let getterSetter = GetterSetterFake()
    let unreadable = #"{"entries": {"pattern|1-1|imparfait|ss|": {"schedule": {"box": "two"}}}}"#
    getterSetter.set(key: PracticeRecord.storageKey, value: unreadable)
    let practice = store(getterSetter)
    #expect(practice.isEmpty)

    practice.recordAnswer(verb: try verb("parler"), tense: .imparfait(.secondSingular), answer: .right, at: date(10))

    #expect(getterSetter.get(key: PracticeStore.unreadableRecordKey) == unreadable)
    #expect(getterSetter.get(key: PracticeRecord.storageKey) != unreadable)

    getterSetter.set(key: PracticeRecord.storageKey, value: "not a record")
    _ = store(getterSetter)
    #expect(getterSetter.get(key: PracticeStore.unreadableRecordKey) == unreadable, "The older history stays aside.")

    practice.reset()
    #expect(getterSetter.get(key: PracticeStore.unreadableRecordKey) == nil)
  }

  @Test func aReadableRecordIsNotCopiedAside() throws {
    let getterSetter = GetterSetterFake()
    store(getterSetter).recordAnswer(verb: try verb("parler"), tense: .imparfait(.secondSingular), answer: .right, at: date(10))

    #expect(!store(getterSetter).isEmpty)
    #expect(getterSetter.get(key: PracticeStore.unreadableRecordKey) == nil)
  }
}
