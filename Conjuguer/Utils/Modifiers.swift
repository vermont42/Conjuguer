//
//  Modifiers.swift
//  Conjuguer
//
//  Created by Josh Adams on 2/28/21.
//

import SwiftUI

extension View {
  func leftAligned() -> some View {
    modifier(LeftAligned())
  }

  func rightAligned() -> some View {
    modifier(RightAligned())
  }

  func tableText() -> some View {
    modifier(TableText())
  }

  func frenchPronunciation(forReal: Bool = true) -> some View {
    modifier(FrenchPronunciation(forReal: forReal))
  }

  func englishPronunciation() -> some View {
    modifier(EnglishPronunciation())
  }

  func subheadingLabel() -> some View {
    modifier(SubheadingLabel())
  }

  func bodyLabel() -> some View {
    modifier(BodyLabel())
  }

  func smallLabel() -> some View {
    modifier(SmallLabel())
  }

  func translationLabel() -> some View {
    modifier(TranslationLabel())
  }

  func settingsLabel() -> some View {
    modifier(SettingsLabel())
  }

  func headingLabel() -> some View {
    modifier(HeadingLabel())
  }

  func headingForegroundLabel() -> some View {
    modifier(HeadingForegroundLabel())
  }

  func buttonLabel() -> some View {
    modifier(ButtonLabel())
  }

  func funButton(tint: Color = .customBlue) -> some View {
    modifier(FunButton(tint: tint))
  }

  func card(accent: Color? = nil) -> some View {
    modifier(Card(accent: accent))
  }

  func numericText() -> some View {
    modifier(NumericText())
  }

  func scrollFade() -> some View {
    modifier(ScrollFade())
  }

  func sheetDismissable(pushesTenseArticles: Bool = false) -> some View {
    modifier(SheetDismissable(pushesTenseArticles: pushesTenseArticles))
  }

  func screenBackground() -> some View {
    modifier(ScreenBackground())
  }

  /// `viewAppeared` names the screen by its type, so that `viewName` can carry nothing else.
  func recordsAppearance(as type: any View.Type) -> some View {
    modifier(RecordsAppearance(name: "\(type)"))
  }

  /// A long press, or a right-click on a Mac, offers to copy `text`. VoiceOver gets the same
  /// choice as an action. Nil or empty offers nothing.
  func copyOnLongPress(_ text: String?) -> some View {
    modifier(CopyOnLongPress(text: text))
  }
}

private struct CopyOnLongPress: ViewModifier {
  let text: String?

  func body(content: Content) -> some View {
    // The margin goes on before the menu and comes off after it, so the lifted preview does not
    // crop the first and last letters while the layout stays as it was.
    if let text, !text.isEmpty {
      content
        .padding(.horizontal, Self.previewMargin)
        .padding(.vertical, Self.previewMargin / 2)
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: 8))
        .contextMenu {
          Button {
            UIPasteboard.general.string = text
          } label: {
            Label(L.VerbView.copy, systemImage: "doc.on.doc")
          }
        }
        .accessibilityAction(named: Text(L.VerbView.copy)) {
          UIPasteboard.general.string = text
        }
        .padding(.horizontal, -Self.previewMargin)
        .padding(.vertical, -Self.previewMargin / 2)
    } else {
      content
    }
  }

  private static let previewMargin: CGFloat = 8
}

private struct RecordsAppearance: ViewModifier {
  @Environment(World.self) private var world
  let name: String

  func body(content: Content) -> some View {
    content
      .onAppear {
        world.analytics.signal(name: .viewAppeared, parameters: [ParameterKey.viewName: name])
      }
  }
}

private struct ScreenBackground: ViewModifier {
  func body(content: Content) -> some View {
    content
      .frame(maxWidth: .infinity, maxHeight: .infinity)
      .background(Color.customBackground.ignoresSafeArea())
  }
}

/// A sheet's own navigation stack, so that a verb page or a model page in the sheet pushes the
/// pages it leads to rather than stacking a sheet on the sheet.
private struct SheetDismissable: ViewModifier {
  let pushesTenseArticles: Bool
  @Environment(\.dismiss) private var dismiss
  @State private var path = NavigationPath()

  func body(content: Content) -> some View {
    NavigationStack(path: $path) {
      content
        .toolbar {
          ToolbarItem(placement: .topBarTrailing) {
            Button(L.Navigation.done) {
              dismiss()
            }
          }
        }
        .verbPageNavigation(path: $path, pushesTenseArticles: pushesTenseArticles) {
          dismiss()
        }
    }
  }
}

private struct SubheadingLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(buttonFont.smallCaps())
      .tracking(0.5)
      .foregroundStyle(Color.customGray)
  }
}

private struct TableText: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(tableRowFont)
      .foregroundStyle(Color.customForeground)
  }
}

private struct FrenchPronunciation: ViewModifier {
  let forReal: Bool

  func body(content: Content) -> some View {
    if forReal {
      content
        .environment(\.locale, .init(identifier: "fr-FR"))
    } else {
      content
    }
  }
}

private struct EnglishPronunciation: ViewModifier {
  func body(content: Content) -> some View {
    content
      .environment(\.locale, .init(identifier: "en-US"))
  }
}

private struct BodyLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(bodyFont)
      .foregroundStyle(Color.customForeground)
  }
}

private struct SmallLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(captionFont)
      .foregroundStyle(Color.customGray)
  }
}

private struct TranslationLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(bodyFont)
      .foregroundStyle(Color.customGray)
  }
}

private struct SettingsLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(captionFont)
      .foregroundStyle(Color.customForeground)
  }
}

private struct ButtonLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(buttonFont)
  }
}

private struct HeadingLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(headingFont)
      .foregroundStyle(Color.customBlue)
      .accessibilityAddTraits(.isHeader)
  }
}

private struct HeadingForegroundLabel: ViewModifier {
  func body(content: Content) -> some View {
    content
      .font(headingFont)
      .foregroundStyle(Color.customForeground)
      .accessibilityAddTraits(.isHeader)
  }
}

private struct LeftAligned: ViewModifier {
  func body(content: Content) -> some View {
    HStack {
      content
      Spacer()
    }
  }
}

private struct RightAligned: ViewModifier {
  func body(content: Content) -> some View {
    HStack {
      Spacer()
      content
    }
  }
}

private struct FunButton: ViewModifier {
  var tint: Color = .customBlue

  func body(content: Content) -> some View {
    content
      .buttonStyle(.glass)
      .tint(tint)
  }
}

private struct Card: ViewModifier {
  var accent: Color?
  var cornerRadius: CGFloat = 12

  func body(content: Content) -> some View {
    content
      .frame(maxWidth: .infinity, alignment: .leading)
      .padding(Layout.doubleDefaultSpacing)
      .background(Color.customSurface)
      .overlay(alignment: .leading) {
        if let accent {
          accent.frame(width: 4)
        }
      }
      .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
  }
}

private struct NumericText: ViewModifier {
  func body(content: Content) -> some View {
    content
      .monospacedDigit()
      .contentTransition(.numericText())
  }
}

private struct ScrollFade: ViewModifier {
  @Environment(\.accessibilityReduceMotion) private var reduceMotion

  func body(content: Content) -> some View {
    let reduceMotion = reduceMotion
    return content.scrollTransition { view, phase in
      view.opacity(reduceMotion ? 1 : 1 - abs(phase.value) * 0.12)
    }
  }
}
