//
//  QuizLiveActivity.swift
//  ConjuguerWidget
//

import ActivityKit
import SwiftUI
import WidgetKit

struct QuizLiveActivity: Widget {
  var body: some WidgetConfiguration {
    ActivityConfiguration(for: QuizActivityAttributes.self) { context in
      QuizLockScreenView(context: context)
    } dynamicIsland: { context in
      DynamicIsland {
        DynamicIslandExpandedRegion(.leading) {
          Label {
            Text(verbatim: "\(context.state.currentQuestion)/\(context.state.totalQuestions)")
          } icon: {
            Image(systemName: "list.number")
          }
          .font(.headline)
        }
        DynamicIslandExpandedRegion(.trailing) {
          Label {
            Text(verbatim: "\(context.state.score)")
          } icon: {
            Image(systemName: "star.fill")
          }
          .font(.headline)
        }
        DynamicIslandExpandedRegion(.center) {
          if context.state.showsTime {
            QuizElapsedText(state: context.state)
              .font(.title2)
              .monospacedDigit()
          } else {
            Text(verbatim: context.attributes.level)
              .font(.headline)
          }
        }
        DynamicIslandExpandedRegion(.bottom) {
          ProgressView(
            value: Double(context.state.currentQuestion),
            total: Double(context.state.totalQuestions)
          )
          .tint(.blue)
        }
      } compactLeading: {
        Text(verbatim: "\(context.state.currentQuestion)/\(context.state.totalQuestions)")
          .font(.caption)
          .monospacedDigit()
      } compactTrailing: {
        Text(verbatim: "\(context.state.score)")
          .font(.caption)
          .monospacedDigit()
      } minimal: {
        Text(verbatim: "\(context.state.currentQuestion)")
          .font(.caption)
          .monospacedDigit()
      }
    }
  }
}

private struct QuizLockScreenView: View {
  let context: ActivityViewContext<QuizActivityAttributes>

  var body: some View {
    HStack {
      VStack(alignment: .leading, spacing: 8) {
        Text(WidgetL.LiveActivity.title)
          .font(.headline)
        Text(verbatim: context.attributes.level)
          .font(.subheadline)
          .foregroundStyle(.secondary)
      }

      Spacer()

      VStack(alignment: .trailing, spacing: 8) {
        HStack(spacing: 4) {
          Image(systemName: "star.fill")
            .foregroundStyle(.yellow)
          Text(verbatim: "\(context.state.score)")
            .font(.title2.bold())
            .monospacedDigit()
        }
        HStack(spacing: 4) {
          Text(verbatim: "\(context.state.currentQuestion) / \(context.state.totalQuestions)")
            .monospacedDigit()
          if context.state.showsTime {
            Text(verbatim: "·")
            QuizElapsedText(state: context.state)
              .monospacedDigit()
          }
        }
        .font(.subheadline)
        .foregroundStyle(.secondary)
      }
    }
    .padding()
  }
}

private extension QuizActivityAttributes.ContentState {
  var showsTime: Bool {
    startDate != nil || elapsedTime != nil
  }
}

// While the quiz clock runs the OS animates the elapsed time from `startDate`
// (`Text(_, style: .timer)`); while it stands still, for a held correction or once the quiz is
// finished, the time it stopped at is shown, since the OS's timer cannot pause. Nothing shows
// while the quiz clock is hidden.
private struct QuizElapsedText: View {
  let state: QuizActivityAttributes.ContentState

  var body: some View {
    if let startDate = state.startDate {
      Text(startDate, style: .timer)
    } else if let elapsedTime = state.elapsedTime {
      Text(verbatim: elapsedTime)
    }
  }
}
