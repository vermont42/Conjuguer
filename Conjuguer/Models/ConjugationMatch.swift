//
//  ConjugationMatch.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import Foundation

/// A cell of a verb's conjugation tables whose conjugation equals a given text. Search names a
/// result with these (vais: Indicatif Présent, je, of aller).
struct ConjugationMatch: Hashable {
  let tense: Tense

  /// True when the text is the participe passé agreed (allée, allés, allées) rather than as
  /// its cell shows it (allé). Only the participe passé matches this way.
  let isAgreement: Bool

  /// Which spellings of a cell count as the cell. Search matches the conjugator's own, since the
  /// verb page shows only those. The quiz's checks of whether an answer is another cell match
  /// every spelling grading accepts, so that connait, for tu connais, is il's form as connaît is.
  enum Spelling {
    case conjugator
    case graded
  }
}

extension Verb {
  /// Every cell whose conjugation equals `text`, in the order the verb page shows them, case
  /// and spacing ignored. A compound cell matches with its participle agreed either way, so
  /// "est allé" and "est allée" both match aller's passé composé. An impératif matches as the
  /// quiz asks for it (souviens) and as the page shows it (souviens-toi). Accents must match:
  /// "etait" matches nothing, because a cell is spelled one way, and search folds accents
  /// before it gets here. A cell the verb's defect group lacks never matches, and neither
  /// does the infinitive, which is not a cell. `ConjugationResult.grade` is more lenient: it
  /// ignores the pronouns typed around an answer and accepts `StandardVariants`, which the
  /// `.graded` spelling accepts too.
  func conjugations(matching text: String, spelling: ConjugationMatch.Spelling = .conjugator) -> [ConjugationMatch] {
    let wanted = Self.normalizedConjugation(text)
    guard !wanted.isEmpty else {
      return []
    }
    let defectGroup = defectGroupId.flatMap { DefectGroup.defectGroups[$0] }
    var matches: [ConjugationMatch] = []
    for tense in Self.cellsInPageOrder where defectGroup?.isDefectiveForTense(tense) != true {
      let spellings = spellings(of: tense, spelling: spelling)
      if spellings.contains(wanted) {
        matches.append(ConjugationMatch(tense: tense, isAgreement: false))
      } else if tense == .participePassé, spellings.contains(where: { ConjugationMap.agreedForms(ofParticiple: $0).contains(wanted) }) {
        matches.append(ConjugationMatch(tense: tense, isAgreement: true))
      }
    }
    return matches
  }

  private func spellings(of tense: Tense, spelling: ConjugationMatch.Spelling) -> Set<String> {
    let genders: [PronounGender] = tense.isCompound ? [.masculine, .feminine] : [.masculine]
    var spellings: Set<String> = []
    for gender in genders {
      guard let conjugation = Conjugator.conjugatedString(infinitif: infinitif, tense: tense, extraLetters: extraLetters, pronounGender: gender) else {
        continue
      }
      for alternate in conjugation.components(separatedBy: Tense.alternateConjugationSeparator) {
        spellings.insert(Self.normalizedConjugation(alternate))
        if spelling == .graded {
          spellings.formUnion(StandardVariants.variants(of: Self.normalizedConjugation(alternate), verb: self, tense: tense))
        }
        if case .impératif(let personNumber) = tense, isReflexive {
          spellings.insert(Self.normalizedConjugation(personNumber.impératifAndPossibleReflexivePronoun(alternate, isReflexive: true)))
        }
      }
    }
    return spellings
  }

  private static func normalizedConjugation(_ text: String) -> String {
    ConjugationMap.key(text)
      .split(whereSeparator: \.isWhitespace)
      .joined(separator: " ")
  }

  private static let cellsInPageOrder = TenseTable.allTenses
}
