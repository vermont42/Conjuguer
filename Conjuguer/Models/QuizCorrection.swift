//
//  QuizCorrection.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import Foundation

/// A wrong answer's correction, which holds its question until the learner continues.
struct QuizCorrection: Equatable {
  /// For a recognition question, the typed infinitive against the nearest right one.
  let difference: AnswerDifference
  /// What was wrong with the final answer, which may differ from the first attempt's.
  var diagnosis: AnswerDiagnosis?
  var willBeReasked = false
  var recognitionAnswer: RecognitionAnswer?
  var recognitionGrade: RecognitionGrade?
}
