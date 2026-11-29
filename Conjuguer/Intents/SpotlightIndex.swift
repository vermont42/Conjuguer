//
//  SpotlightIndex.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/27/26.
//

protocol SpotlightIndex {
  func deleteAllEntries() async throws
  func index(_ entities: [VerbEntity]) async throws
}
