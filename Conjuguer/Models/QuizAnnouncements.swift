//
//  QuizAnnouncements.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import UIKit

/// What VoiceOver speaks as a quiz moves: each question as it appears, a second attempt's request,
/// the Speed Round's warning and its end, and a round's score, best, streak, and challenge. A
/// French value is spoken in a French voice, and the rest in the interface's.
extension Quiz {
  private var currentLocaleString: String {
    let currentRegion = Locale.current.region?.identifier ?? "none"
    let currentLanguage = Locale.current.language.languageCode?.identifier ?? "none"
    return currentLanguage == "fr" ? Utterer.frenchLocaleString : currentLanguage + "-" + currentRegion
  }

  /// The score and the right answers, spoken before the best, the streak, or the challenge's line,
  /// which would mean little without them. A Speed Round's time-up line says its right answers.
  func announceScore() {
    guard UIAccessibility.isVoiceOverRunning, !scope.isSpeedRound else {
      return
    }
    Utterer.utter(Self.spokenScore(score: score, correctCount: correctCount, questionCount: sessionQuestionCount), localeString: currentLocaleString)
  }

  static func spokenScore(score: Int, correctCount: Int, questionCount: Int) -> String {
    [L.QuizView.score(score), L.ResultsView.correct(correctCount, of: questionCount)].joined(separator: ", ")
  }

  func announceDailyStreak() {
    guard UIAccessibility.isVoiceOverRunning, let line = dailyStreakStatus?.resultsLine else {
      return
    }
    Utterer.utter(line, localeString: currentLocaleString)
  }

  func announceChallengeResult() {
    guard UIAccessibility.isVoiceOverRunning, let challengeResult else {
      return
    }
    Utterer.utter(challengeResult.spokenSummary, localeString: currentLocaleString)
  }

  func announceRankedBest() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    if isNewBest {
      Utterer.utter(L.ResultsView.newBest, localeString: currentLocaleString)
    } else if let previousBest {
      Utterer.utter(L.ResultsView.best(previousBest), localeString: currentLocaleString)
    }
  }

  func announceSpeedRoundWarning() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    Utterer.utter(L.SpeedRound.announceWarning, localeString: currentLocaleString)
  }

  func announceSpeedRoundEnd() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    var announcement = L.SpeedRound.announceTimeUp(correctCount)
    if isNewBest {
      announcement += " " + L.SpeedRound.newBest
    } else if let previousBest {
      announcement += " " + L.SpeedRound.best(previousBest)
    }
    Utterer.utter(announcement, localeString: currentLocaleString)
  }

  // The first attempt stays in the field for the learner to edit, and VoiceOver's focus with it.
  func announceSecondAttempt() {
    guard UIAccessibility.isVoiceOverRunning else {
      return
    }
    Utterer.utter(secondAttemptPrompt, localeString: currentLocaleString)
  }

  func announcePublishedProperties() {
    if UIAccessibility.isVoiceOverRunning {
      let announcementDelay = 1.0
      Task { @MainActor in
        try? await Task.sleep(for: .seconds(announcementDelay))
        let currentLocaleString = self.currentLocaleString
        guard let question = currentQuestion else {
          return
        }
        if let miss = speedRoundMiss {
          Utterer.utter(L.SpeedRound.missedWithColon, localeString: currentLocaleString)
          Utterer.utter(miss.answer.lowercased(), localeString: Utterer.frenchLocaleString)
        }
        if let shownSpelling = lastRoundResult?.shownSpelling {
          Utterer.utter(L.QuizView.alsoSpelledWithColon, localeString: currentLocaleString)
          Utterer.utter(shownSpelling.lowercased(), localeString: Utterer.frenchLocaleString)
        }
        // A step's later blanks name only their tense, since the verb is already on screen.
        guard isFirstQuestionOfStep else {
          Utterer.utter(L.QuizView.tenseWithColon, localeString: currentLocaleString)
          Utterer.utter(question.tense.titleCaseName, localeString: Utterer.frenchLocaleString)
          return
        }
        if question.isReask {
          Utterer.utter(L.QuizView.askedAgain, localeString: currentLocaleString)
        }
        // A recognition question speaks its prompt alone, since the verb and the cell are what it
        // asks for.
        if let recognition = question.recognition {
          Utterer.utter(L.Recognition.promptWithColon, localeString: currentLocaleString)
          Utterer.utter(recognition.prompt.lowercased(), localeString: Utterer.frenchLocaleString)
          announceProgress(localeString: currentLocaleString)
          return
        }
        // A choice question speaks its setting and asks which sentence fits. Its two sentences are
        // buttons, each read with its tense.
        if let setting = question.choice?.question.setting {
          Utterer.utter(setting.french, localeString: Utterer.frenchLocaleString)
          Utterer.utter(setting.english, localeString: Utterer.englishLocaleString)
          Utterer.utter(L.Choice.prompt, localeString: currentLocaleString)
          announceProgress(localeString: currentLocaleString)
          return
        }
        Utterer.utter(L.QuizView.verbWithColon, localeString: currentLocaleString)
        Utterer.utter(question.verb.infinitif, localeString: Utterer.frenchLocaleString)
        Utterer.utter(L.QuizView.translationWithColon, localeString: currentLocaleString)
        Utterer.utter(question.verb.translation, localeString: Utterer.englishLocaleString)
        // A sentence speaks itself in place of the pronoun, with the blank where the answer goes,
        // and then its English.
        if let sentence = question.sentence {
          Utterer.utter(L.Sentences.sentenceWithColon, localeString: currentLocaleString)
          Utterer.utter(question.answerFrame.spokenPrompt, localeString: Utterer.frenchLocaleString)
          Utterer.utter(sentence.english, localeString: Utterer.englishLocaleString)
        } else {
          Utterer.utter(L.QuizView.pronounWithColon, localeString: currentLocaleString)
          Utterer.utter(question.tense.pronoun(pronounGender: question.pronounGender), localeString: Utterer.frenchLocaleString)
          if question.tense.isCompound {
            Utterer.utter(question.tense.gender(pronounGender: question.pronounGender), localeString: currentLocaleString)
          }
        }
        Utterer.utter(L.QuizView.tenseWithColon, localeString: currentLocaleString)
        Utterer.utter(question.tense.titleCaseName, localeString: Utterer.frenchLocaleString)
        announceProgress(localeString: currentLocaleString)
      }
    }
  }

  private func announceProgress(localeString: String) {
    if scope.isSpeedRound {
      Utterer.utter(L.SpeedRound.rightAnswers(correctCount), localeString: localeString)
      Utterer.utter(L.SpeedRound.secondsLeft(speedRoundSecondsLeft), localeString: localeString)
      return
    }
    Utterer.utter(L.QuizView.progressWithColon, localeString: localeString)
    Utterer.utter(L.QuizView.progress(currentQuestionIndex + 1, of: questions.count), localeString: localeString)
    Utterer.utter(L.QuizView.score(score), localeString: localeString)
    if showsClock {
      Utterer.utter(L.QuizView.elapsed(seconds: elapsedTime), localeString: localeString)
    }
  }
}
