//
//  InfoLinkTests.swift
//  ConjuguerTests
//

@testable import Conjuguer
import Foundation
import Testing

/// Every `‡…‡` link in every article, in both languages, opens something: an article whose
/// heading it names in that language, or a verb. The catalog is read from the source tree, since
/// the suite runs in English and would otherwise never see the French links.
@MainActor
@Suite(.testWorld)
struct InfoLinkTests {
  private static let catalog = URL(fileURLWithPath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Conjuguer/Assets/Localizable.xcstrings")

  /// The catalog's values in one language, by key. A key with no value in that language falls back
  /// to English at run time, so it falls back here too.
  private static func strings(language: String) throws -> [String: String] {
    let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: catalog)) as? [String: Any])
    let entries = try #require(root["strings"] as? [String: [String: Any]])
    return entries.compactMapValues { entry in
      let localizations = entry["localizations"] as? [String: Any]
      let unit = (localizations?[language] ?? localizations?["en"]) as? [String: Any]
      return (unit?["stringUnit"] as? [String: Any])?["value"] as? String
    }
  }

  private static func linkTargets(in text: String) -> [String] {
    text.split(separator: "‡", omittingEmptySubsequences: false)
      .enumerated()
      .filter { $0.offset.isMultiple(of: 2) == false }
      .map { String($0.element) }
  }

  @Test(arguments: ["en", "fr"])
  func everyLinkInAnArticleOpensSomething(language: String) throws {
    let strings = try Self.strings(language: language)
    let headings = Set(strings.filter { $0.key.hasPrefix("Info.") && $0.key.hasSuffix("Heading") }.values.map { $0.lowercased() })
    let texts = strings.filter { $0.key.hasPrefix("Info.") && $0.key.hasSuffix("Text") }
    #expect(texts.count == Info.infos.count)
    for (key, text) in texts {
      #expect(text.filter { $0 == "‡" }.count.isMultiple(of: 2), "\(key) [\(language)] has an unpaired ‡.")
      for target in Self.linkTargets(in: text) where !target.hasPrefix("http") {
        let name = target.replacingOccurrences(of: "(", with: "").replacingOccurrences(of: ")", with: "")
        let lowercased = name.prefix(1).lowercased() + name.dropFirst()
        let opens = headings.contains(name.lowercased()) || Verb.verbs[lowercased] != nil
        #expect(opens, "\(key) [\(language)] links to “\(target)”, which is no article’s heading and no verb.")
      }
    }
  }
}
