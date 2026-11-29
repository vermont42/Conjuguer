//
//  AnalyticsSpy.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/25/18.
//  Copyright © 2018 Josh Adams. All rights reserved.
//

class AnalyticsSpy: Analytics {
  private(set) var signalNames: [AnalyticsName] = []
  /// What TelemetryDeck would receive, keyed by each key's raw value.
  private(set) var signalParameters: [[String: String]] = []
  /// Each value sent outside its key's closed set (`ParameterKey.admits(_:)`), as "signal key=value".
  private(set) var inadmissibleValues: [String] = []

  func initialize(appID: String) {}

  func signal(name: AnalyticsName, parameters: [ParameterKey: String]) {
    signalNames.append(name)
    signalParameters.append(Dictionary(uniqueKeysWithValues: parameters.map { ($0.key.rawValue, $0.value) }))
    for (key, value) in parameters where !key.admits(value) {
      inadmissibleValues.append("\(name.rawValue) \(key.rawValue)=\(value)")
    }
  }
}
