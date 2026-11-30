//
//  StandardVariants.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import Foundation

/// Standard spellings beside the one the conjugator writes: the 1990 rectifications (il plait
/// beside il plaît, j'amoncèle beside j'amoncelle), doublets that dictionaries list (il éclôt
/// beside il éclot), the compound tenses of passer and monter's kind with avoir (j'ai passé beside
/// je suis passé), vous addressing one person (vous êtes allée beside vous êtes allées), a
/// participle agreed (allée beside allé), and oe typed for œ. The quiz accepts them, and the verb
/// page keeps the conjugator's spelling.
enum StandardVariants {
  /// The variants of one lowercased conjugation, as `Conjugator` writes it for `tense` of `verb`:
  /// one alternate, with its auxiliary in a compound tense ("ai absous").
  static func variants(of conjugation: String, verb: Verb, tense: Tense) -> [String] {
    var variants: [String] = []
    func add(_ variant: String?) {
      if let variant, variant != conjugation, !variants.contains(variant) {
        variants.append(variant)
      }
    }

    let infinitif = verb.infinitif
    add(withoutCircumflexes(conjugation, infinitif: infinitif, tense: tense))
    add(withOtherSpellingOfOpenE(conjugation, infinitif: infinitif))
    add(withGraveInFuturStem(conjugation, verb: verb, tense: tense))
    add(rectifiedSpelling(conjugation, verb: verb, tense: tense))
    add(doublet(conjugation, infinitif: infinitif, tense: tense))
    add(withAvoir(conjugation, verb: verb, tense: tense))
    add(withSingularVous(conjugation, verb: verb, tense: tense))
    if tense == .participePassé, !verb.isImpersonal, !invariableParticiples.contains(infinitif) {
      ConjugationMap.agreedForms(ofParticiple: conjugation).forEach(add)
    }

    let rectified = variants
    for variant in rectified {
      add(withoutCircumflexes(variant, infinitif: infinitif, tense: tense))
    }
    for variant in [conjugation] + variants where variant.contains("œ") {
      add(variant.replacingOccurrences(of: "œ", with: "oe"))
    }
    return variants
  }

  // The rectifications drop the circumflex from i and u except where it distinguishes: in the
  // passé simple's -îmes and -îtes and the subjonctif imparfait's -ît (vînmes, fûtes, qu'il
  // eût), in dû, and in croître, which would otherwise be read as croire (il croît, crû). The
  // exception does not reach derivatives, so accroître gives accroit and redevoir redu. Jeûner
  // keeps it as jeûne does.
  private static let keepCircumflexes: Set<String> = ["croître", "jeûner"]

