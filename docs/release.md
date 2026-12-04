# The 2027 Release

What the next App Store release of Conjuguer must do, gathered in one place. `CLAUDE.md` § No
Release Before 2027 points here. Add to this document whenever work on `main` leaves a task for
release time, and delete it, along with that `CLAUDE.md` section, once the release has shipped and
every item below is done.

## Why There Is No Release Before 2027

Josh cannot cut an App Store release of Conjuguer, Konjugieren, or Conjugar from his present
MacBook, and he plans to replace it in 2027. He said so on 2026-11-10. TestFlight builds are
probably blocked too, since they need the same upload. Until then, work accumulates on `main` and
the shipped version does not change. When planning, do not sequence work around a near release,
and do not count on shipping a fix or an analytics signal in order to learn from it. Text hosted
outside the app, such as the privacy policy, can still change at any time.

The project's `MARKETING_VERSION` is 2.2. The 2.3 release notes,
[`release_notes_2.3.txt`](release_notes_2.3.txt), were begun for the verb corrections and the
etymologies, and on 2026-12-04 were completed with the browse and pedagogy work, drawn from the
Status tables of
[`plans/browse_and_verb_implementation.md`](../plans/browse_and_verb_implementation.md) and
[`plans/pedagogy_implementation.md`](../plans/pedagogy_implementation.md). Josh expects no more
features or fixes before the release.

## Before Submitting

1. **Create the new version in App Store Connect**, and set `MARKETING_VERSION` to match.
2. **Paste the release notes** from [`release_notes_2.3.txt`](release_notes_2.3.txt) into each
   localization's "What's New in This Version", which takes 4,000 characters. On 2026-12-04 they
   ran to 3,356 in English and 3,796 in French, so anything added must displace something. If
   work lands on `main` after that date, add it to the notes first.
3. **Check the App Store description**, [`description.txt`](description.txt), against what the
   app now does, in both languages, and paste it into App Store Connect. It was brought up to date
   with the browse and pedagogy work on 2026-12-04, at 3,283 characters in English and 3,858 in
   French, within the field's 4,000.
4. **Check the screenshots and previews** against the app, by
   [`screenshot_playbook.md`](screenshot_playbook.md) and [`video_script.md`](video_script.md),
   and redo any that show a screen the plans changed.
5. **Check the Random Verb control on a device** that had it in Control Center before updating.
   It now runs `OpenRandomVerbControlIntent` rather than the shipped `OpenRandomVerbIntent`, so
   that the verb page can tell the control from the Shortcuts app. The control's kind did not
   change, so an installed control should run the new intent, but this was never tried on a device.
