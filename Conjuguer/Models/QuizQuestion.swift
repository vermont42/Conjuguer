//
//  QuizQuestion.swift
//  Conjuguer
//

import Foundation

struct QuizQuestion {
  /// What the question asks for, and so which of `Quiz`'s submit paths grades it.
  enum Payload {
    /// A conjugation typed after its pronoun, the default quiz's question.
    case conjugation
    /// A Name the Conjugation question, whose prompt is a conjugation of `tense` and whose answer
    /// is a verb and a cell rather than a conjugation.
    case recognition(RecognitionQuestion)
    /// A Phrases à trous question, whose blank stands in an authored sentence.
    case sentence(GapSentence)
    /// A choice question, whose answer is one of two sentences.
    case choice(ChoicePrompt)
  }

  let verb: Verb
  let tense: Tense
  var payload = Payload.conjugation
  /// A missed question asked once more, a few questions after the miss.
  var isReask = false
  /// The questions shown together on one screen, such as a verb's key conjugations in Verb
  /// Essentials, share a step. Nil for a question shown alone.
  var stepID: UUID?

  var recognition: RecognitionQuestion? {
    if case .recognition(let recognition) = payload {
      return recognition
    }
    return nil
  }

  var sentence: GapSentence? {
    if case .sentence(let sentence) = payload {
      return sentence
    }
    return nil
  }

  var choice: ChoicePrompt? {
    if case .choice(let choice) = payload {
      return choice
    }
    return nil
  }

  /// Whether the answer is a typed conjugation, alone or in a sentence's blank.
  var isTyped: Bool {
    switch payload {
    case .conjugation, .sentence:
      return true
    case .recognition, .choice:
      return false
    }
  }

  /// The gender the answer agrees in: a sentence's subject's where it fixes one, and otherwise
  /// the learner's setting, which an impersonal verb overrides.
  var pronounGender: PronounGender {
    sentence?.pronounGender ?? verb.pronounGender
  }

  var reasked: QuizQuestion {
    reasked(stepID: nil)
  }

  func reasked(stepID: UUID?) -> QuizQuestion {
    var reasked = self
    reasked.isReask = true
    reasked.stepID = stepID
    return reasked
  }
}
