//
//  QuizHubRows.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import SwiftUI

/// A row of the Quiz tab's hub: a button that starts a session while it has questions, and
/// otherwise a line saying why it has none.
struct QuizHubRow: View {
  let title: String
  let detail: String
  /// What VoiceOver reads in the detail's place, such as a sentence for a challenge's dots.
  var accessibilityDetail: String?
  /// A taken challenge's dots, under the detail.
  var outcomes: [DailyChallenge.Outcome]?
  let systemImage: String
  var accessorySystemImage = "play.circle.fill"
  /// Ends in `_button` while the row starts something, and in `_empty` otherwise.
  let identifier: String
  let hint: String
  /// Nil for a row with nothing to start.
  let start: (() -> Void)?

  var body: some View {
    let content = QuizHubRowContent(
      title: title,
      detail: detail,
      accessibilityDetail: accessibilityDetail,
      outcomes: outcomes,
      systemImage: systemImage,
      accessorySystemImage: start == nil ? nil : accessorySystemImage
    )
    if let start {
      Button(action: start) {
        content
      }
      .buttonStyle(.plain)
      .accessibilityHint(hint)
      .accessibilityIdentifier("\(identifier)_button")
    } else {
      content
        .accessibilityIdentifier("\(identifier)_empty")
    }
  }
}

/// A hub row's symbol, title, detail, and what a tap does: a play symbol for a row that starts a
/// session, a chevron for one that opens a list, and nothing for the last quiz, which only reports.
struct QuizHubRowContent: View {
  let title: String
  /// A line between the title and the detail, in the title's color: the last quiz's subject.
  var subject: String?
  let detail: String
  var detailFont = captionFont
  var accessibilityDetail: String?
  var outcomes: [DailyChallenge.Outcome]?
  let systemImage: String
  let accessorySystemImage: String?

  var body: some View {
    HStack(spacing: Layout.doubleDefaultSpacing) {
      Image(systemName: systemImage)
        .font(.title2)
        .foregroundStyle(Color.customBlue)
        .frame(width: 32)
        .accessibilityHidden(true)

      VStack(alignment: .leading, spacing: 2) {
        Text(title)
          .font(bodyEmphasisFont)
          .foregroundStyle(Color.customForeground)
        if let subject {
          Text(subject)
            .font(captionFont)
            .foregroundStyle(Color.customForeground)
            .fixedSize(horizontal: false, vertical: true)
        }
        Text(detail)
          .font(detailFont)
          .foregroundStyle(Color.customGray)
          .fixedSize(horizontal: false, vertical: true)
          .accessibilityLabel(accessibilityDetail ?? detail)
        if let outcomes {
          ChallengeDots(outcomes: outcomes, size: 12)
            .padding(.top, 4)
            .accessibilityHidden(true)
        }
      }

      Spacer(minLength: 0)

      if let accessorySystemImage {
        Image(systemName: accessorySystemImage)
          .font(accessorySystemImage == "chevron.right" ? .body : .title)
          .foregroundStyle(Color.customBlue)
          .accessibilityHidden(true)
      }
    }
    .frame(maxWidth: .infinity, alignment: .leading)
    .contentShape(.rect)
    .accessibilityElement(children: .combine)
  }
}

/// The quiz's three fact tiles side by side, unless the longest level name would truncate in a
/// third of the row even at its smallest scale, as "Elementary" does at XXXL on a 375-point
/// iPhone. Then the level's tile takes a row of its own.
struct QuizFactRow<Facts: View, Level: View>: View {
  let levelNames: [String]
  @ViewBuilder let facts: Facts
  @ViewBuilder let level: Level
  @State private var rowWidth: CGFloat = 0
  @State private var levelNameWidth: CGFloat = 0
  @State private var menuIndicatorWidth: CGFloat = 0

  var body: some View {
    Group {
      if levelFitsInRow {
        HStack(alignment: .top, spacing: Layout.defaultSpacing) {
          facts
          level
        }
        // Tiles of equal height.
        .fixedSize(horizontal: false, vertical: true)
      } else {
        VStack(spacing: Layout.defaultSpacing) {
          HStack(alignment: .top, spacing: Layout.defaultSpacing) {
            facts
          }
          .fixedSize(horizontal: false, vertical: true)
          level
        }
      }
    }
    .frame(maxWidth: .infinity)
    .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { rowWidth = $0 }
    .background {
      VStack {
        ZStack {
          ForEach(levelNames, id: \.self) { name in
            Text(verbatim: name)
          }
        }
        .fixedSize()
        .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { levelNameWidth = $0 }

        QuizFactTile.menuIndicator
          .fixedSize()
          .onGeometryChange(for: CGFloat.self) { $0.size.width } action: { menuIndicatorWidth = $0 }
      }
      .font(QuizFactTile.valueFont)
      .hidden()
    }
  }

  // The row's width is the same in both layouts, so the choice cannot oscillate.
  private var levelFitsInRow: Bool {
    guard rowWidth > 0 else {
      return true
    }
    let tileWidth = (rowWidth - 2 * Layout.defaultSpacing) / 3 - 2 * QuizFactTile.horizontalPadding
    let smallestLevelValue = levelNameWidth * QuizFactTile.minimumTextScale + QuizFactTile.menuIndicatorSpacing + menuIndicatorWidth
    return smallestLevelValue <= tileWidth
  }
}

struct QuizFactTile: View {
  static let valueFont = bodyEmphasisFont
  static let minimumTextScale: CGFloat = 0.6
  static let menuIndicatorSpacing: CGFloat = 3
  static let horizontalPadding = Layout.defaultSpacing / 2

  static var menuIndicator: some View {
    Image(systemName: "chevron.up.chevron.down")
      .font(.caption2.bold())
      .foregroundStyle(Color.customBlue)
      .accessibilityHidden(true)
  }

  let systemImage: String
  let value: String
  let label: String
  var accessibilityLabel: String?
  var showsMenuIndicator = false

  var body: some View {
    VStack(spacing: Layout.defaultSpacing / 2) {
      Image(systemName: systemImage)
        .font(.title2)
        .foregroundStyle(Color.customBlue)
        .contentTransition(.symbolEffect(.replace))
        .frame(height: 30)
        .accessibilityHidden(true)

      HStack(spacing: Self.menuIndicatorSpacing) {
        Text(verbatim: value)
          .lineLimit(1)
          .minimumScaleFactor(Self.minimumTextScale)
        if showsMenuIndicator {
          Self.menuIndicator
        }
      }
      .font(Self.valueFont)
      .foregroundStyle(Color.customForeground)

      Text(label)
        .font(captionFont)
        .foregroundStyle(Color.customGray)
        .lineLimit(1)
        .minimumScaleFactor(Self.minimumTextScale)

      Spacer(minLength: 0)
    }
    .frame(maxWidth: .infinity, maxHeight: .infinity)
    .padding(.vertical, Layout.defaultSpacing * 1.5)
    .padding(.horizontal, Self.horizontalPadding)
    .background(Color.customBlue.opacity(0.08), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    .overlay {
      RoundedRectangle(cornerRadius: 14, style: .continuous)
        .strokeBorder(Color.customBlue.opacity(0.25), lineWidth: 1)
    }
    .contentShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
    .accessibilityElement(children: .combine)
    .modifier(OptionalAccessibilityLabel(label: accessibilityLabel))
  }
}

private struct OptionalAccessibilityLabel: ViewModifier {
  let label: String?

  func body(content: Content) -> some View {
    if let label {
      content.accessibilityLabel(label)
    } else {
      content
    }
  }
}
