//
//  QuizView.swift
//  Conjuguer
//
//  Created by Josh Adams on 9/30/21.
//

import SwiftUI
import TipKit

struct QuizView: View {
  /// Nil for the Quiz tab. A scope makes this a sheet that starts that quiz as it appears and
  /// closes when the quiz ends.
  var sheetScope: QuizScope?

  @Environment(World.self) private var world
  @Environment(SceneRouter.self) private var router
  @Environment(Quiz.self) var quiz
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @Environment(\.dismiss) private var dismiss
  @State private var input = ""
  @State private var inputSelection: TextSelection?
  @State private var tabScope = TabQuizScope.allVerbs
  @State private var recognitionSlot: QuizTenseSlot?
  @State private var recognitionPerson: PersonNumber?
  @FocusState private var conjugationFieldIsFocused: Bool
  @AccessibilityFocusState private var correctionHasAccessibilityFocus: Bool
  @AccessibilityFocusState private var choiceReasonHasAccessibilityFocus: Bool
  @State private var authCoordinator = GameCenterAuthCoordinator()
  /// `GameCenter` is not observable, so the tab keeps its own copy for the leaderboard button.
  @State private var isSignedInToGameCenter = false
  /// Pages opened from a held correction, pushed over the quiz, which waits beneath them.
  @State private var navigationPath = NavigationPath()
  @State private var challengeRowFrame = CGRect.zero
  @State private var challengeNote: DailyChallengeNote?
  private let feedbackSlotHeight: CGFloat = 36

  var body: some View {
    @Bindable var quiz = quiz
    NavigationStack(path: $navigationPath) {
      screen
        .toolbar(.hidden, for: .navigationBar)
        .verbPageNavigation(path: $navigationPath)
        .navigationDestination(for: CustomQuizDestination.self) { destination in
          switch destination {
          case .editor:
            CustomQuizEditor()
          case .models:
            CustomQuizModelList()
          }
        }
        .navigationDestination(for: ModelPracticeDestination.self) { _ in
          ModelPracticeListView()
        }
        .navigationDestination(for: MasteryDestination.self) { _ in
          MasteryView()
        }
    }
    .environment(\.isBeneathQuiz, quiz.quizState == .inProgress)
    .accessibilityAction(.magicTap) {
      if quiz.isHeld {
        continueAfterCorrection()
      }
    }
    // A quiz restarted by a link while a correction's page was open must not show that page.
    .onChange(of: quiz.correction == nil) { _, isReleased in
      if isReleased, !navigationPath.isEmpty {
        navigationPath = NavigationPath()
      }
    }
    // Back from a page opened from the correction, the keyboard returns, so Return continues.
    .onChange(of: navigationPath.isEmpty) { _, isEmpty in
      if isEmpty, quiz.correction != nil {
        refocusAnswer(after: .milliseconds(450))
      }
    }
    .sheet(
      isPresented: $quiz.shouldShowResults,
      onDismiss: {
        quiz.shouldShowResults = false
        if quiz.quizState == .inProgress {
          Task { @MainActor in
            conjugationFieldIsFocused = true
          }
        } else if sheetScope != nil {
          dismiss()
        } else {
          router.drainPendingDeeplink()
        }
      },
      content: {
        QuizResultsView()
          .environment(quiz)
          .sheetDismissable()
      }
    )
    .onAppear {
      if let sheetScope {
        if quiz.quizState == .notStarted, !quiz.shouldShowResults {
          start(scope: sheetScope)
        }
        return
      }
      world.analytics.signal(name: .viewAppeared, parameters: [ParameterKey.viewName: "\(QuizView.self)"])
      router.tabQuizDidAppear(quiz)
      startRequestedDailySession()
      startRequestedChallenge()
      isSignedInToGameCenter = world.gameCenter.isAuthenticated
      if quiz.quizState == .notStarted && !world.gameCenter.isAuthenticated {
        world.gameCenter.authenticate(onViewController: authCoordinator.viewController) { _ in
          Task { @MainActor in
            isSignedInToGameCenter = world.gameCenter.isAuthenticated
            world.gameCenter.reportAchievements(in: world.practice.record)
          }
        }
      }
    }
    .onChange(of: router.dailySessionRequest) {
      startRequestedDailySession()
    }
    .onChange(of: router.challengeRequest) {
      startRequestedChallenge()
    }
    .alert(L.DailyChallenge.title, isPresented: isShowingChallengeNote, presenting: challengeNote) { note in
      challengeNoteActions(note)
    } message: { note in
      Text(note.message)
    }
    .sensoryFeedback(trigger: quiz.quizResults.count) { _, newCount in
      guard newCount > 0 else {
        return nil
      }
      return quiz.quizResults.last?.conjugationResult == .noMatch ? .error : .success
    }
    .sensoryFeedback(.impact(weight: .light), trigger: quiz.isAwaitingSecondAttempt) { _, isAwaiting in
      isAwaiting
    }
  }

