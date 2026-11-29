//
//  QuizHubView.swift
//  Conjuguer
//
//  Created by Josh Adams on 11/29/26.
//

import Combine
import SwiftUI
import TipKit

/// The Quiz tab before a quiz: the picker's quiz, the sessions drawn from the learner's practice,
/// the exercises, and the best score. Each row is `QuizHub`'s at `date`, which moves when the
/// scene becomes active and when the day changes, so that a hub left open overnight shows today.
struct QuizHubView: View {
  /// The picker's choice, kept by `QuizView` so that it outlasts the quizzes it starts.
  @Binding var tabScope: TabQuizScope
  /// Where a challenge's share sheet anchors, which `QuizView`'s challenge note also uses.
  @Binding var challengeRowFrame: CGRect
  let isSignedInToGameCenter: Bool
  let start: (QuizScope) -> Void

  @Environment(World.self) private var world
  @Environment(\.scenePhase) private var scenePhase
  @Environment(\.accessibilityReduceMotion) private var reduceMotion
  @State private var date = Date.now
  @State private var isShowingQRCode = false
  @State private var shareButtonFrame = CGRect.zero

  var body: some View {
    let hub = hub(at: date)
    GeometryReader { proxy in
      ScrollView {
        VStack(spacing: Layout.doubleDefaultSpacing) {
          briefing(hub)
          recordSessions(hub)
          exercises(hub)
          competitionFoot
        }
        .frame(maxWidth: .infinity, minHeight: proxy.size.height)
      }
    }
    .onAppear {
      date = .now
    }
    .onChange(of: scenePhase) {
      if scenePhase == .active {
        date = .now
      }
    }
    // Posted at midnight while the app is in front; a return from the background is the scene's.
    .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
      date = .now
    }
  }

  private func hub(at date: Date) -> QuizHub {
    QuizHub(
      date: date,
      level: level,
      practice: world.practice,
      myVerbs: world.learnerVerbs.myVerbs,
      customQuiz: world.settings.customQuiz
    )
  }

  private var level: QuizLevel {
    world.settings.quizLevel
  }

  private func briefing(_ hub: QuizHub) -> some View {
    VStack(spacing: Layout.doubleDefaultSpacing) {
      Image(systemName: "graduationcap.fill")
        .font(.system(size: 44))
        .foregroundStyle(Color.customBlue)
        .accessibilityHidden(true)

      Text(L.QuizView.briefing)
        .bodyLabel()
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)

      VStack(spacing: Layout.doubleDefaultSpacing) {
        Picker(L.QuizView.scope, selection: $tabScope.animation(.snappy)) {
          ForEach(TabQuizScope.allCases, id: \.self) { scope in
            Text(scope.displayName)
              .tag(scope)
          }
        }
        .pickerStyle(.segmented)
        .accessibilityIdentifier("quiz_scope_picker")

        switch tabScope {
        case .allVerbs:
          sessionFacts(questionCount: hub.questionCount(for: .allVerbs))
        case .myVerbs:
          sessionFacts(questionCount: hub.questionCount(for: .myVerbs))
          Text(hub.myVerbsNote)
            .smallLabel()
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .accessibilityIdentifier("quiz_my_verbs_note")
        case .custom:
          customQuizSummary(hub)
        }
      }

      startButton(hub)
        .funButton()
        .disabled(!hub.canStart(tabScope))
        .padding(.top, Layout.defaultSpacing)
    }
    .frame(maxWidth: .infinity)
    .card()
  }

  private func sessionFacts(questionCount: Int) -> some View {
    QuizFactRow(levelNames: QuizLevel.allCases.map(\.localizedName)) {
      QuizFactTile(systemImage: "list.number", value: "\(questionCount)", label: L.QuizView.questionsLabel)
      QuizFactTile(systemImage: "timer", value: L.QuizView.sessionMinutes, label: L.QuizView.minutesLabel, accessibilityLabel: L.QuizView.sessionLength)
    } level: {
      levelMenu
    }
    .transition(.opacity)
  }

  private var levelMenu: some View {
    let settings = world.settings
    return Menu {
      Picker(L.QuizView.levelLabel, selection: Binding(get: { settings.quizLevel }, set: { settings.quizLevel = $0 })) {
        ForEach(QuizLevel.allCases, id: \.self) { quizLevel in
          Label(quizLevel.localizedName, systemImage: quizLevel.systemImage)
            .tag(quizLevel)
        }
      }
    } label: {
      QuizFactTile(systemImage: level.systemImage, value: level.localizedName, label: L.QuizView.levelLabel, showsMenuIndicator: true)
    }
    .buttonStyle(.plain)
    .accessibilityHint(L.QuizView.levelMenuHint)
    .accessibilityIdentifier("quiz_level_menu")
    .sensoryFeedback(.selection, trigger: settings.quizLevel)
    .onChange(of: settings.quizLevel) {
      ChangeLevelTip().invalidate(reason: .actionPerformed)
    }
  }

  @ViewBuilder
  private func startButton(_ hub: QuizHub) -> some View {
    let base = Button(L.QuizView.start) {
      start(hub.scope(for: tabScope))
    }
    .buttonLabel()
    .lineLimit(1)
    .minimumScaleFactor(0.7)
    .accessibilityIdentifier("quiz_start_button")

    if reduceMotion {
      base
    } else {
      base.phaseAnimator([1.0, 1.1]) { content, scale in
        content.scaleEffect(scale)
      } animation: { _ in
        .easeInOut(duration: 0.9)
      }
    }
  }

  private func customQuizSummary(_ hub: QuizHub) -> some View {
    let customQuiz = hub.customQuiz
    return VStack(spacing: Layout.doubleDefaultSpacing) {
      if !customQuiz.isEmpty {
        CustomQuizSummaryCard(custom: customQuiz, level: level) { L.CustomQuiz.byLevel($0) }
          .accessibilityIdentifier("custom_quiz_summary")
      }

      Text(hub.customQuizNote)
        .smallLabel()
        .multilineTextAlignment(.center)
        .fixedSize(horizontal: false, vertical: true)
        .accessibilityIdentifier("custom_quiz_note")

      HStack(spacing: Layout.defaultSpacing) {
        NavigationLink(value: CustomQuizDestination.editor) {
          Label(customQuiz.isEmpty ? L.CustomQuiz.choose : L.CustomQuiz.change, systemImage: "slider.horizontal.3")
            .font(subheadingFont)
            .frame(maxHeight: .infinity)
        }
        .funButton(tint: .customRed)
        .controlSize(.small)
        .accessibilityHint(L.CustomQuiz.chooseHint)
        .accessibilityIdentifier("custom_quiz_choose_button")

        if hub.canStart(.custom), let practiceSet = sharedPracticeSet(hub) {
          practiceSetShareMenu(practiceSet)
        }
      }
      // Equal heights, since a Menu's label sits a little taller than a NavigationLink's.
      .fixedSize(horizontal: false, vertical: true)
    }
    .fullScreenCover(isPresented: $isShowingQRCode) {
      if let practiceSet = sharedPracticeSet(hub) {
        PracticeSetQRView(practiceSet: practiceSet)
          .sheetDismissable()
      }
    }
  }

  private func sharedPracticeSet(_ hub: QuizHub) -> PracticeSet? {
    PracticeSet(sharing: hub.customQuiz, level: level, starredVerbs: world.learnerVerbs.starredVerbs)
  }

  private func practiceSetShareMenu(_ practiceSet: PracticeSet) -> some View {
    Menu {
      Button {
        practiceSet.signalShare(method: PracticeSet.linkMethod)
        ShareSheet.present(
          text: practiceSet.shareText(levelFallback: level),
          title: L.PracticeSet.title,
          icon: UIImage(named: world.settings.appIcon.previewAssetName),
          anchorLabel: L.VerbView.share,
          anchorRect: shareButtonFrame
        )
      } label: {
        Label(L.PracticeSet.shareLink, systemImage: "link")
      }
      .accessibilityIdentifier("practice_set_share_link")

      Button {
        practiceSet.signalShare(method: PracticeSet.qrCodeMethod)
        isShowingQRCode = true
      } label: {
        Label(L.PracticeSet.showQRCode, systemImage: "qrcode")
      }
      .accessibilityIdentifier("practice_set_show_qr_code")
    } label: {
      Label(L.VerbView.share, systemImage: "square.and.arrow.up")
        .font(subheadingFont)
        .frame(maxHeight: .infinity)
    }
    .funButton(tint: .customRed)
    .controlSize(.small)
    .onGeometryChange(for: CGRect.self) { proxy in
      proxy.frame(in: .global)
    } action: { frame in
      shareButtonFrame = frame
    }
    .accessibilityHint(L.PracticeSet.shareHint)
    .accessibilityIdentifier("custom_quiz_share_button")
  }

  private func recordSessions(_ hub: QuizHub) -> some View {
    VStack(alignment: .leading, spacing: Layout.doubleDefaultSpacing) {
      Text(L.PracticeSession.heading)
        .font(subheadingFont)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("quiz_record_sessions")

      dailySessionRow(hub.dailySession)

      challengeRow(hub.challenge)

      ForEach(QuizRecordSession.allCases, id: \.self) { session in
        let row = hub.recordSession(session)
        QuizHubRow(
          title: session.title,
          detail: row.detail,
          systemImage: session.hubSystemImage,
          identifier: session.hubIdentifier,
          hint: session.hubHint,
          start: row.canStart ? { start(.recordSession(session)) } : nil
        )
      }

      masteryRow(detail: hub.masteryDetail)

      if let lastQuiz = hub.lastQuiz {
        QuizHubRowContent(
          title: L.QuizView.lastQuiz,
          subject: lastQuiz.subjectLine,
          detail: lastQuiz.resultLine,
          detailFont: captionFont.monospacedDigit(),
          systemImage: "flag.checkered",
          accessorySystemImage: nil
        )
        .accessibilityIdentifier("quiz_last_result")
      }
    }
    .card()
  }

  private func dailySessionRow(_ row: QuizHub.DailySessionRow) -> some View {
    QuizHubRow(
      title: L.DailySession.title,
      detail: row.detail,
      systemImage: row.showsStreak ? "flame.fill" : "calendar",
      identifier: "quiz_daily",
      hint: L.DailySession.startHint
    ) {
      start(.daily())
    }
  }

  /// Today's challenge at the learner's level, which starts it, or, once it is taken, shows its
  /// result and shares it.
  private func challengeRow(_ row: QuizHub.ChallengeRow) -> some View {
    let result = row.result
    return QuizHubRow(
      title: L.DailyChallenge.title,
      detail: row.detail,
      accessibilityDetail: result?.spokenSummary,
      outcomes: result?.outcomes,
      systemImage: result == nil ? "flag.2.crossed" : "flag.2.crossed.fill",
      accessorySystemImage: result == nil ? "play.circle.fill" : "arrowshape.turn.up.right.circle.fill",
      identifier: result == nil ? "quiz_challenge" : "quiz_challenge_share",
      hint: result == nil ? L.DailyChallenge.startHint : L.DailyChallenge.shareHint,
      start: challengeRowTapped
    )
    .onGeometryChange(for: CGRect.self) { proxy in
      proxy.frame(in: .global)
    } action: { frame in
      challengeRowFrame = frame
    }
  }

  /// Asks a hub of this moment which challenge is today's, so that a row drawn before midnight
  /// and tapped after it neither shares yesterday's result nor starts yesterday's challenge.
  private func challengeRowTapped() {
    date = .now
    switch hub(at: date).challenge {
    case .share(let result):
      result.share(anchorRect: challengeRowFrame)
    case .start(let key):
      start(.challenge(key))
    }
  }

  private func masteryRow(detail: String) -> some View {
    NavigationLink(value: MasteryDestination()) {
      QuizHubRowContent(
        title: L.Mastery.title,
        detail: detail,
        systemImage: "chart.bar.doc.horizontal",
        accessorySystemImage: "chevron.right"
      )
    }
    .buttonStyle(.plain)
    .accessibilityHint(L.Mastery.hubHint)
    .accessibilityIdentifier("quiz_mastery_button")
  }

  private func exercises(_ hub: QuizHub) -> some View {
    VStack(alignment: .leading, spacing: Layout.doubleDefaultSpacing) {
      Text(L.QuizView.exercises)
        .font(subheadingFont)
        .foregroundStyle(Color.customForeground)
        .accessibilityAddTraits(.isHeader)
        .accessibilityIdentifier("quiz_exercises")

      QuizHubRow(
        title: L.VerbEssentials.title,
        detail: L.VerbEssentials.description,
        systemImage: "square.3.layers.3d",
        identifier: "quiz_verb_essentials",
        hint: L.VerbEssentials.startHint
      ) {
        start(.verbEssentials())
      }

      QuizHubRow(
        title: L.Recognition.title,
        detail: L.Recognition.description,
        systemImage: "text.magnifyingglass",
        identifier: "quiz_recognition",
        hint: L.Recognition.startHint
      ) {
        start(.recognition)
      }

      let sentences = hub.sentences
      QuizHubRow(
        title: L.Sentences.title,
        detail: sentences.detail,
        systemImage: "text.insert",
        identifier: "quiz_sentences",
        hint: L.Sentences.startHint,
        start: sentences.canStart ? { start(.sentences) } : nil
      )

      NavigationLink(value: ModelPracticeDestination()) {
        QuizHubRowContent(
          title: L.ModelPractice.title,
          detail: L.ModelPractice.hubDescription,
          systemImage: "square.grid.3x3.fill",
          accessorySystemImage: "chevron.right"
        )
      }
      .buttonStyle(.plain)
      .accessibilityHint(L.ModelPractice.hubHint)
      .accessibilityIdentifier("quiz_model_practice_button")

      let speedRound = hub.speedRound
      QuizHubRow(
        title: L.SpeedRound.title,
        detail: speedRound.detail,
        systemImage: "bolt.fill",
        identifier: "quiz_speed_round",
        hint: L.SpeedRound.startHint,
        start: speedRound.canStart ? { start(.speedRound) } : nil
      )
    }
    .card()
  }

  /// The best score and the leaderboard sit below everything else, since competing is beside the
  /// point of practice, though one tap away.
  @ViewBuilder
  private var competitionFoot: some View {
    let bestScore = world.settings.bestScore(at: level)
    if bestScore > 0 || isSignedInToGameCenter {
      VStack(spacing: Layout.defaultSpacing) {
        if bestScore > 0 {
          Label(L.QuizView.bestScore(bestScore), systemImage: "trophy")
            .smallLabel()
            .accessibilityIdentifier("quiz_best_score")
        }

        if isSignedInToGameCenter {
          Button {
            world.gameCenter.showLeaderboard(level: level)
            world.analytics.signal(name: .tapViewLeaderboard, parameters: [ParameterKey.source.rawValue: AnalyticsSource.tab.rawValue])
          } label: {
            Label(L.QuizView.viewLeaderboard, systemImage: "trophy")
              .font(captionFont)
          }
          .buttonStyle(.bordered)
          .tint(Color.customBlue)
          .controlSize(.small)
          .accessibilityHint(L.QuizView.leaderboardHint)
          .accessibilityIdentifier("quiz_leaderboard_button")

          Button {
            world.gameCenter.showAchievements()
            world.analytics.signal(name: .tapViewAchievements, parameters: [ParameterKey.source.rawValue: AnalyticsSource.tab.rawValue])
          } label: {
            Label(L.QuizView.viewAchievements, systemImage: "rosette")
              .font(captionFont)
          }
          .buttonStyle(.bordered)
          .tint(Color.customBlue)
          .controlSize(.small)
          .accessibilityHint(L.QuizView.achievementsHint)
          .accessibilityIdentifier("quiz_achievements_button")
        }
      }
      .frame(maxWidth: .infinity)
      .padding(.bottom, Layout.doubleDefaultSpacing)
    }
  }
}

private extension QuizRecordSession {
  var hubHint: String {
    switch self {
    case .review:
      return L.PracticeSession.reviewHint
    case .mistakes:
      return L.PracticeSession.mistakesHint
    }
  }

  var hubSystemImage: String {
    switch self {
    case .review:
      return "clock.arrow.circlepath"
    case .mistakes:
      return "arrow.uturn.backward.circle"
    }
  }

  var hubIdentifier: String {
    switch self {
    case .review:
      return "quiz_review"
    case .mistakes:
      return "quiz_mistakes"
    }
  }
}
