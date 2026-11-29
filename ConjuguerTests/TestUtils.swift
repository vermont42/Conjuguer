//
//  TestUtils.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 1/13/21.
//

@testable import Conjuguer
import Foundation
import Testing

@MainActor
enum T {
  static func conjugate(infinitif: String, tense: Tense, extraLetters: String?, pronounGender: PronounGender? = nil) -> String {
    guard let value = Conjugator.conjugatedString(infinitif: infinitif, tense: tense, extraLetters: extraLetters, pronounGender: pronounGender) else {
      fatalError("Conjugation failed.")
    }
    return value
  }

  static func testConjugation(
    infinitif: String,
    tense: Tense,
    expected: String,
    extraLetters: String?,
    pronounGender: PronounGender? = nil,
    sourceLocation: SourceLocation = #_sourceLocation
  ) {
    if let value = Conjugator.conjugatedString(infinitif: infinitif, tense: tense, extraLetters: extraLetters, pronounGender: pronounGender) {
      #expect(expected == value, sourceLocation: sourceLocation)
    } else {
      Issue.record("Conjugation failed. Expected: \(expected)", sourceLocation: sourceLocation)
    }
  }

  static func generateVerbModelTests() {
    let firstPart = """
//
//  VerbModelTests.swift
//  ConjuguerTests
//
//  Created by Josh Adams on 1/13/21.
//

@testable import Conjuguer
import Testing

/*
@MainActor
struct GenerateVerbModelTests {
  @Test func generateVerbModelTests() {
    T.generateVerbModelTests()
  }
}
*/

@MainActor
struct VerbModelTests {
"""
    print(firstPart)

    var completedTestCount = 0

    // Tie-break on id: haïr is the exemplar of both 2-3A (France) and 2-3B (Québec), and a
    // comparison on exemplar alone let those two tests swap places between regenerations.
    let models = Array(VerbModel.models.values).sorted(by: { lhs, rhs in
        let comparison = lhs.exemplar.caseInsensitiveCompare(rhs.exemplar)
        if comparison == .orderedSame {
          return lhs.id < rhs.id
        }
        return comparison == .orderedAscending
      }
    )

    for model in models {
      var output = "  @Test func test" + model.exemplar.capitalizingFirstLetter() + (model.extraLetters?.replacingOccurrences(of: ".", with: "").capitalizingFirstLetter() ?? "") + "() {\n    // ID: \(model.id)\n    var personNumbersIndex = 0\n\n"
      let extraLettersComponent: String
      if let extraLetters = model.extraLetters {
        extraLettersComponent = "\"\(extraLetters)\""
      } else {
        extraLettersComponent = "nil"
      }
      let extraLettersArg = ", extraLetters: " + extraLettersComponent
      for tense in ["indicatifPrésent", "imparfait", "futurSimple", "conditionnelPrésent", "passéSimple", "subjonctifPrésent", "subjonctifImparfait"] {
        output += "    for conjugation in ["
        for personNumber in PersonNumber.allCases {
          let conjugation = T.conjugate(infinitif: model.exemplar, tense: Tense.fromString(tense, personNumber: personNumber), extraLetters: model.extraLetters)
          output += "\"" + conjugation + "\""
          if personNumber == .thirdPlural {
            output += "] {\n"
          } else {
            output += ", "
          }
        }

        output += "      T.testConjugation(infinitif: \"" + model.exemplar + "\", tense: ." + tense + "(PersonNumber.allCases[personNumbersIndex]), expected: conjugation\(extraLettersArg))\n"
        output += "      personNumbersIndex += 1\n"
        output += "      personNumbersIndex %= PersonNumber.allCases.count\n"
        output += "    }\n\n"
      }

      for tense in ["participePassé", "participePrésent"] {
        let conjugation = T.conjugate(infinitif: model.exemplar, tense: Tense.fromString(tense, personNumber: .firstSingular), extraLetters: model.extraLetters)
        output += "    T.testConjugation(infinitif: \"" + model.exemplar + "\", tense: ." + tense + ", expected: \"\(conjugation)\"\(extraLettersArg))\n"
      }

      output += "\n    var impératifPersonNumbersIndex = 0\n\n"
      output += "    for conjugation in ["
      for personNumber in PersonNumber.impératifPersonNumbers {
        let conjugation = T.conjugate(infinitif: model.exemplar, tense: .impératif(personNumber), extraLetters: model.extraLetters)
        output += "\"" + conjugation + "\""
        if personNumber == .secondPlural {
          output += "] {\n"
        } else {
          output += ", "
        }
      }

      output += "      T.testConjugation(infinitif: \"" + model.exemplar + "\", tense: .impératif(PersonNumber.impératifPersonNumbers[impératifPersonNumbersIndex]), expected: conjugation\(extraLettersArg))\n"
      output += "      impératifPersonNumbersIndex += 1\n"
      output += "      impératifPersonNumbersIndex %= PersonNumber.impératifPersonNumbers.count\n"
      output += "    }\n"

      output += "  }"
      completedTestCount += 1
      if completedTestCount < VerbModel.models.count {
        output += "\n"
      }
      print(output)
    }
    print("}")
  }
}

