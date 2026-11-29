//
//  AnswerSlip.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation

/// A wrong answer near enough to a right one to earn one more attempt: a typing slip or a dropped
/// accent, not a grammatical error.
enum AnswerSlip {
  /// In a shorter answer, one letter off is too large a share of it to call a slip.
  static let minimumLetterCount = 4

  /// Whether a normalized answer is one slip from a spelling, which is in mixed case as the
  /// conjugator writes it: one insertion, deletion, substitution, or swap, or only accents,
  /// cedillas, and diaereses that differ, however many (etes for êtes, prefere for préféré).
  ///
  /// No edit may touch the conjugator's capitals, which mark the letters that are irregular in
  /// the cell, since those are what the question asks: prenent for prenNent, veus for vEUX, and a
  /// prit for a prIS are errors of the conjugation, while prennnent is a typo. An insertion
  /// touches them only when it falls between two of them. In a compound tense only the participle
  /// is read for capitals, since the auxiliary's mark être's irregularity, not the asked verb's.
  /// In the passé simple and the subjonctif imparfait, the vowel a, i, or u is the tense's lesson,
  /// so fûmes for fîmes and finâmes for finîmes are not slips either.
  static func isSlip(_ answer: String, of spelling: String, tense: Tense? = nil) -> Bool {
    let target = Array(markedOnlyInTheParticiple(spelling, tense: tense))
    let lowered = target.map(lowercase)
    let typed = Array(answer)
    guard typed != lowered, target.filter(\.isLetter).count >= minimumLetterCount else {
      return false
    }
    let isMarked = target.map(\.isUppercase)
    if typed.count == lowered.count, typed.indices.allSatisfy({ bare(typed[$0]) == bare(lowered[$0]) && (typed[$0] == lowered[$0] || !isMarked[$0]) }) {
      return true
    }
    let keepsVowels = tense.map(vowelIsTheLesson) ?? false
    return isOneEdit(typed, from: lowered, isMarked: isMarked, keepsVowels: keepsVowels)
  }

  /// Whether a wrong answer to `tense` of `verb` is a slip that earns a second attempt. An answer
  /// that is itself another cell of the verb, as grading spells it, is never one, however near:
  /// parle for parlé is the présent, prit for prît is the passé simple, and connait for tu
  /// connais is il's. A participle agreed the other way is another spelling of the asked cell, so
  /// this calls suis allé for suis allée a slip, though in the quiz the agreement's diagnosis
  /// comes first.
  static func isSlip(proposedAnswer: String, correctAnswers: String, verb: Verb, tense: Tense) -> Bool {
    let candidates = AnswerSpelling.candidates(for: proposedAnswer, tense: tense, verb: verb)
    let spellings = AnswerSpelling.acceptedSpellings(of: correctAnswers, verb: verb, tense: tense)
    let isNear = candidates.contains { candidate in
      spellings.contains { isSlip(candidate, of: $0.spelling, tense: tense) }
    }
    guard isNear else {
      return false
    }
    return candidates.allSatisfy { candidate in
      verb.conjugations(matching: candidate, spelling: .graded).allSatisfy { $0.tense == tense }
    }
  }

  private static func markedOnlyInTheParticiple(_ spelling: String, tense: Tense?) -> String {
    guard tense?.isCompound == true, let space = spelling.lastIndex(of: " ") else {
      return spelling
    }
    return spelling[..<space].lowercased() + spelling[space...]
  }

  private static func vowelIsTheLesson(_ tense: Tense) -> Bool {
    switch tense {
    case .passéSimple, .subjonctifImparfait:
      return true
    default:
      return false
    }
  }

  /// Whether some alignment of the answer with the spelling costs one edit, as
  /// `VerbSearch.editDistance` counts them, without touching a marked letter.
  private static func isOneEdit(_ answer: [Character], from spelling: [Character], isMarked: [Bool], keepsVowels: Bool) -> Bool {
    switch answer.count - spelling.count {
    case 0:
      let differences = answer.indices.filter { answer[$0] != spelling[$0] }
      if differences.count == 1 {
        let index = differences[0]
        return !isMarked[index] && !(keepsVowels && changesTheVowel(answer[index], spelling[index]))
      }
      guard differences.count == 2, differences[1] == differences[0] + 1 else {
        return false
      }
      let first = differences[0]
      let isSwap = answer[first] == spelling[first + 1] && answer[first + 1] == spelling[first]
      return isSwap && !isMarked[first] && !isMarked[first + 1]
    case 1:
      // The extra letter at `index` sits between the spelling's letters index - 1 and index.
      return answer.indices.contains { index in
        var shorter = answer
        shorter.remove(at: index)
        let isBetweenMarks = index > 0 && index < spelling.count && isMarked[index - 1] && isMarked[index]
        return shorter == spelling && !isBetweenMarks
      }
    case -1:
      // In prenNent, dropping either n leaves prenent, so the drop touches the mark.
      let deletions = spelling.indices.filter { index in
        var shorter = spelling
        shorter.remove(at: index)
        return shorter == answer
      }
      return !deletions.isEmpty && deletions.allSatisfy { !isMarked[$0] }
    default:
      return false
    }
  }

  private static func changesTheVowel(_ typed: Character, _ expected: Character) -> Bool {
    let vowels: Set<Character> = ["a", "i", "u"]
    let typed = bare(typed)
    let expected = bare(expected)
    return typed != expected && vowels.contains(typed) && vowels.contains(expected)
  }

  private static func lowercase(_ character: Character) -> Character {
    character.lowercased().first ?? character
  }

  private static func bare(_ character: Character) -> Character {
    String(character).folding(options: .diacriticInsensitive, locale: Util.french).first ?? character
  }
}
