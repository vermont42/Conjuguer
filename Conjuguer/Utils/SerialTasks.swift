//
//  SerialTasks.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import Foundation

/// Runs each piece of asynchronous work after the one before it has finished, so that two pieces
/// started close together cannot interleave at their awaits.
final class SerialTasks {
  private var last: Task<Void, Never>?

  @discardableResult
  func enqueue(_ work: @escaping () async -> Void) -> Task<Void, Never> {
    let previous = last
    let task = Task {
      await previous?.value
      await work()
    }
    last = task
    return task
  }
}
