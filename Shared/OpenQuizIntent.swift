//
//  OpenQuizIntent.swift
//  Conjuguer
//
//  Shared between the app and the widget extension.
//

import AppIntents

/// The Quick Quiz control's action.
struct OpenQuizIntent: PendingDeeplinkIntent {
  // A literal, as in OpenRandomVerbIntent: AppIntents cannot read a WidgetL accessor here.
  static let title = LocalizedStringResource("Widget.intentOpenQuiz", defaultValue: "Open Quiz")
  static let openAppWhenRun = true
  static let pendingDeeplink = WidgetDeeplink.quiz
}