extension String {
    func capitalizingFirstLetter() -> String {
      prefix(1).capitalized + dropFirst()
    }

    mutating func capitalizeFirstLetter() {
      self = self.capitalizingFirstLetter()
    }
}

extension Tense {
  static func fromString(_ string: String, personNumber: PersonNumber) -> Tense {
    switch string {
    case "indicatifPrésent":
      return .indicatifPrésent(personNumber)
    case "passéSimple":
      return .passéSimple(personNumber)
    case "imparfait":
      return .imparfait(personNumber)
    case "futurSimple":
      return .futurSimple(personNumber)
    case "conditionnelPrésent":
      return .conditionnelPrésent(personNumber)
    case "subjonctifPrésent":
      return .subjonctifPrésent(personNumber)
    case "subjonctifImparfait":
      return .subjonctifImparfait(personNumber)
    case "participePassé":
      return .participePassé
    case "participePrésent":
      return .participePrésent
    default:
      fatalError("Invalid fromString \(string).")
    }
  }
}

extension QuizQuestion {
  /// The first of the conjugator's spellings of the cell, in the gender the question agrees in,
  /// which grading takes as a total match.
  @MainActor var rightAnswer: String {
    let conjugated = Conjugator.conjugatedString(
      infinitif: verb.infinitif,
      tense: tense,
      extraLetters: verb.extraLetters,
      pronounGender: pronounGender
    ) ?? ""
    return conjugated.components(separatedBy: Tense.alternateConjugationSeparator).first ?? conjugated
  }
}

extension RecognitionQuestion {
  /// The answer that names the prompt's first right cell.
  @MainActor var rightAnswer: RecognitionAnswer {
    guard let cell = cells.first, let verb = cell.verb, let slot = QuizTenseSlot(tense: cell.tense) else {
      return RecognitionAnswer(infinitif: "", slot: .indicatifPrésent, personNumber: nil)
    }
    return RecognitionAnswer(infinitif: verb.infinitif, slot: slot, personNumber: cell.tense.personNumber)
  }
}

extension Quiz {
  /// Chooses a choice question's right sentence, or its other when `rightly` is false, and
  /// continues past the reason, so that a test that types its answers can go on. Does nothing
  /// while the current question is typed.
  @MainActor func skipChoice(rightly: Bool = true) {
    guard quizState == .inProgress, let choice = currentQuestion?.choice else {
      return
    }
    submitChoice(rightly ? choice.rightIndex : 1 - choice.rightIndex)
    continueAfterCorrection()
  }

  /// Answers the next `count` questions rightly, a choice question with its right sentence and a
  /// recognition question with its first right cell.
  @MainActor func answerRightly(count: Int = 1) {
    for _ in 0 ..< count {
      guard quizState == .inProgress, let question = currentQuestion else {
        return
      }
      if question.choice != nil {
        skipChoice()
      } else if let recognition = question.recognition {
        submitRecognition(recognition.rightAnswer)
      } else {
        process(proposedAnswer: question.rightAnswer)
      }
    }
  }

  @MainActor func finishRightly() {
    while quizState == .inProgress, currentQuestion != nil {
      answerRightly()
    }
  }

  /// Answers the current question wrongly, typed, choice, or recognition, and continues past the
  /// correction.
  @MainActor func miss() {
    skipChoice(rightly: false)
    if let recognition = currentQuestion?.recognition {
      let wrong = RecognitionAnswer(infinitif: "x", slot: recognition.rightAnswer.slot, personNumber: recognition.rightAnswer.personNumber)
      submitRecognition(wrong)
      submitRecognition(wrong)
    } else {
      process(proposedAnswer: "x")
    }
    continueAfterCorrection()
  }

