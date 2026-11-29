//
//  LocalizationCatalogTests.swift
//  ConjuguerTests
//

import Foundation
import Testing

/// Reads both string catalogs from the source tree and holds them to `.claude/rules/localization_catalog.md`:
/// every key translated into French, the same format specifiers in each language, French
/// punctuation set off by a narrow no-break space, and every accessor's key present.
struct LocalizationCatalogTests {
  private static let repository = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent()
  static let appCatalog = "Conjuguer/Assets/Localizable.xcstrings"
  static let widgetCatalog = "ConjuguerWidget/Localizable.xcstrings"
  private static let narrowNoBreakSpace: Character = "\u{202F}"

  /// What the rules leave alone, by key: English quoted verbatim and the irregularity notation.
  private static let punctuationExceptions: [String: [String]] = [
    "Info.creditsText": [#"Creative Commons: By"#],
    "Info.futurSimpleText": [#"\[;\]"#],
    "Info.irregularitiesText": [#"(?m)^[A-Za-z0-9, ]+:"#, #"\]~: ~\["#]
  ]

  /// A tense with no second name in French, whose page then shows none.
  private static let emptyInFrench: Set = [
    "TenseSecondName.futurAntérieur",
    "TenseSecondName.participePassé",
    "TenseSecondName.participePrésent",
    "TenseSecondName.passéAntérieur",
    "TenseSecondName.passéSurcomposé",
    "TenseSecondName.radicalFutur"
  ]

  private struct Unit {
    let key: String
    let language: String
    let state: String?
    let value: String
  }

  private static func entries(of catalog: String) throws -> [String: [String: Any]] {
    let data = try Data(contentsOf: repository.appending(path: catalog))
    let root = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
    return try #require(root["strings"] as? [String: [String: Any]])
  }

  /// Every value of a key in one language, each plural form apart. Nil when the language is absent.
  private static func units(key: String, entry: [String: Any], language: String) -> [Unit]? {
    guard let localization = (entry["localizations"] as? [String: Any])?[language] as? [String: Any] else {
      return nil
    }
    var stringUnits: [[String: Any]] = []
    if let unit = localization["stringUnit"] as? [String: Any] {
      stringUnits.append(unit)
    }
    let plural = (localization["variations"] as? [String: Any])?["plural"] as? [String: Any] ?? [:]
    stringUnits += plural.values.compactMap { ($0 as? [String: Any])?["stringUnit"] as? [String: Any] }
    return stringUnits.map {
      Unit(key: key, language: language, state: $0["state"] as? String, value: $0["value"] as? String ?? "")
    }
  }

  private static func translatableEntries(of catalog: String) throws -> [(String, [String: Any])] {
    try entries(of: catalog)
      .filter { ($0.value["shouldTranslate"] as? Bool) != false }
      .sorted { $0.key < $1.key }
  }

  @Test(arguments: [appCatalog, widgetCatalog])
  func everyKeyHasATranslatedFrenchValue(catalog: String) throws {
    for (key, entry) in try Self.translatableEntries(of: catalog) {
      for language in ["en", "fr"] {
        guard let units = Self.units(key: key, entry: entry, language: language), !units.isEmpty else {
          Issue.record("\(key) has no \(language) value.")
          continue
        }
        let mayBeEmpty = language == "fr" && Self.emptyInFrench.contains(key)
        for unit in units where unit.state != "translated" || (unit.value.isEmpty && !mayBeEmpty) {
          Issue.record("\(key)'s \(language) value is \(unit.state ?? "without a state"): \"\(unit.value)\"")
        }
      }
    }
  }

  @Test(arguments: [appCatalog, widgetCatalog])
  func formatSpecifiersAgree(catalog: String) throws {
    for (key, entry) in try Self.translatableEntries(of: catalog) {
      let english = Set((Self.units(key: key, entry: entry, language: "en") ?? []).map { Self.specifiers(in: $0.value) })
      let french = Set((Self.units(key: key, entry: entry, language: "fr") ?? []).map { Self.specifiers(in: $0.value) })
      #expect(english == french, "\(key)'s specifiers differ: \(english) in English, \(french) in French.")
    }
  }

  @Test(arguments: [appCatalog, widgetCatalog])
  func frenchPunctuationTakesANarrowNoBreakSpace(catalog: String) throws {
    for (key, entry) in try Self.translatableEntries(of: catalog) {
      for unit in Self.units(key: key, entry: entry, language: "fr") ?? [] {
        for fault in try Self.punctuationFaults(in: unit.value, exceptions: Self.punctuationExceptions[key] ?? []) {
          Issue.record("\(key): \"\(fault)\" lacks U+202F.")
        }
      }
    }
  }

  @Test func theCheckFindsAMissingSpace() throws {
    #expect(try Self.punctuationFaults(in: "Score : 3", exceptions: []).count == 1)
    #expect(try Self.punctuationFaults(in: "« parler\u{202F}»", exceptions: []).count == 1)
    #expect(try Self.punctuationFaults(in: "Presque\u{00A0}!", exceptions: []).count == 1)
    #expect(try Self.punctuationFaults(in: "Score\u{202F}: 3, à 1:23, ?!", exceptions: []).count == 1)
    #expect(try Self.punctuationFaults(in: "‡https://example.com‡ et «\u{202F}parler\u{202F}»", exceptions: []).isEmpty)
    #expect(Self.specifiers(in: "%1$@ de %2$lld, %@") == [Specifier(position: 1, type: "@"), Specifier(position: 2, type: "lld"), Specifier(position: 3, type: "@")])
  }

  @Test(arguments: [
    ("Conjuguer/Models/L.swift", appCatalog),
    ("Shared/WidgetL.swift", widgetCatalog)
  ])
  func everyAccessorNamesAKeyInItsCatalog(source: String, catalog: String) throws {
    let code = try String(contentsOf: Self.repository.appending(path: source), encoding: .utf8)
    let keys = Set(try Self.entries(of: catalog).keys)
    let named = code.matches(of: #/(?:String\(localized: |LocalizedStringResource\()"([^"\\]+)"/#).map { String($0.output.1) }
    #expect(!named.isEmpty)
    for key in named {
      #expect(keys.contains(key), "\(source) names \(key), which \(catalog) lacks.")
    }
  }

  struct Specifier: Hashable, CustomStringConvertible {
    let position: Int
    let type: String

    var description: String {
      "%\(position)$\(type)"
    }
  }

  /// "%1$@ de %lld" as (1, @) and (2, lld): an unnumbered specifier takes the next position.
  static func specifiers(in value: String) -> [Specifier] {
    var next = 0
    var result: [Specifier] = []
    for match in value.matches(of: #/%(?:(\d+)\$)?[-+ 0\#]*\d*(?:\.\d+)?(lld|llu|ld|lu|lf|d|u|f|s|@|%)/#) {
      let type = String(match.output.2)
      guard type != "%" else {
        continue
      }
      next += 1
      result.append(Specifier(position: match.output.1.flatMap { Int($0) } ?? next, type: type))
    }
    return result.sorted { $0.position < $1.position }
  }

  /// Each `: ; ! ?` without U+202F before it, and each « or » without U+202F inside it, outside a
  /// URL, a time such as 1:23, the second of two marks, and the key's exceptions.
  static func punctuationFaults(in value: String, exceptions: [String]) throws -> [String] {
    var masked = value
    for pattern in exceptions + [#"‡[^‡]*‡"#, #"https?://\S+"#] {
      let regex = try Regex(pattern)
      masked = masked.replacing(regex) { String(repeating: "x", count: value[$0.range].count) }
    }
    let characters = Array(masked)
    let original = Array(value)
    var faults: [String] = []
    for (index, character) in characters.enumerated() {
      let previous = index > 0 ? characters[index - 1] : nil
      let next = index + 1 < characters.count ? characters[index + 1] : nil
      let isFault: Bool
      switch character {
      case ":", ";", "!", "?":
        let isTime = previous?.isNumber == true && next?.isNumber == true
        let followsAMark = previous.map { ":;!?".contains($0) } ?? false
        isFault = !isTime && !followsAMark && previous != narrowNoBreakSpace
      case "«":
        isFault = next != narrowNoBreakSpace
      case "»":
        isFault = previous != narrowNoBreakSpace
      default:
        isFault = false
      }
      if isFault {
        faults.append(String(original[max(0, index - 20)..<min(original.count, index + 10)]))
      }
    }
    return faults
  }
}
