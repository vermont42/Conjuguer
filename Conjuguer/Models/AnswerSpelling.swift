//
//  AnswerSpelling.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import Foundation

/// How the quiz reads a typed answer before grading it. Search folds far more loosely
/// (`VerbSearchKeys.fold` reads parle as parlé), which is right for finding a verb and wrong for
/// grading one.
enum AnswerSpelling {
  /// Case, runs of whitespace, the typographic apostrophe that the keyboard types, and a closing
  /// "!" or "." are not part of an answer: "  J’ai   parlé " is j'ai parlé, and "va !", typed
  /// with the impératif frame's own mark, is va.
  static func normalized(_ answer: String) -> String {
    var words = ConjugationMap.key(answer.replacingOccurrences(of: "’", with: "'"))
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
    while let last = words.last, last == "!" || last == "." || last == " " {
      words.removeLast()
    }
    return words
  }

  /// What may come before a subjonctif's subject pronoun, as conjugation tables print it: que je
  /// parle, qu'il ait parlé. Search drops the same words (`ConjugationQuery`).
  nonisolated static let subjonctifConjunctions = ["que ", "qu'"]

  /// The subject pronouns a learner may type before an answer for this person. Every
  /// third-person pronoun matches its person, whichever one the settings show.
  nonisolated static func subjectPronouns(for personNumber: PersonNumber) -> [String] {
    switch personNumber {
    case .firstSingular:
      return ["je ", "j'"]
    case .secondSingular:
      return ["tu "]
    case .thirdSingular:
      return ["il ", "elle ", "on "]
    case .firstPlural:
      return ["nous "]
    case .secondPlural:
      return ["vous "]
    case .thirdPlural:
      return ["ils ", "elles "]
    }
  }

  nonisolated static func reflexivePronouns(for personNumber: PersonNumber) -> [String] {
    switch personNumber {
    case .firstSingular:
      return ["me ", "m'"]
    case .secondSingular:
      return ["te ", "t'"]
    case .thirdSingular, .thirdPlural:
      return ["se ", "s'"]
    case .firstPlural:
      return ["nous "]
    case .secondPlural:
      return ["vous "]
    }
  }

  /// The pronoun a pronominal verb's impératif takes after a hyphen: souviens-toi.
  static func impératifReflexiveSuffix(for personNumber: PersonNumber) -> String? {
    switch personNumber {
    case .secondSingular:
      return "-toi"
    case .firstPlural:
      return "-nous"
    case .secondPlural:
      return "-vous"
    case .firstSingular, .thirdSingular, .thirdPlural:
      return nil
    }
  }

  /// A normalized answer, then the same answer without the pronouns of the asked person that a
  /// learner may type around it, written as French writes them. The conjugator gives a pronominal
  /// verb's cells without their reflexive pronoun (souviens, suis souvenue), so "je me souviens",
  /// "me souviens", and, in the impératif, "souviens-toi" all yield souviens. A subjonctif may
  /// begin with que, as in "que je parle". No pronoun comes before an impératif or a participle.
  /// A pronoun elided where French does not elide it, or the reverse, is not stripped, and nor is
  /// a subject whose pronominal verb lost its reflexive pronoun: "je ai parlé" and "je souviens"
  /// yield nothing that grading accepts (`readings`).
  static func candidates(for answer: String, tense: Tense, verb: Verb) -> [String] {
    var seen: Set<String> = []
    return readings(of: answer, tense: tense, verb: verb)
      .filter { $0.error == nil && seen.insert($0.text).inserted }
      .map(\.text)
  }

  /// Each way of reading a typed answer as pronouns and a conjugation, with what the pronouns got
  /// wrong, if anything. The diagnosis reads the wrong ones, so that "je ai parlé" is told that
  /// je elides.
  static func readings(of answer: String, tense: Tense, verb: Verb) -> [PronounReading] {
    let normalized = normalized(answer)
    var readings = [PronounReading(text: normalized, error: nil)]
    guard let personNumber = tense.personNumber else {
      return readings
    }

    switch tense {
    case .impératif, .impératifPassé:
      if verb.isReflexive, let suffix = impératifReflexiveSuffix(for: personNumber), normalized.hasSuffix(suffix) {
        readings.append(PronounReading(text: String(normalized.dropLast(suffix.count)), error: nil))
      }
      return readings
    default:
      break
    }
    if tense.isSubjonctif {
      readings += stripping(subjonctifConjunctions, from: readings, hasAspiratedH: verb.hasAspiratedH)
    }

    let withoutSubject = stripping(subjectPronouns(for: personNumber), from: readings, hasAspiratedH: verb.hasAspiratedH)
    if verb.isReflexive {
      let reflexive = reflexivePronouns(for: personNumber)
      readings += stripping(reflexive, from: readings, hasAspiratedH: verb.hasAspiratedH)
      readings += stripping(reflexive, from: withoutSubject, hasAspiratedH: verb.hasAspiratedH)
      readings += withoutSubject.map { PronounReading(text: $0.text, error: $0.error ?? .droppedReflexive) }
    } else {
      readings += withoutSubject
    }

    var seen: Set<PronounReading> = []
    return readings.filter { !$0.text.isEmpty && seen.insert($0).inserted }
  }