  private var screen: some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      titleRow

      if quiz.quizState == .inProgress {
        inProgressContent
      }

      if quiz.quizState == .notStarted {
        if sheetScope == nil {
          QuizHubView(
            tabScope: $tabScope,
            challengeRowFrame: $challengeRowFrame,
            isSignedInToGameCenter: isSignedInToGameCenter
          ) { scope in
            start(scope: scope)
          }
        } else {
          Spacer()
        }
      }

      if sheetScope == nil {
        GameCenterAuthView(coordinator: authCoordinator)
          .frame(width: 0, height: 0)
          .accessibilityHidden(true)
      }
    }
    .padding(.leading, Layout.doubleDefaultSpacing)
    .padding(.trailing, Layout.doubleDefaultSpacing)
    .padding(.top, Layout.tripleDefaultSpacing)
    .screenBackground()
  }

  private var titleRow: some View {
    HStack {
      Text(sheetScope?.title ?? tabSessionTitle ?? L.Navigation.quiz)
        .headingLabel()
        .lineLimit(2)
        .minimumScaleFactor(0.7)

      Spacer()

      if quiz.quizState == .inProgress {
        Button(L.QuizView.quit) {
          quit()
        }
        .buttonLabel()
        .lineLimit(1)
        .minimumScaleFactor(0.7)
        .funButton(tint: .customRed)
      }
    }
  }

  /// Review, My Mistakes, or Verb Essentials names itself in the title, since its questions look
  /// like any quiz's.
  private var tabSessionTitle: String? {
    guard sheetScope == nil, quiz.quizState == .inProgress || quiz.shouldShowResults else {
      return nil
    }
    return quiz.scope.sessionTitle
  }

  // A Verb Essentials verb shows its rows, three or four, with the answer field in the current one. The
  // rows before and after the field are separate children around it, so that the field keeps its
  // place in the hierarchy, and the keyboard its focus, as it moves down the rows.
  private var inProgressContent: some View {
    let essentialsRows = quiz.essentialsRows
    let currentRowIndex = essentialsRows?.firstIndex { row in
      if case .current = row.content {
        return true
      }
      return false
    }
    let currentRow = currentRowIndex.flatMap { essentialsRows?[$0] }
    return ScrollViewReader { proxy in
      ScrollView {
        VStack(alignment: .leading, spacing: Layout.doubleDefaultSpacing) {
          statusStrip
          questionBlock(showsTense: essentialsRows == nil)
          if let essentialsRows, let currentRowIndex {
            ForEach(essentialsRows.prefix(currentRowIndex)) { row in
              VerbEssentialsRowView(row: row)
            }
          }
          // A Verb Essentials row shows its own answer's mark, so the slot shows only a request
          // for one more try.
          if essentialsRows == nil || quiz.isAwaitingSecondAttempt {
            feedbackSlot
          }
          // The choices come before the field, so that they stay in sight above the keyboard and
          // Return can check the answer once the infinitive is typed.
          if let recognition = quiz.currentQuestion?.recognition {
            RecognitionChoicesView(
              recognition: recognition,
              slot: $recognitionSlot,
              personNumber: $recognitionPerson,
              isLocked: quiz.correction != nil
            )
          }
          if let choice = quiz.currentQuestion?.choice {
            ChoiceQuestionView(
              choice: choice,
              chosenIndex: quiz.heldChoice,
              reasonIsFocused: $choiceReasonHasAccessibilityFocus,
              onChoose: { quiz.submitChoice($0) },
              onContinue: continueAfterCorrection
            )
          } else {
            answerBlock(currentRow: currentRow)
          }
          if quiz.currentQuestion?.recognition != nil, quiz.correction == nil {
            recognitionCheckButton
          }
          correctionBlock
          if let essentialsRows, let currentRowIndex {
            ForEach(essentialsRows.dropFirst(currentRowIndex + 1)) { row in
              VerbEssentialsRowView(row: row)
            }
          }
        }
        .padding(.bottom, Layout.doubleDefaultSpacing)
      }
      .onChange(of: quiz.correction != nil) { _, isHeld in
        guard isHeld else {
          return
        }
        correctionHasAccessibilityFocus = true
        refocusAnswer(after: .milliseconds(50))
        withAnimation(reduceMotion ? nil : .default) {
          proxy.scrollTo(QuizCorrectionView.continueButtonID, anchor: .bottom)
        }
      }
      // A choice's reason and Continue appear below its sentences, out of sight on a small screen.
      .onChange(of: quiz.heldChoice != nil) { _, isHeld in
        guard isHeld else {
          return
        }
        choiceReasonHasAccessibilityFocus = true
        withAnimation(reduceMotion ? nil : .default) {
          proxy.scrollTo(QuizCorrectionView.continueButtonID, anchor: .bottom)
        }
      }
      // A choice question has no field, so the next question's field takes the keyboard once it
      // is back on screen.
      .onChange(of: quiz.currentQuestion?.choice != nil) { _, isChoice in
        guard !isChoice, quiz.quizState == .inProgress else {
          return
        }
        refocusField(after: .milliseconds(100))
      }
    }
  }

  private func answerBlock(currentRow: Quiz.EssentialsRow?) -> some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing / 2) {
      if let currentRow {
        VerbEssentialsRowLabel(tense: currentRow.question.tense)
          .accessibilityHidden(true)
      }
      if quiz.currentQuestion?.recognition != nil {
        Text(L.Recognition.infinitive)
          .font(captionFont)
          .foregroundStyle(Color.customBlue)
          .accessibilityHidden(true)
      }
      answerField(spokenPrefix: currentRow?.question.tense.titleCaseName.lowercased())
      if let sentence = quiz.currentQuestion?.sentence {
        Text(verbatim: sentence.english)
          .translationLabel()
          .fixedSize(horizontal: false, vertical: true)
          .englishPronunciation()
          .padding(.top, Layout.defaultSpacing / 2)
          .accessibilityIdentifier("quiz_sentence_english")
      }
    }
  }

  @ViewBuilder
  private var correctionBlock: some View {
    if let correction = quiz.correction, quiz.currentQuestionIndex < quiz.questions.count {
      QuizCorrectionView(
        question: quiz.questions[quiz.currentQuestionIndex],
        correction: correction,
        showsVerbLink: quiz.scope.showsVerbLink,
        accessibilityIsFocused: $correctionHasAccessibilityFocus,
        onOpen: { navigationPath.append($0) },
        onContinue: continueAfterCorrection
      )
    }
  }

  @ViewBuilder
  private var statusStrip: some View {
    if quiz.scope.isSpeedRound {
      speedRoundStatusStrip
    } else {
      questionStatusStrip
    }
  }

  /// The right answers so far and the time left, shown whatever the clock setting, since this is
  /// the one place where the clock counts. Its questions are drawn as it goes, so the bar is the
  /// minute, and its last seconds are red.
  private var speedRoundStatusStrip: some View {
    let secondsLeft = quiz.speedRoundSecondsLeft
    let tint = secondsLeft <= SpeedRound.warningSecondsLeft ? Color.customRed : Color.customBlue
    return VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      ProgressView(value: Double(secondsLeft), total: Double(SpeedRound.duration))
        .tint(tint)
        .animation(.linear(duration: 1), value: secondsLeft)
        .accessibilityHidden(true)

      // Symbols rather than words, which would wrap in French beside the time; VoiceOver reads the
      // words.
      HStack {
        HStack(spacing: Layout.defaultSpacing / 2) {
          Image(systemName: ConjugationResult.totalMatch.feedbackIconString)
            .foregroundStyle(ConjugationResult.totalMatch.feedbackColor)
          Text(verbatim: "\(quiz.correctCount)")
            .numericText()
            .animation(.snappy, value: quiz.correctCount)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.SpeedRound.rightAnswers(quiz.correctCount))
        .accessibilityIdentifier("speed_round_right_answers")

        Spacer()

        HStack(spacing: Layout.defaultSpacing / 2) {
          Image(systemName: "timer")
          Text(verbatim: secondsLeft.timeString)
            .contentTransition(.numericText(countsDown: true))
            .animation(.snappy, value: secondsLeft)
        }
        .foregroundStyle(tint == .customRed ? Color.customRed : Color.customForeground)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(L.SpeedRound.timeLeft(secondsLeft.timeString))
        .accessibilityIdentifier("speed_round_time_left")
      }
      .font(buttonFont.monospacedDigit())
    }
  }

  private var questionStatusStrip: some View {
    VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
      ProgressView(value: Double(quiz.currentQuestionIndex), total: Double(max(quiz.questions.count, 1)))
        .tint(Color.customBlue)
        .animation(.snappy, value: quiz.currentQuestionIndex)

      HStack {
        Text("\(quiz.currentQuestionIndex + 1) / \(quiz.questions.count)")
          .numericText()
          .animation(.snappy, value: quiz.currentQuestionIndex)

        Spacer()

        Text(L.QuizView.score(quiz.score))
          .numericText()
          .animation(.snappy, value: quiz.score)

        if quiz.showsClock {
          Spacer()

          HStack(spacing: Layout.defaultSpacing / 2) {
            Image(systemName: "clock")
            Text(quiz.elapsedTime.timeString)
              .numericText()
              .animation(.snappy, value: quiz.elapsedTime)
          }
        }
      }
      .smallLabel()
    }
  }

  private func questionBlock(showsTense: Bool) -> some View {
    Group {
      if quiz.currentQuestionIndex < quiz.questions.count {
        let question = quiz.questions[quiz.currentQuestionIndex]
        let verb = question.verb
        let tenseName = question.tense.titleCaseName.lowercased()

        VStack(alignment: .leading, spacing: Layout.defaultSpacing) {
          if quiz.questions[quiz.currentQuestionIndex].isReask {
            Label(L.QuizView.askedAgain, systemImage: "arrow.uturn.backward")
              .font(captionFont)
              .foregroundStyle(Color.customBlue)
              .padding(.horizontal, 10)
              .padding(.vertical, 4)
              .background(Color.customBlue.opacity(0.1), in: Capsule())
              .accessibilityIdentifier("quiz_asked_again")
          }

          // Only a debug build asks a sentence or a choice that has not been approved.
          if question.sentence?.reviewed == false || question.choice?.question.reviewed == false {
            Label(L.Sentences.draft, systemImage: "pencil.and.list.clipboard")
              .font(captionFont)
              .foregroundStyle(Color.customGray)
              .accessibilityIdentifier("quiz_sentence_draft")
          }

          // The verb, its gloss, and its tense are what a recognition question asks for, so none
          // is shown.
          if let recognition = question.recognition {
            RecognitionPromptView(prompt: recognition.prompt)
          } else if let setting = question.choice?.question.setting {
            // The setting decides the choice, so it takes the verb's place, with its gloss.
            Text(verbatim: setting.french)
              .font(largeTitleFont)
              .foregroundStyle(Color.customForeground)
              .fixedSize(horizontal: false, vertical: true)
              .frenchPronunciation()
              .accessibilityIdentifier("choice_setting")

            Text(verbatim: setting.english)
              .smallLabel()
              .englishPronunciation()
          } else {
            Text(verb.infinitifWithPossibleExtraLetters)
              .font(largeTitleFont)
              .foregroundStyle(Color.customForeground)
              .frenchPronunciation()

            Text(verb.translation)
              .smallLabel()
              .englishPronunciation()
          }

          if showsTense, question.recognition == nil, question.choice == nil {
            Text(tenseName)
              .font(buttonFont)
              .foregroundStyle(Color.customForeground)
              .frenchPronunciation()
              .padding(.top, Layout.defaultSpacing / 2)
          }
        }
      }
    }
  }

  /// The last answer's mark: a right answer's on the next question, a held one's on its own, and
  /// after a slip, the request for one more try. After Continue, the next question starts with a
  /// clear slot, since the correction has been read.
  private var feedbackSlot: some View {
    HStack(alignment: .top, spacing: Layout.defaultSpacing) {
      if quiz.isAwaitingSecondAttempt {
        Label(quiz.secondAttemptPrompt, systemImage: "hand.raised.fill")
          .font(bodyEmphasisFont)
          .foregroundStyle(Color.secondAttempt)
          .fixedSize(horizontal: false, vertical: true)
          .transition(.opacity.combined(with: .scale(scale: 0.9)))
          .accessibilityIdentifier("quiz_almost")
      } else if let miss = quiz.speedRoundMiss {
        SpeedRoundMissLine(miss: miss)
      } else if let result = quiz.lastRoundResult, quiz.isHeld || result.conjugationResult != .noMatch {
        // With a spelling beside it, the checkmark reads "Correct. Also spelled:" in the interface's
        // language, and the spelling is read in French.
        Image(systemName: result.conjugationResult.feedbackIconString)
          .font(.title2)
          .foregroundStyle(result.conjugationResult.feedbackColor)
          .symbolEffect(.bounce, value: quiz.quizResults.count)
          .accessibilityLabel(L.QuizView.alsoSpelledWithColon)
          .accessibilityHidden(result.shownSpelling == nil)

        if let shownSpelling = result.shownSpelling {
          Text(AttributedString(mixedCaseString: shownSpelling))
            .smallLabel()
            .frenchPronunciation()
            .accessibilityLabel(shownSpelling.lowercased())
            .accessibilityIdentifier("quiz_shown_spelling")
        }
      }
    }
    .frame(maxWidth: .infinity, minHeight: feedbackSlotHeight, alignment: .topLeading)
    .animation(reduceMotion ? nil : .default, value: quiz.isAwaitingSecondAttempt)
  }

  private var answerFrame: AnswerFrame {
    quiz.currentQuestionIndex < quiz.questions.count ? quiz.questions[quiz.currentQuestionIndex].answerFrame : .bareBlank
  }

  /// `spokenPrefix` names a Verb Essentials row's tense, which the screen shows above the field
  /// rather than in the frame.
  private func answerField(spokenPrefix: String?) -> some View {
    let frame = answerFrame
    let isRecognition = quiz.currentQuestion?.recognition != nil
    let spokenPrompt = isRecognition ? L.Recognition.infinitive : [spokenPrefix, frame.spokenPrompt].compactMap { $0 }.joined(separator: ", ")
    return AnswerFrameView(frame: frame) {
      conjugationField(
        placeholder: isRecognition ? L.Recognition.infinitive : L.QuizView.conjugation,
        spokenPrompt: spokenPrompt,
        hint: isRecognition ? L.Recognition.fieldHint : nil,
        isCompact: frame.isSentence
      )
    }
  }

  private func conjugationField(placeholder: String, spokenPrompt: String, hint: String?, isCompact: Bool) -> some View {
    TextField(placeholder, text: $input, selection: $inputSelection)
      .focused($conjugationFieldIsFocused)
      .textInputAutocapitalization(.never)
      .autocorrectionDisabled()
      .font(bodyFont)
      .foregroundStyle(Color.customForeground)
      .padding(.horizontal, isCompact ? Layout.defaultSpacing * 1.5 : Layout.doubleDefaultSpacing)
      .padding(.vertical, isCompact ? Layout.defaultSpacing : Layout.doubleDefaultSpacing)
      .background(
        RoundedRectangle(cornerRadius: 12, style: .continuous)
          .fill(Color.customForeground.opacity(0.06))
      )
      .overlay(
        RoundedRectangle(cornerRadius: 12, style: .continuous)
          .strokeBorder(
            conjugationFieldIsFocused ? Color.customBlue : Color.customGray.opacity(0.4),
            lineWidth: conjugationFieldIsFocused ? 2 : 1
          )
      )
      .animation(.easeInOut(duration: 0.15), value: conjugationFieldIsFocused)
      .accessibilityIdentifier("input_quiz_conjugation")
      .accessibilityLabel(spokenPrompt)
      .accessibilityValue(input)
      .accessibilityHint(hint ?? "")
      .toolbar {
        ToolbarItem(placement: .keyboard) {
          FrenchLetterKeyRow(letters: FrenchLetterKeyRow.quizLetters) { letter in
            insertLetter(letter)
          }
        }
      }
      .onSubmit {
        if quiz.correction != nil {
          continueAfterCorrection()
          return
        }
        submit()
      }
  }

  private func submit() {
    if quiz.currentQuestion?.recognition != nil {
      guard let answer = recognitionAnswer else {
        // Return with a part missing: the field keeps the keyboard, and VoiceOver says what is
        // missing.
        UIAccessibility.post(notification: .announcement, argument: L.Recognition.incomplete)
        refocusField(after: .milliseconds(50))
        return
      }
      quiz.submitRecognition(answer)
    } else {
      guard !AnswerSpelling.normalized(input).isEmpty else {
        refocusField(after: .milliseconds(50))
        return
      }
      quiz.process(proposedAnswer: input)
    }
    if quiz.isAwaitingSecondAttempt {
      refocusAnswer(after: .milliseconds(50))
    } else if quiz.correction == nil {
      clearInput()
      conjugationFieldIsFocused = true
    }
  }

  /// The recognition answer the card holds, or nil until the infinitive, the tense, and, unless
  /// it is a participle, the person are all given.
  private var recognitionAnswer: RecognitionAnswer? {
    guard let recognitionSlot, !input.trimmingCharacters(in: .whitespaces).isEmpty else {
      return nil
    }
    let answer = RecognitionAnswer(infinitif: input, slot: recognitionSlot, personNumber: recognitionPerson)
    return answer.tense == nil ? nil : answer
  }

  private var recognitionCheckButton: some View {
    Button {
      submit()
    } label: {
      Label(L.Recognition.check, systemImage: "checkmark")
        .buttonLabel()
        .frame(maxWidth: 400)
    }
    .funButton()
    .frame(maxWidth: .infinity)
    .disabled(recognitionAnswer == nil)
    .accessibilityHint(L.Recognition.checkHint)
    .accessibilityIdentifier("recognition_check_button")
  }

  private func refocusField(after delay: Duration) {
    conjugationFieldIsFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: delay)
      conjugationFieldIsFocused = true
    }
  }

  private func continueAfterCorrection() {
    clearInput()
    quiz.continueAfterCorrection()
    if quiz.quizState == .inProgress {
      conjugationFieldIsFocused = true
    } else {
      conjugationFieldIsFocused = false
    }
  }

  private func clearInput() {
    input = ""
    inputSelection = nil
    recognitionSlot = nil
    recognitionPerson = nil
  }

  /// Gives the answer field the keyboard while a correction is held, so that Return continues,
  /// and after a slip, so that the learner can edit the first attempt. Return resigns the field,
  /// and a push takes the keyboard away, yet the focus state can still read true afterward, so it
  /// is cleared and set again once the field is back on screen.
  private func refocusAnswer(after delay: Duration) {
    conjugationFieldIsFocused = false
    Task { @MainActor in
      try? await Task.sleep(for: delay)
      if navigationPath.isEmpty, quiz.correction != nil || quiz.isAwaitingSecondAttempt {
        conjugationFieldIsFocused = true
      }
    }
  }

  /// Replaces the selection, or inserts at the cursor, and leaves the cursor after the letter.
  private func insertLetter(_ letter: String) {
    guard
      case .selection(let range) = inputSelection?.indices,
      range.lowerBound >= input.startIndex,
      range.upperBound <= input.endIndex
    else {
      input.append(letter)
      return
    }
    let offset = input.distance(from: input.startIndex, to: range.lowerBound) + letter.count
    input.replaceSubrange(range, with: letter)
    inputSelection = TextSelection(insertionPoint: input.index(input.startIndex, offsetBy: offset))
  }

  /// Every quiz this view starts, the tab's and a sheet's, which is where the Verbs tab's tip to
  /// try a quiz retires.
  private func start(scope: QuizScope) {
    clearInput()
    quiz.start(scope: scope)
    TryQuizTip().invalidate(reason: .actionPerformed)
    Task { @MainActor in
      conjugationFieldIsFocused = true
    }
  }

  /// The reminder's daily session, unless a quiz is under way or showing its results, which the
  /// learner returns to instead.
  private func startRequestedDailySession() {
    guard sheetScope == nil, let request = router.dailySessionRequest else {
      return
    }
    router.dailySessionRequest = nil
    guard quiz.quizState != .inProgress, !quiz.shouldShowResults else {
      return
    }
    navigationPath = NavigationPath()
    start(scope: .daily(source: request.source))
  }

  /// A shared link's or the quiz widget's challenge, unless a quiz is under way or showing its
  /// results. A challenge taken already shows its result, one a link may not open says so, and one
  /// from another version starts after a note that its questions may differ.
  private func startRequestedChallenge() {
    guard sheetScope == nil, let request = router.challengeRequest else {
      return
    }
    router.challengeRequest = nil
    guard quiz.quizState != .inProgress, !quiz.shouldShowResults else {
      return
    }
    navigationPath = NavigationPath()
    let outcome = request.outcome(today: .now, level: world.settings.quizLevel, practice: world.practice)
    if case let .start(key, isFromAnotherVersion) = outcome, !isFromAnotherVersion {
      startChallenge(key, source: request.source)
    } else {
      challengeNote = DailyChallengeNote(outcome: outcome, source: request.source)
    }
  }

  private func startChallenge(_ key: DailyChallenge.Key, source: AnalyticsSource) {
    start(scope: .challenge(key, source: source))
  }

  private var isShowingChallengeNote: Binding<Bool> {
    Binding {
      challengeNote != nil
    } set: { isShowing in
      if !isShowing {
        challengeNote = nil
      }
    }
  }

  @ViewBuilder private func challengeNoteActions(_ note: DailyChallengeNote) -> some View {
    switch note.outcome {
    case .start(let key, _):
      Button(L.QuizView.start) {
        startChallenge(key, source: note.source)
      }
      Button(role: .cancel) {}
    case .taken(let result):
      Button(L.DailyChallenge.share) {
        // HACK: the share sheet must wait for the alert to finish leaving, since a controller
        // that is being dismissed cannot present another.
        Task { @MainActor in
          try? await Task.sleep(for: .milliseconds(500))
          result.share(anchorRect: challengeRowFrame)
        }
      }
      Button(role: .close) {}
    case .closed:
      Button(role: .close) {}
    }
  }

  private func quit() {
    conjugationFieldIsFocused = false
    clearInput()
    quiz.quit()
    if sheetScope != nil {
      dismiss()
    }
  }
}

