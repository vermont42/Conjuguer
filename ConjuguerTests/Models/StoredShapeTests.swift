//
//  StoredShapeTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 11/29/26.
//

@testable import Conjuguer
import Foundation
import Testing

/// The JSON each stored record has today, written out by hand. A round trip passes whatever the
/// fields are, but a renamed key, a changed raw value, or a field made required fails these, and
/// on a learner's device each of those would empty the record. Changing one of these literals
/// means writing a migration, or making the new field optional.
@MainActor
struct StoredShapeTests {
  private func stored<T: Decodable>(_ json: String, under key: String) -> T? {
    let getterSetter = GetterSetterFake()
    getterSetter.set(key: key, value: json)
    return getterSetter.getCodable(key: key)
  }

  private func date(_ seconds: TimeInterval) -> Date {
    Date(timeIntervalSinceReferenceDate: seconds)
  }

  @Test func aPracticeRecordInTodaysShapeDecodes() throws {
    let json = #"""
    {"entries":{"key:faire:present":{"schedule":{"box":2,"due":817776000},"lastAnswered":817700000,"lastAnswerWasRight":false,"lastLookedUp":817600000,"missedCell":"indicatif_present:sp","secondStemRight":true}}}
    """#
    let record = try #require(PracticeRecord(json: json))
    let entry = try #require(record.entries["key:faire:present"])

    #expect(entry.schedule == ReviewSchedule(box: 2, due: date(817_776_000)))
    #expect(entry.lastAnswered == date(817_700_000))
    #expect(entry.lastAnswerWasRight == false)
    #expect(entry.lastLookedUp == date(817_600_000))
    #expect(entry.missedCell == Tense.indicatifPrésent(.secondPlural).cellKey)
    #expect(entry.secondStemRight == true)
    #expect(record.json.flatMap(PracticeRecord.init(json:)) == record)
  }

  @Test func aStreakInTodaysShapeDecodes() throws {
    let json = #"{"sessions":{"2026-11-23":1,"2026-11-24":2}}"#
    let streak: DailyStreak = try #require(stored(json, under: DailyStreak.storageKey))

    #expect(streak.sessions == ["2026-11-23": 1, "2026-11-24": 2])
  }

  @Test func challengeResultsInTodaysShapeDecode() throws {
    let json = #"[{"key":{"day":"2026-11-24","levelKey":"elementary"},"outcomes":["right","secondTry","wrong","right","right"]}]"#
    let results: [DailyChallengeResult] = try #require(stored(json, under: DailyChallengeResult.storageKey))
    let result = try #require(results.first)

    #expect(results.count == 1)
    #expect(result.key.day == "2026-11-24")
    #expect(result.key.level == .elementary)
    #expect(result.outcomes == [.right, .secondTry, .wrong, .right, .right])
    #expect(result.score == 35)
  }

  @Test func quizzesInProgressInTodaysShapeDecode() throws {
    let json = #"{"a":{"level":"intermediate","source":"tab","lastQuestionIndex":3},"b":{"level":"beginner","source":"review"}}"#
    let entries: [String: QuizAbandonment.Entry] = try #require(stored(json, under: QuizAbandonment.key))

    #expect(entries["a"] == QuizAbandonment.Entry(level: "intermediate", source: "tab", lastQuestionIndex: 3))
    #expect(entries["b"] == QuizAbandonment.Entry(level: "beginner", source: "review", lastQuestionIndex: nil))
  }
}