  @MainActor func finishWrongly() {
    while quizState == .inProgress {
      miss()
    }
  }
}

/// A clock a test moves by hand, for a quiz's `now`, since the quiz clock measures time.
@MainActor
final class TestClock {
  private(set) var date: Date

  init(_ date: Date = Date(timeIntervalSince1970: 1_800_000_000)) {
    self.date = date
  }

  var now: () -> Date {
    { self.date }
  }

  func advance(by seconds: TimeInterval) {
    date += seconds
  }

  /// Moves the clock a second at a time, ticking `quiz` after each, as its timer would.
  func tick(_ quiz: Quiz, seconds: Int) {
    for _ in 0 ..< seconds {
      advance(by: 1)
      quiz.clockTicked()
    }
  }
}

extension Dictionary where Key == ParameterKey, Value == String {
  /// The parameters as `AnalyticsSpy` records them, keyed by raw value.
  var sent: [String: String] {
    [String: String](uniqueKeysWithValues: map { ($0.key.rawValue, $0.value) })
  }
}

/// The checks that the authored sentences of Phrases à trous and of the choice questions share, as
/// `scripts/authored_content.py` holds what their scripts share.
@MainActor
enum SentenceChecks {
  static let narrowSpace = "\u{202F}"

  static func conjugations(of verb: Verb, tense: Tense, gender: PronounGender) -> [String] {
    (Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: gender) ?? "")
      .lowercased()
      .components(separatedBy: Tense.alternateConjugationSeparator)
  }

  /// A typographic apostrophe, and a narrow no-break space before each of ! ? : ;.
  static func expectTypeset(_ sentence: GapSentence, sourceLocation: SourceLocation = #_sourceLocation) {
    #expect(!sentence.french.contains("'"), "\(sentence.id) has a straight apostrophe", sourceLocation: sourceLocation)
    for mark in ["!", "?", ":", ";"] where sentence.french.contains(mark) {
      let unspaced = sentence.french.components(separatedBy: mark).dropLast().contains { !$0.hasSuffix(narrowSpace) }
      #expect(!unspaced, "\(sentence.id) lacks the narrow no-break space before \(mark)", sourceLocation: sourceLocation)
    }
  }

  /// The blank is one of the Conjugator's conjugations of the sentence's cell, in the gender the
  /// sentence fixes, and a sentence that fixes none has an answer the gender does not change.
  static func expectConjugatorsBlank(_ sentence: GapSentence, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let verb = try #require(sentence.verb, "\(sentence.id)", sourceLocation: sourceLocation)
    let tense = try #require(sentence.tense, "\(sentence.id)", sourceLocation: sourceLocation)
    #expect(verb.hasCell(tense), "\(sentence.id): \(verb.infinitif) has no such cell", sourceLocation: sourceLocation)
    let answers = conjugations(of: verb, tense: tense, gender: sentence.pronounGender ?? .masculine)
    #expect(answers.contains(sentence.answer.lowercased()), "\(sentence.id): {\(sentence.answer)} is not \(answers.joined(separator: " or "))", sourceLocation: sourceLocation)
    if sentence.pronounGender == nil {
      #expect(conjugations(of: verb, tense: tense, gender: .feminine) == answers, "\(sentence.id): the agreement varies, so it needs a gender", sourceLocation: sourceLocation)
    }
  }

  /// The quiz accepts the sentence's own answer.
  static func expectGradedRight(_ sentence: GapSentence, _ comment: String, sourceLocation: SourceLocation = #_sourceLocation) throws {
    let verb = try #require(sentence.verb, sourceLocation: sourceLocation)
    let tense = try #require(sentence.tense, sourceLocation: sourceLocation)
    let correctAnswers = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: tense, extraLetters: verb.extraLetters, pronounGender: sentence.pronounGender ?? .masculine) ?? ""
    let grade = ConjugationResult.grade(proposedAnswer: sentence.answer, correctAnswers: correctAnswers, verb: verb, tense: tense)
    #expect(grade.result == .totalMatch, "\(comment)", sourceLocation: sourceLocation)
  }
}