6. **Try the lookups from outside the app on a device**, which were tried only in the
   simulator. Look Up a Verb from Siri and from the Shortcuts app: in the simulator the app
   opened on the right page but its spoken or shown answer never appeared, so check that Siri says
   "vais : Indicatif Présent (je) of aller" before opening the page (a narrow no-break space
   before the colon since the browse fixes' Phase 7). Spotlight: in the simulator only
   titles matched (aller found its entry; vais, "to go", and souviens found nothing), so check
   whether a device matches the keywords and alternate names. Add the Find a Verb control to
   Control Center and tap it. Long-press the icon for the Find a Verb quick action. Record what
   works in `docs/feature_architecture.md` § Lookup from Outside the App.
7. **Add the four level leaderboards to the version** and try them on a device before submitting,
   by [`game_center_setup.md`](game_center_setup.md) § Testing Before Release. They are in App
   Store Connect, in "Prepare for Submission", and a development build probably cannot see them
   until they belong to a version.
8. **Add the nine achievements to the version** with the leaderboards, and check on a device that
   View Achievements lists them, by [`game_center_setup.md`](game_center_setup.md) § Release Day
   and Testing.
9. **Try two windows on a real iPad, and on a Mac if one is at hand.** Each window owns its
   routing since the browse fixes' Phase 3 (2026-11-25), which was tried only on the iPad
   simulator, where the windows were full screen and reached through the app switcher. With two
   windows side by side: a tab switch in one leaves the other alone; a `conjuguer://` link, a
   widget's tap, and Look Up a Verb open in one window, not both; Command-F opens the search of the
   window in front; and ↑ and ↓ move the highlight only in the window whose field is focused. On
   the Mac, check also that a link does not open a new window, which SwiftUI's `WindowGroup` may do
   there for an external event.
10. **Check that the control's and the shortcuts' links open at once, warm and cold** (finding B10
    of [`verb_browse_review.md`](verb_browse_review.md), Phase 12 of the browse fixes). The Find a
    Verb, Random Verb, and Quick Quiz controls and the Random Verb shortcut each leave a link in
    the App Group's defaults (`PendingDeeplinkIntent`), and a window takes it only when it becomes
    active (`SceneRoot.drainPendingWidgetDeeplink`). If the intent's `perform()` runs after that
    moment, the link waits for the next activation, which may be days later. Try each of the four
    twice: once with the app killed, and once with it in the background on another tab. Each
    should open its page or tab on that tap. Then put the app in the background and bring it
    back, and kill it and launch it from its icon: no page should open by itself. If one does, or
    a tap opens nothing until the next activation, fix it by one of two ways and record which in
    `docs/feature_architecture.md` § Deeplinks:
    - **`OpenURLIntent`.** Have each intent return `.result(opensIntent: OpenURLIntent(url))`, so
      the system opens the link itself and the mailbox goes. This is the better fix if the control
      accepts it; Konjugieren's `docs/control_center_controls.md` records that a control's intent
      could not open a URL itself, so try the control first.
    - **A timestamp on the stashed link.** Store the time beside the link, have
      `drainPendingWidgetDeeplink` drop a link older than a minute, and have the app also drain
      when the shared defaults change while it is active (a Darwin notification that the intent
      posts, since `UserDefaults` does not notify across processes). The first stops a stale link
      from firing days later; the second opens a link that arrives after activation.
11. **Listen to the browse screens with VoiceOver on a device**, which were read only from the
    accessibility tree in the simulator (finding T6 of [`verb_browse_review.md`](verb_browse_review.md)).
    In the Verbs tab, a model page, a collection's page, and the related list, check that a verb
    row, a `BrowseRow` inside a `Button`, reads its French infinitive in a French voice and its
    English gloss in an English one, under both interface languages. If the button reads both in
    one voice, apply the pattern in [`voiceover.md`](voiceover.md) § Pattern: Tappable Text in Two
    Languages. Then hear the collection bar ("12 of 100 looked up", Quiz, Share), a collection
    row in the Models tab, and the review card, and record in `voiceover.md` § Pronunciation by
    Screen which rows were heard. While VoiceOver is on, take a quiz and check that each question's
    spoken prompt is heard whole: [`timed_workarounds.md`](timed_workarounds.md) § The Quiz's
    Spoken Announcements says how to tell whether its one-second wait is still needed.
12. **Replace the four pattern achievements' pre-earned descriptions** in App Store Connect, in
    both localizations, since "a week or more away" and "si sa révision est dans 7 jours ou plus"
    state a rule the code never kept (finding L5 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md),
    Phase 5). Josh approved these drafts as written on 2026-11-29. Each is within the 120
    characters allowed:
    - "Master all 46 patterns that Beginner asks. A pattern is mastered after two right answers
      at least three days apart." (and 223 for Elementary, 368 for Intermediate, 895 for Advanced)
    - "Maîtrisez les 46 formes du niveau Débutant. Une forme est maîtrisée après deux réussites
      espacées de 3 jours." (and the same for Élémentaire, Intermédiaire, and Avancé)

    Then update the tables in [`game_center_setup.md`](game_center_setup.md) § The Achievements,
    and the paragraph above them that says the tables still hold the older wording. The Advanced
    description in App Store Connect says 901 patterns, and Advanced asks 895 since a pronominal
    verb's passé surcomposé left the quiz (Phase 6 of the same plan), so the draft's 895 replaces it.
13. **Try the daily reminder and the Live Activity on a device**, which were tried only in the
    simulator (Phase 10 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), findings C5,
    C7, and C10). Turn the reminder on, change its time twice quickly, and send the app to the
    background at once: one notification should arrive at the second time, and none for a day
    whose session is done. The reschedule on leaving the foreground holds a background task, which
    the simulator does not suspend, so this is the first test of it. Set the device's calendar to
    Chinese and check that the reminder still arrives on the right day. Start a quiz with the clock
    shown, lock the device, and check that the Lock Screen's timer stops while a correction is held
    and does not jump back at the next answer.
14. **Leave the Quiz tab open across a real midnight** (Phase 11 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), finding C1), which no session was
    awake for. In the evening, finish the daily session and the daily challenge, and leave the app
    on the Quiz tab, in front or sent home. After midnight, before touching anything, the Daily
    Session row should say today's session keeps the streak going rather than "Done for today",
    the challenge row should offer today's challenge (`quiz_challenge_button`, not
    `quiz_challenge_share_button`), and Review should count what came due overnight. A tap on the
    challenge row should start today's. Try it once with the app in front at midnight and once
    with it in the background, since the first moves the hub's date on `NSCalendarDayChanged` and
    the second on the return to the app.
