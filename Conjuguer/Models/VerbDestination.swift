//
//  VerbDestination.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/27/26.
//

import Foundation

/// A verb page to push or present: the verb, how it was reached for reporting, what the open does
/// to the practice record, and the cells a search marked.
struct VerbDestination: Hashable {
  let verb: Verb
  let source: AnalyticsSource
  let opening: VerbOpening
  var marks: MarkedConjugations?
}