  private static func withoutCircumflexes(_ conjugation: String, infinitif: String, tense: Tense) -> String? {
    guard !keepCircumflexes.contains(infinitif), conjugation.contains(where: { $0 == "î" || $0 == "û" }) else {
      return nil
    }
    let keepsEndings = keepsCircumflexOfEnding(tense)
    let words = conjugation.split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
      guard word != "dû" else {
        return String(word)
      }
      var characters = Array(word)
      for index in characters.indices where characters[index] == "î" || characters[index] == "û" {
        let rest = String(characters[(index + 1)...])
        if keepsEndings, ["mes", "tes", "t", "nmes", "ntes", "nt"].contains(rest) {
          continue
        }
        characters[index] = characters[index] == "î" ? "i" : "u"
      }
      return String(characters)
    }
    return words.joined(separator: " ")
  }

  private static func keepsCircumflexOfEnding(_ tense: Tense) -> Bool {
    switch tense {
    case .passéSimple, .subjonctifImparfait, .passéAntérieur, .subjonctifPlusQueParfait:
      return true
    default:
      return false
    }
  }

  // The rectifications conjugate every -eler and -eter verb as peler and acheter are, with è
  // and one consonant before a mute e (il étiquète, j'amoncèlerai), except appeler, jeter, and
  // their compounds. Interpeller has a rule of its own. The conjugator writes some of these
  // verbs the traditional way (étiquette) and some the rectified way (ruissèle), so the other
  // spelling is the variant, except for the verbs whose traditional spelling already has the è
  // (Larousse gives only il harcèle, il modèle).
  private static func withOtherSpellingOfOpenE(_ conjugation: String, infinitif: String) -> String? {
    guard
      infinitif.hasSuffix("eler") || infinitif.hasSuffix("eter"),
      !infinitif.hasSuffix("appeler"), !infinitif.hasSuffix("jeter"), infinitif != "interpeller"
    else {
      return nil
    }
    let rectified = rewritingEachWord(of: conjugation) { characters in
      guard let index = characters.indices.dropLast(3).last(where: { index in
        characters[index] == "e" &&
          ["l", "t"].contains(characters[index + 1]) &&
          characters[index + 1] == characters[index + 2] &&
          characters[index + 3] == "e"
      }) else {
        return false
      }
      characters[index] = "è"
      characters.remove(at: index + 1)
      return true
    }
    guard rectified == nil, !traditionallyOpenE.contains(infinitif) else {
      return rectified
    }
    return rewritingEachWord(of: conjugation) { characters in
      guard let index = characters.indices.dropLast(2).last(where: { index in
        characters[index] == "è" && ["l", "t"].contains(characters[index + 1]) && characters[index + 2] == "e"
      }) else {
        return false
      }
      characters[index] = "e"
      characters.insert(characters[index + 1], at: index + 1)
      return true
    }
  }

  private static let traditionallyOpenE: Set<String> = [
    "acheter", "racheter", "bégueter", "corseter", "crocheter", "fileter", "fureter", "haleter",
    "celer", "déceler", "receler", "ciseler", "démanteler", "écarteler", "geler", "congeler", "décongeler",
    "dégeler", "regeler", "surgeler", "harceler", "marteler", "modeler", "remodeler", "peler", "agneler"
  ]

  // The rectifications write the futur and conditionnel of céder's kind with the è of its
  // présent: je cèderai, ils règleraient, je lèguerai. A verb whose présent has no è (créer,
  // réserver) is not of that kind. The u of gu and qu is no vowel here, so léguer and
  // hypothéquer are of the kind.
  private static func withGraveInFuturStem(_ conjugation: String, verb: Verb, tense: Tense) -> String? {
    switch tense {
    case .futurSimple, .conditionnelPrésent:
      break
    default:
      return nil
    }
    guard
      conjugation.contains("é"),
      let présent = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: .indicatifPrésent(.thirdSingular), extraLetters: verb.extraLetters),
      présent.lowercased().contains("è")
    else {
      return nil
    }
    return rewritingEachWord(of: conjugation) { characters in
      let vowels: Set<Character> = ["a", "e", "i", "o", "u", "y", "é", "è", "ê", "â", "î", "ô", "û", "œ"]
      for index in characters.indices.reversed() where characters[index] == "é" {
        var next = index + 1
        while next < characters.count, !vowels.contains(characters[next]) || (characters[next] == "u" && ["g", "q"].contains(characters[next - 1])) {
          next += 1
        }
        if next > index + 1, next + 1 < characters.count, characters[next] == "e", characters[next + 1] == "r" {
          characters[index] = "è"
          return true
        }
      }
      return false
    }
  }

  // Single-verb rectifications: sursoir's futur (the Académie already wrote j'assoirai), the
  // participles absout and dissout, interpeler conjugated as appeler is, and argüer. The présent's
  // je absous and tu dissous are not participles and keep their s.
  private static func rectifiedSpelling(_ conjugation: String, verb: Verb, tense: Tense) -> String? {
    switch verb.infinitif {
    case "surseoir":
      return conjugation.contains("surseoi") ? conjugation.replacingOccurrences(of: "surseoi", with: "sursoi") : nil
    case "absoudre", "dissoudre":
      guard tense == .participePassé || tense.isCompound else {
        return nil
      }
      let words = conjugation.split(separator: " ").map { word in
        word.hasSuffix("sous") ? word.dropLast() + "t" : word
      }
      return words.joined(separator: " ")
    case "interpeller":
      guard
        conjugation.contains("interpell"),
        let appeler = Conjugator.conjugatedString(infinitif: "appeler", tense: tense, extraLetters: nil, pronounGender: .masculine),
        !appeler.lowercased().contains("ll")
      else {
        return nil
      }
      return conjugation.replacingOccurrences(of: "interpell", with: "interpel")
    case "arguer":
      return conjugation.replacingOccurrences(of: "argu", with: "argü")
    default:
      return nil
    }
  }

  // Doublets that Larousse lists beside the conjugator's form. Vouloir's veuillons and
  // veuillions are formal; the Académie's ninth edition writes il éclôt and il enclôt, as il
  // clôt, where earlier editions wrote éclot.
  private static func doublet(_ conjugation: String, infinitif: String, tense: Tense) -> String? {
    switch (infinitif, tense) {
    case ("vouloir", .impératif(.firstPlural)), ("vouloir", .subjonctifPrésent(.firstPlural)), ("vouloir", .subjonctifPrésent(.secondPlural)):
      return conjugation.replacingOccurrences(of: "voul", with: "veuill")
    case (_, .indicatifPrésent(.thirdSingular)) where circumflexDoublets.contains(infinitif):
      return conjugation.hasSuffix("ot") ? String(conjugation.dropLast(2)) + "ôt" : nil
    default:
      return nil
    }
  }

  private static let circumflexDoublets: Set<String> = ["éclore", "enclore", "déclore", "forclore"]

  /// Être verbs whose compound tenses the quiz also accepts with avoir.
  static let avoirAlsoAccepted: Set<String> = [
    "demeurer", "descendre", "monter", "passer", "redescendre", "remonter", "rentrer", "ressortir", "retourner", "sortir"
  ]

  // A participle that never agrees has no agreed form to accept: été, pu, nui, plu, ri, souri,
  // suffi, lui, menti, ressemblé, succédé. These verbs take no direct object, so their participle
  // stays invariable, and an impersonal verb's (fallu, neigé) does too.
  private static let invariableParticiples: Set<String> = [
    "complaire", "déplaire", "entre-nuire", "entrenuire", "être", "luire", "mentir", "nuire", "plaire", "pouvoir", "reluire",
    "ressembler", "rire", "sourire", "succéder", "suffire"
  ]

  /// Every infinitive these rules name. A misspelled one would not lose a variant but gain one: a
  /// verb dropped from `traditionallyOpenE` would accept il achette.
  static var namedInfinitives: Set<String> {
    keepCircumflexes
      .union(traditionallyOpenE)
      .union(circumflexDoublets)
      .union(avoirAlsoAccepted)
      .union(invariableParticiples)
      .union(["surseoir", "absoudre", "dissoudre", "interpeller", "arguer", "vouloir"])
  }

  // Passer, monter, descendre, sortir, rentrer, retourner, and their re- verbs take avoir with a
  // direct object (j'ai passé un examen, j'ai remonté les valises), and demeurer in the sense of to
  // live (j'ai demeuré à Paris). The quiz gives no context to rule either out. The participle does
  // not agree with avoir.
  private static func withAvoir(_ conjugation: String, verb: Verb, tense: Tense) -> String? {
    guard avoirAlsoAccepted.contains(verb.infinitif), !verb.isReflexive, tense.isCompound, let personNumber = tense.personNumber,
      let participle = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: .participePassé, extraLetters: verb.extraLetters, pronounGender: .masculine)?
        .components(separatedBy: Tense.alternateConjugationSeparator).first else {
      return nil
    }
    return tense.conjugatedAuxiliary(personNumber: personNumber, auxiliary: .avoir).lowercased() + " " + participle.lowercased()
  }

  // Vous addresses one person as well as several, and the participle is then singular: Madame,
  // vous êtes allée. The gender stays the one the conjugator agreed with.
  private static func withSingularVous(_ conjugation: String, verb: Verb, tense: Tense) -> String? {
    guard tense.isCompound, tense.personNumber == .secondPlural, verb.participleAgreesWithSubject,
      let space = conjugation.lastIndex(of: " "),
      let participles = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: .participePassé, extraLetters: verb.extraLetters, pronounGender: .masculine) else {
      return nil
    }
    let given = String(conjugation[conjugation.index(after: space)...])
    for participle in participles.lowercased().components(separatedBy: Tense.alternateConjugationSeparator) {
      for (plural, singular) in [("es", "e"), ("s", "")] where Conjugator.agreed(participle: participle, ending: plural) == given {
        return String(conjugation[...space]) + Conjugator.agreed(participle: participle, ending: singular)
      }
    }
    return nil
  }

  private static func rewritingEachWord(of conjugation: String, _ rewrite: (inout [Character]) -> Bool) -> String? {
    var changed = false
    let words = conjugation.split(separator: " ", omittingEmptySubsequences: false).map { word -> String in
      var characters = Array(word)
      if rewrite(&characters) {
        changed = true
      }
      return String(characters)
    }
    return changed ? words.joined(separator: " ") : nil
  }
}
