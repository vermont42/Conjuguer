//
//  PracticeItemMapping.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import Foundation

extension PracticeItem {
  /// The bases of the three regular families: parler's -er, finir's -ir, and rendre's -re.
  static let patternBases: Set<String> = [parlerModelID, finirModelID, rendreModelID]

  private static let parlerModelID = "1-1"
  private static let finirModelID = "2-1"
  private static let rendreModelID = QuizVerbPool.rendreModelID
  /// Rendre's own model, rompre's, and foutre's. Prendre's, battre's, and mettre's models are
  /// built on rendre's in `verbModels.xml` too, but their stems are irregular.
  private static let rendreFamily: Set<String> = [rendreModelID, "5-1B", "5-1C"]

  /// The base of the family whose patterns the verb shares, nil for a verb learned verb by verb
  /// through its key conjugations: aller and the third group but rendre's family. Every other
  /// model of the first two groups belongs to its group's family.
  static func patternBase(of verb: Verb) -> String? {
    if rendreFamily.contains(verb.model) {
      return rendreModelID
    }
    guard verb.model != VerbDraw.alleModelID else {
      return nil
    }
    switch verb.modelGroup {
    case 1:
      return parlerModelID
    case 2:
      return finirModelID
    default:
      return nil
    }
  }

  static func isLearnedByPattern(_ verb: Verb) -> Bool {
    patternBase(of: verb) != nil
  }

  /// The item a question exercises. An irregular verb's question exercises the key conjugation of
  /// the stem its tense is built on. A regular verb's question exercises its cell's pattern: its
  /// own model's where the model's spelling change marks the cell (nous mangeons, j'appelle), and
  /// its family's base's elsewhere (je mange, j'appelais), so that manger's verbs share parler's
  /// patterns except where they differ.
  static func exercised(by tense: Tense, of verb: Verb) -> PracticeItem {
    guard let base = patternBase(of: verb) else {
      return .keyConjugation(verb: verb.dictionaryKey, stem: Stem(tense))
    }
    let model = verb.model != base && isMarked(tense, of: verb) ? verb.model : base
    return .pattern(
      model: model,
      tense: tense.articleKey,
      person: tense.personNumber?.rawValue,
      takesÊtre: tense.isCompound && (verb.auxiliary == .être || verb.isReflexive)
    )
  }

  /// The items a lookup of the verb schedules: the key conjugations the review card shows. A
  /// regular verb has none, since its conjugations are patterns.
  static func keyConjugations(of verb: Verb) -> [PracticeItem] {
    guard !isLearnedByPattern(verb) else {
      return []
    }
    return verb.keyConjugationsByStem().map { .keyConjugation(verb: verb.dictionaryKey, stem: $0.stem) }
  }

  /// The cell a review of the item asks: a key conjugation's own cell, or the pattern's. Nil for a
  /// key this version cannot read, and for a key conjugation whose verb has no cell of the stem
  /// or is no longer learned verb by verb.
  var tense: Tense? {
    switch self {
    case let .keyConjugation(_, stem):
      return verb.flatMap(stem.askedCell(of:))
    case let .pattern(_, tenseKey, person, _):
      return Tense(articleKey: tenseKey, person: person)
    }
  }

  /// Whether a right answer in `tense` may raise the item it exercises. A pattern's cell is the
  /// pattern, so it always may. A key conjugation's cell may when it shows the stem, or when it is
  /// the cell the item asks, as a defective verb's only cell of the stem is.
  static func answerCanRaise(_ tense: Tense, of verb: Verb) -> Bool {
    guard case let .keyConjugation(_, stem) = exercised(by: tense, of: verb) else {
      return true
    }
    return stem.isShown(by: tense) || stem.askedCell(of: verb) == tense
  }

  /// The verb a key conjugation belongs to, if it is still in the verb list and still learned
  /// verb by verb. Nil for a pattern.
  var verb: Verb? {
    guard case let .keyConjugation(key, _) = self, let verb = Verb.verbs[key], !Self.isLearnedByPattern(verb) else {
      return nil
    }
    return verb
  }