/// A Speed Round's missed question, above the next one, since the round does not stop for a
/// correction.
private struct SpeedRoundMissLine: View {
  let miss: SpeedRoundMiss

  var body: some View {
    HStack(alignment: .firstTextBaseline, spacing: Layout.defaultSpacing) {
      Image(systemName: ConjugationResult.noMatch.feedbackIconString)
        .font(.title2)
        .foregroundStyle(ConjugationResult.noMatch.feedbackColor)
        .accessibilityLabel(L.SpeedRound.missedWithColon)

      Text(verbatim: miss.infinitif + " ·")
        .smallLabel()
        .accessibilityHidden(true)

      Text(AttributedString(mixedCaseString: miss.answer))
        .font(bodyEmphasisFont)
        .fixedSize(horizontal: false, vertical: true)
        .frenchPronunciation()
        .accessibilityLabel(miss.answer.lowercased())
    }
    // Two elements, since VoiceOver reads an element in one language.
    .accessibilityElement(children: .contain)
    .accessibilityIdentifier("speed_round_miss")
  }
}

/// A quiz in a sheet with its own `Quiz`: Test Me's three questions about the verb in view, or a
/// collection's ten, which Ten More continues. The learner closes it onto the same page, and a quiz
/// in the Quiz tab carries on. A swipe cannot close it while a question waits, a link waits for it,
/// and a sheet that goes some other way quits its quiz, so every quiz started here ends with
/// `quizQuit` or `quizCompletion`.
struct QuizSheet: View {
  let scope: QuizScope
  @State private var quiz = Quiz(gameCenter: Current.gameCenter)
  @Environment(SceneRouter.self) private var router

  var body: some View {
    QuizView(sheetScope: scope)
      .environment(quiz)
      .interactiveDismissDisabled(quiz.quizState == .inProgress)
      .onAppear {
        router.sheetQuizDidAppear(quiz)
      }
      .onDisappear {
        router.sheetQuizDidDisappear(quiz)
      }
  }
}
