//
//  FrenchLetterKeyRow.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/22/26.
//

import SwiftUI

/// The accented letters French verb forms use, to show above the keyboard. The caller decides
/// where a letter goes, so a field that tracks its selection can insert at the cursor.
struct FrenchLetterKeyRow: View {
  // Search folds ï and œ, which fourteen verbs use between them (hair finds haïr), so its row
  // leaves them out. The quiz does not fold them. No verb form uses à, ù, or ë.
  static let searchLetters = ["é", "è", "ê", "â", "î", "ô", "û", "ç"]
  static let quizLetters = ["é", "è", "ê", "â", "î", "ï", "ô", "œ", "û", "ç"]

  var letters = Self.searchLetters
  let insert: (String) -> Void

  var body: some View {
    HStack(spacing: 4) {
      ForEach(letters, id: \.self) { letter in
        Button {
          insert(letter)
        } label: {
          Text(verbatim: letter)
            .font(.title3)
            .frame(minWidth: 26, idealWidth: 30, maxWidth: .infinity, minHeight: 40)
        }
        .buttonStyle(LetterKeyButtonStyle())
        .frenchPronunciation()
        .accessibilityIdentifier("french_letter_key_\(letter)")
      }
    }
    .dynamicTypeSize(...DynamicTypeSize.xxxLarge)
  }
}

private struct LetterKeyButtonStyle: ButtonStyle {
  func makeBody(configuration: Configuration) -> some View {
    configuration.label
      .foregroundStyle(Color.customBlue)
      .background(Color.customBlue.opacity(configuration.isPressed ? 0.3 : 0.15), in: RoundedRectangle(cornerRadius: 8, style: .continuous))
      .contentShape(Rectangle())
  }
}

#Preview {
  FrenchLetterKeyRow { _ in }
    .padding()
}
