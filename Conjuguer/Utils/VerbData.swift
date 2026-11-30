//
//  VerbData.swift
//  Conjuguer
//
//  Created by Josh Adams on 6/3/26.
//

import Observation
import SwiftUI

// Bundled so a background parse can hand its results to the main actor in one Sendable
// transfer. The element types are value types whose inits are `nonisolated`, so building them
// off the main actor is safe.
nonisolated struct ParsedVerbData: Sendable {
  let models: [String: VerbModel]
  let verbs: [String: Verb]
  let defectGroups: [String: DefectGroup]
  let verbRankCount: Int
}

// A loading state gates the UI so it never renders against an empty store.
@MainActor
@Observable
final class VerbData {
  enum LoadState {
    case loading
    case loaded
  }

  private(set) var state: LoadState = .loading

  // Safe to run off the main actor: every type it constructs has a `nonisolated` init and it
  // touches no main-actor state. VerbParser threads the models dict through locally, rather
  // than the main-actor `VerbModel.models` store, so verb→model association happens here
  // without touching shared state.
  nonisolated static func parse() -> ParsedVerbData {
    let models = VerbModelParser().parse()
    let (verbs, populatedModels, rankCount) = VerbParser().parse(models: models)
    let defectGroups = DefectGroupParser().parse()
    return ParsedVerbData(models: populatedModels, verbs: verbs, defectGroups: defectGroups, verbRankCount: rankCount)
  }

  // computeIrregularities / sortVerbs resolve model parents through VerbModel.models, so they
  // must run on the main actor after the stores are assigned.
  static func publish(_ parsed: ParsedVerbData) {
    VerbModel.models = parsed.models
    Verb.verbs = parsed.verbs
    Verb.rankCount = parsed.verbRankCount
    DefectGroup.defectGroups = parsed.defectGroups
    VerbModel.computeIrregularities()
    VerbModel.sortVerbs()
  }

  static func loadSynchronously() {
    publish(parse())
  }

  func load() async {
    await Self.ensureLoaded()
    state = .loaded
  }

  private static var loadingTask: Task<Void, Never>?

  // Parses once however many callers ask: the app's window, and an App Intent that the system
  // runs in a background launch before any window exists.
  static func ensureLoaded() async {
    guard Verb.verbs.isEmpty else {
      return
    }
    if let loadingTask {
      await loadingTask.value
      return
    }
    let task = Task {
      let parsed = await Task.detached(priority: .userInitiated) {
        VerbData.parse()
      }.value
      VerbData.publish(parsed)
    }
    loadingTask = task
    await task.value
  }
}
