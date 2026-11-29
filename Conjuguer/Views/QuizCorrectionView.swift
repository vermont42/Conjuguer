//
//  QuizCorrectionView.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/23/26.
//

import SwiftUI

extension EnvironmentValues {
  /// True on the pages a quiz pushes over a held correction, which offer no quiz of their own.
  @Entry var isBeneathQuiz = false
}

/// A wrong answer, held: what the learner typed and the right answer, with the letters that differ
/// marked, a sentence completed, what was wrong when the Conjugator can say, links to the verb's
/// page and its model's page, and Continue.
struct QuizCorrectionView: View {
  let question: QuizQuestion
  let correction: QuizCorrection
  /// False in a quiz begun from the verb's own page, where a link back to it would be circular.
  let showsVerbLink: Bool
  var accessibilityIsFocused: AccessibilityFocusState<Bool>.Binding
  let onOpen: (VerbPageRoute) -> Void
  let onContinue: () -> Void

  static let continueButtonID = "quiz_continue_button"

  // As wide as an iPhone's, and no wider on an iPad, where the quiz spans the screen.
  private static let continueMaxWidth: CGFloat = 400
  private static let maxSpokenLetters = 3

  private var difference: AnswerDifference {
    correction.difference
  }

  var body: some View {
    VStack(alignment: .leading, spacing: Layout.doubleDefaultSpacing) {
      VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
        if let recognition = question.recognition, let answer = correction.recognitionAnswer {
          givenRow(text: recognitionGivenText(answer), spoken: Self.spokenLine(answer.summary))
          VStack(alignment: .leading, spacing: 2) {
            Text(L.QuizView.correctAnswer)
              .smallLabel()
            ForEach(recognition.answerLines, id: \.self) { line in
              Text(verbatim: line)
                .font(bodyEmphasisFont)
                .foregroundStyle(Color.customBlue)
                .fixedSize(horizontal: false, vertical: true)
                .frenchPronunciation()
                .accessibilityLabel(Self.spokenLine(line))
            }
          }
        } else {
          givenRow(text: Self.givenText(difference), spoken: difference.given)
          VStack(alignment: .leading, spacing: 2) {
            Text(L.QuizView.correctAnswer)
              .smallLabel()
              .accessibilityValue(spokenLetters)
            Self.expectedText(difference)
              .font(bodyEmphasisFont)
              .fixedSize(horizontal: false, vertical: true)
              .frenchPronunciation()
              .accessibilityLabel(difference.expected.lowercased())
          }
        }

        if let sentence = question.sentence {
          Label {
            Text(verbatim: sentence.completed)
              .italic()
          } icon: {
            Image(systemName: "text.quote")
          }
          .font(bodyFont)
          .foregroundStyle(Color.customForeground)
          .fixedSize(horizontal: false, vertical: true)
          .frenchPronunciation()
          .accessibilityIdentifier("quiz_correction_sentence")
        }

        if let diagnosis = correction.diagnosis {
          Label(diagnosis.line, systemImage: "lightbulb.fill")
            .font(bodyFont)
            .foregroundStyle(Color.customForeground)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("quiz_correction_diagnosis")
        }

        if correction.willBeReasked {
          Label(L.QuizView.willBeAskedAgain, systemImage: "arrow.uturn.backward")
            .font(captionFont)
            .foregroundStyle(Color.customGray)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("quiz_correction_will_be_asked_again")
        }
      }
      // Each part is its own element, because VoiceOver reads an element in one language: the
      // labels in the interface's, the answers and the sentence in French.
      .accessibilityElement(children: .contain)

      HStack(spacing: Layout.defaultSpacing) {
        if showsVerbLink {
          link(Text(verbatim: question.verb.infinitifWithPossibleExtraLetters), systemImage: "book.fill", isFrench: true, identifier: "quiz_correction_verb") {
            onOpen(.verb(VerbDestination(
              verb: question.verb,
              source: .quizCorrection,
              opening: .visit,
              marks: MarkedConjugations(tenses: [question.tense])
            )))
          }
        }
        if let model = VerbModel.models[question.verb.model] {
          link(modelText(model), systemImage: "key.fill", isFrench: false, identifier: "quiz_correction_model") {
            onOpen(.model(model))
          }
        }
      }

      Button(action: onContinue) {
        Label(L.QuizView.continueAfterCorrection, systemImage: "arrow.right")
          .buttonLabel()
          .frame(maxWidth: Self.continueMaxWidth)
      }
      .funButton()
      .controlSize(.large)
      .frame(maxWidth: .infinity)
      .accessibilityHint(L.QuizView.continueHint)
      .accessibilityIdentifier(Self.continueButtonID)
      .id(Self.continueButtonID)
    }
    .card(accent: ConjugationResult.noMatch.feedbackColor)
  }

  /// The learner's answer under "Your Answer:", which VoiceOver reads first, as "Incorrect. Your
  /// Answer:", when a correction is held.
  private func givenRow(text: Text, spoken: String) -> some View {
    VStack(alignment: .leading, spacing: 2) {
      Text(L.QuizView.yourAnswer)
        .smallLabel()
        .accessibilityLabel("\(L.QuizView.incorrect) \(L.QuizView.yourAnswer)")
        .accessibilityHint(L.QuizView.correctionHint)
        .accessibilityFocused(accessibilityIsFocused)
        .accessibilityIdentifier("quiz_correction")
      text
        .font(bodyEmphasisFont)
        .fixedSize(horizontal: false, vertical: true)
        .frenchPronunciation(forReal: !spoken.isEmpty)
        .accessibilityLabel(spoken.isEmpty ? L.QuizView.none : spoken)
    }
  }

  private func modelText(_ model: VerbModel) -> Text {
    Text(verbatim: "\(L.VerbView.modelWithColon) \(model.exemplar) (\(model.id))")
  }

  private func link(_ text: Text, systemImage: String, isFrench: Bool, identifier: String, action: @escaping () -> Void) -> some View {
    Button(action: action) {
      Label {
        text
          .lineLimit(1)
          .minimumScaleFactor(0.7)
      } icon: {
        Image(systemName: systemImage)
      }
      .font(captionFont)
      .foregroundStyle(Color.customBlue)
      .padding(.horizontal, 10)
      .padding(.vertical, 6)
      .background(Color.customBlue.opacity(0.1), in: Capsule())
    }
    .buttonStyle(.plain)
    .frenchPronunciation(forReal: isFrench)
    .accessibilityHint(L.QuizView.correctionLinkHint)
    .accessibilityIdentifier(identifier)
  }

  /// "Letters that differ: é", read after "Correct Answer:", only while there are few enough to help.
  private var spokenLetters: String {
    let letters = difference.expectedMarkedLetters
    guard !letters.isEmpty, letters.count <= Self.maxSpokenLetters else {
      return ""
    }
    return L.QuizView.differingLetters(letters.joined(separator: ", "))
  }

  /// "venir, indicatif présent, je", without the dots VoiceOver would read as punctuation.
  private static func spokenLine(_ line: String) -> String {
    line.replacingOccurrences(of: " · ", with: ", ")
  }

  /// A recognition answer part by part: the infinitive, then the tense and the person, each in red
  /// where the grade found it wrong. A wrong infinitive is red throughout, since one that lacks
  /// letters, as venir lacks revenir's, has nothing of its own to mark.
  private func recognitionGivenText(_ answer: RecognitionAnswer) -> Text {
    let wrong = correction.recognitionGrade?.wrongParts ?? Set(RecognitionPart.allCases)
    var result = AttributedString()
    if wrong.contains(.infinitive) {
      var infinitive = Self.givenAttributedText(difference)
      infinitive.foregroundColor = Color.customRed
      result.append(infinitive)
    } else {
      var infinitive = AttributedString(AnswerSpelling.normalized(answer.infinitif))
      infinitive.foregroundColor = Color.customForeground
      result.append(infinitive)
    }
    let parts: [(String, RecognitionPart)] = [(answer.slot.recognitionName, .tense)]
      + (answer.personNumber.map { [(RecognitionQuestion.personLabel($0), .person)] } ?? [])
    for (text, part) in parts {
      var separator = AttributedString(" · ")
      separator.foregroundColor = Color.customGray
      result.append(separator)
      var piece = AttributedString(text)
      piece.foregroundColor = wrong.contains(part) ? Color.customRed : Color.customForeground
      if wrong.contains(part) {
        piece.strikethroughStyle = Text.LineStyle(pattern: .solid, color: .customRed)
      }
      result.append(piece)
    }
    return Text(result)
  }

  // The red letters of a conjugation mark its irregularity, so a difference is shown another
  // way: a tinted background, struck through in the learner's answer and underlined in the right
  // one.
  static func givenText(_ difference: AnswerDifference) -> Text {
    guard !difference.given.isEmpty else {
      return Text(verbatim: "—").foregroundStyle(Color.customGray)
    }
    return Text(givenAttributedText(difference))
  }

  private static func givenAttributedText(_ difference: AnswerDifference) -> AttributedString {
    var result = AttributedString()
    for (character, isMarked) in zip(Array(difference.given), difference.givenMarks) {
      var part = AttributedString(String(character))
      part.foregroundColor = Color.customForeground
      if isMarked {
        part.foregroundColor = Color.customRed
        part.backgroundColor = Color.customRed.opacity(0.35)
        part.strikethroughStyle = Text.LineStyle(pattern: .solid, color: .customRed)
      }
      result.append(part)
    }
    return result
  }

  static func expectedText(_ difference: AnswerDifference) -> Text {
    var result = AttributedString()
    for (character, isMarked) in zip(Array(difference.expected), difference.expectedMarks) {
      let isIrregular = character.isLetter && !character.isLowercase
      var part = AttributedString(character.lowercased())
      part.foregroundColor = isIrregular ? Color.customRed : Color.customBlue
      if isMarked {
        part.backgroundColor = Color.customGreen.opacity(0.4)
        part.underlineStyle = Text.LineStyle(pattern: .solid, color: .customGreen)
      }
      result.append(part)
    }
    return Text(result)
  }
}