  /// Whether the Conjugator marks an irregular letter in the cell. A compound tense is judged by
  /// its participle alone, since the auxiliary's own irregular letters say nothing of the verb.
  private static func isMarked(_ tense: Tense, of verb: Verb) -> Bool {
    let markedTense = tense.isCompound ? .participePassé : tense
    let conjugation = Conjugator.conjugatedString(infinitif: verb.infinitif, tense: markedTense, extraLetters: verb.extraLetters, pronounGender: .masculine)
    return conjugation?.contains(where: \.isUppercase) == true
  }
}

extension PracticeItem.Stem {
  /// The stem a tense is built on. The imparfait, the subjonctif présent, and the participe
  /// présent are counted with the présent, whose stems they share (venions, viennent, venant), and
  /// the subjonctif imparfait with the passé simple (vînt from vint).
  init(_ tense: Tense) {
    switch tense {
    case .indicatifPrésent, .impératif, .imparfait, .subjonctifPrésent, .participePrésent:
      self = .présent
    case .participePassé, .passéComposé, .plusQueParfait, .passéAntérieur, .passéSurcomposé, .futurAntérieur, .conditionnelPassé, .subjonctifPassé, .subjonctifPlusQueParfait, .impératifPassé:
      self = .passéComposé
    case .futurSimple, .conditionnelPrésent, .radicalFutur:
      self = .futur
    case .passéSimple, .subjonctifImparfait:
      self = .passéSimple
    }
  }

  /// Whether a right answer in the cell shows what the key conjugation shows. For the présent, a
  /// person of the présent or the impératif does, and the imparfait, the subjonctif, and the
  /// participe présent do not, since their stems are the ones vient leaves out (venions, viennent,
  /// venant). For the passé composé, a cell with its auxiliary does, and the bare participle,
  /// which leaves out est venu's être, does not (Josh, 2026-11-27).
  func isShown(by tense: Tense) -> Bool {
    switch self {
    case .présent:
      switch tense {
      case .indicatifPrésent, .impératif:
        return true
      default:
        return false
      }
    case .passéComposé:
      return tense.isCompound
    case .futur, .passéSimple:
      return true
    }
  }

  /// The cell a key conjugation of the verb asks: the il form, or when a defective verb lacks it,
  /// the first cell of the stem that the verb has, as issu is issir's only cell. Nil when the verb
  /// has none.
  func askedCell(of verb: Verb) -> Tense? {
    Self.cellsByStem[self]?.first(where: verb.canBeQuizzed)
  }

  /// Each stem's cells that a quiz can ask, the il form first, then those that show the stem.
  private static let cellsByStem: [Self: [Tense]] = Dictionary(uniqueKeysWithValues: allCases.map { stem in
    let cells = QuizTenseSlot.allCases.flatMap(\.cells).filter { Self($0) == stem && $0 != stem.keyTense }
    return (stem, [stem.keyTense] + cells.filter { stem.isShown(by: $0) } + cells.filter { !stem.isShown(by: $0) })
  })

  /// The il form, as the verb page's key conjugations show it.
  var keyTense: Tense {
    switch self {
    case .présent:
      return .indicatifPrésent(.thirdSingular)
    case .passéComposé:
      return .passéComposé(.thirdSingular)
    case .futur:
      return .futurSimple(.thirdSingular)
    case .passéSimple:
      return .passéSimple(.thirdSingular)
    }
  }
}

extension Tense {
  /// The cell's name in the stored record, as a pattern's key names its cell: the article's key,
  /// and the person's raw value where the cell has one.
  var cellKey: String {
    [articleKey, personNumber?.rawValue].compactMap { $0 }.joined(separator: Self.cellKeySeparator)
  }

  init?(cellKey: String) {
    let parts = cellKey.components(separatedBy: Self.cellKeySeparator)
    guard (1 ... 2).contains(parts.count) else {
      return nil
    }
    self.init(articleKey: parts[0], person: parts.count == 2 ? parts[1] : nil)
  }

  /// A cell a quiz can ask, from its article's key and its person's raw value, nil for a
  /// participle. Nil when no slot holds it.
  init?(articleKey: String, person: String?) {
    guard let slot = QuizTenseSlot(key: articleKey) else {
      return nil
    }
    guard let person else {
      guard slot.constructor == nil, let cell = slot.cells.first else {
        return nil
      }
      self = cell
      return
    }
    guard let personNumber = PersonNumber(rawValue: person), let cell = slot.constructor?(personNumber) else {
      return nil
    }
    self = cell
  }

  private static let cellKeySeparator = ":"
}
