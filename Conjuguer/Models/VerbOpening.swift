//
//  VerbOpening.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/28/26.
//

import Foundation

/// What opening a verb page says about the learner's memory of it, and so what the open does to
/// the practice record. Each place that opens a page chooses one, beside the `AnalyticsSource` it
/// reports, so that renaming, splitting, or reusing a reporting value cannot change the schedule.
enum VerbOpening: String, Hashable {
  /// The learner had to look the verb up: a search's result or its guess, or Look Up a Verb. The
  /// verb's key conjugations go back to the first box (Josh, 2026-11-27).
  case lookup

  /// Any other way to the page: a correction's link, the review card, My Verbs, a related verb, a
  /// collection, the Mastery page, the widget, Spotlight, or a link. It enters the verb's key
  /// conjugations that are not yet in the record and moves nothing else.
  case visit

  var restartsKeyConjugations: Bool {
    self == .lookup
  }
}
