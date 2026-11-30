//
//  VerbDestination.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/27/26.
//

import Foundation

struct VerbDestination: Hashable {
  let verb: Verb
  let source: AnalyticsSource
  let opening: VerbOpening
  var marks: MarkedConjugations?
}