15. **Scan a practice set's QR code with the Camera app** on a phone (Phase 10 of
    [`plans/pedagogy_implementation.md`](../plans/pedagogy_implementation.md); finding G2 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md)). Share a custom quiz as a QR code,
    point another device's Camera at it, and check that the Camera offers to open Conjuguer and that
    the set opens with `viewPracticeSet`'s `qrCode`. A development build settles this, so it need
    not wait for the release. If the Camera does not offer a `conjuguer://` link, the code needs a
    universal link, which the app does not have.
16. **Take the same day's challenge on two devices** at the same level and build (Phase 24 of the
    pedagogy plan). The five questions should match, persons included, and a result's link shared
    from one should open the same challenge on the other. Try once with the devices in different
    time zones on the same date, which share a challenge by date.
17. **Tap a delivered daily reminder** (Phase 22 of the pedagogy plan), once with the app killed and
    once with it in the background on another tab. Each tap should open the Quiz tab and start the
    daily session, reported as `reminder`. In the simulator the notification was scheduled and its
    link tried, but no delivered notification was tapped.
18. **Launch the app for the first time from a practice set's link** (finding C3 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), Phase 12). On a device with the app
    freshly installed, open a set's link before the app has ever run. The onboarding should show
    first and the set should open over the tabs once it closes. Then, with the Quiz tab's results
    showing, open a set's link: the set should wait until the results close.
19. **Check App Store Connect's App Privacy answers** against the staged policy's last section in
    [`privacy_policy_pending.md`](privacy_policy_pending.md). The answers predate the browse and
    pedagogy work, and should cover TelemetryDeck's defaults too: usage data (sessions and days of
    use) and device data, sent with a hashed device identifier and not linked to the person. If
    TelemetryDeck's SDK has been updated since 2.14.1, read its `DefaultSignalPayload.parameters`
    for new defaults first, and bring the staged paragraph about them up to date.
20. **Listen to the quiz's French under VoiceOver with an English interface** (finding I1 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), Phase 15). Miss a question, and
    swipe through the correction: "Incorrect. Your Answer:" and "Correct Answer:" should be in the
    English voice, the two answers and a Phrases à trous sentence in the French one. Choose a
    choice question's wrong sentence and swipe back: each sentence should be French, its mark
    ("The right choice") English. Miss a Speed Round question and answer one right spelled another
    way (connait). The split rests on Konjugieren's finding that one element is read in one
    language, and only the accessibility tree was read in the simulator. If a French element
    sounds English, `docs/voiceover.md` is wrong about this pattern, and the fix is elsewhere.
21. **Time the practice record's save on a device** (finding S4 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), Phase 16). The simulator's Debug build
    took a median of 17 ms to encode a 2,000-entry record and 2 ms for today's 200. Seed a record
    of 2,000 entries, answer a few questions in a Release build on the oldest supported iPhone, and
    watch the next question's animation in Instruments. If a save shows, encode the record off the
    main actor rather than coalescing it.
22. **Reset Practice while signed in to Game Center** (finding P8 of
    [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md), Phase 13), which ran only against
    `GameCenterSpy` in the simulator. With a sandbox player who has earned an achievement, tap
    Reset Practice: View Achievements should show the achievement's progress back at zero, and a
    leaderboard score should stay, as the reset's description says. Answer a question that earns
    progress, and check that it rises again. Then sign out, reset, sign in, and check that Game
    Center still holds the progress, since a reset made signed out changes nothing there.

## On Release Day

1. **The privacy policy.** Analytics added on `main` since the last release need lines in the
   policy on the day the release ships, and not before. They wait in
   [`privacy_policy_pending.md`](privacy_policy_pending.md), which says how to apply them to
   [`privacy_policy2.txt`](privacy_policy2.txt).
2. **Which policy is deployed.** Two policy files list the analytics: `docs/privacy_policy2.txt`
   (bilingual, effective 2026-06-30) and `privacyPolicy4.md` at the repository root, whose name is
   kept because the App Store listing may point at it. Check which one the listing's privacy URL
   serves, and bring that one up to date with the same lines, or point the listing at the one that
   is current.
3. **Game Center.** Submit the four level leaderboards and the nine achievements with the
   version, then, once the release
   is live, archive the old `Leaderboard` and consider making Beginner the default, by
   [`game_center_setup.md`](game_center_setup.md) § On Release Day.

## Afterward

Delete this document and `CLAUDE.md` § No Release Before 2027, and remove the reminders that
point here.