  /// The pronouns that elide, whole and elided.
  private static let elisions: [(whole: String, elided: String)] = [("je", "j'"), ("me", "m'"), ("te", "t'"), ("se", "s'"), ("que", "qu'")]

  private static func stripping(_ pronouns: [String], from readings: [PronounReading], hasAspiratedH: Bool) -> [PronounReading] {
    readings.flatMap { reading in
      pronouns.compactMap { pronoun -> PronounReading? in
        guard reading.text.hasPrefix(pronoun) else {
          return nil
        }
        let rest = String(reading.text.dropFirst(pronoun.count)).trimmingCharacters(in: .whitespaces)
        return PronounReading(text: rest, error: reading.error ?? elisionError(pronoun, before: rest, hasAspiratedH: hasAspiratedH))
      }
    }
  }

  private static func elisionError(_ pronoun: String, before rest: String, hasAspiratedH: Bool) -> PronounReading.Error? {
    guard !rest.isEmpty, let elision = elisions.first(where: { pronoun == $0.whole + " " || pronoun == $0.elided }) else {
      return nil
    }
    let elides = PersonNumber.elides(before: rest, hasAspiratedH: hasAspiratedH)
    switch (pronoun == elision.elided, elides) {
    case (false, true):
      return .unelided(pronoun: elision.whole, elided: elision.elided)
    case (true, false):
      return rest.first == "h" ? .elidedBeforeAspiratedH(pronoun: elision.whole) : .elidedBeforeConsonant(pronoun: elision.whole, elided: elision.elided)
    default:
      return nil
    }
  }

  /// Every spelling that grading accepts for a cell whose "/"-separated conjugations the
  /// conjugator wrote as `correctAnswers`: each conjugation, then the `StandardVariants` of each.
  /// Grading, the slip check, the correction, and the diagnosis's cell check all read this, so
  /// they agree on what is right.
  static func acceptedSpellings(of correctAnswers: String, verb: Verb, tense: Tense) -> [AcceptedSpelling] {
    let alternates = correctAnswers.components(separatedBy: Tense.alternateConjugationSeparator)
    var spellings = alternates.map { AcceptedSpelling(spelling: $0, conjugatorSpelling: nil) }
    for alternate in alternates {
      for variant in StandardVariants.variants(of: alternate.lowercased(), verb: verb, tense: tense)
      where !spellings.contains(where: { $0.graded == variant }) {
        spellings.append(AcceptedSpelling(spelling: withCapitals(of: alternate, on: variant), conjugatorSpelling: alternate))
      }
    }
    return spellings
  }

  // A variant is written in lowercase. It takes the capitals of the conjugation it came from
  // where the two keep the same letters, at the start, at the end, and, when they are of one
  // length, letter for letter, so that plait keeps the capital of plaÎt as plaIt.
  private static func withCapitals(of conjugation: String, on variant: String) -> String {
    let original = Array(conjugation)
    var letters = Array(variant)
    func sameLetter(_ lhs: Character, _ rhs: Character) -> Bool {
      lhs.lowercased() == rhs.lowercased()
    }
    if original.count == letters.count {
      for index in letters.indices where original[index].isUppercase {
        letters[index] = Character(letters[index].uppercased())
      }
      return String(letters)
    }
    var prefix = 0
    while prefix < min(original.count, letters.count), sameLetter(original[prefix], letters[prefix]) {
      letters[prefix] = original[prefix]
      prefix += 1
    }
    var suffix = 1
    while suffix <= min(original.count, letters.count) - prefix, sameLetter(original[original.count - suffix], letters[letters.count - suffix]) {
      letters[letters.count - suffix] = original[original.count - suffix]
      suffix += 1
    }
    return String(letters)
  }
}

/// A typed answer read as pronouns and what follows them, and what the pronouns got wrong.
struct PronounReading: Hashable {
  enum Error: Hashable {
    /// je ai parlé, il se est souvenu, que il parle.
    case unelided(pronoun: String, elided: String)
    /// j'parle, qu'je parle.
    case elidedBeforeConsonant(pronoun: String, elided: String)
    /// j'hais.
    case elidedBeforeAspiratedH(pronoun: String)
    /// je souviens for je me souviens.
    case droppedReflexive
  }

  let text: String
  let error: Error?
}

/// A spelling that grading accepts for a cell, in mixed case where the conjugator's capitals
/// still mark the letters that are irregular, which a slip may not touch.
struct AcceptedSpelling: Equatable {
  let spelling: String
  /// The conjugation as the conjugator writes it, when `spelling` is a `StandardVariants`
  /// variant of it, and nil when `spelling` is the conjugator's own.
  let conjugatorSpelling: String?

  var graded: String {
    spelling.lowercased()
  }
}
