# Plan: Fix What the Pedagogy Review Found

**For:** a series of fresh Claude Code sessions, one phase per session as a rule. **Kind of work:**
quiz logic, grading, the practice record, a little authored French content, analytics, staged
privacy text, localized strings, tests, and prose. **Written:** 2026-11-27, in answer to
[`prompts/pedagogy_review.md`](../prompts/pedagogy_review.md). Josh answered its twenty-three
decisions the same day, and each answer is recorded under its decision.

This file is both the review and the plan. There is no separate review document, so the findings
are here in full: each has a label, its file and line, its evidence, how it was verified, and a
suggested fix. The phases at the end cite findings by label.

**Subject:** the code that [`plans/pedagogy_implementation.md`](pedagogy_implementation.md)
built from [`../Konjugieren/docs/pedagogy_research.md`](../../Konjugieren/docs/pedagogy_research.md),
in 24 phases and a Closing, from `5bd3650` (the commit before Phase 1) through `bd06478`.
**Reviewed at:** `945e5e9`, so the review covers the code as it stands on `main`, including what
[`verb_browse_fixes.md`](verb_browse_fixes.md) changed afterward. Nothing was fixed in the
review itself. The phases since fixed every finding, bar a ruling (P2) and a
measurement that left the code alone (S4), and the Closing (2026-11-29) found each one carrying
its line.
**Line numbers are those of `945e5e9` and will drift as phases land, so find code by the type
and function each finding names.**

## Status

Each session that finishes a phase fills in its row, then writes a **How it differed** note
under that phase's heading. **Every phase waits for Josh before git.** A finished phase is
"Awaiting Josh", with the Commit cell empty, until he has tried the change and said to commit.

| Phase | Status | Date | Commit | Findings | Decisions, all answered 2026-11-27 |
|---:|---|---|---|---|---|
| 1 | Done | 2026-11-28 | `2a3e66e` | T1, T7, T9 (the fixture default) | None |
| 2 | Done | 2026-11-28 | `15257ce` | L15, L18, F2 (the stripping), F3, F8, F10, C4, G4 | None. Josh chose the new line on 2026-11-28 |
| 3 | Done | 2026-11-28 | `c693a56` | F4, F7, F9, F11, F12, F13, F2 (the frame), S3 (elision), T9 (the genders) | D8, D9, D10. Josh chose the new lines on 2026-11-28 |
| 4 | Done | 2026-11-28 | `cb61701` | L1, L2, F6 (the record), F19, T4 (the lookup test), T9 (L1, L2, the record's shape) | D1, D2, D6. Josh ruled on a missed cell on 2026-11-28 |
| 5 | Done | 2026-11-28 | `e7b30fa` | L3, L4, L5, L17, P6, S3 (mastered) | D3, D4, D5. Josh reviews two lines |
| 6 | Done | 2026-11-28 | `fd675b4` | F1, F5, F17, F18, F20, L9, L16, S3 (what a level asks), T5, L12 (the count's level) | D12, D13, D23. Josh approves the weights |
| 7 | Done | 2026-11-28 | `8b80cdc` | F6 (the exercises), L11, I6 (the Mixed line, the "each" hints) | D7, D16 (d). Josh approved the list of verbs on 2026-11-28 and reviews five lines |
| 8 | Done | 2026-11-28 | `c1a8520` | L6, L7, L8, T2, F14, F15 | D11 (a) to (c), D14, D15, D16 (a), (b). Josh reviews eight items and three notes |
| 9 | Done | 2026-11-29 | `0a131e1` | F16, F21, L19, T9 (the content checks), S3 (the scripts) | D11 (d). Josh reviews the redrafts |
| 10 | Done | 2026-11-29 | `fc934de` | L10, L12, L13, C5, C6, C7, T6, S3 (days), C10 (the Live Activity's timer) | D16 (c), D17. Josh chose the clock on 2026-11-29 and reviews one line |
| 11 | Done | 2026-11-29 | `78ae44b` | C1, S2, I2, C10 (the hub's) | None. Josh reviews one new string |
| 12 | Done | 2026-11-29 | `476963e` | C2, C3, C9, L14, C10 (the link's), G1 (the sets' lines) | D19, D20, D21. Josh reviews three new strings |
| 13 | Done | 2026-11-29 | `38cc0fc` | P1, P2, P3, P5, C10 (a link's source), P8 (Reset Practice) | D18 (a), (b), (d). Josh reviews two lines |
| 14 | Done | 2026-11-29 | `dd5d5b2` | P4, P7, P8, G1, G2, G3 | D18 (c). Josh reads the staged text |
| 15 | Done | 2026-11-29 | `3835c39` | I1, I3, I4, I5, I6, T9 (the catalogs) | D22. Josh chose four answers on 2026-11-29 and reviews every line |
| 16 | Done | 2026-11-29 | `2470e2a` | S1, S3, S4, C8, C10 (the rest) | None. Nothing for Josh to review on screen |
| 17 | Done | 2026-11-29 | `ba275f2` | T3, T4, T5, T8, T9, S3 (the test loops), F5 (bruire) | None. Josh reviews bruire's compound tenses |
| Closing | Done | 2026-11-29 | `23a960b` | The audit | None. Josh kept four open choices on 2026-11-29 |

## Verdict

The port is sound in its construction. The tree is green: `run_tests.sh` reports 1,077 tests in
100 suites passed, on Conjuguer's iPhone simulator with its language confirmed as English, and
`check_docs.py` reports 0 problems. No finding is a crash or a loss of data that a learner would
meet. The draw is deterministic and well tested, Decision 5 holds for what every signal
carries, every added string is in both languages with French punctuation, and the phase notes
are honest about what a session decided without Josh, which is what made most of the findings
below findable.

The findings are of two kinds. **The first kind came over from Konjugieren with the design**:
each feature was built to its phase, and a later phase changed what an earlier one meant. The
second attempt was built for a typing slip and then given to grammatical errors. The box of the
ladder was built to schedule reviews and then read as mastery, achievements, and the Speed
Round's entry. The re-ask was built before My Mistakes existed. **The second kind is French**:
places where a design that fits German was carried over and does not fit, or where correct
French is graded wrong. Nine things deserve attention before the 2027 release, in this order:

1. **My Mistakes is emptied by the quiz's own re-ask** ([L1](#l1)). A missed question returns
   three questions later with its answer just shown, and a right answer there takes the miss off
   the list.
2. **A real error, once repaired, counts as known** ([L2](#l2), [L15](#l15)). "ai allé", then
   "suis allée" after being told aller takes être, moves the item up the ladder. "a prit" for a
   pris and "j'ai finit" are called typing slips.
3. **The default quiz never asks the subjonctif of faire, pouvoir, savoir, vouloir, devoir,
   venir, or prendre** ([F1](#f1)), at any level, in 1,200 seeded rounds.
4. **Key conjugations are il forms, and French does not hang on them** ([F6](#f6)). After a
   miss on "vous faites", My Mistakes asks "il fait". "J'allais" and "allant" master "il va". A
   model whose mark is a second présent stem becomes "Known" without it.
5. **Mastery can be reached without typing** ([L3](#l3)), by two taps on the review card, **and
   is erased by opening a verb's page** ([L4](#l4)), the correction's own link included.
6. **Correct French is graded wrong**: "que je parle" ([F2](#f2)), "vous êtes allée"
   ([F7](#f7)), "elles se sont complu" ([F4](#f4)), "manoeuvre" ([F9](#f9)), and, in the choice
   questions, "Victor Hugo est né à Besançon en 1802" ([F14](#f14)). And **wrong French is
   graded right**: "j'absout" ([F3](#f3)), "je ai parlé" ([F11](#f11)).
7. **The quiz asks forms French lacks**: "il a sis" ([F5](#f5)) and "elles s'ont été bilées"
   ([F20](#f20)).
8. **A question count can name the verb** ([P1](#p1)): a five-question quiz from a model's page
   at Beginner is clore's, and no test would catch a signal that began to carry a verb or a
   score ([P5](#p5)).
9. **Some tests pass because of their seed or their order** ([T1](#t1), [T3](#t3),
   [T4](#t4)): one leaves overdue items in a record that the strongest suites then read, four
   would pass with their guarantee deleted, and eleven cannot fail for what their names claim.

The rest is edge cases, a hub that does not notice midnight, links that close a quiz in
silence, French wording, staged prose that the code has made untrue, and two files that have
grown past what one reader can hold. There are 81 findings: 21 on French, 19 on what the
learner is taught, 10 on correctness, 8 on privacy, 6 on interface text and VoiceOver, 4 on
gaps and docs, 4 on structure, and 9 on tests.

## Method

I read `Quiz.swift`, the grader (`ConjugationResult`, `AnswerSpelling`, `AnswerSlip`,
`StandardVariants`, `AnswerFrame`), the practice record (`PracticeRecord`, `ReviewSchedule`,
`PracticeStore`, `PracticeItemMapping`), the draw (`QuizDraw`, `QuizLevel`, `QuizDueItems`,
`QuizRecordSession`), the daily challenge, and the streak myself, with the plan's decisions and
the notes of the phases that built them. Eight Opus subagents each reviewed one slice
independently, with no view of my notes or of each other's: grading and the correction; the
quiz's core and levels; custom quizzes, shared sets, and the hub; the record and mastery; the
new kinds of question, including a read of the authored French; the Speed Round, the daily
session, achievements, and the challenge; analytics, privacy, localization, and VoiceOver; and
the tests as a body. I then ran or re-read the code behind every finding of theirs that I ranked
above Low. Each finding carries one of these labels:

| Label | Meaning |
|---|---|
| **Run** | Confirmed by running code: a temporary probe suite of 20 tests (since deleted), or Python over the bundled JSON and `verbs.xml`, mine or a reviewer's as the finding says. |
| **Read** | I traced it in the code myself. |
| **Reviewer** | A subagent reported it with file and line. I did not re-trace it. |
| **Suspected** | Plausible from the code, with the unchecked step named. |

What ran: the full suite as a baseline, and the probe suite, which graded some forty answers,
drew 1,200 seeded rounds, drove quizzes through a miss and its re-ask, a repaired diagnosis, and
an empty Return, moved items through the record with injected dates, and grouped every model by
the length of its quiz. Nineteen of its twenty suspicions held. The twentieth was a detail of a
reviewer's claim: "parle !" is not called a slip, it is graded wrong outright, which is worse.

Konjugieren's review, [`../Konjugieren/plans/pedagogy_fixes.md`](../../Konjugieren/plans/pedagogy_fixes.md),
was not opened until every finding of this one was written down. Three more Opus subagents then
checked each of its 62 findings against Conjuguer's code, and
[the comparison](#konjugierens-findings-checked-here) says which carried over. That pass added
ten findings this review had missed, each then run or read here: [L15](#l15), [L16](#l16),
[L17](#l17), [L18](#l18), [L19](#l19), [P3](#p3), [P4](#p4), [P6](#p6), the one-verb model's
count in [P1](#p1), and the recent lookups in [C9](#c9).

**Not covered:** the app was not launched. Every finding here comes from code and probes, so
layout, VoiceOver by ear, a real device, a real day passing, and a first launch were not
examined, and the findings that turn on them are marked Suspected. A reviewer read every one of
the 66 choice items, all 71 subjonctif sentences, the 56 compound, participle, and passé simple
sentences, and 140 others drawn at random. The other 480 or so sentences were checked by script
and not read for idiom. `GameCenterReal`'s threading was read only at its call sites.

## What Holds Up

So that a later session knows what was examined and found sound:

- **Grading.** Pronoun stripping never accepts another person's pronoun ("tu parle" for je is
  wrong). Whitespace of every kind collapses, and the typographic apostrophe is folded. The
  circumflex's exceptions hold: fut and fût, du and dû, cru and crû, and jeune are each still
  wrong for the other, and â is never touched, so parla is never taken for parlât. The list of
  -eler and -eter verbs that keep their traditional è is complete against `verbs.xml`. A slip is
  never another cell of the verb. The second attempt shows only its one line, and a question
  gets one second attempt at most.
- **Agreement with être** is the same in the frame, the grade, the diagnosis, the correction,
  the results, and VoiceOver, for je, tu, nous, and vous under each setting. [F7](#f7) and
  [F4](#f4) are about what French allows, not about these disagreeing.
- **Defective and impersonal verbs.** Unlike Konjugieren, Conjuguer's data marks the cells a
  verb lacks, and every draw reads it: pouvoir's impératif, falloir outside il, and the weather
  verbs' other persons are never asked, in any quiz, the challenge, or the widget.
  [F5](#f5) and [F20](#f20) are the two holes. (Devoir's impératif, "dois", is asked. Tables
  list it, and it is rare.)
- **The ladder.** A right answer climbs only when due, a wrong one restarts, and no item can
  climb twice in a day. Due dates are calendar days, so a change of the clocks is one day.
- **The re-ask's bookkeeping.** It is inserted once, scored 5, and left out of every count that
  must not include it, `questionReached` among them, so the Closing's privacy fix holds.
- **Rounds.** No draw loops forever, a scoped round never repeats a cell while others remain,
  and Ten More and the draw agree on what is askable. Konjugieren's "a round can ask the same
  question twice" did not carry over.
- **Ranking.** What posts is the first ten questions of a default quiz's first round, to the
  board of the level fixed at the start. Nothing else posts.
- **The streak**, through consecutive days, a missed day with one and with two sessions, two
  missed days, and a clock set back. Its day keys are floating dates, so a change of time zone
  does not move them.
- **The reminder.** Permission is asked only on turning it on, a refusal leaves it off, a done
  day gets none, and a tap opens the daily session.
- **Achievements** reward mastery and not volume or speed, none can be lost by reinstalling,
  and their IDs and points match the setup doc.
- **Analytics.** No signal sends typed text, an answer, a score, a count of right or wrong
  answers, a verb, or a model's id, and every signal, key, and value is staged in both
  languages.
- **Determinism inside a process.** No `Set` or `Dictionary` order reaches a seeded draw, and
  `SeededRandomNumberGenerator` is SplitMix64 with the standard constants.
- **Content, mechanically.** 750 sentences and 66 choice items with unique ids, every blank the
  conjugator's form for its cell with accents exact, every être compound gendered and agreeing
  with its visible subject, no elision error at a blank, and U+202F throughout.
- **Localization.** All 284 added keys are translated, with matching specifiers and consistent
  vouvoiement.

## Findings

Severity is my judgment: **High** is wrong behavior a learner would meet often or a promise
broken, **Medium** is wrong in a case a learner will meet sooner or later or a real hazard for
maintenance, and **Low** is an edge case or tidying. The label before it says how the finding was
verified ([Method](#method)).

## French Against What the Quiz Asks and Accepts

These are the places where a German design, or a rule written for the whole table, does not fit
French: forms the quiz asks that French lacks, forms it never asks though French turns on them,
correct French graded wrong, and wrong French graded right.

<a id="f1"></a>
### F1. The default quiz never asks the subjonctif présent of faire, pouvoir, savoir, vouloir, devoir, venir, or prendre (Run, High)

`QuizTenseSlot.verbPools` (`QuizLevel.swift:203-220`) gives the subjonctif présent four pools:

```swift
case .subjonctifPrésent:
  return [.regularEr, .regularIr, .regularRe, .bigThree]
```

`regularRe` is rendre's model and `bigThree` is être, avoir, and aller, so no pool admits any
other third-group verb. The indicatif présent has `.indicatifPrésentStemChanger` and the futur
has `.irregularRadicalFutur`. The subjonctif has nothing of the kind. Phase 5's note says "the
pools keep Regular's structure", and Phase 6 turned the curated lists into rules without adding
one.

The probe drew 600 seeded rounds at Intermediate and 600 at Advanced through
`QuizDraw.questions(level:count:asked:using:)`. Of 1,032 subjonctif présent questions, the only
irregular models asked were aller's (1-9), avoir's (4-10), rendre's (5-1A), and être's (5-26).
Fasse, puisse, sache, veuille, doive, vienne, prenne, dise, voie, mette, tienne, boive, and
reçoive were never asked. These are the forms a learner of the subjonctif most needs, and five of
them belong to the eight core verbs that T2.5 says should recur. The two core questions of a
round can never be a subjonctif of faire, pouvoir, vouloir, devoir, or savoir, since no pool of
the slot admits them (`admits(slots[$0], role: .core)` in `QuizDraw.questions`).

The passé simple and the subjonctif imparfait have a weaker form of the same gap: their pools
are `[.regularEr, .regularIr, .regularRe, .bigThree, .irregularParticipePassé]`, which stands in
for "an irregular passé simple stem" by the participle. A verb with a regular participle and an
irregular passé simple is outside every pool. The implementing session should list which verbs
that leaves out before deciding whether to add a trait.

**Fix.** Give `QuizVerbTraits` a `hasIrregularSubjonctifPrésent`, read from the conjugator's
capitals as the other three traits are, and add an `.irregularSubjonctifPrésent` pool to the
slot, weighted so that roughly a third of subjonctif questions take it. Check the passé simple
the same way. The daily challenge draws through the same pools, so its questions change on the
day this lands ([T2](#t2)).

**Fixed on `main` 2026-11-28, Phase 6:** `QuizVerbTraits.hasIrregularSubjonctifPrésent` reads a
capital before the subjonctif's ending, so partir's parte, marked only in its ending, and mettre's
mette, unmarked, stay out, and `.irregularSubjonctifPrésent` is listed twice of six. It takes 32% of
Intermediate's subjonctif questions over 600 seeded rounds and 37% of Advanced's. Of the 45
irregular verbs the passé simple's pools leave out, 43 have a passé simple the conjugator does not
mark (partir, servir, battre, rompre), and only vaincre and convaincre (vainquis) one it does, so no
trait was added for the passé simple.

<a id="f2"></a>
### F2. "que je parle" is graded wrong (Run, Medium)

`AnswerSpelling.candidates(for:tense:isReflexive:)` (`AnswerSpelling.swift:75-100`) strips a
subject pronoun of the asked person and a reflexive pronoun. It knows nothing of que. French
conjugation tables, Bescherelle's included, print every subjonctif with it ("que je parle",
"qu'il ait parlé"), and francophone learners, who are most of Conjuguer's users, type it from
habit. Search already strips it: `ConjugationQuery.swift:36` lists `"que", "qu'"` among the words
it drops.

The probe graded "que je parle" for parler's subjonctif présent, je: `.noMatch`, and not a slip,
so it goes straight to the held correction with "que je " struck through, is recorded as a miss,
and is re-asked. "qu'il parle" is the same. The frame shows `je ______` with no que
(`AnswerFrame.quizFrame`, `AnswerFrame.swift:54-75`), so nothing tells the learner to leave it
out. T1.3's aim was to stop marking correct German wrong for the words around the conjugation.
This is the French case of it.

**Fix.** For the four subjonctif tenses, strip a leading "que " or "qu'" before the subject
pronoun. Pin "que je parle", "qu'il parle", "que j'aie parlé", and "qu'elles se souviennent".
Whether the frame should show `que je ______` is [D8](#d8).

**Fixed on `main` (2026-11-28, Phase 2), the stripping.** A leading "que " or "qu'" is dropped for
the four subjonctif tenses, from `AnswerSpelling.subjonctifConjunctions`, which `ConjugationQuery`
now reads too. The frame is Phase 3.

**Fixed on `main` (2026-11-28, Phase 3), the frame.** A subjonctif's frame is `que je ______` or
`qu'il ______`, que eliding before the pronoun, and VoiceOver reads "que il, singular, blank".

<a id="f3"></a>
### F3. "j'absout" and "tu dissout" are graded right (Run, Medium)

`StandardVariants.rectifiedSpelling` (`StandardVariants.swift:158-166`) writes the 1990
participles absout and dissout by rewriting any word that ends in "sous":

```swift
case "absoudre", "dissoudre":
  let words = conjugation.split(separator: " ").map { word in
    word.hasSuffix("sous") ? word.dropLast() + "t" : word
  }
```

It takes `tense` and does not look at it. The présent's je and tu and the impératif's tu are
also "absous" and "dissous", and "absout" is il's form. The probe graded "dissout" for
dissoudre's indicatif présent je, its tu, and its impératif tu, and "absout" for absoudre's:
all six `.totalMatch`, each shown as "Correct. Also spelled: dissous". The audit's own row
(`plans/pedagogy_phase1_variant_audit.md`, R5) says "Accept, in the participe passé and every
compound tense".

**Fix.** Apply the rewrite only when `tense == .participePassé || tense.isCompound`, and add the
six cells to `StandardVariantsTests.rejectsNonVariant`.

**Fixed on `main` (2026-11-28, Phase 2)** as suggested. The six cells are in `rejectsNonVariant`,
and three grade as `.noMatch` in `ConjugationResultTests`.

<a id="f4"></a>
### F4. Three pronominal verbs are expected with an agreement French does not make, and the diagnosis teaches it (Run, Medium)

`Conjugator.conjugate` agrees the participle of every verb that is reflexive or takes être
(`Conjugator.swift:189-191`):

```swift
if verb.isReflexive || verb.auxiliary == .être {
  let agreementEnding = pronounGender.participePasséEndingForPersonNumber(personNumber)
```

`verbs.xml` marks complaire, entre-nuire (and its spelling entrenuire), and arroger reflexive. In
se complaire and s'entre-nuire the pronoun is an indirect object (complaire à, nuire à), so the
participle never agrees: "elles se sont complu", "ils se sont entre-nui". The probe asked the
conjugator for the passé composé, elles, feminine: "sont complues", "sont entre-nuies", and
"sont arrogées". A learner who types the correct "elles se sont complu" is graded wrong and
told, by `AnswerDiagnoser.agreement` (`AnswerDiagnosis.swift:228-234`), that with être the
participle agrees with the subject. The grade, the frame's "(fém.)", the diagnosis, and the
correction agree with one another and are all wrong for these verbs. The verb page prints the
same forms, which is outside this review's scope but has the same cause.

S'arroger is a different case: its participle agrees only with a direct object placed before it
("les droits qu'elle s'est arrogés", but "elle s'est arrogé des droits"), and conjugation tables
print it invariable.

**Fix.** A small set of pronominal verbs whose participle does not agree with the subject, read
by the conjugator's agreement step and by `AnswerDiagnoser.agreement`. This plan's default puts
complaire, entre-nuire, entrenuire, and arroger in it, arroger because tables print it so. Josh
may overrule that. The file is one of the 25 that `ConjugationMapTool` compiles, so the set must
not reach `Current`.

**Fixed on `main` (2026-11-28, Phase 3)** as suggested. `Verb.nonAgreeingPronominals` holds the
four, `Verb.participleAgreesWithSubject` reads it, and the conjugator and the agreement's diagnosis
read that. An agreed participle of these verbs gets a line of its own, which Josh chose:
`participleDoesNotAgree`.

<a id="f5"></a>
### F5. The quiz asks compound tenses of seoir, messeoir, and paître, which have none (Run, Medium)

`defectGroups.xml` marks the participe passé unused for groups 18 (seoir, messeoir) and 20
(paître), with the code `pp`. `DefectGroup.init` (`DefectGroup.swift:19`) turns `pp` into
`.participePassé` alone, so every compound tense still counts as a cell the verb has. The probe:

| Verb | `hasCell(.participePassé)` | A compound cell | The answer expected |
|---|---|---|---|
| seoir | false | `hasCell(.passéComposé(.thirdSingular))` is true | "a sis" |
| messeoir | false | the same | "a messis" |
| paître | false | `hasCell(.plusQueParfait(.firstSingular))` is true | "avais pu" |

`QuizVerbPool.irregularParticipePassé` admits all three, so the Advanced default quiz can draw
them for any of nine compound tenses, and Test Me on seoir's page asks "il a sis" whenever it
draws the passé composé. `QuizTests.noSeededQuizAsksADefectiveCell` cannot see this, since it
checks `verb.hasCell(question.tense)`, the predicate the draw itself uses ([T4](#t4)).

**Fix.** In `DefectGroup.init`, when the participe passé is unused, mark every compound tense
unused in every person. Only groups 18 and 20 change. Check that the verb page's strike-through
follows, since it reads the same group. Add a test that names seoir and paître.

**Fixed on `main` 2026-11-28, Phase 6:** as suggested, in `DefectGroup.applyDefect`. The verb page
strikes the compound tenses through, since it reads the same group. `QuizScopeTests.noQuizAsksSeoirOrPaîtreACompoundTense`
names the three verbs and checks the tense, not `hasCell`.

**Extended on `main` 2026-11-29, Phase 17,** when [T4](#t4)'s new check found bruire (group 4,
"Only participe présent, 3s, and 3p are used"). A group that lists what it uses and leaves out the
participe passé kept its compound tenses in the persons it lists, so il a brui and ils ont brui
were askable at Advanced. The rule now runs once every code is read, in `DefectGroup.init`, for
both kinds of group. Only bruire changes, and its page strikes those cells through.

<a id="f6"></a>
### F6. Key conjugations are the il forms, which in French do not carry the verb (Run, Medium)

Konjugieren's key conjugations are a strong verb's principal parts, and in German they do carry
the verb: the present's vowel change shows in the third person, and the Präteritum and the
participle give the rest. Conjuguer's are "vient · est venu · viendra" (`Verb.keyTenses`, from
`PracticeItem.Stem.keyTense`, `PracticeItemMapping.swift:125-136`). The il form of the présent
does not give a French verb's other présent stems: boit beside buvons and boivent, vient beside
venons and viennent, fait beside faites and font, plaint beside plaignons. The doc comment on
`Verb.keyConjugations()` (`KeyConjugations.swift:11`) says the three forms "let a learner rebuild
most of a verb", which is not true of these verbs. Three things follow from it.

- **My Mistakes and Review ask the il form, whatever was missed.** `PracticeItem.exercised(by:of:)`
  files every présent, imparfait, subjonctif présent, impératif, and participe présent cell of an
  irregular verb under one item, `key:faire:present`, and `QuizDraw.sessionQuestions`
  (`QuizRecordSession.swift:99-105`) asks an item's `tense`, which is `stem.keyTense`. The probe
  recorded a miss on "vous faites" and drew My Mistakes: one question, faire's il présent. A
  learner who cannot write faites, dites, sommes, or vont is asked fait, dit, est, and va, gets
  them right, and the mistake is cleared. Phase 11's note names the cost in one direction ("a
  slip in nous venions counts against vient"). It does not say that the mistake is never asked
  again.
- **A right answer on the il form raises the item for the whole stem.** "il boit" answered right
  when due moves `key:boire:present` up a box, and at the third box Mastery shows boire's présent
  as mastered, though buvons and boivent were never asked. The reverse also holds: the probe
  answered aller's "j'allais" right and, three days later, its participe présent "allant", and
  `key:aller:present`, which the page shows as "il va", was in box 2, mastered, with va, vais,
  and vont never written. "venu" answered twice does the same for "est venu", though a bare
  participle never asks the auxiliary. This is Konjugieren's L5 in its French form, where it is
  wider, because more French verbs have a présent the il form does not show.
- **Verb Essentials and a model's practice never reach the second stem.**
  `QuizDraw.verbEssentialsStep(verb:)` (`VerbEssentials.swift:72`) asks `Verb.keyTenses` and
  nothing else, and a third-group model is practiced through Verb Essentials
  (`ModelPractice.items`, `ModelPractice.swift:62`). So practicing plaindre's model alone (5-12,
  29 verbs) asks fifteen blanks shaped like plaint, a plaint, and plaindra, and the model becomes
  "Known" without the gn stem that defines it. Conduire's (5-9A), écrire's (5-7), connaître's
  (5-20), dire's (5-8A), boire's (5-17), croire's (5-18), devoir's (4-2A), and recevoir's (4-2B)
  are the same. T5.2's aim, practice a group's pattern alone before mixing, is not met for them.

Josh chose the three key conjugations on 2026-11-22 and "verb by verb" for the third group on
2026-11-23. Neither ruling is questioned here. What is new is what reads them.

**Fix.** See [D6](#d6) for the record and [D7](#d7) for the exercises. Correct the doc comment
either way.

**The record fixed on `main` 2026-11-28, Phase 4:** `Entry.missedCell`, asked back by Review
and My Mistakes, and `PracticeItem.answerCanRaise`. The doc comment on `Verb.keyConjugations()`
is corrected. The exercises wait for Phase 7.

**The exercises fixed on `main` 2026-11-28, Phase 7:** a verb whose ils présent shows a stem the
il form does not gets a fourth blank, the ils présent, after the il's, in Verb Essentials and a
model's practice (`Verb.hasSecondPrésentStem`, `Verb.essentialsTenses`). Known counts it as a part
of its own through an optional field, `PracticeRecord.Entry.secondStemRight`, so plaindre's model
is not known without plaignent.

<a id="f7"></a>
### F7. "vous êtes allée", said to one person, is graded wrong (Run, Low)

`PronounGender.participePasséEndingForPersonNumber` (`PronounGender.swift:15-41`) makes vous
always plural, and the frame shows `vous (fém.)` with no number (`AnswerFrame.swift:59-60`).
French uses vous for one person, and then the participle is singular: "Madame, vous êtes
allée". The probe graded "vous êtes allée" for aller's passé composé, vous, under the feminine
default: `.noMatch`. The learner is then told the participle agrees, "here feminine plural",
which the frame never said. Nous has no such reading.

**Fix.** See [D9](#d9).

**Fixed on `main` (2026-11-28, Phase 3).** A compound tense's vous passes with the singular of the
setting's gender, with the app's plural shown, and the agreement's line names no number for vous
("here feminine").

<a id="f8"></a>
### F8. The 1990 futur of léguer's kind is called a typing slip (Run, Low)

`StandardVariants.withGraveInFuturStem` (`StandardVariants.swift:126-154`) looks for an é
followed by consonants and then "er". Its vowel set holds u, so in "léguerai" the scan stops on
the u of gu and never finds the "er". The rectified spellings je lèguerai, il délèguerait,
j'hypothèquerai, and nous dissèquerions are therefore not accepted. The probe graded "lèguerai":
`.noMatch`, and a slip, so the learner sees "Almost! Try once more." for a correct spelling.
Eleven verbs, all of model 1-5: alléguer, déféquer, déléguer, déshypothéquer, disséquer,
hypothéquer, léguer, reléguer, réséquer, ségréguer, subdéléguer (a reviewer's script over
`verbs.xml`).

**Fix.** Treat gu and qu as consonants in the scan, and add léguer and hypothéquer to
`StandardVariantsTests.acceptsVariant`.

**Fixed on `main` (2026-11-28, Phase 2)** as suggested. léguer, déléguer, hypothéquer, and
disséquer are in `acceptsVariant`.

<a id="f9"></a>
### F9. "manoeuvre" is graded wrong, and the quiz's keys lack œ and ï (Run, Low)

`FrenchLetterKeyRow.letters` (`FrenchLetterKeyRow.swift:13-15`) leaves out ï and œ "because
search folds them (hair finds haïr)". Phase 1 put the same row on the quiz's answer field, and
the quiz does not fold. Haïr needs ï in most of its cells (haïssons, haï), and œuvrer,
manœuvrer, and écœurer need œ. "oe" is the usual fallback on a computer keyboard. The probe
graded "manoeuvre" for manœuvrer: `.noMatch` and not a slip, since the ligature is two edits
away and `folding(.diacriticInsensitive)` does not split it.

**Fix.** See [D9](#d9) for whether "oe" is right. Either way, show ï and œ in the row where the
quiz shows it.

**Fixed on `main` (2026-11-28, Phase 3).** "oe" passes for œ in every tense, with œ shown, and the
quiz's row has ten keys (`FrenchLetterKeyRow.quizLetters`). Search's keeps its eight.

<a id="f10"></a>
### F10. Typing the frame's own "!" makes an impératif wrong (Run, Low)

The impératif's frame ends in `.punctuation("!")` (`AnswerFrame.swift:69`), and
`AnswerSpelling.normalized` keeps punctuation. The probe graded "va !" and "parle !": both
`.noMatch`, and neither a slip, so each goes to the correction as a miss and is re-asked.
`AnswerFrameTests` types the frame's pronoun and reflexive suffix into the blank and never its
punctuation. Konjugieren's L21 is the same defect, and its plan's default was to forgive the
frame's own word.

**Fix.** Strip a trailing "!" or "." and the spaces before it in `normalized`, and extend the
frame test to type the `.punctuation` segment. This plan's default is to forgive it, as
Konjugieren's does.

**Fixed on `main` (2026-11-28, Phase 2).** `AnswerSpelling.normalized` drops a closing "!" or "."
and the spaces before it, and the frame test types the `.punctuation` segment.

<a id="f11"></a>
### F11. Pronoun stripping accepts French that is wrong (Run, Low)

`AnswerSpelling.subjectPronouns` returns both "je " and "j'" whatever follows, a reflexive
pronoun is stripped when present and never required, and any third-person pronoun matches. The
probe: "je ai parlé", "j'parle", and "il est allée" are each `.totalMatch`. A reviewer traced
"je souviens" for je me souviens and "il se est souvenu" to the same result. Phase 1's note
accepts the third-person case on purpose. The others teach a wrong form silently to a learner who
took the trouble to type the pronoun, and no test pins either behavior.

**Fix.** See [D10](#d10). `PersonNumber.elides(before:hasAspiratedH:)` already decides elision
for the frame.

**Fixed on `main` (2026-11-28, Phase 3), but for "il est allée".** A wrong elision of je, me, te,
se, or que, and a reflexive dropped after a typed subject, are no longer stripped, and earn one more
try with a line (`unelided`, `elidedBeforeConsonant`, `elidedBeforeAspiratedH`, `droppedReflexive`).
"il est allée" still passes, since D10 did not name it and Phase 1 accepts every third-person
pronoun on purpose.

<a id="f12"></a>
### F12. A participe passé question calls "allée" a typing slip (Run, Low)

The participe passé's frame is a bare blank with no gender, and the default setting is feminine.
`Verb.conjugations(matching: "allée")` returns the participe passé with `isAgreement: true`
(`ConjugationMatch.swift:40-41`), so `AnswerSlip.isSlip` (`AnswerSlip.swift:43-45`) finds no
other cell and calls it a slip. The probe confirmed it: "Almost! Try once more." for a real form
of the asked cell, with nothing saying the masculine singular is wanted.

**Fix.** See [D9](#d9).

**Fixed on `main` (2026-11-28, Phase 3).** A participe passé question passes with the participle
agreed, allé shown beside the checkmark, except where the participle never agrees: an impersonal
verb's, and the sixteen of `StandardVariants.invariableParticiples` (été, pu, nui, plu, ri, and the
rest), which Josh asked for on 2026-11-28.

<a id="f13"></a>
### F13. "j'ai monté" is graded wrong, and the learner is told monter takes être (Run, Low)

`StandardVariants.avoirAlsoAccepted` is `["passer"]` (`StandardVariants.swift:199`), on the
ground that "the quiz gives no context to rule one out". Monter, descendre, sortir, rentrer, and
retourner take avoir with a direct object in the same way (j'ai monté les valises), and demeurer
takes it in its commonest sense (j'ai demeuré à Paris). The probe graded "j'ai monté" and "j'ai
demeuré": `.noMatch`. Demeurer is in `AnswerDiagnoser.eitherAuxiliary`
(`AnswerDiagnosis.swift:179-182`), so it gets no line. Monter is not, so the learner is told
"Monter takes être, not avoir, in its compound tenses", which is false as stated.

**Fix.** See [D9](#d9).

**Fixed on `main` (2026-11-28, Phase 3).** The six join passer in
`StandardVariants.avoirAlsoAccepted`, each checked against Wiktionnaire first: monter, descendre,
sortir, rentrer, and retourner take avoir with a direct object, and demeurer in the sense of to
live. The auxiliary's lines no longer fire for them, and j'ai montée gets the agreement with avoir.
Josh added remonter, redescendre, and ressortir on 2026-11-28, checked the same way.

<a id="f14"></a>
### F14. Six choice items mark the passé composé wrong where French uses it, and their reason states a rule that does not hold (Run, Medium)

`choice_questions.json` has six items whose reason is `passéSimpleInWriting`: naître, devenir,
and prendre in the setting "Dans un livre d’histoire", and entrer, ouvrir, and répondre in "Dans
un récit écrit". For example:

```
right: Victor Hugo {naquit} à Besançon en 1802.
other: Victor Hugo {est né} à Besançon en 1802.
```

"Victor Hugo est né à Besançon en 1802" is how French reference writing states a birth, and
modern history and fiction are often written in the présent or the passé composé. The card rings
it red, and the reason (`Choice.reasonPasseSimpleInWriting`) generalizes: "A written narrative,
such as a tale, a novel, or a history book, tells its events in the passé simple." A francophone
sees correct French called wrong. Phase 19's note expected an objection to the history-book
items. I read the six items and the reason in both languages.

**Fix.** See [D11](#d11).

**Fixed on `main` 2026-11-28, Phase 8:** the three history-book items went, and three story items
of naître, prendre, and devenir replace them; all six now open in the passé simple ("Le berger
épousa la princesse et {devint} roi"), so the passé composé breaks the narrative's own tense. The
reason reads "A literary narrative told in the passé simple keeps to it: each event that follows
takes the passé simple too." The `history` setting went, and `story` reads "Dans un récit
littéraire" / "In a literary narrative". Josh approved them on 2026-11-28.

<a id="f15"></a>
### F15. Two choice items mark an ordinary polite request wrong (Run, Low)

`pouvoir.conditionnelPrésent.1` marks "Pouvez-vous m’indiquer la gare, s’il vous plaît ?" wrong
beside "Pourriez-vous…", and `savoir.conditionnelPrésent.1` does the same to "Savez-vous où se
trouve la poste ?". Both are polite French. Phase 19's reread replaced two items for this reason
and left these, and its note lists them for Josh to judge. The three vouloir items are sound,
since "je veux un café" is curt.

**Fix.** See [D11](#d11).

**Fixed on `main` 2026-11-28, Phase 8:** the two items went, and two whose indicatif is a demand
replace them: `vouloir.conditionnelPrésent.4` ("je {voudrais} / {veux} savoir pourquoi ma commande
n’est pas encore arrivée") and `.5` ("nous {voudrions} / {voulons} changer de table"). All five
polite requests are now vouloir's, since pouvoir's and savoir's indicatif is polite. Josh approved them on 2026-11-28.

<a id="f16"></a>
### F16. Half of the subjonctif sentences can be answered with the indicatif (Run by a reviewer's script, Medium)

Of the 71 sentences in `gap_sentences.json` whose tense is the subjonctif présent, 35 have a
blank that is also the indicatif présent of the same person: "Il faut que tu {passes} par la
banque", "Il faut que les élèves {limitent} leur temps d’écran". A further 20 are nous and vous
forms that equal the imparfait. About 16 need a form that is the subjonctif's alone (sois,
aille, fasse, puisse, sache, vienne, finisse). A learner who knows only the présent gets the 35
right, so the sentence ties nothing to its trigger. The drafting brief
(`plans/gap_sentences.md` § Which cells) did not ask for a person or verb that tells the two
apart. `dire.passéSimple.1` ("Le roi {dit} : …") is the same in kind.

**Fix.** See [D11](#d11). Either way, `scripts/gap_sentences.py check` should warn when a
subjonctif blank equals the indicatif of its person.

**Fixed on `main` 2026-11-29, Phase 9.** The 35 are redrafted: 31 first-group verbs moved to nous or
vous, rendre to je and mourir to tu, and concerner and fonctionner, whose subject is naturally a
thing, changed tense (a conditionnel passé and a conditionnel présent). `dire.passéSimple.1` asks
"dirent". The script and `GapSentenceTests.noSubjonctifOrPasséSimpleIsAlsoThePrésent` both catch a
new one. The 20 that equal the imparfait stay, as D11 (d) left them.

<a id="f17"></a>
### F17. At Advanced, the tenses whose only new part is the auxiliary are more than a quarter of a round (Read, Medium)

`QuizTenseSlot.weight` (`QuizLevel.swift:123-132`) gives each compound tense but the passé
composé a weight of 1, "because only its auxiliary is new". T2.6 asked for exactly that
thinning. But French has eight such tenses at Advanced (plus-que-parfait, conditionnel passé,
futur antérieur, subjonctif passé, subjonctif plus-que-parfait, passé antérieur, passé
surcomposé, impératif passé), so as a class they weigh 8 of Advanced's 30: more than the présent
(3) and the imparfait (2) together. With the passé composé, 11 of 30 questions are an auxiliary
and a participle. Konjugieren's weights were set for a language with fewer of these, and Phase
5's note says they were taken over as they stood. Intermediate is unaffected (2 of 20).

**Fix.** See [D12](#d12).

**Fixed on `main` 2026-11-28, Phase 6:** `QuizTenseSlot.weights(of:)`; see [D12](#d12) for the
weights and what 600 rounds then ask.

<a id="f18"></a>
### F18. At Beginner, three verbs take about two fifths of the regular présent questions (Reviewer, Low)

The présent's pools are `[.regularEr, .regularEr, .regularIr, .regularIr, .regularRe, .bigThree,
.indicatifPrésentStemChanger]`. A reviewer's script over `verbs.xml` found that Beginner's band,
the 100 most frequent verbs, holds three second-group verbs the quiz can ask: agir, choisir, and
définir (sortir's "obtain" entry is excluded). Two of the pools open to a regular question are
theirs, so définir comes up about as often as a core verb.
`QuizDrawTests.noVerbOutsideTheCoreDominatesALevel` exempts Beginner, so nothing bounds it. The
share is the reviewer's arithmetic, not a run.

**Fix.** Weight a pool by what the band holds: one `regularIr` entry while the band has fewer
than, say, ten such verbs. Measure the share first, over seeds, and say in **How it differed**
what it was.

**Fixed on `main` 2026-11-28, Phase 6:** a pool listed twice counts once while the band holds fewer
than ten of its verbs (`QuizVerbPool.repeatedPoolMinimum`). Over 600 seeded Beginner draws, agir,
choisir, and définir were 41% of the regular présent questions before and 25% after; définir fell
from 5.5% of all questions to 3.7%, more than the other two because it is also Beginner's regular
derivative. Elementary's band holds eleven -ir verbs, so its pools are unchanged.

<a id="f19"></a>
### F19. A defective irregular verb's surviving cells are recorded under an item no session can ask (Run, Low)

`PracticeItem.exercised(by:of:)` maps any cell of an irregular verb to its stem's item without
checking that the stem's il form exists, and `PracticeItem.isAskable`
(`QuizRecordSession.swift:55-65`) requires `verb.hasCell(stem.keyTense)`. The probe: issir, which
is inside Elementary's band and in the irregular-participle pool, has only its participe passé,
issu. An answer to it is recorded as `key:issir:passe_compose`, which is not askable, since "il
est issu" is a cell the defect group removes. A miss there never reaches My Mistakes' count, and
the due item is never asked, though it still sets "The next review is in 3 days". A reviewer's
script found 13 such entries, among them choir, frire, parfaire, forclore, occire, stupéfaire,
éclore, and paître.

**Fix.** Let a key conjugation's question ask the first cell of the stem that the verb has when
the il form is missing, in `PracticeItem.tense` and `isAskable` alike. Add a sweep test: for
every verb and every cell a level can ask of it, the item `exercised(by:of:)` returns is askable
and its question maps back to it.

**Fixed on `main` 2026-11-28, Phase 4:** `Stem.askedCell(of:)`, which `PracticeItem.tense`,
`isAskable`, and the Speed Round's cells read. The sweep is
`PracticeItemTests.everyAskableCellMapsToAnItemThatAsksBack`. On the old code it found the 13
verbs the reviewer did, among them éclore, enclore, and paître, whose passé simple item had a
subjonctif imparfait but no il vint.

<a id="f20"></a>
### F20. A pronominal verb's passé surcomposé is asked, and the conjugator's form for it is wrong (Run, Low)

Phase 12's note records that at Advanced the quiz asked se biler's passé surcomposé with a wrong
form, and that this was "not fixed, since it predates this phase. … Josh should decide whether
the quiz stops asking it or the Conjugator learns a form." No later phase took it up, and no
decision is recorded. The probe: for se biler, se souvenir, and s'absenter,
`hasCell(.passéSurcomposé(.thirdPlural))` is true, the frame is `elles s' ______`, and the
answer expected is "ont été bilées", "ont été souvenues", "ont été absentées". "Elles s'ont été
bilées" is not French. A pronominal verb takes être, and its rare passé surcomposé is built on
"s'est eu".

**Fix.** See [D23](#d23).

**Fixed on `main` 2026-11-28, Phase 6:** `Verb.canBeQuizzed(_:)` refuses a pronominal verb's passé
surcomposé, and every draw asks it in place of `hasCell`. The Mastery page lost se ficher's six
passé surcomposé patterns, the only ones carried by pronominal verbs alone, so Advanced shows 895
patterns, not 901.

<a id="f21"></a>
### F21. A few sentences are unidiomatic (Reviewer, Low)

From a reviewer's read of 140 random sentences, all 71 subjonctif sentences, and all 56
compound, participle, and passé simple sentences:

- `exercer.imparfait.1`, "Chaque matin, nous {exercions} nos doigts au piano." One says "nous
  nous exercions au piano".
- `situer.futurSimple.1`, "Demain, nous {situerons} cette histoire dans son époque." Odd as a
  plan for tomorrow.
- `vouloir.passéComposé.1`, "Elle {a voulu} acheter la robe rouge." with "She wanted to buy the
  red dress." The passé composé of vouloir reads as "she tried to". The English is the
  imparfait's sense.
- `sembler.conditionnelPrésent.1`, "Vu d’avion, le village {semblerait} minuscule." A conditionnel
  with no hypothesis.
- `diffuser.futurSimple.1`, "Vous {diffuserez} l’émission demain à vingt heures." An odd subject.
- Choice items `aller.imparfait.1` and `partir.passéComposé.1` have an "other" sentence that is
  acceptable French in some readings.

**Fix.** Redraft the five sentences, and give `aller.imparfait.1` a bounding cue such as "quand
j’étais petit". Josh reviews the redrafts, as he reviewed the originals.

**Fixed on `main` 2026-11-29, Phase 9**, in [`sentence_redrafts.md`](sentence_redrafts.md): the five
redrafted, `aller.imparfait.1` given "Quand nous étions petits", and `partir.passéComposé.1` given
"et elles rentrent demain", which the finding did not ask for, so that "partaient" cannot set a
scene. Josh approved them on 2026-11-29.

## What the Learner Is Taught

These are the places where a built feature undercuts the aim its suggestion stated in
[`../Konjugieren/docs/pedagogy_research.md`](../../Konjugieren/docs/pedagogy_research.md).

<a id="l1"></a>
### L1. A right re-ask takes the miss out of My Mistakes (Run, High)

`PracticeRecord.recordAnswer` (`Shared/PracticeRecord.swift:143-149`) sets
`entry.lastAnswerWasRight = isCorrect` on every answer, and `missedItems()` (`:192-204`) keeps
only entries where it is false. `Quiz.finish` (`Quiz.swift:1010-1030`) inserts a re-ask of every
missed question `reaskGap` questions later, and `Quiz.process` records the re-ask's answer like
any other (`:906`, with no look at `question.isReask`). Phase 11's note says so: "a re-ask is
another answer".

The probe missed the first question of a Beginner quiz (voir's présent). `missedItems()` held
`key:voir:present`. It answered the rest right, the re-ask among them, and `missedItems()` was
empty, with the item in box 0. So a learner who finishes her rounds finds My Mistakes almost
always empty: only a miss whose re-ask is also missed, a quit before the re-ask, or a challenge
question stays. T3.2's aim was a later session on the learner's errors. Recall three questions
after the correction showed the answer is the evidence that aim least needs.
`QuizTests`' "a mistake leaving once answered right" involves no re-ask.

**Fix.** Tell `recordAnswer` what kind of answer it is. See [D1](#d1).

**Fixed on `main` 2026-11-28, Phase 4:** `PracticeRecord.Answer` (from `Quiz.practiceAnswer`).
A right re-ask moves nothing, and a repaired slip leaves a miss on the list.

<a id="l2"></a>
### L2. A diagnosed error, once repaired, counts as right in the record (Run, High)

`Quiz.process` (`Quiz.swift:850-919`) gives one more attempt to a slip or to any diagnosed
error, and records only the final answer:

```swift
Current.practice.recordAnswer(verb: verb, tense: tense, isCorrect: conjugationResult != .noMatch, at: now())
```

`.secondAttemptMatch` is not `.noMatch`, so the repair counts as right. The comment above gives
Phase 11's reason, "A slip's right second attempt counts as right". Phase 4 had called a
diagnosable answer "a real error, which Phase 14 will name", and Phase 14 then sent every
diagnosis through the slip's second attempt.

The probe typed "ai allé" for aller's passé composé, was told "Aller takes être, not avoir, in
its compound tenses. Try once more.", and typed "suis allée". `key:aller:passe_compose` went to
box 1 with `lastAnswerWasRight == true`, and nothing reached My Mistakes. With the item due in
box 1, the same exchange would have made it mastered. The line states the answer. Every class of
diagnosis takes the same path: the wrong tense named, the regular form, the cedilla, the
agreement.

**Fix.** Record a repaired diagnosis as something other than right. See [D2](#d2). Correct the
comment either way.

**Fixed on `main` 2026-11-28, Phase 4:** `.repairedDiagnosis` starts the item over and enters
My Mistakes, and the half points stay. The comment's rationale moved to `recordAnswer`.

<a id="l3"></a>
### L3. Revealing the review card twice masters a verb never typed (Run, Medium)

`ReviewCardModel.reveal()` (`ReviewCardModel.swift:77-86`) calls `practice.recordReview`, which
moves every due shown item up a box (`PracticeRecord.recordReview`,
`Shared/PracticeRecord.swift:167-169`), and then reports achievements. A reveal has no way to say
"I did not know it", so every reveal is a pass. `MasteryState.masteredBox` is 2
(`Mastery.swift:18`).

The probe looked venir up, revealed its card two days later and again four days after that, and
read the boxes of its three shown key conjugations: 2, 2, and 2. Venir is then "Mastered" on the
Mastery page, counts toward the irregular-verb achievements (`Achievement.progress(in:)`), and
is drawn by the Speed Round as "material already accurate", with no form typed. Five such verbs
open the Speed Round. `docs/feature_architecture.md` § Speed Round says "Nothing is mastered
sooner than three days after its first right answer", which is true only if a reveal is an
answer.

**Fix.** See [D3](#d3).

**Fixed on `main` 2026-11-28, Phase 5:** `ReviewSchedule.revealed` raises a due item to the
second box at most and reschedules one already there or higher at its own box. A reveal reports no
achievement. `ReviewCardModelTests.aLookupAndTwoRevealsMasterNothing` pins venir in box 1.

<a id="l4"></a>
### L4. Opening a verb's page erases what the quiz recorded about it (Run, Medium)

`PracticeStore.recordLookup` (`PracticeStore.swift:64-71`) reschedules for every source but one:

```swift
record.recordLookup(items, at: date, reschedules: source != .reviewCard, calendar: calendar)
```

and `recordLookup` puts each key conjugation back in the first box. The probe took venir's
présent to box 4 by answers, then recorded a lookup with the source `quizCorrection`: box 0.
That source is the link the held correction itself offers (`QuizCorrectionView.swift:96-101`),
so a learner who misses "il viendra" and taps through to venir's page loses the mastery of
vient and est venu too. The Verb of the Day widget, Spotlight, an article's link, Related Verbs,
and a model's page do the same, and none of them says "I forgot this". `MasteryView` avoids
linking its verbs for this very reason. Josh set the rule, and kept it for the widget on
2026-11-25, before anything read the box as mastery.

**Fix.** See [D4](#d4).

**Fixed on `main` 2026-11-28, Phase 5:** only an open from search or Look Up a Verb restarts a
verb's key conjugations; every other open enters what is new. The choice is a `VerbOpening` made
where the page is opened ([P6](#p6)). The Mastery page's verbs link to their pages.

<a id="l5"></a>
### L5. "Mastered" is not what the page says it is (Read, Medium)

`MasteryState.init` (`Mastery.swift:18-26`) is `entry.schedule.box >= Self.masteredBox`. The
Mastery page's introduction (`Mastery.intro`) says "A form is mastered once its next review is a
week or more away", in French "dès que sa prochaine révision est à une semaine ou plus", and
`SpeedRound.locked` and `docs/feature_architecture.md` § Speed Round say the same. An item
promoted to the third box on the 1st is due on the 8th. On the 7th its next review is tomorrow,
and it still shows as mastered. If the learner stops practicing, it shows as mastered in March.
A dismissed card sets a third-box item due tomorrow and leaves it mastered. So the stated rule
is false most of the time, and mastery fades only on a wrong answer or a lookup ([L4](#l4)),
which the text does not mention.

**Fix.** See [D5](#d5). Keep `SpeedRound.masteredItems` and `Achievement` on whatever rule
results.

**Fixed on `main` 2026-11-28, Phase 5:** the rule stays the third box ([D5](#d5) (a)), and
`Mastery.intro`, `SpeedRound.locked`, and the docs now say so. `MasteryState` is the one test,
and `SpeedRound.masteredItems` calls it. The four pattern achievements' App Store Connect
descriptions still give the old wording; `docs/release.md` holds their replacements.

<a id="l6"></a>
### L6. A choice question shows the English of the right sentence before the choice (Run, Medium)

`ChoiceQuestionView.body` (`ChoiceQuestionView.swift:35-39`) draws `choice.question.english`
unconditionally, between the two sentences and the reason, and it is the translation of the
right sentence only. English marks several of the contrasts the items teach. A reviewer read all
66 items: about 27 have an English line that names the answer's tense, such as "I **was
working** when the phone rang" (imparfait against passé composé), "My father **used to take**
the bus", "If I **had** more time, I **would** travel", "I**'d like**", and "we**'ll** go". 23 of
them are among Elementary's 33, the level where the choice is asked most. An English-speaking
learner can answer by mapping English grammar onto the French. Konjugieren shows the English
too, and Josh ruled there on 2026-11-27 that it comes after the choice. German's contrasts are
less often written into English than French's are.

**Fix.** Show the English once `chosenIndex != nil`, beside the reason. See [D11](#d11).

**Fixed on `main` 2026-11-28, Phase 8:** the English follows the reason once a sentence is chosen
(`ChoiceQuestionView.english(of:chosenIndex:)`), and VoiceOver reaches it after the reason.

<a id="l7"></a>
### L7. A quit challenge can be taken again with its answers seen (Read, Medium)

`Quiz.quit()` (`Quiz.swift:297-310`) records nothing about a challenge. `recordChallenge` is
called only from `completeRound()` (`:1115-1118`). `QuizView.challengeRow`
(`QuizView.swift:870-895`) offers Start whenever `challengeResult(for: key)` is nil, and
`DailyChallenge.questions(for:)` returns the same five from its cache. A wrong answer is held
with its correction, which shows the right form. So: start today's challenge, read the first
answer in the correction, quit, start again, and repeat to 50 / 50, then share it. Killing the
app keeps nothing either. `docs/feature_architecture.md` says "A quit challenge keeps nothing
and can be started again" without saying what that allows. The shared result is meant to be "the
same short set for everyone that day", taken once.

**Fix.** See [D14](#d14).

**Fixed on `main` 2026-11-28, Phase 8:** each answer keeps the result so far with the rest counted
wrong (`Quiz.keepChallengeProgress`), so a quit, a crash, or the app's end leaves the challenge
taken, and leaving the app quits it (`Quiz.appDidEnterBackground`). One quit before its first
answer is not taken.

<a id="l8"></a>
### L8. Smaller holes in the daily challenge (Read for the first; Reviewer for the rest, Low)

- **A link opens any date.** `DailyChallenge.Key.init?(day:level:)`
  (`DailyChallenge.swift:40-46`) checks only that the day is a real date, so
  `conjuguer://quiz/challenge?date=<tomorrow>&level=elementary` starts tomorrow's challenge
  today, and with [L7](#l7) it can be rehearsed. Finished, it is stored under the future key and
  shows as done when the day comes.
- **Old results fall out.** `DailyChallengeResult.keptCount` is 12, the newest kept. A learner
  who plays all four levels fills it in three days, and a challenge older than that can be taken
  again from its link.
- **The widget shows the first answer.** The quiz widget asks the challenge's first question as
  a four-way choice with the right form among the options, shows the answer after a miss
  (`QuizWidgetView.swift:66`), and opens the challenge on a tap. Josh approved the widget asking
  the challenge's first question. That it then shows the answer was not stated to him.
- **A link to a challenge already taken shows nothing.** `QuizView.startRequestedChallenge`
  (`QuizView.swift:1168-1171`) returns when a result is kept, so the link lands on the hub with
  today's row at the learner's level, and nothing says the linked challenge was taken or what
  its result was.

**Fix.** See [D16](#d16). For the last, show the kept result.

**Fixed on `main` 2026-11-28, Phase 8:** a link opens only yesterday's, today's, or tomorrow's
challenge and says so of any other; results are kept for a week; the widget asks another cell of
the challenge's first verb, with none of the challenge's answers among its options; and a link to
a taken challenge shows its result in an alert with Share Result. A date that is not a date now
changes nothing, where it used to fall back to today's.

<a id="l9"></a>
### L9. A ranked round holds a coin flip and the learner's own due items (Read, Low)

From Elementary up, one question of each default round is a choice of two sentences
(`QuizScope.mixesChoiceQuestions`), scored 10 like a typed answer (`Quiz.submitChoice`), and up
to three are the learner's own due items (`mixesDueItems`). Both are in the first round's ten,
which is what `firstRoundScore` posts to the level's leaderboard. So one tenth of a ranked score
is a guess, and no two learners' ranked rounds ask the same mix, though the doc comment on
`mixesChoiceQuestions` says the choice is asked "so that every ranked round of a level asks the
same mix". Josh ruled on both for Konjugieren on 2026-11-27.

**Fix.** See [D13](#d13).

**Fixed on `main` 2026-11-28, Phase 6:** the first round holds no due items ([D13](#d13)), and the
comment on `mixesChoiceQuestions` no longer claims what due items broke.

<a id="l10"></a>
### L10. A miss on a round's last question is re-asked on the next screen (Read, Low)

`Quiz.reaskPosition(after:in:)` (`Quiz.swift:1063-1065`) is `min(index + 1 + reaskGap, count)`,
so a lone miss on question 10 returns at once, straight after the correction that showed its
answer, and a miss on question 9 has one question between. It scores 5 like any right re-ask.
T3.1's aim is retrieval a few questions later. The phase asked for a re-ask "before the
results", and `aMissReturnsThreeQuestionsOnOrAtTheRoundsEnd` pins it, so this is by design. With
[L1](#l1) fixed its only cost is the half points.

**Fix.** See [D16](#d16).

**Fixed on `main` 2026-11-29, Phase 10:** a question shown alone and missed with fewer than two of
the round's first-asked questions after it is not asked again (`Quiz.isReasked(missAt:in:)`), so a
miss on question 9 or 10 waits for the record. A Verb Essentials blank keeps its step rule.

<a id="l11"></a>
### L11. In Name the Conjugation, a guessed person alone earns the second try (Reviewer, Low)

`RecognitionQuestion.grade(_:)` (`Recognition.swift:300`) counts the person right when any cell
of any verb that writes the prompt has it, and gives one more try when any part is right. For
"suis", an answer of aller, futur simple, je earns "Check the infinitive and the tense. Try once
more." and half points on a right second try, though only the person chip was right, one of six
and probably by chance.

**Fix.** See [D16](#d16).

**Fixed on `main` 2026-11-28, Phase 7:** `RecognitionGrade.hasRightPart` is the infinitive alone
once the tense is wrong, so a person right beside a wrong tense goes to the correction. Confirmed
first: the grade test's case of aller, futur simple, je for "suis" earned the second try before.

<a id="l12"></a>
### L12. The reminder counts items its session will not ask, and one line opens on a reproach (Reviewer, Low)

`DailyReminderPlan.reminders` (`DailyReminder.swift:64`) counts every askable due item. The
session it opens asks at most ten, and only those within the level's tenses and band
(`QuizDraw.dueQuestions`). So an Elementary learner with 23 due items, 8 of them a passé simple
from an earlier spell at Advanced, is told "with 23 conjugations due for review" and is asked
ten, none of them a passé simple.

On a repair day the notification's body is the hub's line (`status.hubDetail`): "You missed
yesterday. Two sessions today keep your 3-day streak." On the hub the learner chose to look. As
a notification it is unsolicited and opens with what the learner failed to do. T6.3 asked for a
streak that can be repaired so that a lapse does not discourage.

**Fix.** Count what the session would ask. Give the notification a line of its own that opens
with the offer, such as "Two sessions today keep your 3-day streak going.", for Josh to review
in both languages.

**Phase 6 (2026-11-28) did the count's level:** the reminder counts the due items its level asks
(`QuizDraw.asks(_:at:)`). The cap at a session's ten and the repair day's line wait for Phase 10.

**Fixed on `main` 2026-11-29, Phase 10:** the count stops at the session's ten
(`QuizScope.daily().dueItemLimit`), and a repair day with no session yet reads "Two sessions today
keep your 3-day streak going." / "Deux séances aujourd’hui, et votre série de 3 jours continue."
(`L.DailyReminder.bodyRepair`). A repair day with one session done keeps the hub's "One more
session today keeps your 3-day streak.", which already opens with the offer.

<a id="l13"></a>
### L13. The Speed Round's minute counts timer ticks (Read, Low)

`Quiz.clockTicked()` (`Quiz.swift:266-280`) adds one second for each firing of a `Timer`, and
nothing in the quiz reads the scene's phase or a deadline. A suspended app fires no timers, so a
learner can leave mid-round, look a form up elsewhere, and come back to the same seconds.
Pulling down Notification Center leaves the app inactive, not suspended, and the clock runs on.
Nothing states which is intended. Josh ruled for Konjugieren on 2026-11-27 that the minute is a
minute.

**Fix.** See [D17](#d17).

**Fixed on `main` 2026-11-29, Phase 10:** every quiz's clock measures time from a start date moved
later by each stop, read at each tick, so the Speed Round's minute runs on while the app is away and
ends at the first tick back. An answer typed before that tick finds the round over. Josh chose on
2026-11-29 that the ordinary quiz clock counts time away too.

<a id="l14"></a>
### L14. A set shared over a collection asks each student's own band, so a class is not asked the same verbs (Read, Medium)

`PracticeSet.init(sharing:level:myVerbs:)` (`PracticeSet.swift:27-34`) carries the sharer's
level only while a part is left to it:

```swift
self.level = shared.tenses.isEmpty || shared.verbSet == nil ? level : nil
```

and `QuizScope.prefersBandVerbs` (`QuizScope.swift:139-148`) is true for a practice set over a
collection, so the draw takes the collection's verbs inside `band(at: level)` first, where
`level` falls back to the opener's own. A teacher shares "imparfait, verbs taking être". A
student at Beginner, the default, is asked the collection's 100 most frequent verbs first. A
student at Advanced is asked the whole collection, rare verbs included, and for a set over
parler's model that is thousands of verbs. `docs/feature_architecture.md` § Practice Sets says
the opposite: "everyone who opens a set is asked the same tenses and verbs whatever their own
level", and so does the doc comment on `PracticeSet.level`. The browse fixes' Phase 11 gave a
collection's quiz its band-first draw, and the practice set took it on without a level to go
with it.

**Fix.** See [D19](#d19).

**Fixed on `main` (2026-11-29, Phase 12).** A set over a collection, a model's included, carries the
sharer's level, so a Beginner and an Advanced opener are asked the same questions.

<a id="l15"></a>
### L15. The slip rule calls grammatical errors typing slips (Run, High)

`AnswerSlip.isSlip` (`AnswerSlip.swift:19-46`) calls an answer a slip when it is one edit from
an accepted spelling, or differs only in accents, and is not another cell of the verb. A
diagnosis is tried first (`Quiz.swift:869-875`), so a slip is whatever no diagnosis names.
Its own doc comment says a slip is "a typing slip or a dropped accent, not a grammatical error".
The probe typed thirteen wrong answers and printed what each got:

| Typed | For | What the learner is told |
|---|---|---|
| a prit | il a pris | Almost! |
| a mit | il a mis | Almost! |
| prenent | ils prennent | Almost! |
| veus, peus | je veux, je peux | Almost! |
| ai finit | j'ai fini | Almost! |
| ai dis | j'ai dit | Almost! |
| fûmes | nous fîmes (faire) | Almost! |
| connait | tu connais | Almost! |
| connaît | tu connais | "That is the conjugation for elle." |
| prendent | ils prennent | "That is the regular form, as rendre has it. Prendre is irregular here." |

Three kinds of error pass as typing.

- **The irregular letters themselves.** The conjugator writes pris as prIS, prennent as
  prenNent, and veux as vEUX. An error inside those capitals is the error the question exists to
  catch.
- **A participle's ending.** "j'ai finit" and "j'ai dis" are among the commonest written errors
  in French, and finir is regular, so no capital marks the letter.
- **A person error typed in a 1990 spelling.** `Verb.conjugations(matching:)` compares with the
  conjugator's own cells and does not know the spellings grading accepts. So "connaît" for tu
  connais is named as il's form, and the same error typed "connait", which Phase 1 invites, is a
  slip. Plait and parait are the same.

A slip's right second attempt then counts as right in the record ([L2](#l2)), so "a prit" and
then "a pris" raises prendre's passé composé. This is Konjugieren's L4 ("sung" for sang) in its
French form.

**Fix.** An edit that falls inside the letters the conjugator marks irregular for the asked cell
is not a slip, and the cell check takes the spellings grading takes: both are this plan's
defaults, as they were Konjugieren's. The participle's ending needs a line of its own, such as
"The participe passé of finir is fini. -it is the passé simple.", for Josh to review in both
languages.

**Fixed on `main` (2026-11-28, Phase 2).** The capital rule and the graded cell check, as
suggested. The participle got a diagnosis of its own (`participleAsPasséSimple`), and the passé
simple's vowel a rule of its own, since fîmes has no capital to protect. See Phase 2's **How it
differed**.

<a id="l16"></a>
### L16. The mix is guaranteed for the questions drawn, not for the round (Read, Low)

`Quiz.mixedQuestions` draws `scope.questionCount - due.count - 1` questions when the round has
due items and a choice (`Quiz.swift:481`), and `QuizDraw.questions` makes half of what it draws
irregular, rounded up. Rounding up was chosen so that a draw of nine beside a choice still has
five. With three due items the draw is six, three of them irregular, so a round can hold three
irregular typed questions of nine if the due items are regular patterns. The due items also
stand outside the role counts, so a due rare derivative adds to the "one to three" that
`docs/feature_architecture.md` says no other question asks.

**Fix.** See [D13](#d13), which settles whether a default quiz's first round holds due items at
all. If any round keeps them, draw the full count and let due items take slots of matching role
and regularity.

**Fixed on `main` 2026-11-28, Phase 6:** `QuizDraw.placing` draws Ten More's round whole and puts each
due item in the place of a drawn question of the same `QuizDraw.Standing` (core, frequent or rare
derivative, or other, and irregular or not), of its own tense where it can. A due item with no such
place waits. The daily session still asks its due items first, up to ten, since it is a review.

<a id="l17"></a>
### L17. Dismissing the review card hides its items from today's Review (Read, Low)

`ReviewCardModel.dismiss()` (`ReviewCardModel.swift:90-98`) snoozes an unrevealed card's items,
and `ReviewSchedule.snoozed` sets them due tomorrow. They leave today's due items, and with them
today's Review, today's daily session, and the hub's count. A learner who waves the card away
and then opens Review is not asked prendre, which was due. Dismissing a card says "not now, not
here". It does not say "not today".

**Fix.** See [D3](#d3).

**Fixed on `main` 2026-11-28, Phase 5:** a dismissal before the reveal changes no item and hides
every card for the rest of that day, kept as a date beside the record
(`PracticeStore.dismissCard(at:)`). `PracticeRecord.snooze` and `ReviewSchedule.snoozed` are gone.

<a id="l18"></a>
### L18. The correction marks a spelling that grading accepts (Run, Low)

`AnswerDifference.nearest` (`AnswerDifference.swift:93-107`) aligns the answer with the
conjugator's own spellings and never with the `StandardVariants` that grading accepts. The probe
asked for the difference between "connaitrons" and elles connaîtront: it marks the i as well as
the s, and names î among the letters that differ. The learner is told that a spelling the quiz
accepts was part of the error. Passer's "ai" is marked the same way in "j'ai passées".

**Fix.** Align with the nearest accepted spelling, `StandardVariants` included.

**Fixed on `main` (2026-11-28, Phase 2)** as suggested: `AnswerDifference.nearest` takes the verb
and aligns with `AnswerSpelling.acceptedSpellings`.

<a id="l19"></a>
### L19. Small points in the sentences (Reviewer's script, Low)

- **English that spells the blank.** Four sentences have the answer in their English, as a
  cognate: `assurer.indicatifPrésent.1` ("I assure you…"), `imaginer.indicatifPrésent.1`,
  `inviter.subjonctifPrésent.1`, and `citer.subjonctifPrésent.1`.
- **The distribution.** 330 of the 750 ask a third person, and 335 ask the passé composé or the
  présent. Recorded so that a next batch leans the other way.

**Fix.** Redraft the four with [F16](#f16)'s and [F21](#f21)'s.

**Fixed on `main` 2026-11-29, Phase 9.** inviter's and citer's went with F16's redrafts; assurer's
and imaginer's keep their French and say "I promise you" and "I suppose". The script's `check` now
reports an English that holds the blank. The distribution is unchanged in kind: the redrafts are
mostly nous and vous.

## Correctness

<a id="c1"></a>
### C1. The hub's rows for today are not recomputed when the day turns (Suspected, Medium)

`QuizView.challengeRow` (`QuizView.swift:870-895`) computes
`DailyChallenge.Key(date: .now, level: level)` and its result while the body runs, and its
button's closure captures both. `dailySessionRow` (`:854`) reads `streakStatus()` at `.now`,
`recordSessions` reads Review's askable count at `.now`, and `LastQuizResultRow.relativeDay`
does the same. Nothing invalidates the hub when the day changes: `rg` finds no
`significantTimeChange`, no `NSCalendarDayChanged`, and no `TimelineView` outside `GameView`, and
the scene-phase handlers in `ConjuguerApp` and `SceneRoot` change nothing the hub observes.

So a learner who finishes the session and the challenge in the evening and leaves the app on the
Quiz tab can find, next morning, "Done for today", yesterday's "Done today: 35 / 50", and a
challenge row whose tap shares yesterday's result instead of starting today's. If yesterday's
was not taken, the tap starts yesterday's challenge. Review can stay disabled though items came
due overnight. Any change to the record or the settings redraws the hub and repairs it. Two
reviewers reached this independently by reading. Neither saw it happen, since the simulator
takes its clock from the host. To confirm: finish both on the simulator at 23:57 host time,
press Home, reopen at 00:01, and read `quiz_daily_button` and `quiz_challenge_share_button`
with `describe_ui` before touching anything.

**Fix.** A day token on the hub, a `@State` refreshed when the scene becomes active and on
`NSCalendarDayChanged`, which every row that reads `.now` takes. Compute the challenge's key
inside the button's action.

**Fixed on `main` 2026-11-29, Phase 11, as suggested.** `QuizHubView` keeps the hub's date in
`@State` and moves it on appearing, on the scene becoming active, and on `NSCalendarDayChanged`;
every row of `QuizHub` reads that date, and the challenge row's tap asks a hub built at that
moment. `QuizHubRowTests` pins the rows across a change of day. Not seen across a real midnight:
`docs/release.md` item 14.

<a id="c2"></a>
### C2. A link that arrives during a sheet's quiz ends it without a word, and without `quizQuit` (Read, Medium)

`QuizSheet`'s doc comment (`QuizView.swift:1488-1491`) says "the sheet closes only through Quit,
so every quiz started here ends with `quizQuit` or `quizCompletion`".
`interactiveDismissDisabled` stops a swipe and nothing else. `SceneRouter.show(_:)`
(`SceneRouter.swift:146-173`) opens with `clearDeeplinkTargets()`, which sets
`routedSheet = nil` whatever is on it, and neither `QuizSheet` nor `Quiz` has an `onDisappear`
or a `deinit`.

A student on question 6 of a teacher's set taps the daily reminder, the Quick Quiz control, a
widget, or a second set's link. The set's page and its quiz vanish with no confirmation. The
router guards the Quiz tab's quiz against `quiz/start` and does not guard a sheet's. The quiz
that was closed sends no `quizQuit` and reports no achievements, its `QuizAbandonment` entry
stays, so the next launch sends `quizAbandon` for a quiz the learner never left the app during,
and its one-second `Timer` keeps firing into a `weak self` for the life of the process. A
collection's quiz and Test Me, opened from a routed sheet, go the same way. The routing is the
browse fixes' (Phases 1 to 3), and the doc comment was true before it.

**Fix.** `QuizSheet` quits its quiz when it disappears while a question waits, so the signal is
sent, the entry cleared, and the timer stopped. What a link should do while a sheet's quiz is
under way is [D21](#d21).

**Fixed on `main` (2026-11-29, Phase 12).** A link waits while a sheet's quiz is under way, a
question waiting or its results showing, and opens when the sheet goes. A sheet that goes some
other way while a question waits quits its quiz without the trombone (`SceneRouter.sheetQuizDidDisappear(_:)`).
Command-F does nothing during a sheet's quiz. `QuizSheet`'s doc comment is true again.

<a id="c3"></a>
### C3. A practice set's link that arrives under another presentation may never show (Suspected, Medium)

`routedSheet` is presented from the `TabView` (`MainTabView.swift:40`). On a first launch the
onboarding is a `fullScreenCover` over `MainTabView` (`SceneRoot.swift:24-37`), and
`SceneRouter.drainPendingDeeplink()` runs right after the verbs load, which is while the cover
is first shown. This is the school channel's first contact: a student installs the app after
scanning the teacher's code, scans again, and the app launches into onboarding with the set
requested beneath it. SwiftUI either drops a sheet asked for while another is presented or
queues it. Phase 10 tried a cold launch on the iPad and not a first launch. The same question
holds for a set scanned while a quiz's results sheet is up. Not run, because erasing the app's
data on Conjuguer's simulator would also erase the practice record the phases' checks built
there. To confirm on a scratch simulator: delete the app, install it, and launch with
`xcrun simctl openurl <udid> 'conjuguer://quiz/set?tenses=imparfait'`, close onboarding, and
look for `practice_set_summary`.

**Fix.** While onboarding shows, keep the link pending and drain it from the cover's
`onDismiss`. For the results sheet, either present the routed sheet from the top of the
presentation stack or close the results first.

**Fixed on `main` (2026-11-29, Phase 12), with what trying it showed.** On iOS 26.3 the suspicion
did not hold in its stated form. On a scratch simulator, the old build presented the set over the
onboarding, and the onboarding came back beneath it after Done. The fix keeps the link pending
under the onboarding and drains it from the cover's `onDismiss`, so the set opens over the tabs
once the onboarding closes, which the new build did on the same scratch simulator. The results
sheet was a real loss: a set's link over the Quiz tab's results showed the set and closed the
results, Ten More with them. A link that opens a page now waits until the results close.

<a id="c4"></a>
### C4. An empty Return is graded as a wrong answer (Run, Low)

`QuizView.submit()` (`QuizView.swift:564-585`) passes the field to `quiz.process` without
looking at it, and `Quiz.process` does not either. On a hardware keyboard Return continues past
a held correction and refocuses the field, so a second Return, a double press or a key's repeat,
submits "" to the next question. The probe: `process(proposedAnswer: "")` holds a correction and
records a miss, which is then re-asked and, until [L1](#l1) is fixed, listed in My Mistakes.

**Fix.** `submit()` ignores a Return whose normalized input is empty and keeps the focus, as the
recognition path does for an incomplete answer.

**Fixed on `main` (2026-11-28, Phase 2).** `Quiz.process` ignores an answer that normalizes to
nothing, and `QuizView.submit()` keeps the focus.

<a id="c5"></a>
### C5. The streak's day keys and the reminder's dates are written in the device's calendar (Run by a reviewer's script, Low)

`PracticeStore` uses `Calendar.autoupdatingCurrent`, `DailyStreak.dayKey` writes year, month,
and day in whatever calendar that is, and `dayNumber(key:)` reads them back with
`calendar.date(from: DateComponents(year:month:day:))`, which drops `isLeapMonth`.
`WidgetDateHelper` forces a Gregorian calendar for exactly this reason, and says so in its
header. A reviewer's script round-tripped 1,500 days from 2026-01-01 in each calendar: the
Chinese calendar gave 29 bad days, all in its leap month of 2028, each keyed a month early, so
the streak reads as none for that month. The Hebrew, Japanese, Buddhist, Islamic, and Persian
calendars round-trip. `ReminderSchedulerReal.schedule` builds its trigger's components the same
way (`Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], …)`), so those
reminders probably match a date already past (Suspected).

**Fix.** Build the streak's keys and the trigger's components with a Gregorian calendar in the
current time zone, as `WidgetDateHelper.calendar` does, and keep the learner's calendar for
display.

**Fixed on `main` 2026-11-29, Phase 10:** confirmed by a test first, which found the streak broken
on each day of 2028's leap month (1 July 2028 is in it). `DailyStreak` writes and reads its keys
through `WidgetDateHelper` in the Gregorian calendar of the given calendar's time zone, and
`ReminderSchedulerReal.triggerComponents(for:timeZone:)` builds Gregorian components that name their
calendar. The reminder plan now takes the practice store's calendar, so its days and the streak's
agree.

<a id="c6"></a>
### C6. A daily session that ends after midnight counts for the day it ends (Read, Low)

`Quiz.completeRound()` calls `Current.practice.recordDailySession(at: now())`
(`Quiz.swift:1108-1109`), the moment of the last answer, though it holds `sessionStartDate`. A
learner with a ten-day streak who starts at 23:56 and finishes at 00:02 has no session on the
day she practiced, and the hub next day says two sessions are needed to keep the streak. On a
repair day the same timing puts the second session on the day after, and the repair fails.

**Fix.** Record the session on the day it began. That is this plan's default, as it was
Konjugieren's.

**Fixed on `main` 2026-11-29, Phase 10:** `Quiz.completeRound()` records the session at
`sessionStartDate`, and the results show the streak as of that day.

<a id="c7"></a>
### C7. Each reschedule of the reminders runs as its own unordered task (Suspected, Low)

`ReminderSchedulerReal.schedule(_:)` (`ReminderSchedulerReal.swift:47`) starts an unstructured
`Task` that awaits the pending requests, removes them, and then awaits an `add` for each new
one. Two such tasks interleave at every `await`. They are started close together when a daily
session finishes and the app then goes to the background, and when Settings turns the reminder
on and its time is then changed. One ordering leaves today's reminder scheduled on a day already
done. The reschedule on going to the background also removes every pending reminder before
adding fourteen, with no background task, so a suspension in between leaves none until the next
activation. A unit test cannot reach `UNUserNotificationCenter`.

**Fix.** Serialize the work, for example by awaiting the previous task or with an actor, replace
by identifier and not by removing everything first, and wrap the background call in
`beginBackgroundTask`.

**Fixed on `main` 2026-11-29, Phase 10:** as suggested. Each reschedule waits for the one before
(`SerialTasks`, a new file), adds the new requests first and then removes only the pending reminders
they do not replace (`staleIdentifiers(pending:kept:)`), and holds a background task until done. The
interleaving stays Suspected: what a test can reach, the order and the removal, is tested, and the
background task waits for a device (`docs/release.md` item 13).

<a id="c8"></a>
### C8. A record that fails to decode is replaced by an empty one at the next answer (Read, Low)

`PracticeStore.init` (`PracticeStore.swift:44`) reads
`getterSetter.get(…).flatMap(PracticeRecord.init(json:)) ?? PracticeRecord()`, and the next
`save()` overwrites `practiceRecord`. `PracticeRecord.Entry` carries a comment that a later
field must be optional. `ReviewSchedule` and `DailyStreak` carry none. A build that adds a
non-optional field to either, or one malformed entry, makes the learner's whole history vanish
at the first answer, with nothing said and nothing kept ([T9](#t9) is the missing test).

**Fix.** On a failure to decode, copy the raw string to a second key before anything saves, and
put the "must be optional" note on `ReviewSchedule` and `DailyStreak`.

**Fixed on `main` (2026-11-29, Phase 16).** `PracticeStore.init` copies a record it cannot decode,
as written, to `practiceRecordUnreadable` before anything saves. A copy already there stays, since
it holds the older history, and Reset Practice removes it. `ReviewSchedule` and `DailyStreak` carry
the note. A streak that fails to decode is still replaced without a copy.

<a id="c9"></a>
### C9. What a shared set does at its edges (Reviewer; the sizes Run by script, Low)

- **A received list has no cap.** `PracticeSet.init?(linked:level:)` keeps every verb a link
  names. Only `init(sharing:)` caps, and only My Verbs. A link with 200 verbs is accepted, Keep
  stores it, and Share then builds a link past what a QR code holds (2,331 bytes at version 40,
  level M). `QRCode.image` returns nil, and `PracticeSetQRView` (`PracticeSetView.swift:191`)
  shows a title and a caption with no code and no reason.
- **The cap's arithmetic is wrong in three places.** The comment on `maximumListCount`
  (`PracticeSet.swift:36-37`) and `docs/feature_architecture.md` § Practice Sets say an é takes
  nine bytes percent-encoded. It takes six (`%C3%A9`). The comment in `QRCode.swift:13-15` says a
  hundred-verb list "still fits well inside its capacity". The script found the worst hundred
  with every tense take 2,635 bytes, which does not fit, and the worst fifty take 1,565, about a
  version-33 code, which is dense for a projector. So fifty does not keep a code "coarse enough
  to scan from the back of a classroom" either.
- **Unknown verbs are dropped in silence.** A link whose verbs or model this version lacks loses
  that part and keeps its tenses, so it opens as a valid-looking set ("Verbs: Set by Your
  Level") over the opener's band. Only a link that loses everything gets "Practice Set Not
  Found", whose text ("may need a newer version") fits exactly this case.
- **Sharing My Verbs sends the first 50, recent lookups among them.**
  `LearnerVerbs.myVerbs` is the starred verbs and then up to twenty recent ones not starred
  (`Shared/LearnerVerbs.swift:92-95`). A teacher who stars twelve verbs for the week and looked
  up mourir for herself shares thirteen, and the menu says only "My Verbs". Past fifty, the
  oldest stars are dropped, and nothing tells the sharer.

**Fix.** Cap any list on the way in. Say in the QR view when a list is longer than its code
carries. Mark a set that lost verbs and say so above Start. See [D20](#d20) for the cap and for
what a shared My Verbs carries.

**Fixed on `main` (2026-11-29, Phase 12).** A received list keeps its first 100 known verbs. A link
carries 100 and a QR code 30, and the QR view says when it carries fewer than the list holds. A set
that lost some of a list, the whole list, or its model says so above Start
(`PracticeSet.leftOut`). My Verbs shares the starred verbs alone, and Share does not show when
nothing is starred. The arithmetic: an é takes six bytes. The thirty longest infinitives with every
tense make a version-27 code, fifty make version 33, and a hundred fit none.

<a id="c10"></a>
### C10. Smaller defects (Reviewer, Low)

- **A `quiz/start` link discards results on screen.** `SceneRouter.show` starts a default quiz
  whenever `quizState != .inProgress`, which is also true while a round's results show, so the
  session's Ten More is lost. The daily and challenge requests check `shouldShowResults` too.
- **The Live Activity's timer, with the clock shown.** `Quiz.liveActivityState`
  (`Quiz.swift:362-377`) moves the start date only when a question advances, so on the Lock
  Screen the timer runs through a held correction and through time in the background, then
  jumps back at the next answer. `ContentState.correctCount` is sent and never shown.
- **"10 Questions" for a list that cannot fill ten.** With aller alone in My Verbs at Beginner,
  Start is enabled and the round asks nine, and the tile (`QuizView.sessionFacts`) says ten.
- **A Last Quiz row over a collection that no longer resolves** is titled "Practice Set"
  (`LastQuizResult.title`, `LastQuizResult.swift:114`).
- **A pattern no verb fits any more** is still counted as due or missed.
  `PracticeItem.isAskable` returns true for any pattern whose tense parses, without checking
  that `patternVerbs` finds a verb. Every stored pattern has one today. A renumbered model or a
  change to which cells the conjugator marks would orphan stored keys, and the row would then
  show a count and a play button that starts nothing.
- **`TryQuizTip` is retired at nine call sites** in `QuizView` and not on the path a sheet's
  quiz takes, so a student who practices only through a teacher's sets keeps seeing the Verbs
  tab's tip.
- **A link's `source` can be any value of the vocabulary.** `Deeplink.init?(url:)` accepts
  whatever `AnalyticsSource(rawValue:)` parses, so `conjuguer://quiz/start?source=review` starts
  a ranked default quiz that reports itself as Review, with a question count
  ([P3](#p3) is why that pairing matters).

**Fix.** As each line implies. For the tip, invalidate once inside `QuizView.start(scope:)`. For
the source, let each route accept only the sources it can carry and fall back to `deeplink`.

**Phase 10 (2026-11-29) did the Live Activity's timer:** a hold stops the quiz clock and updates the
activity with no start date and the time stopped at, which the widget shows frozen; the timer
resumes from a start moved later by the time held. Time in the background now counts in the app
too, so the jump back is gone. `correctCount` left the content state, since nothing showed it.

**Phase 11 (2026-11-29) did the hub's three:** the My Verbs tile counts what its round asks, a
collection that no longer resolves is titled "Collection", and `TryQuizTip` retires in
`QuizView.start(scope:)`, which a sheet's quiz passes through too.

**Phase 12 (2026-11-29) did the `quiz/start` link:** it starts no quiz while a round's results
show, so the session's Ten More stays.

**Phase 16 (2026-11-29) did the orphaned pattern:** `PracticeItem.isAskable` asks, for a pattern,
whether some verb of the list still fits it (`QuizDraw.patternVerbs`), and keeps the answer by key.
With this, every line of C10 is done.

**Phase 13 (2026-11-29) did a link's source:** each route keeps only the sources of the surfaces
that build its links (`Deeplink.verbSources` and its siblings), and any other value is `deeplink`.
`quiz/start`, which no surface sends a source with, lost its `source` altogether, so
`conjuguer://quiz/start?source=review` starts a default quiz that reports `deeplink`.

## Privacy

**Decision 5 holds for what each signal carries.** A reviewer listed every call to
`Current.analytics.signal` in the app, the widget, and `Shared/` (about thirty sites, and none in
the widget or `Shared/`) and traced every value of every parameter to where it is computed. No
signal carries typed text, an answer, a score, a count of right or wrong answers, a verb, or a
model's id. `questionReached` still excludes re-asks, so the Closing's fix holds. The Speed Round,
Review, My Mistakes, and mixed model practice omit both counts. Every signal, key, and value the
code sends is staged in [`docs/privacy_policy_pending.md`](../docs/privacy_policy_pending.md) in
English and French with the same meaning, each section names its phase and date, and nothing
staged describes a signal the code no longer sends.

The Closing's audit judged values one by one. The findings below are what a value's existence,
or two values together, let one infer, and what the staged text gets wrong.

<a id="p1"></a>
### P1. A question count can name the model, and so the verb (Run, Medium)

`VerbCollection.analyticsValue` sends `model` for every model, "since some models hold a single
verb … and naming the model would name the verb looked up". Two counts partly undo that.

- **A model practiced alone.** `QuizScope.sendsQuestionCounts` (`QuizScope.swift:75`) is true
  for model practice alone, and a spelling-change model's round is its marked cells when those
  are fewer than ten. The probe grouped every model that offers practice alone by the length of
  its round: a round of 7 is manger's model (1-2B) and no other, and a round of 12 is one of two
  models. So `quizCompletion` with `source=modelAlone` and `questionCount=7` names the model. The
  Closing's note accepted the count on the ground that "a model is never named".
- **A one-verb model's own quiz.** A model's page offers a quiz over the model
  (`VerbCollectionBar`, source `list`), a round is as long as the model's unasked cells allow,
  and Ten More runs to the model's total. That total depends on the verb's defect group. The
  probe grouped every model by `askableCellCount(at:limit:)` at each level and kept the lengths
  that belong to one model of one verb. At Beginner, a round of 5 is clore's model (5-27) and no
  other. At Elementary, a first round of 3 is ouïr's and one of 6 is falloir's, and with Ten More
  the totals 11, 12, and 24 are échoir's, gésir's, and clore's. Ouïr's 3 is its own at every
  level above Beginner. So `quizStart {source: list, collection: model, level: beginner}`
  followed by `quizCompletion {questionCount: 5}` names clore. A custom quiz, a practice set, or
  My Verbs over such a verb alone sends the same count. This is the French form of
  Konjugieren's P1, whose key Conjuguer already withholds.
- **Added by Phase 7 (2026-11-28).** A round of a Verb Essentials model alone is now fifteen to
  twenty questions, three per verb plus one per verb with a fourth blank, so its count can narrow
  the model further: 20 is a model whose first five verbs all have one, and a model of two verbs
  sends 6, 7, or 8. The fix below, no count for model practice in either mode, covers it.

**Fix.** Send no question count, or a band, for model practice in either mode and for any scope
whose verbs are a list (`.collection`, `.myVerbs`, a custom quiz or practice set over chosen
verbs, Test Me). Stage the change. Pin it with a test that no count is unique to a one-verb
model at any level.

**Fixed on `main` 2026-11-29, Phase 13:** no count at all, not a band. `QuizScope.sendsQuestionCounts`
is false for a model's practice in either mode, a collection's quiz, My Verbs, Test Me, and a
custom quiz or practice set whose verbs are a list; a custom quiz or set over tenses or a band
still sends both counts. `AnalyticsPrivacyTests` quits and finishes every one-verb model's quiz at
every level and finds neither count, nor one in the `QuizAbandonment` entry.

<a id="p2"></a>
### P2. Four `source` values exist only after the record says something about accuracy (Read, Low)

- `viewAppeared` with `source=quizCorrection` is sent only from the held correction's link
  (`QuizCorrectionView.swift:96-101`), which exists only after a wrong final answer. Each one is
  proof of a wrong answer.
- `quizStart` with `source=mistakes` can be sent only while an item is missed.
- `source=speedRound` needs five mastered items (`QuizView.swift:979`).
- `source=modelMixed` needs another model known (`ModelPractice.mixPartners`).

Josh ruled for Konjugieren on 2026-11-15 that `mistakes` and `quizCorrection` are surfaces and
stay, and on 2026-11-27 that the Speed Round's and the mixed ablaut practice's sources are
surfaces too. Conjuguer's plan carried Decision 5 over and never recorded those rulings, so the
Closing's "Decision 5 holds" rests on a ruling this repository does not have.

**Fix.** See [D18](#d18). If they stay, record the ruling here and say plainly in the staged
text that opening a verb from a quiz's correction follows a wrong answer.

**Ruled 2026-11-27 (Josh, D18 (a)) and recorded on `main` 2026-11-29, Phase 13:** the four sources
are surfaces, not accuracy, and stay. `docs/feature_architecture.md` § Analytics records the
ruling, and the staged policy gains a paragraph saying what each implies, the correction's link
following a wrong answer among them.

<a id="p3"></a>
### P3. A second round of My Mistakes says that more than ten were missed (Read, Low)

Phase 12 withheld the question count from Review and My Mistakes because "a short session's
length would be a count of wrong answers". But `Quiz.completeRound()` sends `quizCompletion` at
every round (`Quiz.swift:1099-1119`), and `canContinue` offers Ten More only while the record
holds an item the session has not asked (`:149-152`). With fourteen missed items, the first round
asks ten and sends a completion, and the second asks four and sends another. Two completions
with `source=mistakes` in one session say more than ten were missed, and three say more than
twenty. The `duration` band on the same signals says roughly the same thing more coarsely: for a
record session, "3-15s" is one or two items and "2m+" about ten. The staged text gives the
withheld count's reason, which the round count undoes.

**Fix.** See [D18](#d18).

**Fixed on `main` 2026-11-29, Phase 13** (D18 (b)): a Review or My Mistakes session sends
`quizCompletion` at its first round only, and nothing from a later round, neither completion nor
quit nor a `QuizAbandonment` entry (`QuizScope.signalsLaterRounds`). None of its signals carries
`duration` (`QuizScope.sendsDuration`), the quit's included, since a first round's quit time says
the same thing more loosely.

<a id="p4"></a>
### P4. The staged text says "but not which", and a featured collection is sent (Read, Low)

The lifecycle bullet's latest copy (`docs/privacy_policy_pending.md`, English and French, and
each earlier copy from Phase 9's) ends "for a custom quiz or a practice set, whether it chose
tenses, verbs, or both, but not which" ("mais pas lesquels"). `QuizScope.namedCollection`
returns the custom quiz's collection for `.custom` and `.practiceSet`
(`QuizScope.swift:202-203`), and the editor offers the verbs taking être, the irregular futurs,
and the pronominal verbs. A practice set over the first sends
`quizStart {source: sharedLink, customChoice: verbs, collection: etre}`, which says which. The
developer's note beside the bullet admits it. The bullet does not. "Not which" does hold for a
model, which is sent as `model`, and for a list.

**Fix.** Reword the bullet in both languages: one of the three fixed lists is named when it was
chosen, and a model and a list of verbs never are.

**Fixed on `main` 2026-11-29, Phase 14:** the lifecycle bullet, in the staged policy's new last
section, names the collection "for the four featured ones and for a custom quiz or practice set
whose verbs are the verbs taking être, the irregular futur stems, or the pronominal verbs", says a
model is named only as a model and no other choice of verbs is named, and keeps "but not which
tenses". `docs/feature_architecture.md` § Practice Sets now lists the set's `collection`.

<a id="p5"></a>
### P5. Decision 5 is held by vigilance, not by construction (Read, Medium)

`Analytics.signal(name:parameters:)` takes `[String: String]`. A call site could pass
`["verb": verb.infinitif]` and compile, and `AnalyticsSpy` would record it without complaint.
About seventy assertions across eighteen suites check particular keys at today's call sites. No
test lists the keys a signal may carry or the values a key may take. The two checks that claim
"no score" look for keys that do not exist ([T4](#t4)). The only defense against a later
`parameters["answer"] = input` is a human audit, which the Closing did once.

**Fix.** Have the spy, or a wrapper around the protocol, assert that each key is a
`ParameterKey` and each value comes from a closed set for its key: an enum's cases, a band's
outputs, or digits for the two counts. Then drive one session of every `QuizScope.Kind` through
it in one test. Taking `[ParameterKey: String]` in the protocol would make the first half
structural.

**Fixed on `main` 2026-11-29, Phase 13:** both halves. `Analytics.signal(name:parameters:)` takes
`[ParameterKey: String]`, so an unknown key does not compile. `ParameterKey.admits(_:)` is an
exhaustive switch naming each key's closed set (enum cases, `AnalyticsBand.outputs(of:)`, digits
for the counts, a type's name for `viewName`, which `.recordsAppearance(as:)` now takes as a
type). `AnalyticsSpy` records every value outside its set, and the `.testWorld` trait fails any
test whose spy saw one, so every quiz suite checks Decision 5. `AnalyticsPrivacyTests` drives a
session of every `QuizScope.Kind`, with Ten More where offered, and a quit.

<a id="p6"></a>
### P6. The analytics vocabulary decides what the app does (Read, Low)

`PracticeStore.recordLookup` reschedules when `source != .reviewCard` (`PracticeStore.swift:69`),
and `VerbVisitTracker.begin()` records an open unless `source == .resume`
(`VerbVisitTracker.swift:96`). `AnalyticsSource` is a reporting vocabulary. Splitting
`reviewCard` into two values for reporting, or reusing it for a new surface, would silently
change which lookups reset the schedule.

**Fix.** A value of the app's own for what an open means (a lookup that demotes, a lookup that
enters, a resumption), chosen where the page is opened, with the analytics source beside it.
[D4](#d4)'s answer replaces the first test in any case.

**Fixed on `main` 2026-11-28, Phase 5:** `VerbOpening` (`lookup`, `visit`) travels in
`VerbDestination` beside the source and reaches `PracticeStore.recordLookup(_:opening:)`. A link
carries it as `opening=lookup`, which only Look Up a Verb sends. `VerbVisitTracker` tells a return
by its own flag rather than by comparing the source to `resume`.

<a id="p7"></a>
### P7. The SDK sends parameters neither policy names (Reviewer, read in the SDK's source; older than the port, Medium)

`AnalyticsReal.initialize` uses `TelemetryDeck.Config(appID:)` with every default on. A reviewer
read TelemetryDeck 2.14.1 in the build's checkout: it adds to every signal the device's model,
the system version, the time zone, the orientation and screen size, the color scheme, language,
and region, accessibility settings (bold text, reduce motion, content size, and others), the
hour of the day and day of the week, and retention values, among them `totalSessionsCount`,
`distinctDaysUsed`, and `previousSessionSeconds`, exact. It also sends a session-started signal
of its own. `privacyPolicy4.md` names "App version, Unique installs, Device model, Country and
language". The pending policy names only the app's own signals.
`docs/feature_architecture.md` § Analytics says "Counts and durations go out in bands
(`AnalyticsBand`), never as exact numbers", which is untrue of these and also of
`lastQuestionIndex` and `questionCount`. None of it is accuracy, so Decision 5 is not touched.
The port did not introduce it. It is here because the port's staged text takes care to disclose
a streak's band while the SDK sends the exact count of days used.

**Fix.** See [D18](#d18).

**Fixed on `main` 2026-11-29, Phase 14** (D18 (c)): the staged policy's last section gains a
paragraph naming the SDK's defaults in both languages, read from `DefaultSignalPayload.parameters`,
`Signal+Helpers.swift`, and `SessionManager` at 2.14.1 (`ad4a03e`), the two signals it sends
itself, and that the retention counts are exact. `docs/feature_architecture.md` § Analytics says
what the SDK adds beside the app's bands. Reading the source also found that `Config(appID:)` leaves
the salt empty, so section 4's "salted and hashed" on the device was untrue; the staged bullet now
says "hashed". `docs/release.md` gains a check of App Store Connect's App Privacy answers and of a
newer SDK's defaults.

<a id="p8"></a>
### P8. Smaller points in the staged text (Reviewer, Low)

- **The list of question counts is closed and incomplete.** The duration bullet lists "10, or 20
  or more if you asked for ten more; 15 a round in Verb Essentials; up to 15 a round in a model's
  practice alone; 5 in the daily challenge". Test Me sends 3, and a quiz over few verbs sends
  fewer than ten. [P1](#p1) changes this bullet anyway.
- **"Stays on your device"** leaves out that the App Group's defaults are in the device's
  backups, and `Settings.resetPracticeDescription` says the record "is never sent" though
  achievement percentages computed from it go to Game Center and outlive Reset Practice
  (`World.resetPractice()` does not reset achievements).
- **The French mixes spaces.** By a reviewer's count, the sections staged by Phases 10, 11, 18,
  and 20, the Closing, and the browse fixes use U+202F before `:` and `;` and inside « »
  (84 marks), and every other section uses a plain space (about 200). `docs/privacy_policy2.txt`
  uses plain spaces throughout. Spliced on release day, some bullets would let a colon wrap onto
  its own line.

**Fix.** Reword the first two in both languages ([D18](#d18) settles whether Reset Practice also
resets the achievements). Normalize the French to U+202F in one pass, and add a release-day
step to check it.

**Phase 13 (2026-11-29) did Reset Practice:** it resets the Game Center achievements, for a
signed-in player, and `Settings.resetPracticeDescription` no longer says the record "is never
sent": it says Game Center receives the achievements' progress and the leaderboard scores, and
that a score already on a leaderboard stays. The staged section 6 paragraph says the same. The
list of counts, the backups, and the French spaces are Phase 14's.

**Fixed on `main` 2026-11-29, Phase 14:** the duration bullet's counts allow a round shorter than
ten when its pool runs out (Test Me's 3 and a list's length are no longer sent since Phase 13); a
new paragraph says the list of verbs, the practice record, and the challenges' results are in the
device's backups; and the practice-record paragraph says the achievements' progress goes to Game
Center rather than that the record "is never sent". The French of `privacy_policy_pending.md` and
`privacy_policy2.txt` has U+202F throughout (208 and 11 plain spaces replaced, by a script that
touched only the French), and the pending file's release-day step says how to check it.

## Interface Text and VoiceOver

All 284 catalog keys the port added have English and French values in the translated state,
their format specifiers agree, and the French puts U+202F before every `: ; ! ?` and inside « »
(a reviewer's script). What follows is what reading the French found, and what VoiceOver does
with the new states. **Josh reviews every changed line in both languages before it ships**, as
he reviewed the originals.

<a id="i1"></a>
### I1. The held correction speaks its French in the interface's voice (Suspected, Medium)

`QuizCorrectionView.body` makes the correction one element
(`.accessibilityElement(children: .ignore)` with `.accessibilityLabel(spokenCorrection)`), which
discards the `.frenchPronunciation()` on its children. `docs/voiceover.md` says one element gets
one language. So with an English interface, "Incorrect. Your Answer: parle. Correct Answer:
parlé." is one English utterance, and the right form, at the moment the learner most needs to
hear it, comes in an English voice. The same holds for a choice question's two sentences
(`ChoiceQuestionView.optionButton`, a label of the sentence and its tense), its reason
(`spokenVerdict`), the Speed Round's miss line (`SpeedRoundMissLine`), and a diagnosis line
spoken by `Quiz.announceSecondAttempt`. The quiz's own announcements speak each French value in
`fr-FR`, so the correction is the one place that does not. English-speaking learners are a stated
audience (Decision 3). Not confirmed by ear: with an English interface and VoiceOver on, miss a
question and listen to the focused correction.

**Fix.** Split the correction into elements, each label in the interface's language and each
French value with `.frenchPronunciation()`, as `voiceover.md`'s "French Value Beside an
Interface Label" does. Or speak the French parts through `Utterer` with `frenchLocaleString`
when the correction appears, as `announcePublishedProperties` does for a Speed Round miss. Do
the same for the choice options and the reason.

**Fixed on `main` 2026-11-29, Phase 15, by splitting into elements (Josh's choice that day).**
Confirmed by reading, not by ear: the card was one element whose label was a plain `String`, so it
had one language by construction, and SwiftUI's attribute scope has no speech-language key that
could mark a span. The correction, each choice sentence and its mark, the Speed Round's miss line,
and the "Also spelled" line are now elements of one language each. A diagnosis and the choice's
reason stay one sentence in the interface's voice, and the verdict no longer reads the right
sentence (Josh, 2026-11-29). The voices wait for a device: `docs/release.md` item 20.

<a id="i2"></a>
### I2. The results are announced without the score, and their marks have no label (Reviewer, Low)

When a ranked round ends, `Quiz.completeRound` speaks "Your best: 80" or the streak
(`announceRankedBest`, `announceDailyStreak`, `announceChallengeResult`) and never the score,
and focus stays where the answer field was. A custom quiz, Review, and Sentences end in silence.
In the results list each row's mark is an SF Symbol with no label (`QuizResultView`), so a right
second try (`checkmark.circle`) and a right first try (`checkmark.circle.fill`) sound alike.

**Fix.** Announce the score, or the right answers of the questions asked, before the best, the
streak, or the challenge line, or move focus to it. Give each mark a label from its
`ConjugationResult`.

**Fixed on `main` 2026-11-29, Phase 11.** `Quiz.completeRound` speaks the score and the right
answers ("Score: 80, Correct: 8 / 10") before a best, a streak, or a challenge's line, for every
round but the Speed Round's, whose time-up line already says its right answers. Each mark reads
right, right on the second try, or wrong (`ConjugationResult.spokenName`), with the verb. Read from
the accessibility tree, not heard.

<a id="i3"></a>
### I3. "et 1 autres" (Run, Low)

`L.PracticeSet.moreVerbs(_:)` has the French "et %lld autres" with no plural form
(`Localizable.xcstrings`, `PracticeSet.moreVerbs`). `PracticeSetView.verbChips` shows twelve
chips, so a shared list of thirteen verbs reads "et 1 autres".

**Fix.** A plural variation, or a singular key chosen by `count == 1` as the other count strings
do.

**Fixed on `main` 2026-11-29, Phase 15:** a plural variation, "et 1 autre". `QuizView.elapsed`
took one too, since English also said "1 seconds".

<a id="i4"></a>
### I4. Two diagnoses say the infinitive is spelled with ç or è (Reviewer, Low)

`Diagnosis.cedilla` is "Devant a et o, %@ s’écrit avec ç, pour que le c reste doux.", which gives
"Devant a et o, commencer s’écrit avec ç". `Diagnosis.graveForE` gives "acheter s’écrit avec è".
A francophone reads both literally, and both are false of the infinitive. "a et o" should be "a
ou o", as the English says.

**Fix.** "Devant a ou o, le c de %@ prend une cédille, pour rester doux." and "Devant un e muet,
le e de %@ prend un accent grave."

**Fixed on `main` 2026-11-29, Phase 15, not as suggested:** "de %@" would need "d’" before
avancer or acheter. The lines read "Devant a ou o, %@ change c en ç, pour que le c reste doux." and
"Devant un e muet, %@ change e en è.", after `graveForEAcute`'s "change é en è". `softG` said "a
et o" too and now says "a ou o".

<a id="i5"></a>
### I5. "Série" names three things on the Quiz tab (Reviewer, Low)

`PracticeSet.title` is "Série d’exercices", `DailySession.streak*` is "Série : 3 jours", and
`ModelPractice.anotherRound` is "Encore une série". The Speed Round's round is "manche". Phase
22's note saw two of the three.

**Fix.** See [D22](#d22).

**Fixed on `main` 2026-11-29, Phase 15:** nine `PracticeSet.*` lines say "fiche d’exercices",
`ModelPractice.anotherRound` and its hint say "manche", and the streak keeps "Série". Verb
Essentials' Five More Verbs named no round. The staged policy's last section and
`feature_architecture.md` follow.

<a id="i6"></a>
### I6. Smaller French points (Reviewer, Low)

- `QuizView.gameCenterFailure`: "Game Center a subi un echec." lacks its accent (Run: the catalog
  line). "Game Center a échoué." is more idiomatic.
- `ModelPractice.singleVerb`: "Un seul verbe ne fait pas un modèle, si bien que celui-ci n’a pas
  d’exercice à lui." says one verb does not make a model, on a model's page, and then calls it
  one. The English contrasts pattern with model. Suggested: "Un seul verbe ne fait pas une
  régularité : ce modèle n’a donc pas d’exercice à lui."
- `VerbEssentials.startHint`, `VerbEssentials.fiveMoreHint`, and `ModelPractice.aloneEssentialsHint`
  drop "each": "trois conjugaisons de cinq verbes irréguliers" reads as three, where the English
  says fifteen. `VerbEssentials.description` has "trois conjugaisons chacun".
- `ModelPractice.mixedLocked` says a model is known "once you have answered half of its practice
  right". An item leaves the first box only on a right answer given when it is due, so a learner
  who has just answered a whole round right can still see Mixed closed with this text. Phase 16's
  note records exactly that on the simulator. Say that it can take a second day.
- `AnswerDiagnoser.otherGroup` (`AnswerDiagnosis.swift:450-458`): "That is how verbs like parler
  are conjugated, and ouvrir is not one." Ouvrir, offrir, couvrir, souffrir, cueillir, and
  assaillir are conjugated like parler in the présent, so a learner who has just written
  "j’ouvre" may read the line as false. Name the tense for these verbs.
- `CustomQuiz.description` "Dix questions sur votre choix" (selon), `CustomQuiz.everyVerb` "Les
  %@ verbes" (Tous les), `PracticeSet.kept` "Devenue mon quiz sur mesure", and
  `VerbEssentials.notYetAsked` "pas encore demandée", feminine with no feminine noun spoken.
- "Correct" is said three ways ("Correct.", "Bonne réponse.", "Correct !") and "Incorrect" two
  ("Incorrect.", "Faux.").
- Older than the port, and reached by its clock setting: with the clock shown, VoiceOver says
  "Écoulé : 0 secondes" at the first question and "1 secondes" a second later
  (`L.QuizView.elapsed(seconds:)`), and `QuizView.progressWithColon` is "Progrès", which means
  improvement. "Progression" is the word.

**Fix.** As listed. None misleads but the "each" hints and the Mixed line.

**The Mixed line and the "each" hints fixed on `main` 2026-11-28, Phase 7.** The Mixed line now
says that an answer counts only when its conjugation is due, so Known can take a second day. The
three hints and Verb Essentials' description say "three or four" for the fourth blank, and the
French ones say "chacun". The rest wait for Phase 15.

**The rest fixed on `main` 2026-11-29, Phase 15.** "Game Center a échoué."; "Un seul verbe ne fait
pas une règle : ce modèle n’a donc pas d’exercice à lui."; `otherGroup` names the tense in both
languages ("That is how verbs like parler form the passé simple, and ouvrir forms it otherwise.",
with an elided French key for "l’imparfait"); "selon votre choix", "Tous les %@ verbes", "C’est
maintenant mon quiz sur mesure", "pas encore demandé"; the verdicts are "Bonne réponse." and
"Mauvaise réponse." throughout, the widget's included (Josh, 2026-11-29); "1 seconde" by a plural
variation; and "Progression".

## Gaps and Docs

`python3 scripts/check_docs.py` reports 0 problems. Every identifier in the
`verify-in-simulator` skill's table exists in code, and the nine achievement IDs, the four
leaderboard IDs, and the points in `docs/game_center_setup.md` match `Achievement.swift` and
`QuizLevel.leaderboardID` one by one (410 points). The phase notes are honest: where this review
checked a note's claim against the code, the code did what the note said, with the exceptions
that the findings above name.

<a id="g1"></a>
### G1. Living docs and comments that the code contradicts (Read or Reviewer, as marked; Low)

In `docs/feature_architecture.md`:

- § Levels: no verb outside the core takes more than "one question in fifty". The test's cap is
  one in forty ([T5](#t5)). It also names `QuizDraw.questions(level:count:using:)`, whose
  signature is `questions(level:count:asked:using:)`, and that overload has no caller at all,
  tests included (Reviewer).
- § Quiz, and `docs/project_structure.md`: `CyclingDeck` "reshuffles when it runs out".
  `CyclingDeck.next()` wraps in the same order (Reviewer).
- § Practice Sets: "everyone who opens a set is asked the same tenses and verbs whatever their
  own level" ([L14](#l14), Read); "each é takes nine bytes" ([C9](#c9)); "Opening a set
  (`World.practiceSet` …)", which the browse fixes moved to `SceneRouter`; and a set's quiz
  signals listed without `collection` ([P4](#p4)).
- § The Practice Record: keys are built "so that the widget, which has no verb list, can read
  the record". The widget reads nothing of it, as `PracticeRecord`'s own comment says. "A slip's
  right second attempt counts as right" is true of every repaired diagnosis too ([L2](#l2)).
- § One More Try: "no compound answer falls under the limit" of four letters. "a eu", "a vu",
  "a lu", "a su", "a pu", "a bu", and "a dû" have three, so none can be a slip, while "ai vu" can
  (Reviewer).
- § Speed Round: "Nothing is mastered sooner than three days after its first right answer"
  ([L3](#l3)), the locked line's "a week or more away" ([L5](#l5)), and "across batches too"
  ([T9](#t9)).
- § Daily Challenge: the headline "the same on every device on the same date" needs the
  section's own caveat ([T2](#t2)).
- § Analytics: "never as exact numbers" ([P7](#p7)); the `tab` row's "For `finishSearch` only",
  which then lists quiz signals; and "the session's questions so far (10, 20, …)", where the
  code also sends 3, 5, 15, 30, and a short list's length.
- § Phrases à trous: the script checks "the person against the subject". It checks a pronoun
  subject only ([T9](#t9)). **Fixed on `main` 2026-11-29, Phase 9:** the section now says what the
  script and the test each check.

Elsewhere:

- `docs/game_center_setup.md` § The Leaderboards: "Closing a default quiz's results opens that
  level's board." Phase 13 moved the leaderboard to the hub's foot (Reviewer).
- `Shared/ReviewSchedule.swift:14-15`: "an item missed late in the evening waits until the next
  morning rather than an hour". `dueDate` is the start of the next day, so a miss at 23:58 is
  due two minutes later (Read).
- `Quiz.swift:904-906`, the comment on what a second attempt counts as ([L2](#l2)).
- `QuizView.swift:1488-1491`, `QuizSheet`'s doc comment ([C2](#c2)).
- `KeyConjugations.swift:11` ([F6](#f6)), `FrenchLetterKeyRow.swift:13` ([F9](#f9)),
  `QRCode.swift:13-15` and `PracticeSet.swift:36-37` ([C9](#c9)).
- `PracticeSet.swift:117` ("from `World.handleURL`") and `Deeplink.swift:12` ("`World` looks them
  up"): the browse fixes moved routing to `SceneRouter` and left these.
- `AnswerSlip.swift`, "suis allé for suis allée is a slip": in the quiz it never is, since the
  agreement's diagnosis comes first.
- `docs/voiceover.md` § Pronunciation by Screen describes the one-element correction without
  the consequence its own rule predicts ([I1](#i1)).

**Fix.** Correct each with the phase that fixes its finding, and the rest in the docs phase.

**Phase 5 (2026-11-28)** corrected § Speed Round's two lines, the three days and the locked
line, and `ReviewSchedule`'s comment on late misses. § Speed Round's "across batches too" waits
for [T9](#t9)'s phase. **Phase 17 (2026-11-29)** made the code meet it ([T9](#t9)'s line).

**Phase 12 (2026-11-29)** corrected § Practice Sets' level line, the nine bytes, and "Opening a set
(`World.practiceSet` …)"; `QuizSheet`'s doc comment; `QRCode.swift`'s and `PracticeSet.swift`'s
capacity comments; and "from `World.handleURL`" and "`World` looks them up". The signals'
missing `collection` waits for [P4](#p4)'s phase.

**Phase 14 (2026-11-29)** found § Levels' cap and overload, § The Practice Record's slip line,
§ Daily Challenge's headline, and the `Quiz.swift`, `KeyConjugations.swift`, and
`FrenchLetterKeyRow.swift` comments already true, and corrected the rest but two: `CyclingDeck`'s
line in § Quiz and in `docs/project_structure.md` (it wraps in the same order); § Practice Sets'
`collection`; § The Practice Record's widget line (the keys are names that stay fixed, and the
widget does not read the record); § One More Try's limit (a eu and six others fall under it);
§ Analytics' SDK paragraph, the `tab` row, and the counts; `docs/game_center_setup.md`'s
leaderboard line; and `AnswerSlip`'s "suis allé" comment. Left: § Speed Round's "across batches
too", for [T9](#t9)'s Phase 17, and `docs/voiceover.md`'s correction, for [I1](#i1)'s Phase 15.

**Phase 15 (2026-11-29)** rewrote `docs/voiceover.md`'s `QuizCorrectionView` row for the split
correction, and Phase 17 made the Speed Round meet "across batches too", so every line of G1 is
done, the Closing found.

<a id="g2"></a>
### G2. `docs/release.md` lacks the device checks the phases left undone (Reviewer, Low)

Phase 10's note leaves "whether the Camera app offers to open a `conjuguer://` QR code" waiting
on Josh's phone, and the plan's Tasks for Josh repeats it. Phase 22's note says a delivered
notification's tap was not tried. Phase 24's says two real devices and a real midnight were not.
`rg -i 'qr|camera' docs/release.md` finds nothing, and none of the others is there. The first
needs no release: a development build settles it.

**Fix.** Add them: the Camera's offer for a set's code; the same day's challenge on two devices;
a delivered reminder tapped with the app killed and in the background; the hub left open across
midnight ([C1](#c1)); a first launch from a set's link ([C3](#c3)); and a review of App Store
Connect's App Privacy answers against the staged signals.

**Fixed on `main` 2026-11-29, Phase 14:** `docs/release.md` items 15 to 19. Phase 11 had already
added the midnight check as item 14.

<a id="g3"></a>
### G3. Comments the port added that the plan's own rule forbids (Reviewer, Low)

Of 2,567 comment lines added since `5bd3650`, 682 are file headers and 1,534 are doc comments,
and most state rationale and pass. The exceptions a reviewer found:

- `Recognition.swift:13`, "(Josh, 2026-11-23)", and `Shared/LearnerVerbs.swift:19`, "(Josh,
  2026-11-25)": attributions in code.
- `ConjuguerTests/Models/SceneRouterTests.swift:117`, "Before Phase 3, one closure and one
  host…": a phase number and change narration, from the browse fixes.
- `Shared/ReviewSchedule.swift:17`, "Konjugieren's pedagogy report proposed these numbers…": a
  citation that is not evidence for a workaround.
- About a dozen doc comments that restate their declaration, among them `QuizScope.collection`
  ("The collection of a collection's own quiz."), `RecognitionPart`, `VerbEssentialsRowLabel`,
  the `current` and `pending` cases in `VerbEssentials.swift`, and `SpotlightIndex`.

**Fix.** Delete or reword them.

**Fixed on `main` 2026-11-29, Phase 14:** the two attributions, the test's phase narration, and
the citation are gone, and so are the six doc comments named here. The dozen's other six were not
named, and were not hunted.

<a id="g4"></a>
### G4. `StandardVariants`' tables are keyed by strings that nothing checks (Reviewer, Low)

`StandardVariants` keys its rules by infinitive. `StandardVariantsTests` reaches most of the
single-verb keys through rows that `#require` the verb. Not reached: "déclore" and "forclore" in
`doublet`, and 23 of the 26 infinitives of `traditionallyOpenE`. A misspelled or renamed key
there does not drop a variant. It does the opposite: the verb loses its exemption, and "il
achette" becomes an accepted spelling with no test failing. A reviewer's sweep found every key
in `verbs.xml` today.

**Fix.** One test that every infinitive named in `StandardVariants`, `AnswerDiagnoser.eitherAuxiliary`,
and [F4](#f4)'s new set is a verb.

**Fixed on `main` (2026-11-28, Phase 2).** `StandardVariantsTests.everyNamedInfinitiveIsAVerb`
reads `StandardVariants.namedInfinitives` and `AnswerDiagnosis.namedInfinitives`. Phase 3 adds
[F4](#f4)'s set to it.

## Smells, Duplication, and Elegance

<a id="s1"></a>
### S1. The quiz's modes are threaded through one typed path (Read, Medium)

`Quiz.swift` is 1,300 lines. About 300 of them are DEBUG fixtures (`:524-552`, `:578-840`) and
about 165 are VoiceOver announcements, so the session's own logic is some 800. The draw is one
exhaustive switch (`drawQuestions()`), and `QuizScope` has eleven exhaustive switches over its
kind, which the compiler walks a new mode through. That is better than Konjugieren's shape.
What remains:

- **The Speed Round inside `process`.** `!scope.isSpeedRound` gates the diagnosis and the second
  attempt, and `if scope.isSpeedRound` diverts the record and the advance, seven tests in all.
  Every change to the typed path, and [L1](#l1), [L2](#l2), and [L15](#l15) are three, must
  remember the Speed Round's exits.
- **Optional payloads with uneven guards.** `QuizQuestion` carries `recognition`, `sentence`,
  and `choice`, at most one set. `process` guards `choice == nil` and not `recognition`, so a
  recognition question sent to `process` would grade an infinitive as a conjugation and write
  the record, which `submitRecognition` promises never to do. No caller does it today.
- **What the compiler cannot see.** `QuizScope.sessionTitle` is an `if isX` chain.
  `QuizScope.questions(level:asked:using:)` reads `questionCount < Quiz.questionCount` to mean
  Test Me (`QuizScope.swift:373`), so any later short scope over a list would get Test Me's
  draw. "Mixed" is asked three ways (`scope.verbs != nil`, `guard let verbs`, and
  `verbSet.mixesVerbs`) that agree today because of how `QuizVerbSet` is written.
- **Smaller.** The key `"CONJUGUER_QUIZ_FIXTURE"` is a literal in seven places.
  `QuizRandomNumberGenerator.next()` force-unwraps `seeded!`, where `seeded?.next() ??
  system.next()` says the same. `liveActivityState(isFinished:)` computes a state and, as a side
  effect, moves `liveActivityStartDate`, from `Date.now` where the rest of the class uses its
  injected `now()`. `private extension Tense { var isImpératif }` repeats
  `QuizTenseSlot.isImpératif`, and `question(verb:tense:drawn:)` derives the persons again from a
  probe `tense(.secondSingular)` where the slot already has them.

**Fix.** Move the fixtures and the announcements to files of their own. Give a question one
payload enum in place of three optionals. Give the Speed Round its own submit path that shares
grading with `process`. Change no behavior.

**Fixed on `main` (2026-11-29, Phase 16).** `Quiz.swift` is 990 lines, the session alone. The
fixtures are `QuizFixture` (`QuizFixture.swift`, DEBUG), which names the key once and says which
kind of quiz each replaces the draw of. The announcements are an extension in
`QuizAnnouncements.swift`, and `QuizCorrection` has a file of its own. `QuizQuestion.payload` is one
of `.conjugation`, `.recognition`, `.sentence`, and `.choice`, with the three optionals kept as
read-only accessors, and `process` grades only a question whose `isTyped` holds, so a recognition
question sent to it changes nothing. `process` hands a Speed Round's answer at once to
`processSpeedRoundAnswer`, which shares `correctAnswers(to:)` and `typedResult` and advances by
`advanceSpeedRound()`, so the typed path has no Speed Round test left. `QuizScope.asksListedVerbs`
says "mixed" by kind, and Test Me is `isVerbPage`. `sessionTitle` is a switch. The generator falls
back with `seeded?.next() ?? system.next()`, `question(of:)` reads the slot's persons, and the
private `Tense.isImpératif` is gone. The Live Activity's side effect had already gone in Phase 10.

<a id="s2"></a>
### S2. `QuizView` is the question, the hub, and the hub's rows (Read, Medium)

`QuizView.swift` is 1,501 lines and declares nine types and a private extension: the question to
about line 672, the hub to about 1,187, then the rows. Six of the types are private, so what
they decide has no test: `QuizRecordSession.hubDetail` (Review's "next due in n days" against
its empty line), `LastQuizResultRow`'s `subjectLine`, `resultLine`, and `relativeDay`, and the
logic of `speedRoundRow`, `challengeRow`, and `masteryRow`. The body does model work on every
render, each read at `.now`: the askable counts, `daysUntilNextDue()`, `streakStatus()`, the
challenge's key and result, a `Mastery`, `GapSentences.askable(at:)`, `SpeedRound.items(from:)`
(which sorts every key of the record), and a new `RelativeDateTimeFormatter`. [C1](#c1) is this
shape's bug. Two smaller copies: "why Start is disabled" is worked out in
`QuizView.customQuizNote` and again in `PracticeSetView.content(_:)`, in different orders, and
`LastQuizResultRow` repeats `QuizHubRowContent`'s layout.

**Fix.** A `QuizHubView` over a model that computes the rows from one injected date and
refreshes when the day changes, which is also [C1](#c1)'s fix. `CustomQuiz` returns a blocker,
and one place turns it into a line.

**Fixed on `main` 2026-11-29, Phase 11.** `QuizHub`, a value built from one date, decides every
row, and `QuizHubView` and `QuizHubRows.swift` draw them, with `QuizHubRowTests` over the decisions.
`LastQuizResultRow` is gone into `QuizHubRowContent`. `CustomQuiz.blocker(at:myVerbs:)` and
`Blocker.line` serve the tab's note and the practice set's sheet. `QuizView.swift` went from 1,615
lines to about 800 and keeps, besides the question, the bindings, sign-in, and the requests that
arrive while a quiz is under way (Phase 11's note says why). The work each render does is the same
as before.

<a id="s3"></a>
### S3. One rule, written more than once (Reviewer, Low)

- **Stripping pronouns.** `AnswerSpelling` for grading and `ConjugationQuery` for search. They
  already disagree on que ([F2](#f2)).
- **Elision.** `PersonNumber.elides(before:hasAspiratedH:)` folds the letter and tests
  a, e, i, o, u, œ, æ. `Mastery.pronoun(_:before:hasAspiratedH:)` (`Mastery.swift:358`) has its
  own set, which adds y and lacks æ. Grading applies neither ([F11](#f11)).
- **What a level asks.** "The slot is asked, the verb is in the band, the cell exists" is
  written in `QuizDraw.dueQuestions`, `GapSentence.isAskable(at:)`, `ChoiceQuestion.isAskable(at:)`,
  `Mastery`, and `Verb.canBeQuizzed(at:)`. The reminder's count is a sixth place that should ask
  it and does not ([L12](#l12)).
- **Mastered.** `MasteryState.init` and `SpeedRound.masteredItems` each test the box. The Speed
  Round's lock counts mastered items of every level, and the hub's Mastery row counts the
  level's, so "3 of 5 mastered" can sit beside a Mastery row of 0.
- **Days.** `VerbDraw.dayNumber`, `DailyStreak.dayNumber`, and `PracticeRecord.daysBetween`.
- **SplitMix64.** `ConjuguerWidget/Views/QuizWidgetView.swift:99` keeps a private copy,
  `SeededRNG`, of `SeededRandomNumberGenerator`. Phase 24 moved FNV-1a to `Shared/` to end this
  kind of copy and left the generator in `Conjuguer/Utils/`.
- **The content checks.** `scripts/gap_sentences.py` and `scripts/choice_questions.py` each
  write the same loop and helper, and `GapSentenceTests` and `ChoiceQuestionTests` do too. They
  compare accents exactly, so the German plan's fold does not apply here.

**Fix.** One function for each rule, in the phase that touches it.

**Phase 5 (2026-11-28) did mastered:** `SpeedRound.masteredItems` calls `MasteryState`, and the
Speed Round's locked row counts the mastered forms the Mastery page shows at the level
(`SpeedRound.openingCount(at:in:)`), while the round still draws mastered items of any level.

**Phase 2 (2026-11-28) did the pronoun stripping:** `ConjugationQuery` builds its subject,
reflexive, and que sets from `AnswerSpelling`'s lists. **Phase 3 (2026-11-28) did elision:**
`Mastery.pronoun` and grading call `PersonNumber.elides`, so yodler's je no longer elides on the
Mastery page. The rest waits for the phases named.

**Phase 6 (2026-11-28) did what a level asks:** `QuizLevel.asks(_:of:)` (the level's tense, its
band, and `Verb.canBeQuizzed(_:)`), which the due draw, `GapSentence.isAskable(at:)` and so the
choice questions, the Mastery page's layout, and the reminder's count (`QuizDraw.asks(_:at:)`) call.
`Verb.canBeQuizzed(at:)` keeps its own question, Test Me's, which has no band.

**Phase 9 (2026-11-29) did the content scripts:** `scripts/authored_content.py` holds what
`gap_sentences.py` and `choice_questions.py` both wrote (the file round trip, typesetting, ids,
approval, the conjugation dump, the command line). Both scripts' sheets and files came out byte for
byte as before. `GapSentenceTests` and `ChoiceQuestionTests` still each write their own loop.

**Phase 16 (2026-11-29) did SplitMix64:** `SeededRandomNumberGenerator` is in `Shared/`, and the
widget's `SeededRNG` is gone. `GapSentenceTests` and `ChoiceQuestionTests` still each write their
own loop, which Phase 17, the tests' phase, can share, since this phase changed no test.

**Phase 17 (2026-11-29) did the test loops:** `SentenceChecks` in `TestUtils.swift` holds the
typesetting, conjugation, and grading checks that both suites wrote.

**Phase 10 (2026-11-29) did the days:** `WidgetDateHelper.daysBetween(_:and:in:)` counts days for
the streak, the record (`PracticeRecord.daysBetween` is gone), and the verb of the day, and its
`dateString(for:in:)` and `date(fromDateString:in:)` write and read the streak's keys.

<a id="s4"></a>
### S4. The record is encoded and written whole after every answer (Suspected, Low)

`PracticeStore.save()` runs `JSONEncoder` over the whole record and writes it to the App
Group's defaults after every answer, lookup, reveal, and snooze, on the main actor, while the
quiz animates to its next question. The item space is about 2,200 (901 patterns at Advanced and
four stems for each of 327 irregular entries), so a long-used record approaches 350 KB. Today's
records are tens of kilobytes. Not measured.

**Fix.** Measure with a seeded 2,000-entry record first. If it shows, coalesce the save to the
end of the run loop's turn or to the scene's leaving the foreground.

**Measured, and left as it is (2026-11-29, Phase 16).** A probe (since deleted) built records of
200, 500, and 2,000 entries and timed `record.json` and the defaults' write fifty times each, in
the Debug build on the Conjuguer iPhone 17 simulator, on this Mac's 2018 i9. Encoding is most of
it: medians of 1.7, 4.1, and 16.8 ms, with writes of 0.5, 0.6, and 1.2 ms. The 2,000-entry record
is 278 KB. Today's records are some 200 entries, so a save costs about 2 ms. At the ceiling, which
years of use would approach, it is one frame at 60 Hz in Debug. A Release build and a current
iPhone are faster. Coalescing to the end of the run loop's turn would not take the work off the
main actor, and saving only on leaving the foreground would lose answers to a crash, so the save
is not coalesced. If a record ever grows that far, encode off the main actor. `docs/release.md`
asks for the measure on a device.

## Tests

The prompt asked whether the tests that use `SeededRandomNumberGenerator` prove what they claim.
Mostly they do. `QuizDrawTests` draws 120 seeded rounds a level and asserts exact structural
counts, `QuizScopeTests` uses 200 seeds a test, and `QuizLevelTests` draws 600 rounds with a
tolerance that is about 2.7 standard deviations for the lightest tense, tight enough to fail on
any change of an integer weight. `VerbDrawTests` pins the verb of the day against a
reimplementation. The generator is SplitMix64 with the standard constants, no draw on a quiz
path is unseeded, and no `Set` or `Dictionary` order reaches a seeded draw. The findings below
are the exceptions.

<a id="t1"></a>
### T1. One test leaves overdue items in the shared practice record, so the strongest seeded suites depend on the order of suites (Read; the failures Suspected, Medium)

`QuizSessionTests.aQuitSendsTheQuestionReachedWithoutReasksAndTheDurationInABand` builds its
quiz with a clock at 1970 (`var clock = Date(timeIntervalSince1970: 1_000)`) and misses a
question. `Quiz.process` records the miss in `Current.practice` at that date, so it is due from
1970-01-02. `QuizSessionTests.makeQuiz` never swaps `Current.practice` for a fresh store, and
nothing in the suite restores it (`rg 'Current.practice' QuizSessionTests.swift` finds no line).
Every default quiz started afterward mixes in up to three overdue items
(`Quiz.mixedQuestions`), outside the irregular share and the role counts.

`QuizDrawTests.quizzes(at:)` and `QuizLevelTests.defaultQuizzes` build their rounds once and keep
them in a static. If they are first built while the leak is in place, every one of the 120
rounds a level carries the same due question: `halfOfEachQuizIsIrregular` expects exactly five
irregular questions and gets four, `noVerbOutsideTheCoreDominatesALevel` sees one verb in every
round, and `theDefaultQuizDrawsEachTenseAtItsWeight` gets one tense inflated. The suite is green
today (1,077 passing), so the scheduler happens to build those rounds first or after a suite
that restores the store. Swift Testing promises no such order. `QuizTests`' main suite,
`QuizScopeTests`, `AnswerDiagnosisTests.startedQuiz`, and three `VerbEssentialsSessionTests`
also answer into the shared store with `Date.now`, which falls due at the next midnight, so a
run that crosses midnight is exposed the same way.

To confirm: add `#expect(Current.practice.dueItems().isEmpty)` as that test's last line and run
`QuizSessionTests` alone. To see a victim fail, call the test's body at the top of
`QuizDrawTests.halfOfEachQuizIsIrregular`.

**Fix.** One scoping trait (a `SuiteTrait` and `TestTrait` with `provideScope`) that installs a
fresh `PracticeStore`, saves the quiz level, the pronoun gender, and the analytics double, and
restores them afterward, applied to every suite that starts a `Quiz`. It replaces the
`freshPractice()` and `restorePractice()` pairs that some suites have and others lack
([T7](#t7)).

**Fixed on `main` 2026-11-28, Phase 1,** as suggested, with one addition: the tests that hold the
trait take turns across suites, through a turnstile in `TestWorld`. The leak reproduced first: the
quit test left three overdue items, and with them Beginner rounds drew six irregular questions
where `halfOfEachQuizIsIrregular` expects five (the finding guessed four).

<a id="t2"></a>
### T2. Nothing pins what the daily challenge draws (Read, Medium)

Phase 24's Done-when is "two devices on the same date get the same challenge … and tests pin the
seeding". `DailyChallengeTests.theSeedIsPinned` pins the seed text and its FNV-1a value.
`theSameKeyDrawsTheSameFive` and `QuizTests.aSeedRepeatsItsQuiz` draw twice in one process and
compare. Those two do catch a stray unseeded call. They cannot catch a reordering of how
`QuizDraw` consumes the generator, a change to SplitMix64, a toolchain change to the standard
library's `Int.random(in:using:)`, `shuffled(using:)`, and `randomElement(using:)`, or a change to
`verbs.xml` that moves a band's edge. Each of those silently changes every day's challenge, the
quiz widget's question, and its wrong answers.

`DailyChallenge.draw`'s own comment concedes the last three ("two devices agree while they run
the same build and the same verbs"). `VerbDraw` avoids the same dependency on purpose for the
verb of the day, and `VerbDrawTests.theFrequentDrawMatchesItsReimplementation` pins ten days.
The challenge has no such test, and its link carries no version: after the 2027 release, a
friend on another version who opens `quiz/challenge?date=…` gets other questions under the same
date, and the shared "35 / 50" compares two different tests. Nothing tells either of them.
[F1](#f1) changes the draw by design, so the question is live for this plan.

`ChallengeQuizTests.everyQuizAsksTheSameFiveWhateverTheSeedTheLevelAndTheRecord` proves less
than its name: it primes `DailyChallenge.questions(for:)`'s static cache and then starts two
quizzes that read it, so a draw that came to depend on the level or the record would still pass.

**Fix.** A golden test, commented as a tripwire: the five cells of one key a level, the widget's
wrong answers for one key, and the first outputs of `SeededRandomNumberGenerator` for two seeds.
Have the cache-bound test call the uncached `draw(for:)` under two settings and two records.
See [D15](#d15) for whether a link must mean the same five questions across versions.

**Fixed on `main` 2026-11-28, Phase 8:** `DailyChallengeTests` pins SplitMix64's first three
outputs for seeds 0 and the approved key's, each level's five cells and content version for
2026-11-24, and the widget's options for one key, under a tripwire comment. The cache-bound test
calls the uncached `draw(for:)` under two levels, two genders, and two records. The link carries
`version`, a hash of `DailyChallenge.drawRevision`, the level, its tenses, and its band.

<a id="t3"></a>
### T3. Four single-seed tests would pass with their guarantee deleted (Reviewer, Medium)

Each asserts on one seed something that is true by chance most of the time:

- `QuizSessionTests.tenMoreDrawsVerbsNotYetAsked` (seed 3, Advanced). The plan says it pins that
  "two rounds at Advanced share no verb outside the core". At Advanced the band is every verb, so
  two independent rounds share a non-core verb about one time in thirty. With `asked` ignored
  the test still passes. The property is at stake at Beginner, where it is not tested.
- `VerbEssentialsSessionTests.fiveMoreAsksNewVerbsAndNothingRanksOrIsSent` (seed 8): two rounds
  of five from about 35 verbs are disjoint by chance about 44% of the time.
- `SentenceSessionTests.aRightRoundScoresRecordsAndContinuesWithNewSentences` (seed 7) and
  `GapSentenceTests.aRoundTakesOneSentenceAVerbAndUnaskedOnesFirst` (seed 3): by chance about half
  to 85% of the time.
- `QuizDrawTests.aQuizAsksMostVerbsOnce` asks only that two thirds of a round's verbs be
  distinct, which a draw without `freshVerb` would also meet.

The shares are a reviewer's arithmetic from the sizes of the bands and of `gap_sentences.json`.
To confirm any one, make `QuizDraw.freshVerb` return its first draw and run the test.

**Fix.** Test where chance cannot pass: a pool small enough that the rule is forced (twelve
sentences, ten asked, and the next round must open with the two unasked), or many seeds at
Beginner compared with the same draws given `asked: []`.

**Fixed on `main` 2026-11-29, Phase 17,** as suggested, each seen failing with its rule taken out.
Ten More is tested at Beginner over 100 seeds against unrelated rounds: it shares 8 non-core
verbs in 200 paired rounds where rounds drawn apart share 97, and with `freshVerb` taking its
first draw it shared 86 against 77. Verb Essentials and the sentences are each tested over 30
seeds, and the sentence draw on pools that force it (five verbs of two sentences each, and twelve
sentences with ten asked). `aQuizAsksMostVerbsOnce` became `aQuizAsksEachVerbOnceWhereItsPoolAllows`:
no round repeats more than one verb and fewer than one round in ten repeats any. Without
`freshVerb`'s tries, 69 of 120 Beginner rounds did.

<a id="t4"></a>
### T4. Eleven tests cannot fail for what their names claim (Run for the first; Read or Reviewer for the rest, Medium)

- `QuizTests.recordsTheAppsSpellingOfAVariant` takes seed 1's first Elementary question and
  falls back to the plain conjugation when it has no variant
  (`.first ?? Optional(conjugation)`). The probe: that question is fournir's "avons fourni",
  whose variants are empty. So the test types the app's own spelling and expects no shown
  spelling, and the quiz's path for a 1990 spelling is untested.
- `QuizTests.noSeededQuizAsksADefectiveCell` checks `verb.hasCell(question.tense)`, the
  predicate the draw itself uses, so it cannot see a cell that `hasCell` wrongly grants
  ([F5](#f5)).
- `PracticeItemTests.everyIrregularVerbsLookupMatchesItsKeyConjugations` compares two counts
  that are both `keyConjugationsByStem().map(…)`, equal by construction. The invariant that
  matters, that every cell a level asks maps to an item a session can ask back, has eight
  hand-picked cases and missed [F19](#f19). **Fixed on `main` 2026-11-28, Phase 4:** replaced by
  `everyAskableCellMapsToAnItemThatAsksBack`.
- `QuizDrawTests.aScopedQuizIgnoresTheBandAndTheShare` uses parler and redonner, both regular,
  so no draw over them could ask an irregular verb whatever the share did.
- `QuizSessionTests.eachRoundsCompletionSendsItsQuestionCountAndNoScore` and the quit test
  assert that the parameters have no `"score"` and no `"elapsedTime"` key. `ParameterKey` has
  neither case and no code writes those strings, so the checks cannot fail ([P5](#p5)).
- `QuizRecordSessionTests.aVerbsKeyConjugationsSitTogetherInTheirOrder` compares the pattern
  slot's verb with itself (`questions[3].verb`) and never checks that the question exercises the
  pattern.
- `WidgetSnapshotWriterTests.testSnapshotWrongAnswersAreNeverSyntheticPadding` has a
  `guard … else { continue }` around its bundle, so it passes with no assertion if the bundle is
  empty.
- `CustomQuizTests.aQuizOverChosenTensesAsksOnlyThemAndPostsNothing` reads
  `signalNames.firstIndex(of: .quizStart) ?? 0`, which checks signal 0 when no start was sent.
- `AnswerDiagnosisTests.aSlipAfterADiagnosisGoesToTheCorrection` appends "q" to the first
  question's answer. If that answer has fewer than four letters it is no slip, and the test
  passes with the one-try limit removed (Suspected: assert the slip before the second
  `process`).
- `QuizPracticeTests.aDefaultRoundTakesAtMostThreeDueItems` records five due patterns and
  asserts that the round holds `>= QuizDraw.dueItemLimit` of them, which is "at least three".
  A round that mixed in all five would pass.
- `PracticeSetTests.theLongestVerbsAListCanHoldStillFitACode` sorts by UTF-8 length, where the
  link's size is the percent-encoded length. It tests a 1,427-byte link against a worst case of
  1,565 (a reviewer's script).

**Fix.** As each line implies. For the variant, start a quiz over connaître, type "connait", and
expect `shownSpelling`.

**Fixed on `main` 2026-11-29, Phase 17,** each seen failing once against a change to the rule it
names, but for two that earlier phases had already fixed: the due-item test asserts
`== QuizDraw.dueItemLimit` (it is now `aTenMoreRoundTakesAtMostThreeDueItems`), and the QR code's
test sorts by `CustomQuiz.rawValue`, which is the percent-encoded query. The variant test asks
connaître in Verb Essentials and types "connait". The defective-cell test keeps its seeded draw
(on `canBeQuizzed`), and a new `noCellAQuizMayAskLacksWhatItIsBuiltOn` checks every defective
verb's askable cells against the participe passé and the conjugator. It found bruire, whose
compound tenses in il and ils were askable with a participe passé its group marks unused
([F5](#f5)). The two analytics tests assert the exact set of keys a completion and a quit carry.
The widget sweep requires each snapshot and adds five kept defective verbs, the custom quiz's
test requires its start signal, the slip test requires the slip before its second answer, the
key-conjugation test checks the item each question exercises, and the scoped quiz asks two
irregular verbs beyond Beginner's band.

<a id="t5"></a>
### T5. One cap was fitted to its sample (Reviewer, Low)

`QuizDrawTests.noVerbOutsideTheCoreDominatesALevel` asserts `count * 40 <= questions.count`.
Phase 7's note records that définir was 19 of 896 non-core questions against the old cap of one
in fifty, so the cap became one in forty. That is 0.8 of a standard deviation above the observed
count, so any change that reorders how the generator is consumed re-samples the count and fails
the test about one time in five with no change in the true distribution.
`docs/feature_architecture.md` still says one in fifty.

**Fix.** Assert the share a verb's pool and bucket predict, within a few standard deviations, or
raise the sample from 120 rounds to 600.

**Fixed on `main` 2026-11-28, Phase 6:** `noVerbOutsideTheCoreIsAskedAsOftenAsACoreVerb` draws 600
rounds at every level, Beginner included, and asserts that no other verb is asked as often as the
core verbs are on average, which the two core questions a round guarantee. The margin is several
standard deviations at each level (Beginner's définir, 170 against about 280), and the test failed
at Beginner before [F18](#f18)'s fix.

**Checked 2026-11-29, Phase 17:** nothing left. `docs/feature_architecture.md` no longer says one
in fifty.

<a id="t6"></a>
### T6. Two tests read the wall clock (Reviewer, Low)

- `QuizSessionTests.eachRoundsCompletionSendsItsQuestionCountAndNoScore` builds its quiz with
  the default `now` and expects the duration band "0-3s" after two rounds, 21 answers, and a
  second draw. Phase 6's and Phase 7's notes record the suite's time swinging from 129 to 228
  seconds on this Mac.
- `DailySessionQuizTests.finishingReschedulesTheReminderWhileItIsOn` finishes "at `.now`" with
  the real calendar and the default 18:00. Run after 18:00, today's reminder is left out because
  its time has passed, so the test passes with the done-day check deleted. Run across midnight,
  it fails.

**Fix.** Inject a fixed `now` and a calendar, as the quit test and the pure
`DailyReminderPlan` tests do.

**Fixed on `main` 2026-11-29, Phase 10:** the completion test takes a `TestClock`, and the
reschedule test finishes at 09:00 in Paris with a Paris store and the 18:00 default, so that deleting
the done-day check now fails it (checked by doing so).

<a id="t7"></a>
### T7. Shared state is restored unevenly, and six comments misstate what protects it (Reviewer, Low)

Eleven helpers set `Current.settings.quizLevel` and never restore it (`makeDeterministicQuiz`,
the `makeQuiz` and `started` helpers of the choice, sentence, recognition, Verb Essentials,
record, Speed Round, daily, and challenge suites, `QuizSessionTests.makeQuiz`, and
`AnswerDiagnosisTests.startedQuiz`), and those that restore it restore Elementary, where the
default is Beginner (`Settings.quizLevelDefault`). No test fails from it today, since each sets
the level it needs.

Six files open with "Nested in QuizTests so that its .serialized trait keeps these from racing
it over Current". Every one of these tests is synchronous and `@MainActor`, so no two
interleave, and nesting does not stop the top-level suites from leaving `Current` changed, which
is [T1](#t1). The answering helpers (`correctAnswer(for:)`, `answerAllCorrectly`) are written
four times, in `QuizTests`, `QuizSessionTests`, `QuizLeaderboardTests`, and `QuizScopeTests`,
and Phase 6's note records one copy once passing `extraLetters: nil` and failing on sortir.

**Fix.** [T1](#t1)'s trait, the helpers moved to `TestUtils.swift`, and the comments rewritten
to say what protects.

**Fixed on `main` 2026-11-28, Phase 1.** There were eleven such comments, not six. All eleven
now name the trait. `correctAnswer(for:)` had fifteen copies, not four. All of them became
`QuizQuestion.rightAnswer`, which conjugates in the question's own gender, and the identical
finishing helpers became `Quiz.answerRightly(count:)`, `finishRightly()`, `miss()`, and
`finishWrongly()`. Helpers that do something else, such as `finishMissingFirst`, stay in their
suites.

<a id="t8"></a>
### T8. What depends on the simulator's language and on today's data (Reviewer, Low)

The suite passes with the simulator in English, which this review confirmed before trusting the
run. By reading, these fail in French: `AnswerDiagnosisTests.theLinesReadInEnglish` (by design),
`DailyChallengeTests.aResultCountsItsOutcomes` and `theSharedTextIsTheApprovedOne`,
`QuizLevelTests.eachLevelHasAName`,
`GapSentenceTests.aCompoundTensesFrameMarksTheGenderBesideTheBlank`, and `LocalizationTests`.
Everything else compares `L.*` with `L.*`.

Six assertions hold today's counts with no comment saying so:
`MasteryTests.eachLevelShowsItsBandsPatterns` ([46, 223, 368, 901]),
`theVerbsAreTheBandsMostUsedIrregularVerbs`, `spellingChangeModelsShowOnlyTheirChangedCells`,
`ModelPracticeTests.aModelIsItsTenMostFrequentAskableVerbs`, and
`theListIsTheModelsPracticedAloneByUse`. A fix to `verbs.xml` breaks them without a bug.

The scheme's test action already sets the language to `en` and the region to `US`
(`Conjuguer.xcscheme:29-30`), so `run_tests.sh`, which builds the scheme, runs in English
whatever the simulator's language. Whether a raw `xcodebuild` honors the scheme's setting was
not tried.

**Fix.** Try it once with the simulator in French, and say in `CLAUDE.md` § Build and Test
Commands what was found, so that the Closing's warning about the simulator's language is either
retired or kept with its reason. Mark the counts as tripwires in a comment, as the browse fixes'
Phase 13 did for its own.

**Fixed on `main` 2026-11-29, Phase 17.** With the Conjuguer iPhone set to French (`AppleLanguages`
fr-FR, `AppleLocale` fr_FR), the full suite passed through `run_tests.sh`, and a raw `xcodebuild
test -scheme Conjuguer` passed the language-tied suites. Only `-testLanguage fr -testRegion FR`
failed them (eight tests, as they should). So the scheme's English wins either way, and
`CLAUDE.md` § Build and Test Commands says so. The simulator is back in English. The five count
tests carry tripwire comments. `eachLevelShowsItsBandsPatterns` holds 895 at Advanced, not 901,
since Phase 16's orphaned pattern.

<a id="t9"></a>
### T9. What has no test (Reviewer, Low)

- **A record written in an earlier shape.** `PracticeRecord.Entry`'s comment warns that a field
  added without being optional empties every learner's record. The only test is an
  encode-then-decode round trip, which passes whatever the fields are. `QuizHubTests` does pin
  `LastQuizResult`'s stored JSON, so the pattern exists. Pin one literal each for
  `PracticeRecord`, `DailyStreak`, and `DailyChallengeResult`. **`PracticeRecord`'s fixed on
  `main` 2026-11-28, Phase 4:** `aRecordWrittenBeforeTheMissedCellStillDecodes`. The other two
  remain. **Fixed on `main` 2026-11-29, Phase 17:** `StoredShapeTests` pins today's JSON of the
  practice record (every field of an entry), the streak, the challenge results, and the quizzes
  in progress, read through `getCodable` as the store reads them. Renaming an outcome's raw value
  failed it.
- **Grading under the masculine and "both" settings.** `ConjugationResultTests.gradesAnswer`
  builds every answer with `.feminine`. **Fixed on `main` 2026-11-28, Phase 3:**
  `gradesUnderEveryGenderSetting`.
- **The catalogs.** No test checks that every key has a translated French value, that French
  punctuation carries U+202F, or that specifiers agree. This review ran those checks by script,
  and they pass, apart from two accessors older than the port, `Info.purposeAndUseHeading` and
  `Info.purposeAndUseText` (`L.swift:762-768`), which have no catalog entry and no caller.
  **Fixed on `main` 2026-11-29, Phase 15:** `LocalizationCatalogTests`, and the two accessors are
  gone.
- **The content's elision and gender.** `scripts/gap_sentences.py check` sees only a pronoun
  subject, tests nothing about "je {a…}" against "j’{a…}", does not compare a `gender` key with
  the sentence's subject, and prints "0 problems" without checking forms when
  `corpus/working/conjugations.json` is absent. A reviewer's script over all 750 sentences and 66
  items found no such error today. `docs/feature_architecture.md` § Phrases à trous says the
  script checks "the person against the subject". **Fixed on `main` 2026-11-29, Phase 9:**
  the script compares a gender key with the nearest word before the braces that shows one, checks
  elision against `verbs.xml`'s aspirated h, no longer takes an object nous or vous for a subject
  (five false reports, there since Phase 18), and says when it skipped its form checks.
  `GapSentenceTests.theWordBeforeTheBlankElidesAsFrenchDoes` holds the elision too.
- **The Speed Round across batches.** `QuizDraw.speedRoundQuestions` keeps `lastVerbByItem`
  within one call, so a pattern can be asked of the same verb at the end of one batch and the
  start of the next. `aPatternAsksAnotherVerbOfTheBandEachTime` draws one batch.
  `docs/feature_architecture.md` § Speed Round says each item is asked once before any is asked
  again "across batches too", which holds only for "never twice running". **Fixed on `main`
  2026-11-29, Phase 17, in the code rather than the doc:** a batch is drawn after the session's
  questions so far, finishes the cycle the batch before left open, and gives each pattern a verb
  other than its last. `itemsComeRoundInTurnAndNeverTwiceRunningAcrossBatches` (seven items,
  three batches, twenty seeds) and `theSessionKeepsItsItemsInTurnAcrossBatches` failed before.
- **The hub's rows.** `QuizRecordSession.hubDetail` is private to the view file, and
  `QuizHubTests` tests only `LastQuizResult`. **Fixed on `main` 2026-11-29, Phase 11:**
  `QuizHubRowTests`.
- **What [L1](#l1) and [L2](#l2) turn on.** No test reads `missedItems()` after a right
  re-ask, and none reads the record's entry after a repaired diagnosis.
  `aRightReaskEarnsHalfPointsAndCountsApart` and `aRightRepairEarnsHalfPoints` check points.
  **Fixed on `main` 2026-11-28, Phase 4:** `aRightReaskLeavesTheMissInMyMistakes` and
  `aRepairedDiagnosisCountsAsAMissInTheRecord`.
- **The challenge's key around midnight and across a change of time zone**, the choice
  question's exclusion over more than one Ten More, `DailyChallenge.draw` when all twenty
  attempts repeat a verb, and a mixed model practice whose known models change between rounds.
  **Fixed on `main` 2026-11-29, Phase 17,** each seen failing with its rule taken out:
  `aKeyIsTheLearnersDayAndALinkCrossesTimeZones` (`Key(date:level:calendar:)` and
  `opensFromALink(on:calendar:)` take a calendar for it), `everyRoundOfASessionAsksAChoiceNotYetAsked`
  (ten rounds, twenty seeds), `aDrawThatRepeatsAVerbIsRedrawnTwentyTimesAtMost` (the loop is
  `DailyChallenge.firstDrawOfDistinctVerbs`, given a draw), and
  `aMixedRoundTakesTheModelsKnownWhenItIsDrawn`. The time-zone test found that the link's three
  days do not quite span the world: fourteen hours ahead of UTC and eleven behind are two dates
  apart for an hour each day. The comment that said the window spans every time zone now says
  that.
- **The fixture default.** `Quiz.drawQuestions` and `SpeedRound.items(from:)` read
  `UserDefaults.standard`'s `CONJUGUER_QUIZ_FIXTURE` in DEBUG with no guard for unit tests. The
  test host reads the simulator's defaults, so a value left by a session's `defaults write`
  would swap a fixture into the suite's draws. Konjugieren's journal records that happening.
  **Fixed on `main` 2026-11-28, Phase 1:** `Quiz.fixtureName` reads the key through
  `Current.getterSetter`, which is a fake under unit tests.
- **Whether every pattern can be drawn.** No test shows that each of the 901 Advanced patterns
  is reachable by some slot, pool, and band verb, which The Keystone achievement assumes.
  **Fixed on `main` 2026-11-29, Phase 17:** `everyPatternTheMasteryPageShowsCanBeDrawn`, at every
  level, about three seconds. All 895 are reachable. With irregular futur stems' pool taken out of
  the futur and the conditionnel, 240 patterns at Elementary had no verb.

## Konjugieren's Findings, Checked Here

Konjugieren's code got the same review, in
[`../Konjugieren/plans/pedagogy_fixes.md`](../../Konjugieren/plans/pedagogy_fixes.md), with 62
findings. Each was checked against Conjuguer's code after this review's own findings were
written. "Carried over" means the defect is here too, "French form" that its counterpart is,
and "Did not" that the port does it differently. Konjugieren was not changed.

### What the Learner Is Taught

| Theirs | Verdict | Here |
|---|---|---|
| L1, conjugations German lacks | Mostly did not: the data marks defective cells and every draw reads them | [F5](#f5), [F20](#f20) are the two holes |
| L2, a right re-ask and My Mistakes | Carried over | [L1](#l1) |
| L3, a repaired diagnosis counts as right | Carried over | [L2](#l2) |
| L4, grammatical errors called slips | French form. The digraph's minimum does not apply | [L15](#l15) |
| L5, an answer credits a key conjugation it never showed | Carried over, and wider in French | [F6](#f6) |
| L6, two reveals master a verb | Carried over | [L3](#l3) |
| L7, a page opened erases the record | Carried over | [L4](#l4) |
| L8, untrue diagnoses | The mechanism did not: no check here runs before the cell check and hides a real cell. French has untrue lines of its own | [F4](#f4), [F7](#f7), [F13](#f13) |
| L9, a round asks the same question twice | Did not: `AskedCell` and `freshVerb` keep a round's cells distinct | |
| L10, a custom quiz lifts the level's restrictions | Did not: a level restricts only tenses here | |
| L11, the mix holds for the draw, not the round | Partly: the choice question does not break it, due items do | [L16](#l16) |
| L12, a quit challenge retaken | Carried over | [L7](#l7) |
| L13, "the same on every device" | Carried over | [T2](#t2) |
| L14, the choice's coin flip and its English | Carried over, and the English tells more in French | [L6](#l6), [L9](#l9) |
| L15, the Speed Round's clock counts ticks | Carried over | [L13](#l13) |
| L16, due items in a ranked round | Carried over | [L9](#l9) |
| L17, the reminder's count | Carried over | [L12](#l12) |
| L18, small points in the sentences | French form | [L19](#l19), [F16](#f16), [F21](#f21) |
| L19, a dismissed card hides its items | Carried over | [L17](#l17) |
| L20, the correction marks an accepted digraph | French form: an accepted 1990 letter | [L18](#l18) |
| L21, the frame's own word is wrong | Partly: the "!" only | [F10](#f10) |

### Correctness and Privacy

| Theirs | Verdict | Here |
|---|---|---|
| C1, reminder reschedules unordered | Carried over | [C7](#c7) |
| C2, the store keeps its launch calendar | Did not: the store is autoupdating | [C5](#c5) is a different calendar defect |
| C3, a session across midnight | Carried over | [C6](#c6) |
| C4, the Swiss region in recognition | Does not apply, and no French counterpart was found | |
| C5, an undecodable record replaced | Carried over | [C8](#c8) |
| C6, the injected clock reaches only the streak | Did not: `Quiz` passes `now()` throughout, bar the Live Activity's display | [S1](#s1) |
| C7, smaller holes in the challenge | Carried over, all four | [L8](#l8), [C1](#c1) |
| C8, the cap and the QR code | Carried over, with a cap of 50 | [C9](#c9) |
| C9, a shared My Verbs carries recent lookups | Carried over | [C9](#c9) |
| P1, a one-verb group's quiz names its verb | The key did not: `model` is sent for every model. The count did | [P1](#p1) |
| P2, Share left open on a correction's link | Did not: no share signal here names a model | |
| P3, a second round of My Mistakes | Carried over | [P3](#p3) |
| P4, sources that follow accuracy | Carried over | [P2](#p2) |
| P5, P6, P10, staged paragraphs and a comment | Did not: the paragraphs here hold | |
| P7, "(not which)" | Partly: untrue of the three fixed lists | [P4](#p4) |
| P8, Decision 5 held by vigilance | Carried over | [P5](#p5) |
| P9, the analytics vocabulary decides behavior | Carried over, at two sites | [P6](#p6) |

### Docs, Structure, and Tests

| Theirs | Verdict | Here |
|---|---|---|
| G1, G2, G4, docs and comments the code qualifies | Partly | [G1](#g1), [L5](#l5) |
| G3, `release.md` lacks the Camera's QR check | Carried over | [G2](#g2) |
| G5, `StandardVariants` keyed by unchecked strings | Partly | [G4](#g4) |
| S1, every mode a parallel path | Partly, milder: one exhaustive switch for the draw | [S1](#s1) |
| S2, `QuizView` is three things | Partly: the cards already share one modifier | [S2](#s2) |
| S3, the kind and its fields can disagree | Partly: the cases carry their state | [S1](#s1) |
| S4, S5, one rule written several times | French form | [S3](#s3) |
| S6, S7, the exclusion keys and Reset Practice in a view | Did not | |
| S8, small things | Partly: the widget's generator | [S3](#s3) |
| T1, tests of a count the code no longer guarantees | Partly: a leaked due item breaks them, the choice does not | [T1](#t1) |
| T2, determinism tests | Partly: the challenge's draw is unpinned, the verb of the day's is pinned | [T2](#t2) |
| T3, T4, single-seed tests and tests that cannot fail | Partly, with different tests | [T3](#t3), [T4](#t4), [T6](#t6) |
| T5, T6, corpus-tied counts and shared state | Carried over | [T8](#t8), [T1](#t1), [T7](#t7) |
| T7, the suite depends on the simulator's language | Did not: the scheme's test action is already English | [T8](#t8) |
| T8, both content checks fold ß | Did not: accents are compared exactly. The duplicated loop did | [S3](#s3) |
| T9, what has no test | Carried over | [T9](#t9) |

### What Each Review Found That the Other Did Not

Of Konjugieren's 62 findings, 30 carried over whole or in a French form, 19 in part, and 13 not
at all. Ten of those that carried over were found here only through this comparison
([Method](#method)), which is the argument for making it.

This review found what Konjugieren's could not, because it is French: the subjonctif's missing
stems ([F1](#f1)), que ([F2](#f2)), the agreement cases ([F4](#f4), [F7](#f7), [F12](#f12)),
the auxiliaries ([F13](#f13)), the il form's weakness as a key ([F6](#f6)), the weight of
French's many compound tenses ([F17](#f17)), and the authored French ([F14](#f14) to
[F16](#f16)). It also found things that are not French and that Konjugieren's review does not
have: the hub across midnight ([C1](#c1)), a link during a sheet's quiz ([C2](#c2)) and under
onboarding ([C3](#c3)), the empty Return ([C4](#c4)), the streak's calendar ([C5](#c5)), a set
over a collection asking each student's band ([L14](#l14)), the mastered text against the rule
([L5](#l5)), a record session's duration ([P3](#p3)), the SDK's defaults ([P7](#p7)), the
correction's voice under VoiceOver ([I1](#i1)), and the record leaking between suites
([T1](#t1)). The Closing says which of those would carry over there.

## Decisions for Josh

Each was a question the code cannot settle. **Josh answered all twenty-three on 2026-11-27**,
and the answer follows each decision. The options are kept so that a later reader can see what
was weighed. Where he had ruled on the same question for Konjugieren that day, the option he
chose there is marked **(Konjugieren)**. Build to the answer. Where an answer leaves a list or a
line for Josh to review, the phase says so, and its session brings him that before building on
it. Where an answer does not settle a question that comes up, the session asks him, does not
guess, and records his answer and its date under the decision here and in the phase's **How it
differed**.

<a id="d1"></a>
**D1. When does a miss leave My Mistakes?** ([L1](#l1))

- (a) On a right answer that is neither a re-ask nor a repaired second attempt: in a later
  question on the same item, or in My Mistakes itself. **(Konjugieren)**
- (b) As now, on any right answer, the re-ask's included.

**Answered (Josh, 2026-11-27): (a).** A right re-ask and a right second attempt, a slip's included,
leave the miss on the list.

**Added (Josh, 2026-11-28), with [D6](#d6):** where the record remembers a key conjugation's
missed cell, only a right first answer on that cell clears the miss. A right "je fais" after a
missed "vous faites" may raise faire's présent, but faire stays in My Mistakes.

<a id="d2"></a>
**D2. What does a repaired diagnosis do to the record?** ([L2](#l2))

- (a) It counts as wrong: the item starts over and enters My Mistakes. The half points stay. A
  slip's repair still counts as right, once [L15](#l15) has made a slip mean a typing slip.
  **(Konjugieren)**
- (b) It counts as neither: the item keeps its box and its due date, and enters My Mistakes.
- (c) As now, it counts as right.

**Answered (Josh, 2026-11-27): (a).**

<a id="d3"></a>
**D3. How far can the review card raise an item, and what does dismissing it do?**
([L3](#l3), [L17](#l17))

- (a) A reveal raises an item no further than the second box, so that only a typed answer
  reaches mastery, and an item already there is rescheduled at its own box. A card dismissed
  unrevealed is hidden for the day, and its items stay due for Review and the daily session.
  **(Konjugieren)**
- (b) After the reveal the card asks "Knew them" or "Didn't", and only the first raises.
- (c) A reveal reschedules and never raises.
- (d) As now.

**Answered (Josh, 2026-11-27): (a).** This replaces the browse plan's rules that a revealed card
always moves an item up and that a dismissal snoozes it.

<a id="d4"></a>
**D4. When does opening a verb's page send its key conjugations back to the first box?**
([L4](#l4), [P6](#p6))

- (a) Only from search, the one route that says "I had to look this up". Every other route
  enters a verb's items if they are new and demotes nothing. The Mastery page's verbs can then
  link to their pages. **(Konjugieren)**
- (b) Never. A lookup only enters items that are not yet in the record.
- (c) From any route, but one box down.
- (d) As now.

**Answered (Josh, 2026-11-27): (a).** This replaces his earlier rulings, the widget's of 2026-11-25
included. Test Me's right answers can then raise an item.

<a id="d5"></a>
**D5. What does "mastered" mean?** ([L5](#l5))

- (a) What the code does: an item that has reached the third box, until a wrong answer. The
  text changes to say so, in both languages, for Josh to review.
- (b) What the text says: an item whose next review is a week or more away. An item that comes
  due falls back to "learning" until it is answered, on the Mastery page, in the Speed Round's
  pool, and for achievements not yet earned.
- (c) In between: mastered at the third box, and back to learning once it is overdue by more
  than its own interval.

**Answered (Josh, 2026-11-27): (a).** The Mastery page's introduction and the Speed Round's locked
line are rewritten in both languages for him to review, and they say that a lookup from search
starts a form over ([D4](#d4)).

<a id="d6"></a>
**D6. Which cell does an irregular verb's key conjugation ask back, and which answers raise it?**
([F6](#f6))

- (a) The record remembers the cell last missed for each key conjugation, as an optional field.
  Review and My Mistakes ask that cell, and the il form when there is none. A wrong answer on
  any cell of the stem still sends the item back. A right answer raises it only on a cell that
  shows what the il form shows or more: for the présent, a person of the présent or the
  impératif (not the imparfait, the subjonctif, or the participe présent), and for the passé
  composé, a cell with its auxiliary. This is Konjugieren's ruling with the missed cell added.
- (b) Split the présent: an irregular verb whose présent has more than one stem gets an item
  for each (the singular, nous and vous, ils), each asked and mastered on its own. The Mastery
  page, the achievements, and the stored keys change with it.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** The field is optional, so that a record written before it
still decodes.

<a id="d7"></a>
**D7. Should Verb Essentials reach a verb's second présent stem?** ([F6](#f6))

- (a) A fourth blank, the ils présent, for a verb whose présent has a stem the il form does not
  show (boivent, viennent, plaignent, font), in Verb Essentials and in a model's practice. The
  verb page's three key conjugations stay as Josh chose them on 2026-11-22.
- (b) The fourth blank in a model's practice only.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** Which verbs have "a stem the il form does not show" is read
from the data, and the session brings Josh the list of models it finds before building on it.
**Josh approved the list on 2026-11-28**, as Phase 7 read it: 240 of Verb Essentials' 307 verbs,
in 49 of 68 models, those whose ils stem is not the il form less a t, d, or e, compared on each
form's first spelling. Croire, voir, fuir, and mourir, whose hidden stem is the nous one, stay at
three. Within partir's model, dormir and servir have the fourth blank and partir does not. He also
chose the row's place: after the il présent, vient · viennent · est venu · viendra.

<a id="d8"></a>
**D8. Should the subjonctif's frame show que?** ([F2](#f2))

Stripping a typed "que" is not in question: this plan does it either way.

- (a) Yes: `que je ______`, `qu’il ______`, as French tables print it, with VoiceOver saying it.
- (b) No: the frame stays `je ______`, and a typed que is forgiven.

**Answered (Josh, 2026-11-27): (a).**

<a id="d9"></a>
**D9. Which of these should grade as right?** ([F7](#f7), [F9](#f9), [F12](#f12), [F13](#f13))

Each is correct French that the quiz marks wrong today. Any not chosen stays wrong, and is then
named by a line of its own where it now gets "Almost!" or a false line.

- (a) "vous êtes allée", a singular agreement with vous.
- (b) "allée", "allés", or "allées" for a participe passé question, with the masculine singular
  shown beside the checkmark.
- (c) "oe" for œ, with œ shown beside the checkmark.
- (d) Avoir for monter, descendre, sortir, rentrer, retourner, and demeurer, as for passer.

**Answered (Josh, 2026-11-27): all four.** For (d), the participle does not agree with avoir, as
for passer. On 2026-11-28 he added remonter, redescendre, and ressortir to (d), and, for (b), a
list of verbs whose participle never agrees, so that "étée" is not accepted. The session checks each of the six against a dictionary and tells Josh if one of them
does not take avoir in standard use.
Phase 3 checked them in Wiktionnaire on 2026-11-28: all six take avoir in standard use, demeurer
only in the sense of to live.

<a id="d10"></a>
**D10. How strict is grading with the pronouns a learner types?** ([F11](#f11))

- (a) A wrong elision or a dropped reflexive ("je ai parlé", "j’parle", "je souviens") earns one
  more try with a line that names it, for Josh to review in both languages. Under [D2](#d2) the
  repair then counts as [D2](#d2) says.
- (b) Wrong at once.
- (c) As now: accepted, since the quiz asks the verb and not the pronoun.

**Answered (Josh, 2026-11-27): (a).** On 2026-11-28 he chose the lines: "Before a vowel or a mute
h, je becomes j’." / "Devant une voyelle ou un h muet, je s’élide en j’."; "Je becomes j’ only
before a vowel or a mute h." / "Je ne s’élide en j’ que devant une voyelle ou un h muet."; "The h of
haïr is aspirated, so je does not elide." / "Le h de haïr est aspiré : je ne s’élide pas."; and
"Se souvenir is pronominal, so its reflexive pronoun cannot be left out." / "Se souvenir est
pronominal : son pronom réfléchi ne peut pas être omis."

<a id="d11"></a>
**D11. Which changes to the authored content?** ([L6](#l6), [F14](#f14), [F15](#f15), [F16](#f16))

- (a) A choice question's English shows after the choice, with the reason. **(Konjugieren)**
- (b) The three history-book passé simple items go, the three story items get a frame that is
  already in the passé simple, and the reason is narrowed to a literary narrative.
- (c) "Pourriez-vous" and "Sauriez-vous" are replaced by items whose indicatif is plainly curt.
- (d) The 35 subjonctif sentences whose blank is also the indicatif are redrafted with a person
  or verb that tells the two apart, and the script warns of any new one.

Josh reviews every new or redrafted item before it ships, as he reviewed the originals.

**Answered (Josh, 2026-11-27): all four.** (a) to (c) built in Phase 8 on 2026-11-28, with eight
items awaiting his review; (d) is Phase 9's. (d) built in Phase 9 on 2026-11-29, with 43 sentences and two
choice items in [`sentence_redrafts.md`](sentence_redrafts.md), which he approved the same day.

<a id="d12"></a>
**D12. Should the auxiliary-only tenses be weighted as a class at Advanced?** ([F17](#f17))

- (a) Yes: together they weigh what one ordinary tense does or a little more (say 3 of the
  round's weights, against 8 of 30 now), shared among the eight.
- (b) Halve them: every other weight doubles, so the eight weigh 8 of 52.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** The session proposes the weights and shows what an Advanced
round then asks over many seeds, and Josh approves them before they ship.

**Proposed, Phase 6 (2026-11-28), and committed by Josh the same day without a change:** the eight share a weight of 3 when more
than three are asked, and every other weight is multiplied by their number, eight, so Advanced's
weights total 200: présent and passé composé 24 each, a two 16, a participle 8, and each of the
eight 3. Over 600 seeded Advanced rounds of nine, the eight went from 1,487 of 5,400 questions
(27.5%) to 623 (11.5%), and with the passé composé from 37% to 23%. The présent rose from 531 to
628, the passé simple from 395 to 444, the subjonctif imparfait from 354 to 449. Intermediate's
two keep their 1 each.

<a id="d13"></a>
**D13. What does a default quiz's first round hold?** ([L9](#l9), [L16](#l16))

- (a) No due items in the first round, which is the ranked one. Ten More, the daily session,
  and Review ask them. The mix is a promise about the whole round of ten. The choice question
  stays and its ten points count. **(Konjugieren)**
- (b) As (a), and the choice question's points are left out of the posted score.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** This narrows his ruling of 2026-11-23 that a default round
mixes in up to three due items: the first round has none.

<a id="d14"></a>
**D14. When is a challenge taken?** ([L7](#l7))

- (a) From its first answer. Quitting it, or leaving the app during it, ends it with the
  unanswered questions counted wrong. **(Konjugieren)**
- (b) It may be taken again after a quit, and a result reached that way cannot be shared.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** Built in Phase 8 on 2026-11-28. Leaving the app means
reaching the background, and a challenge left before its first answer is not taken.

<a id="d15"></a>
**D15. Must a challenge link mean the same five questions across versions of the app?**
([T2](#t2))

- (a) No: "the same within a version". The docs say so, the link carries a content version, and
  the app says when a friend's link comes from another one. A golden test makes any change to
  the draw deliberate. **(Konjugieren)**
- (b) Yes, by freezing a versioned list of verbs for each level, so that a change to `verbs.xml`
  leaves challenges alone.
- (c) Yes, by putting the five questions in the link.

**Answered (Josh, 2026-11-27): (a).** Built in Phase 8 on 2026-11-28, with the version derived
from what the draw reads rather than bumped by hand.

<a id="d16"></a>
**D16. Which of these smaller rulings?** ([L8](#l8), [L10](#l10), [L11](#l11))

- (a) A challenge link opens only yesterday's, today's, or tomorrow's challenge by the device's
  date, and a result is kept for a week, not for the newest twelve.
- (b) The quiz widget asks a cell of the challenge's first verb other than the challenge's own,
  so that it never shows an answer the challenge then asks.
- (c) A miss in a round's last two questions is not re-asked in the round. The record already
  makes it due.
- (d) In Name the Conjugation, the person counts as a right part only together with a right
  tense.

**Answered (Josh, 2026-11-27): all four.** (d) was built in Phase 7 on 2026-11-28, and (a) and (b)
in Phase 8 the same day. (c) changes Phase 7's "re-asked before the results": a
miss on question 9 or 10 waits for the record. (c) was built in Phase 10 on 2026-11-29.

<a id="d17"></a>
**D17. Does leaving the app pause the Speed Round?** ([L13](#l13))

- (a) No. The minute is a minute, measured in time and not in ticks. **(Konjugieren)**
- (b) Yes, on purpose: the round pauses when the app is not active, and says so.

**Answered (Josh, 2026-11-27): (a).** On 2026-11-29 Josh chose that every quiz clock measures
time, not only the Speed Round's: time away counts, and a held answer and a round's results stop
it. Built in Phase 10.

<a id="d18"></a>
**D18. Which privacy rulings?** ([P2](#p2), [P3](#p3), [P7](#p7), [P8](#p8))

- (a) `mistakes`, `quizCorrection`, `speedRound`, and `modelMixed` are surfaces, not accuracy,
  and stay. The ruling is recorded here and the staged text says what each implies.
  **(Konjugieren)**
- (b) A Review or My Mistakes session sends one `quizCompletion`, at its first round, and no
  `duration`. **(Konjugieren, for the first half)**
- (c) The policy names TelemetryDeck's default parameters. Not chosen means the session turns
  off those that `TelemetryDeck.Config` allows and brings Josh the list.
- (d) Reset Practice also resets the Game Center achievements. Not chosen means the Settings
  text and the policy say that achievements already earned stay.

**Answered (Josh, 2026-11-27): all four.** So the four sources stay, a record session sends one
completion and no duration, the policy names the SDK's defaults, and Reset Practice resets the
achievements too, which its alert must then say. (a), (b), and (d) built in Phase 13, 2026-11-29;
(c) built in Phase 14, 2026-11-29.

<a id="d19"></a>
**D19. Which verbs does a set shared over a collection ask?** ([L14](#l14))

- (a) The sharer's: the set always carries the sharer's level when its verbs are a collection,
  so every student is asked that band first.
- (b) The whole collection, with no band, for a set. A collection's own quiz keeps the
  learner's band.
- (c) As now, each student's own band, with the docs corrected.

**Answered (Josh, 2026-11-27): (a).**

<a id="d20"></a>
**D20. What does a shared list carry, and how long may it be?** ([C9](#c9))

- (a) A shared My Verbs carries the starred verbs alone. A QR code carries up to 30 verbs and a
  link up to 100, and the QR screen says so when the list is longer than its code carries.
  **(Konjugieren)**
- (b) The starred verbs alone, and the cap stays at 50 for both.
- (c) As now, with the menu saying how many verbs go and how many were left out.

**Answered (Josh, 2026-11-27): (a).**

<a id="d21"></a>
**D21. What does a link do while a sheet's quiz is under way?** ([C2](#c2))

Either way the sheet's quiz ends properly: `quizQuit` is sent, what was answered is kept, and
the timer stops.

- (a) The link waits: it opens when the quiz is quit or finished, as a `quiz/start` link is
  ignored while the tab's quiz runs.
- (b) The link replaces the quiz at once.
- (c) The app asks, with an alert, before closing the quiz.

**Answered (Josh, 2026-11-27): (a).**

<a id="d22"></a>
**D22. Which French word for which thing?** ([I5](#i5))

- (a) "Série" for the streak alone. A round of model practice and of Verb Essentials is a
  "manche", as the Speed Round's is. A practice set is a "fiche d’exercices".
- (b) "Série" for the streak and for the practice set ("série d’exercices"), and "manche" for a
  round.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).** He reviews each changed line. Built in Phase 15,
2026-11-29.

<a id="d23"></a>
**D23. What of a pronominal verb's passé surcomposé?** ([F20](#f20))

- (a) The quiz stops asking it: the draw leaves pronominal verbs out of that tense. The verb
  page and the conjugator are left alone.
- (b) The conjugator learns the form, so that the page and the quiz are both right.
- (c) As now.

**Answered (Josh, 2026-11-27): (a).**

## How to Work This Plan

**Choosing a phase.** Take the lowest-numbered phase that is not done and whose dependencies
are done. Each phase names its dependencies. Phase 1 comes first because every later phase adds
tests to suites it repairs. If a phase proves too large for one session, split it, say so in its
row, and leave the remainder "Partly done".

**Find code by name.** Every finding gives a type and a function with its line. The line is that
of `945e5e9` and will drift as phases land.

**A finding labelled Suspected or Reviewer is not yet a fact.** Confirm it in the code, or by
running something, before fixing it. If it turns out not to be real, say so under the finding
and in **How it differed**, and move on.

**Ask Josh rather than guess.** His answers of 2026-11-27 are under
[Decisions for Josh](#decisions-for-josh), and each phase restates the ones it builds. Where an
answer does not settle a question that comes up, ask him before building the part that depends
on it, and record his answer and its date in **How it differed** and under the decision.

**What this plan leaves to you.** The phases say what to fix and what must hold afterward. Each
finding suggests a fix, and a better one is welcome. Record in **How it differed** anything that
departs from the phase as written. A later session relies on that note more than on the phase
text.

**Every phase finishes the same way.**

1. Each fix gets a test that fails without it, following `.claude/rules/swift_testing.md`. Run
   the new test against the old code first and see it fail. Where a property is guaranteed by
   construction, test it over many seeds or on a pool small enough that chance cannot pass it
   ([T3](#t3) is what happens otherwise). Inject dates, and do not read the wall clock.
2. Build and run the suite with the `ios-build-verify` skill, as `CLAUDE.md` describes. **Read
   the run's test count, not only its exit status.** The baseline at `945e5e9` is 1,077 tests in
   100 suites, all passing, with Conjuguer's iPhone simulator in English.
3. Run `swiftlint lint --strict` on the Swift files you changed. The pre-commit hook does the
   same to staged files, and `CLAUDE.md` § Linting names the rule that bounces most commits.
4. For a change a learner can see, launch the app and look, following the `verify-in-simulator`
   skill: on the iPhone in French and in English, and on the iPad in English. **Use only
   Conjuguer's own simulators**, "Conjuguer iPhone 17"
   (`AD93C7DA-EB19-4969-9291-44B92B66C3D9`) and "Conjuguer iPad Pro 11"
   (`2BD23264-485B-458D-9B00-895F29CED397`), and name the UDID in every `simctl` command. Boot
   the iPad only for its check and shut it down after. Never restart CoreSimulator without
   asking Josh. Do not erase the app's data on these simulators: the practice record there is
   what earlier checks built. The quiz's `CONJUGUER_QUIZ_FIXTURE` default gives fixed questions.
   Remove the default afterward ([T9](#t9) says why). Say in **How it differed** what was tried
   on each device.
5. Localize any new or changed string in English and French, following
   `.claude/rules/localization_catalog.md`, French punctuation included. **Josh reviews every
   new or changed line a learner reads, in both languages, before it ships.** A new state needs
   a VoiceOver announcement a learner can act on ([`docs/voiceover.md`](../docs/voiceover.md)).
6. A change to a signal, a parameter, or a value is staged in
   [`docs/privacy_policy_pending.md`](../docs/privacy_policy_pending.md) in both languages and
   reflected in [`docs/feature_architecture.md`](../docs/feature_architecture.md) § Analytics. No
   signal may carry an answer, a score, a count of right or wrong answers, or a verb.
7. Update [`docs/project_structure.md`](../docs/project_structure.md) for new, renamed, or
   repurposed files, correct any other doc the fix makes untrue ([G1](#g1) lists those already
   untrue), keep the `verify-in-simulator` skill's identifier table true, and run
   `python3 scripts/check_docs.py`. A task left for release time goes in
   [`docs/release.md`](../docs/release.md).
8. Under each finding fixed, in this file, add a line saying it was fixed on `main`, with the
   date and the phase, and how if not as suggested. Fill in the Status row with "Awaiting Josh",
   write **How it differed**, and append a journal entry to `docs/blog_notes.md`.
9. **Stop before git.** Do not run `git add`, `git commit`, or `git push`. Tell Josh what
   changed and how to try it: which screens to open, and what to type or tap. When he says he
   has tried it and to commit, commit and push to `main`, set the row to "Done", and record the
   hash in the Commit cell with a one-line follow-up commit, since a commit cannot contain its
   own hash. This holds for every phase and the Closing.

**A probe is not a test.** A temporary suite that prints what the code does is a good way to
confirm a finding. Delete it before the phase's final run.

**Subagents.** No phase needs them. A session that drafts sentences or choice items with
subagents (Phases 8 and 9) uses Sonnet for the drafting, as the pedagogy plan decided, runs the
machine check itself, and reads every draft before Josh does.

**No release before 2027.** Everything accumulates on `main`. Nothing here has reached a
learner, so no stored format needs a migration unless the code already promises one. A new
field of a stored record is optional all the same ([C8](#c8)).

**Conjuguer only.** Do not port a fix to Konjugieren or Conjugar. The Closing lists what would
carry over.

## Decisions Already Made

These bound the fixes. Each is Josh's, with its date, from the pedagogy plan and the browse
fixes.

- **Practice, not examination** (Decision 2). Where a choice between the two arises, choose
  practice.
- **No signal carries an answer, a score, a count of right or wrong answers, or a verb**
  (Decision 5).
- **Agreement with être stays required**, following the pronoun-gender setting, feminine by
  default (2026-11-22). [D9](#d9) adds two spellings of an agreement. It does not relax this.
- **The 1990 rectifications are accepted in the quiz only**, with the app's spelling shown
  beside the checkmark (2026-11-22).
- **A right second attempt and a right re-ask earn half points** (T1.6). No fix here changes
  points.
- **Re-ask once, not until correct** (T3.1).
- **Every class of diagnosis prompts a repair**, and one line serves the prompt and the
  correction. [D2](#d2) rules what the repair does to the record, not whether to prompt.
- **Levels are chosen, not earned** (T2.4).
- **The key conjugations are il's présent, passé composé, and futur** (2026-11-22), with a
  fourth item, the passé simple, that the card does not show (2026-11-23). The third group and
  aller are learned verb by verb, and the rest by pattern (2026-11-23).
- **A challenge is taken once**, and it asks no re-ask.
- **The Speed Round records nothing in the practice record**, and recognition and choice
  answers do not either.
- **Reset Practice keeps the challenge results** and clears the first opens (2026-11-25).
- **No "principal parts" and no "temps primitifs"**, in the interface or in a code name.

Josh's twenty-three answers of 2026-11-27 are under [Decisions for Josh](#decisions-for-josh).
Five of them replace an earlier ruling: [D3](#d3) the review card's, [D4](#d4) the lookup's,
[D13](#d13) the due items' place in a default quiz's first round, [D16](#d16) the re-ask before
the results, and [D18](#d18) what Reset Practice resets.

Defaults this plan chose without asking, because the review left one reasonable course. Josh
may overrule any of them:

- **[F2](#f2).** A typed "que" or "qu’" before a subjonctif is forgiven.
- **[F4](#f4).** The participles of se complaire, s’entre-nuire, and s’arroger do not agree
  with the subject, s’arroger's because tables print it so.
- **[F10](#f10).** The frame's own "!", typed into the blank, is forgiven.
- **[F18](#f18).** A pool is weighted by what the band holds.
- **[L15](#l15).** An edit inside the letters the conjugator marks irregular is not a slip, and
  the cell check takes the spellings grading takes.
- **[C6](#c6).** A daily session counts for the day it began.
- **[P1](#p1).** A scope whose verbs are a list, and a model's practice, send no question count.

## Phase 1: A Test World That Cleans Up After Itself

**Findings:** [T1](#t1), [T7](#t7). **Depends on:** nothing. **Decisions:** none.

- One scoping trait that installs a fresh `PracticeStore`, and saves and restores the quiz
  level, the pronoun gender, and the analytics double. Every suite that starts a `Quiz` takes
  it, and the `freshPractice()` and `restorePractice()` pairs go.
- The answering helpers move to `TestUtils.swift`, written once.
- The six "nested so that .serialized keeps these from racing" comments say what protects.
- A guard, in DEBUG, so that the unit-test world never reads `CONJUGUER_QUIZ_FIXTURE` from the
  simulator's defaults unless a test sets it ([T9](#t9)).

**Done when** `aQuitSendsTheQuestionReached…` ends with the shared record empty, the leak
reproduced first as [T1](#t1) describes; no suite sets the level without the trait; and the
suite passes when `QuizSessionTests` is run before `QuizDrawTests` and `QuizLevelTests` in one
process.

**Tell Josh he could try:** nothing on screen. The test count should not fall.

**How it differed:**

- **The trait also makes its tests take turns.** A scoping trait's setup and its test's body are
  separated by an await, so two suites running in parallel could each install a store and then
  run on the other's, and the save-and-restore would hand one test's store back to the world.
  `TestWorld` holds a turnstile (an actor) that admits one scoped test at a time, and a task-local
  flag lets `TestWorld.scope` nest inside a test without waiting on itself. A test that runs four
  scopes at once fails without the turnstile (four issues) and passes with it.
- **The trait sets the defaults as well as restoring them.** Each test starts at Beginner and
  the feminine gender (`Settings.quizLevelDefault`, `pronounGenderDefault`) with its own
  `AnalyticsSpy`, rather than at whatever the previous test left. The suites' own `withSpy`
  helpers still work and were left alone.
- **Where it applies.** `QuizTests` (and the sixteen suites nested in it), `DeeplinkTests` (and
  its nested practice-set suite), `QuizSessionTests`, `QuizDrawTests`, `QuizLevelTests`,
  `QuizScopeTests`, `AnswerDiagnosisTests`, `VerbCollectionTests`, and `QuizLiveActivityTests`.
  `RoutedSheetTests` and `LearnerVerbsTests` build worlds of their own and start no quiz, so they
  were left alone. Only `Quiz` writes `Current.practice`, so no unscoped suite reaches the record.
- **Kept seeded stores.** The Speed Round and achievement suites still install a store with
  mastered items, and the daily session suite one on Paris's calendar (`parisPractice()`). The
  trait puts the world's back. `DailySessionQuizTests` keeps one `defer` that turns the reminder
  off, a setting the trait does not cover.
- **The regression test is not the quit test's last line.** Under the trait, the quit test still
  fills the store it is given, so the plan's `#expect(Current.practice.dueItems().isEmpty)` would
  fail there. `TestWorldTests.aQuitAt1970LeavesTheRecordItFoundEmpty` runs the quit test in a
  nested scope and checks that the record around it is the same store and still empty.
- **The order, checked by a probe.** A temporary suite ran the quit test, then
  `halfOfEachQuizIsIrregular` and `noVerbOutsideTheCoreDominatesALevel` at each level, then
  `theDefaultQuizDrawsEachTenseAtItsWeight`, each in its own scope and in that order in one
  process, with the draw caches empty. It passed. It was deleted before the final run. (A first
  version of the probe also ran the dominance test at Beginner, which that test excludes on
  purpose. It failed on définir, 70 of 845 questions outside the core, which is [F18](#f18) and
  not the leak.)
- **The fixture guard** was done by routing all five reads through `Current.getterSetter` rather
  than by detecting the test host, so the app's own behavior is unchanged: in the simulator and
  on a device that is the standard defaults, as before. A test sets the key in the fake to draw
  a fixture. `TestWorldTests.aFixtureLeftInTheSimulatorsDefaultsIsNeverDrawn` failed against the
  old read of `UserDefaults.standard` and passes now.
- **Counts.** 1,082 tests in 102 suites, all passing, on Conjuguer's iPhone simulator. `HEAD`
  declares four fewer `@Test`s than the tree now does, and the four are `TestWorldTests`. No
  simulator check was needed, since nothing a learner sees changed.
- **Docs.** `.claude/rules/swift_testing.md` now describes the trait and the shared helpers in
  place of "serialize suites that share global state". `CLAUDE.md` points at it,
  `docs/project_structure.md` lists the two new files, and `docs/feature_architecture.md` says
  how the fixture is read.

## Phase 2: A Slip Is a Typing Slip

**Findings:** [L15](#l15), [L18](#l18), [F2](#f2) (the stripping), [F3](#f3), [F8](#f8),
[F10](#f10), [C4](#c4), [G4](#g4), and from [S3](#s3) the pronoun stripping. **Depends on:**
Phase 1. **Decisions:** none. Josh reviews one new line.

- One function returns a cell's accepted spellings: the conjugator's alternates and their
  `StandardVariants`. Grading, `AnswerSlip`, `AnswerDifference.nearest`, and the diagnoser's
  cell check call it. `Verb.conjugations(matching:)` keeps its strict behavior for search.
- `AnswerSlip` refuses an edit that falls inside the letters the conjugator writes in capitals
  for the asked cell.
- A participle that ends as the passé simple does ("ai finit", "ai dis", "a prit") gets a line
  of its own. Bring Josh the line in both languages before building on it.
- A leading "que " or "qu’" is stripped for the four subjonctif tenses, by a rule that grading
  and `ConjugationQuery` share. A trailing "!" or "." is stripped.
- absout and dissout are variants in the participe passé and the compound tenses only.
- `withGraveInFuturStem` reads gu and qu as consonants.
- `QuizView.submit()` ignores an empty Return.
- One test that every infinitive named in `StandardVariants` and in the diagnoser's lists is a
  verb.

**Done when** tests pin, each failing on the old code: "a prit", "prenent", "veus", and "fûmes"
for fîmes are not slips, and "parlon" still is; "connait" for tu connais gets the line
"connaît" gets; "ai finit" gets its new line; "connaitrons" for connaîtront has only its s
marked; "que je parle", "qu’il parle", and "que j’aie parlé" are right; "va !" is right;
"dissout" for je dissous is wrong; "lèguerai" is right with "léguerai" shown; and an empty
Return changes nothing.

**Tell Josh he could try:** the `slips` and `diagnoses` fixtures on the iPhone, typing the
answers above.

**How it differed:**

- **The line, chosen by Josh on 2026-11-28.** Of two drafts, he chose the one that names the
  error without giving the participle: "Finit is the passé simple, not the participe passé." /
  "Finit est le passé simple, et non le participe passé." (`Diagnosis.participleAsPasseSimple`).
  The other gave it ("The participe passé of finir is fini."), which would have made the repair a
  copy. The diagnosis (`participleAsPasséSimple`) fires when the typed participle is a singular
  passé simple of the verb that differs from the participle only in a final s or t: ai finit, ai
  dis, a prit, ai eut, suis partit, and finit alone for the participe passé. It runs after
  `missingAuxiliary`. A form that is also the participle agreed is the agreement's: `ai finis`
  gets "With avoir, the participle does not agree", since finis is fini's plural.
- **fûmes needed a rule of its own.** The conjugator writes faire's passé simple Fîmes, with the
  capital on the F, so the capital rule does not reach the î. In the passé simple and the
  subjonctif imparfait, a substitution among a, i, and u (accents aside) is not a slip, so fûmes
  and finâmes go to the correction while fimes is still a slip.
- **The capital rule reaches further than the plan said, as it did in Konjugieren.** A dropped
  accent on a capital is not a slip either, so `achete` for achÈte and `placa` for plaÇa left
  `AnswerSlipTests.earnsOneMoreTry`. The learner sees no change: the spelling-change diagnosis
  names both and gives the same second try. A deletion touches the capitals when dropping a
  capital would give the same word, since otherwise `prenent` passed by dropping the plain n of
  prenNent. An insertion touches them only between two capitals, so `prennnent` stays a slip. In a
  compound tense only the participle's capitals count, because the auxiliary's (SUis, aI) are
  être's and avoir's and would make every typo in them grammatical.
- **The shape of the one function.** `AnswerSpelling.acceptedSpellings(of:verb:tense:)` returns
  `AcceptedSpelling`s, the conjugator's alternates and then their variants, each variant in mixed
  case where its letters agree with its alternate's (plait keeps plaÎt's capital as plaIt), so the
  slip check can read capitals on a variant too. Grading, `AnswerSlip`, and
  `AnswerDifference.nearest` (which now takes the verb in place of `isReflexive`) read it. The cell
  check is `Verb.conjugations(matching:spelling: .graded)`; search keeps `.conjugator`, the default.
  Both of the diagnoser's cell checks, `otherCell` and `otherEntry`, use `.graded`.
- **What the graded cell check found besides connait.** `connaitrons` for ils connaîtront is now
  "That is the conjugation for nous." rather than a slip, and `dissout` for je dissous, once F3
  stopped accepting it, is "the conjugation for elle". `plait` for je plais is il's as well.
- **The correction shows a variant when it is nearer.** `connaitrons` is shown against connaitront
  with only its s and t marked, and `j'ai passées` against ai passé. A variant is shown in the
  capitals it kept, so connaitront has no red letter where connaîtront had none either.
- **The empty Return is refused in `Quiz.process` as well as in `QuizView.submit()`**, so that a
  test can pin it and no other caller can record "" as a miss. `normalized` drops a lone "!" too,
  so " ! " is empty.
- **G4's list of switch keys.** `StandardVariants.namedInfinitives` unions the sets and a literal
  list of the six infinitives the `switch`es name (surseoir, absoudre, dissoudre, interpeller,
  arguer, vouloir), which must be kept beside those switches by hand. Éclore's three doublets
  moved into a set, `circumflexDoublets`, and croître and jeûner into `keepCircumflexes`. The two
  diagnoser lists moved from the private `AnswerDiagnoser` to `AnswerDiagnosis`. The test passes on
  today's data, and failed when agneler was misspelled for a run.
- **The `slips` fixture grew from twelve questions to twenty-one**, adding prendre's and finir's
  passé composé, connaître's tu, dissoudre's je, faire's passé simple, connaître's futur,
  parler's subjonctif, aller's impératif, and léguer's futur, so the phase's answers can be typed
  on a device. `docs/feature_architecture.md` lists what each answer gets.
- **Tests.** The new expectations recorded 186 issues on the old code (with the new diagnosis
  case and a `nearest(verb:)` overload declared first, so that the tests compiled), 126 of them the
  frame test's impératif cells, and each failed for the reason its row names. Final run: 1,085 tests in 102 suites, all passing, on
  Conjuguer's iPhone simulator. The three new `@Test`s are `anEmptyReturnChangesNothing`,
  `anAcceptedSpellingIsNotMarked`, and `everyNamedInfinitiveIsAVerb`; the rest are rows. SwiftLint
  `--strict`: 0 violations. `check_docs.py`: 0 problems. A probe suite drove the `slips` fixture
  through every answer and was deleted before the final run.
- **Devices.** iPhone 17, English, `slips`: two empty Returns on question 1 changed nothing; `a
  prit` showed the new line and, typed again, a correction marking only t and s with the line under
  it; `ai finit`, `connait`, and `dissout` each got their line and a repair; `fûmes` went straight
  to the correction; `connaitrons` showed "That is the conjugation for nous." and a correction
  marking only s and t; `que je parle` and `va !` scored 10; `lèguerai` was right. The same in
  French up to `a prit`, whose line read "Prit est le passé simple, et non le participe passé.
  Encore un essai." iPad Pro 11, English: the line on one row, and after Return past `a prit`'s
  correction, a second Return on the empty field left the quiz on 14 / 22. The English run's
  results announced a new best for Intermediate. The simulator's `bestScore.intermediate` read "100"
  afterward and was written back as the string "100", the iPad's quiz was quit before its results,
  and the iPad was shut down. Launch arguments set the fixture, so no default was left behind.

## Phase 3: What Grading Accepts

**Findings:** [F4](#f4), [F7](#f7), [F9](#f9), [F11](#f11), [F12](#f12), [F13](#f13), and from
[F2](#f2) the frame. **Depends on:** Phase 2. **Decisions:** [D8](#d8) (a), [D9](#d9) all four,
[D10](#d10) (a).

- The subjonctif's frame shows `que je ______` and `qu’il ______`, eliding as the pronoun does,
  and VoiceOver says it.
- These grade as right, each with the app's own spelling shown beside the checkmark: a singular
  agreement with vous; an agreed participle for a participe passé question; "oe" for œ; and
  avoir, with an unagreed participle, for monter, descendre, sortir, rentrer, retourner, and
  demeurer. Check each of the six against a dictionary first and tell Josh of any that does not
  take avoir in standard use. The auxiliary's diagnosis stops firing for them.
- ï and œ join the key row where the quiz shows it.
- A wrong elision ("je ai", "j’parle", "j’hais") and a reflexive pronoun dropped after a typed
  subject ("je souviens") earn one more try with a line that names it.
  `PersonNumber.elides(before:hasAspiratedH:)` decides, and `Mastery.pronoun` uses it too
  ([S3](#s3)). Bring Josh the lines in both languages.
- A set of pronominal verbs whose participle does not agree with the subject: complaire,
  entre-nuire, entrenuire, and arroger. The conjugator and the agreement's diagnosis read it. It
  lives where `ConjugationMapTool` can compile it.
- Grading is tested under the masculine and "both" settings ([T9](#t9)).

**Done when** tests pin each acceptance and each new line, "elles se sont complu" is right and
"complues" is not expected anywhere, the verb page shows the same, and
`ConjugationMapTool` still builds.

**Tell Josh he could try:** a subjonctif question's frame in both languages; "vous êtes allée";
"manoeuvre"; "j’ai monté"; "je ai parlé".

**How it differed:**

- **The lines, chosen by Josh on 2026-11-28.** Of two drafts for each, he chose the ones that name
  the rule, recorded under [D10](#d10). Each fills in the pronoun the learner typed (je, me, te,
  se, que) and its elided form. He also chose a fifth line, not in the phase as written, for an
  agreed participle of the three non-agreeing verbs: "The participle of se complaire does not
  agree with the subject." / "Le participe de se complaire ne s’accorde pas avec le sujet."
  (`participleDoesNotAgree`). Without it, "sont complue" would have been called a typing slip,
  the error Phase 2 removed.
- **Grading reads the pronouns as readings, not strippings.** `AnswerSpelling.readings(of:tense:verb:)`
  returns each way of reading the answer as pronouns and a conjugation, with what the pronouns got
  wrong (`PronounReading.Error`). `candidates`, which grading, the slip check, and the correction
  read, keeps the readings with no error. The diagnosis first looks for a reading whose
  conjugation is right and whose pronoun is wrong, and its other checks read every reading, so
  "je ai allé" is told of its auxiliary. `candidates` now takes the verb, not `isReflexive`, since
  elision needs `hasAspiratedH`.
- **Que's elision is checked too.** "que il parle" and "qu'je parle" get the lines with que in
  them. The plan named je's cases only; que is the same rule and the frame now shows it.
- **"nous souvenons" still passes**, read as the reflexive alone, since nous is both subject and
  reflexive; so does "vous souvenez". Only a subject that cannot be a reflexive (je, tu, il, elle,
  on, ils, elles) followed by no reflexive is `droppedReflexive`.
- **The participe passé passes agreed except where it never agrees.** As first built, D9 (b)
  accepted "étée" for être, since nothing in `verbs.xml` marks an invariable participle. Josh asked
  for a list on 2026-11-28: `StandardVariants.invariableParticiples` holds être, pouvoir, nuire
  (with entre-nuire and entrenuire), plaire, déplaire, complaire, rire, sourire, suffire, luire,
  reluire, mentir, ressembler, and succéder, the verbs grammars give as taking no direct object, and
  an impersonal verb's participle is excluded too. "étée" is now wrong and goes to the correction,
  since été is too short for a slip, while "sourie", one letter from souri, is "Almost!", as
  "allée" was before this phase. Search and `ConjugationMatch` still treat every participle's
  agreed forms as forms of it.
- **The diagnosis's lists moved, and remonter's kind joined.** On 2026-11-28 Josh added remonter,
  redescendre, and ressortir to the verbs accepted with avoir, which Wiktionnaire's notes confirm,
  so `avoirAlsoAccepted` holds ten. `AnswerDiagnosis.transitiveWithAvoir` keeps entrer and tomber,
  and demeurer left `eitherAuxiliary`. The test rows and the `diagnoses` fixture use entrer for the
  line about the object.
- **The vous singular keeps the setting's gender**: allée under feminine, allé under masculine and
  under "both", whose vous is masculine. `StandardVariants.withSingularVous` finds the plural
  ending the conjugator gave and replaces it, through `Conjugator.agreed`, so dus gives dû.
- **Yodler's je.** `Mastery.pronoun` counted y as a vowel and wrote "j'yodle". It now calls
  `PersonNumber.elides`, which does not, as [S3](#s3) asked.
- **`Tense.isSubjonctif`** is new, in the conjugation core, and the frame and the reading share it.
- **Fixtures.** `grading` grew from eleven questions to seventeen and `diagnoses` from fifteen to
  twenty, so each answer of this phase can be typed on a device. `docs/feature_architecture.md`
  lists them. The `diagnoses` fixture's monter became remonter, since a monté is now right.
- **Tests.** Seven new `@Test`s (`gradesUnderEveryGenderSetting`, `showsTheAppsSpellingInLowercase`,
  `vousTakesTheSingularOfItsGender`, `readsAWrongPronounAsAnError`, `nousAloneIsReadAsTheReflexive`,
  `aNonAgreeingPronominalKeepsItsParticipleBare`, `jeElidesAsTheFrameDoes`) and rows in six
  suites. The rows for the three re- verbs and the invariable participles recorded 13 issues
  against the phase's first version. Against the old code, with compile stubs for the new API, the seven suites recorded 1,134
  issues in 51 tests, each new row failing for its reason. Final run: 1,092 tests in 102 suites, all
  passing, on Conjuguer's iPhone simulator. SwiftLint `--strict`: 0 violations. `check_docs.py`:
  0 problems. `ConjugationMapTool` builds on its own scheme.
- **Devices.** iPhone 17, English, `grading`: `je ai parlé` showed "Before a vowel or a mute h, je
  becomes j’. Try once more.", `je souviens` its line, and both were right on the second try; the
  subjonctif's frame read `qu'elle`; `vous êtes allée`, `je manoeuvre`, `j'ai monté`, and `allée`
  were right with êtes allées, manœuvre, suis montée, and allé shown; `elles se sont complu` was
  right. Results: 15 / 17, Second Try 2. The floating key bar showed ten keys. iPhone 17, French,
  `diagnoses`: the five new lines read as chosen, with U+202F before the colons. iPad Pro 11,
  English, `grading`: the line on one row and ten keys in the bar. A first iPad run lost step with
  my driver, which typed answers into the wrong questions, and so added misses to the iPad's
  practice record; the second run was driven slowly, then quit, and the iPad shut down. The
  iPhone's `bestScore.intermediate` is still 100, and launch arguments set the fixtures, so no
  default was left.

## Phase 4: What an Answer Does to the Record

**Findings:** [L1](#l1), [L2](#l2), [F6](#f6) (the record), [F19](#f19), and from [T4](#t4) and
[T9](#t9) their tests. **Depends on:** Phase 2, since [D2](#d2) keeps a slip's repair right only
once a slip means a typing slip. **Decisions:** [D1](#d1) (a), [D2](#d2) (a), [D6](#d6) (a).

- `recordAnswer` is told what kind of answer it has: a first attempt, a repaired slip, a
  repaired diagnosis, or a re-ask.
- A right re-ask and any right second attempt leave the miss in My Mistakes. A later right
  answer on the item, or one in My Mistakes itself, clears it.
- A repaired diagnosis counts as wrong for the record: the item starts over and enters My
  Mistakes. The half points stay. A repaired slip still counts as right for the box.
- An entry of a key conjugation remembers the cell last missed, in an optional field. Review
  and My Mistakes ask that cell, and the il form when there is none. A right answer there
  clears the field.
- A right answer raises a key conjugation only on a cell that shows the stem: for the présent,
  a person of the présent or the impératif; for the passé composé, a cell with its auxiliary. A
  wrong answer on any cell of the stem still sends it back.
- When a verb lacks the il form of a stem, its item asks the first cell of the stem it has, and
  `isAskable` agrees.
- Correct the comment in `Quiz.process` and `docs/feature_architecture.md` § The Practice
  Record.

**Done when** tests pin, each failing on the old code: a miss, then a right re-ask, and the
item is still in `missedItems()`; "ai allé" then "suis allée" leaves the item in the first box
and in My Mistakes; a miss on "vous faites" makes My Mistakes ask "vous faites"; "j’allais" and
then "allant" do not raise "il va"; a record without the new field decodes; and a sweep finds
every cell a level asks mapping to an askable item whose question maps back.

**Tell Josh he could try:** miss a question, answer its re-ask right, finish, and look at My
Mistakes on the hub.

**How it differed:**

- **Josh's ruling, 2026-11-28.** D1 and D6 left one case open: a miss on "vous faites", then a
  right "je fais". He chose that only a right first answer on the remembered cell clears the miss
  and the cell. Recorded under [D1](#d1).
- **The shape is Konjugieren's.** `PracticeRecord.Answer` has five cases, `right`,
  `repairedSlip`, `repairedDiagnosis`, `rightReask`, and `wrong`, and `recordAnswer` takes it with
  `cell` and `canRaise`, as Konjugieren's Phase 3 built it. What Conjuguer adds is the cell.
  `Quiz.practiceAnswer` decides the kind. A repaired diagnosis on a re-ask counts as a repaired
  diagnosis, since its line gave the error away. That changes nothing in practice, because the
  item was just missed.
- **The cell.** `Entry.missedCell` is optional and holds `Tense.cellKey` (`indicatif_present:sp`,
  `participe_passe`), the article key and person that a pattern's key already uses.
  `Tense(articleKey:person:)` now reads both. `PracticeStore.cell(of:)` gives the remembered cell
  while the verb still has it and still maps it to the item, and the il form otherwise.
  `QuizDraw.sessionQuestions` takes it as a closure. A default round's due items still ask the il
  form, since the phase named Review and My Mistakes, and `aDefaultSessionMixesInDueItems` pins
  that. `aShortReviewAsksWhatIsDueAndDoesNotContinue` now expects je viens and nous viendrons,
  the cells it missed, where it expected the il forms.
- **Which cells raise.** `Stem.isShown(by:)` is D6's rule as written. For the futur and the passé
  simple every cell raises. A defective verb's asked cell raises too, or issu could never take
  issir's item out of the first box, and it would come due every day.
  `PracticeItem.answerCanRaise` combines the two. A non-raising right answer on a new item puts it
  in the first box, due tomorrow, where a right answer used to put it in the second.
- **F19's fallback.** `Stem.askedCell(of:)` takes the il form, then the stem's other cells that
  show it, then the rest, and it serves `PracticeItem.tense`, `isAskable` (now `tense != nil`),
  and `speedRoundCells`. Without that last one, the Speed Round would have asked a mastered
  issir "il est issu".
- **The sweep replaced the tautology.** T4's
  `everyIrregularVerbsLookupMatchesItsKeyConjugations` is gone. In its place,
  `everyAskableCellMapsToAnItemThatAsksBack` covers every verb learned verb by verb, in 0.4
  seconds. A first version also swept the regular verbs and took 31 seconds, conjugating cells
  that cannot fail it. A pattern's cell is the one its key names, which
  `everyAskableCellReadsBackFromItsKey` checks.
- **T9's literals.** `aRecordWrittenBeforeTheMissedCellStillDecodes` pins a record's JSON as
  written before the field existed, and `aMissedCellIsStoredByItsKey` pins the new field.
  `DailyStreak`'s and `DailyChallengeResult`'s literals are left for Phase 17.
- **Tests.** Fourteen new `@Test`s, and the 58 calls to `recordAnswer(…isCorrect:)` in ten suites
  now pass `answer: .right` or `.wrong`. To see the new tests fail, I put the old behavior back
  behind the new names: every right answer counted as right, the il form always asked, every cell
  raising, and no remembered cell. Each new test failed, 23 issues in all, each for its own
  reason. Final run: 1,106 tests in 102 suites, all passing, on Conjuguer's iPhone simulator.
  SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Device.** iPhone 17, English, the `screenshot` fixture. My Mistakes read 6 before. I missed
  question 1 (parler, je parle) and answered its re-ask right, typed "est venu" for venir's "est
  venue", got the agreement's line, and repaired it, then answered "voit" right at the first try
  for voir, whose présent was already among the six. Results: Correct 8 / 10, Second Try 1, Asked
  Again 1 / 1. My Mistakes then read 7. Parler's pattern stayed in box 0 and on the list, venir's
  passé composé entered with `missedCell` `passe_compose:ts`, and voir's left. Nothing a learner
  reads changed, and no layout either, so I skipped the French and iPad runs. The fixture came
  from a launch argument, so no default was left behind. The run added these answers to the
  simulator's practice record.

## Phase 5: Lookups, the Review Card, and What Mastered Means

**Findings:** [L3](#l3), [L4](#l4), [L5](#l5), [L17](#l17), [P6](#p6), and from [G1](#g1) the
schedule's comment and the Speed Round's lines. **Depends on:** Phase 4. **Decisions:**
[D3](#d3) (a), [D4](#d4) (a), [D5](#d5) (a).

- A page opened from search sends a verb's key conjugations back to the first box. Every other
  route enters items that are new and demotes nothing. What an open means is a value of the
  app's own, chosen where the page is opened, and not a test on `AnalyticsSource`.
- A reveal raises an item no further than the second box, and reschedules an item already
  there at its own box. A card dismissed unrevealed is hidden for the day, and its items stay
  due.
- The Mastery page's verbs link to their pages.
- `Mastery.intro` and `SpeedRound.locked` say what mastered means and that a lookup from search
  starts a form over, in both languages, for Josh to review.
- One test of "mastered" that `MasteryState`, `SpeedRound.masteredItems`, and `Achievement`
  share, and the Speed Round's lock counts what the Mastery row counts ([S3](#s3)).

**Done when** tests pin: a lookup with the correction's source leaves a box-4 item in box 4,
and one from search sends it to box 0; a lookup and two reveals leave a verb's items in box 1;
a dismissed card's items are still in today's due items; and the app's routes each map to the
kind of open they should.

**Tell Josh he could try:** tap through from a held correction to the verb's page and back,
then look at Mastery; dismiss the review card and open Review.

**How it differed:**

- **What an open means is `VerbOpening`**, `lookup` or `visit`, a new file beside
  `VerbDestination`, which now requires it, so each of the fourteen places that open a page names
  its choice. Search's result and guess choose `lookup`; the recents, the verb list browsed, My
  Verbs, a related verb, a collection, a model page, an article, a correction's link, the review
  card, and the Mastery page choose `visit`. `VerbView` takes the destination whole. Konjugieren
  kept an exhaustive switch over `AnalyticsSource` (`LookupRoute.isSearch`); the phase asked for a
  value of the app's own, so Conjuguer has none, and no reporting value decides the schedule.
- **Look Up a Verb needed a link item.** A link carries only what its URL says, and the intent
  reaches the app through a URL. `Deeplink.verb` gained `opening`, written as `opening=lookup` and
  left out for a visit, so a widget's, Spotlight's, or a shared link opens as a visit, and an
  unknown value reads as one. `docs/feature_architecture.md` § Deeplinks lists it as unreleased.
  The recents count as a visit, as in Konjugieren: Josh may want them counted as search. He kept
  them as visits on 2026-11-29.
- **A return is the tracker's own fact.** `VerbVisitTracker.begin()` asked `source == .resume` of a
  value it had just set. It now keeps `isReturn`, reports `resume` for it, and records nothing.
- **The reveal** is `ReviewSchedule.revealed(at:calendar:)`, `max(box, min(box + 1, 1))`, on due
  items only, as before. `ReviewCardModel` lost its `GameCenter`, since a reveal cannot reach the
  third box and so reports no achievement.
- **The dismissal** is a `Date` under `reviewCardDismissal` in the App Group's defaults, through
  `PracticeStore.dismissCard(at:)`, and `cardOffer(at:)` offers nothing on that calendar day, so
  it holds across a relaunch. It hides every card that day, as in Konjugieren, since offering the
  next verb at once would undo the dismissal. Reset Practice forgets it. `snooze` and `snoozed`
  are gone. The date is staged in `docs/privacy_policy_pending.md` with no line changed.
- **The Mastery page's rows** are `NavigationLink`s to `VerbPageRoute.verb` with a new source,
  `mastery`, as a visit, ending in a chevron. VoiceOver reads each row as one button ("faire, do,
  make, Mastered, fait, Mastered, a fait, Learning, fera") with the hint "Opens the verb’s page"
  / "Ouvre la page du verbe" (`Mastery.verbHint`, new). Konjugieren made the infinitive and the
  gloss separate buttons; Conjuguer's row is the verb list's pattern instead. The identifier
  `mastery_verb_<key>` moved to the link, since on the row inside it AXe read it eight times
  joined by hyphens.
- **The Speed Round's lock counts the Mastery page's forms** (`SpeedRound.openingCount(at:in:)`,
  `Mastery.masteredItems`): patterns and key conjugations the page shows at the learner's level.
  The round still draws every mastered item of any level, since a mastered item stays mastered
  when the level changes, and a test checks that each level's counted items are in that pool, so a
  round that opens has them to ask. A learner who drops to a lower level can see the row lock
  again. `MasteryState` is the one test of mastered, which `SpeedRound.masteredItems` now calls.
- **The two lines, for Josh to review.** `Mastery.intro`: "What your practice has made secure at
  your level, %@. A form is mastered after two right answers at least three days apart, and
  revealing it on the review card can stand in for the first. A wrong answer, or opening its verb
  from a search, starts it over." / "Ce que vos exercices ont consolidé à votre niveau, %@. Une
  forme est maîtrisée après deux bonnes réponses espacées d’au moins trois jours, et la révéler sur
  la carte de révision peut tenir lieu de la première. Une réponse fausse, ou l’ouverture de son
  verbe depuis une recherche, la fait repartir de zéro." `SpeedRound.locked`: "Opens once you have
  mastered %lld of the forms the Mastery page shows. A form is mastered after two right answers at
  least three days apart, and a wrong answer or a search for its verb starts it over. So far:
  %lld" / "S’ouvre dès que vous maîtrisez %lld des formes que montre la page Maîtrise. Une forme est
  maîtrisée après deux bonnes réponses espacées d’au moins trois jours, et une réponse fausse ou la
  recherche de son verbe la fait repartir de zéro. Pour l’instant : %lld". "At least three days"
  is exact: a first right answer schedules the second box three days on, and only a right answer
  when due raises an item.
- **Beyond the phase.** The four pattern achievements' descriptions in App Store Connect say "a
  week or more away" ("si sa révision est dans 7 jours ou plus"). `docs/release.md` item 12 holds
  replacements within 120 characters, and `docs/game_center_setup.md` says the tables still hold the
  old wording.
- **Tests.** `VerbOpeningTests` (new): venir in the fifth box keeps it from thirteen visit routes
  and returns to the first from search, its guess, and Look Up a Verb; a correction's link after a
  missed il viendra leaves vient and est venu where they were; a visit enters a new verb; a return
  records nothing; search's result is a lookup and a recent verb a visit; the card's open is a
  visit; and Look Up a Verb's link is a lookup while a widget's, Spotlight's, a bare, and a bogus
  one are visits. The routes drawn in views (related, model page, article, My Verbs, collection,
  correction, Mastery) are pinned as rows of the parameterized test, not through their views.
  `ReviewScheduleTests` replaces the snooze with the reveal from boxes 0 to 3, `PracticeRecordTests`
  and `ReviewCardModelTests` pin the dismissal across a relaunch and the next day, a reset
  forgetting it, and a lookup and two reveals leaving venir learning with no achievement, and
  `SpeedRoundTests` pins the lock. Against the old rules emulated behind the new API (every open
  rescheduling, a reveal moving up a box, no dismissal day, the lock counting the whole pool, Look
  Up a Verb's link a visit), 14 test functions failed with 47 issues: each new one for its reason,
  four of `VerbLookupTests` whose expected links now say `opening=lookup`, and
  `theCardOutlivesItsOwnOpenAndItsOwnReveal`, an artifact of emulating every open as rescheduling. Final run: 1,116 tests in 103 suites, all passing, on Conjuguer's iPhone simulator.
  SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Devices.** iPhone 17, English, on the record earlier phases built: the card offered extraire
  and the Quiz tab's Review read 76 due; ✕, then a relaunch, showed no card, `reviewCardDismissal`
  held the time, and Review still read 76 (a snooze would have taken extraire out). The Mastery
  page showed the new intro and a chevron on each verb row; faire's row (fait and a fait Mastered)
  opened faire's page, and back on the Mastery page both were still Mastered, the record showing a
  new `lastLookedUp` and boxes 2, 2, and 1 unchanged. At Beginner the Speed Round stayed open on
  nine mastered forms, and the level was set back to Intermediate. French: the intro wraps in
  eight lines. iPad Pro 11, English, whose record has three mastered items: the Speed Round's row
  shows the locked line in three lines, "So far: 3", beside a Mastery row of 1 pattern and 0 verbs;
  the Mastery page's rows open their pages from their blank right side. Both App Group plists were
  copied before and restored after, so neither record keeps these checks, and the card shows again
  on the iPhone; the iPad was shut down. I did not tap through a held correction on a device; the
  unit test covers it.

## Phase 6: The Draw

**Findings:** [F1](#f1), [F5](#f5), [F17](#f17), [F18](#f18), [F20](#f20), [L9](#l9),
[L16](#l16), and from [S3](#s3) "what a level asks". **Depends on:** Phase 1. **Decisions:**
[D12](#d12) (a), [D13](#d13) (a), [D23](#d23) (a). Josh approves the weights.

- A pool for irregular subjonctif présent stems, read from the conjugator's capitals. List the
  verbs the passé simple's pools leave out and bring Josh the list.
- A participe passé that is unused makes every compound tense unused. Pronominal verbs are left
  out of the passé surcomposé.
- The auxiliary-only tenses are weighted as a class at Advanced. Propose the weights, show what
  600 seeded Advanced rounds then ask, and have Josh approve them.
- A pool is weighted by what the band holds. Measure Beginner's share for agir, choisir, and
  définir before and after.
- A default quiz's first round holds no due items. Ten More, the daily session, and Review ask
  them. In a round that has them, the full count is drawn and due items take slots of matching
  role and regularity, so that the mix holds for the round.
- One `QuizLevel` function says whether a level asks a cell of a verb, and the due draw, the
  sentences, the choices, Mastery, and the reminder's count call it.
- The dead `QuizDraw.questions(level:count:asked:using:)` goes or gains a caller.
- Correct the comment on `mixesChoiceQuestions`.

**Done when** tests pin, over many seeds: an Intermediate round can ask fasse, puisse, and
vienne, and does so at about the weight chosen; seoir and paître are never asked a compound
tense, by a test that names them and does not call `hasCell`; no pronominal verb is asked the
passé surcomposé; the first round of a default quiz has no due item whatever the record holds;
a round with due items still has its irregular half; and the dominance test states the share
its pools predict ([T5](#t5)). The challenge's golden test, if Phase 8 has landed, is updated on
purpose.

**Tell Josh he could try:** several Intermediate and Advanced quizzes, watching for irregular
subjonctifs and for fewer compound tenses.

**How it differed:**

- **The subjonctif's trait reads the stem, not the whole cell.** Read as the other three traits
  are, any capital in a subjonctif cell, it would have admitted partir, dormir, ouvrir, and courir,
  whose parte, dorme, ouvre, and coure the conjugator marks only in the ending it writes against
  finir's. `hasIrregularSubjonctifPrésent` looks for a capital before the ending (e, es, e, ions,
  iez, ent), so 52 models are in: fasse, puisse, sache, veuille, doive, vienne, prenne, dise, voie,
  boive, reçoive, croyions. Mettre's mette is unmarked and stays out, though F1 named it. The pool is
  listed twice of six and takes 32% of Intermediate's subjonctif questions. Venir itself is one of
  seventy-odd verbs of the pool in Intermediate's band and was never drawn in 600 seeded rounds, so
  the test asks for its model (convenir, retenir, détenir came up) and for the five core verbs.
- **The passé simple's list, for Josh.** Its pools leave out 45 irregular verbs, those with a
  regular participle outside rendre's model. 43 have a passé simple the conjugator does not mark
  (sortir, servir, partir, accueillir, sentir, battre, recueillir, ressentir, dormir, combattre,
  débattre, rompre, foutre, and the rest), so their passé simple looks like finir's or rendre's.
  Only vaincre and convaincre (vainquis) have one it marks. No trait was added; adding vaincre's
  model to the pool is a one-line change if Josh wants it.
- **The weights, for Josh to approve** (recorded under [D12](#d12)). The eight share 3 only when
  more than three are drawn from, so Beginner to Intermediate draw exactly as before, seed for seed,
  and a custom quiz of two such tenses keeps their 1 each. The rule lives in
  `QuizTenseSlot.weights(of:)`, which every weighted draw reads, Test Me's and a list's included.
- **The repeated pool.** "Weighted by what the band holds" is read as: a pool listed more than once
  in a tense counts once while the band holds fewer than ten of its verbs for that tense. At
  Beginner only regular -ir is affected; the new subjonctif pool, at Intermediate and above, holds
  far more than ten.
- **Due items in the round.** `QuizScope.mixesDueItems` became `mixesDueItems(isFirstRound:)`: the
  default quiz's first round holds none, Ten More's hold up to three, and the daily session fills
  itself first as before. The plan said due items "take slots of matching role and regularity". A
  drawn slot's role does not settle what its verb counts toward, since a free slot can draw a core
  verb, so `QuizDraw.Standing`, which the draw's buckets already were, is matched instead: the
  replaced verb's kind and irregularity. Every count the draw guarantees then holds by
  construction. A due item takes a place of its own tense first. One whose standing has no place,
  or whose verb another question asks, waits. A due pattern draws a random verb of its pattern, so
  three parler patterns need not all fit. `QuizDraw.dueQuestions` now takes the level and an
  `accepting` closure, so the round can claim a place as each due item is drawn.
- **The daily session keeps its due items first.** It is a review of up to ten due items, and
  matching each to a drawn place would cut it to two or three. Its mix is unchanged.
- **One predicate for a quiz's cells.** D23's exclusion had to reach every draw, so
  `Verb.canBeQuizzed(_:)` replaced `hasCell` in the default draw's candidates, the person rotation,
  the lists, Test Me, the due items, the remembered cell, `Stem.askedCell(of:)`, the Speed Round's
  cells, the model practice, Name the Conjugation, and the challenge. The conjugator, the verb page,
  the diagnosis, the widget's wrong answers, and search still read `hasCell`. `QuizLevel.asks(_:of:)`
  adds the level's tenses and band.
- **The reminder's count** now takes the level (`DailyReminderPlan.reminders(…level:…)`), and
  `World.rescheduleReminders` passes the setting's. A change of level does not itself reschedule;
  the next foregrounding does. The cap at ten and the line wait for Phase 10 ([L12](#l12)).
- **The dead overload went**: `QuizDraw.questions(level:count:asked:using:)` had no caller.
- **The challenge.** Phase 8 has not landed, so there is no golden test. Today's challenge at
  Intermediate and Advanced draws differently from the day before this phase, through the new pools
  and weights.
- **Counts that changed.** The Mastery page and the Patterns Advanced achievement count 895
  patterns at Advanced, not 901: se ficher's six passé surcomposé patterns were the only ones whose
  verbs are all pronominal. `docs/game_center_setup.md`'s milestone and `docs/release.md` item 12's
  draft say 895; the descriptions in App Store Connect still say 901, and item 12 says so.
- **Tests.** Nine new `@Test`s: `aGroupWithoutTheParticipeHasNoCompoundTense`,
  `seoirAndPaîtreHaveNoCompoundTense` (three cases), `noQuizAsksSeoirOrPaîtreACompoundTense`,
  `noQuizAsksAPronominalVerbsPasséSurcomposé`, `theFirstRoundHoldsNoDueItem` (Elementary and
  Advanced, comparing each seed's round over a full record with its round over an empty one),
  `aRoundWithDueItemsKeepsItsMix`, `theTensesThatAddOnlyAnAuxiliaryWeighAsAClass`,
  `anIntermediateRoundAsksIrregularSubjonctifs`, and `aReminderCountsOnlyWhatItsLevelAsks`.
  `aDefaultSessionMixesInDueItems` became `tenMoreMixesInDueItems`, `aDefaultRoundTakesAtMostThreeDueItems`
  became `aTenMoreRoundTakesAtMostThreeDueItems`, and the dominance test became
  `noVerbOutsideTheCoreIsAskedAsOftenAsACoreVerb` ([T5](#t5)). `theDefaultQuizDrawsEachTenseAtItsWeight`
  checks the présent, the imparfait, the participe passé, and the eight as a class. The Speed Round
  test now expects vienne among mastered vient's cells, and parte not. With the old behavior put
  back behind the new names (the old weights, pools, and repeats, no compound defects, `hasCell`,
  due items first in every round, the old count), the new and changed tests recorded 125 issues,
  each for its reason. Final run: 1,125 tests in 103 suites, all passing, on Conjuguer's iPhone
  simulator. SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems. A probe suite
  measured the shares and was deleted before the final run.
- **Device.** iPhone 17, English, Advanced, with both plists copied first: a default quiz asked
  vouloir's présent, contraindre's impératif, entreprendre's subjonctif présent (entreprenne, a form
  the old pools could never ask), arriver's passé antérieur, avoir's subjonctif imparfait,
  attendre's présent, a choice, retirer's présent, tomber's passé composé, and demeurer's futur
  antérieur. Its subjonctif field's label reads "que elle, singular, blank", though the frame
  shows qu'elle. That label is Phase 3's, and I did not look into whether it is deliberate. The plists were restored,
  the level written back to Intermediate, and a relaunch left the record and the last result as
  they were. Nothing a learner reads changed and no layout either, so the French and iPad runs were
  skipped.

## Phase 7: Verb Essentials, a Model's Practice, and Name the Conjugation

**Findings:** [F6](#f6) (the exercises), [L11](#l11), and from [I6](#i6) the Mixed line.
**Depends on:** Phase 4. **Decisions:** [D7](#d7) (a), [D16](#d16) (d). Josh reviews the list
of verbs that get a fourth blank.

- A verb whose présent has a stem the il form does not show gets a fourth blank, the ils
  présent, in Verb Essentials and in a model's practice. Which verbs those are is read from the
  data. Bring Josh the list of models before building on it. The verb page's key conjugations
  stay three.
- What "Known" counts follows, so that plaindre's model is not known without plaignent.
- In Name the Conjugation, the person counts as a right part only together with a right tense.
- The Mixed line says that knowing a model can take a second day. Correct the doc comment on
  `Verb.keyConjugations()`.

**Done when** tests pin: a round of plaindre's model alone asks plaignent; a model answered
right in its three il forms alone is not known; an irregular verb with one présent stem, such as
ouvrir, still has three
blanks; a recognition answer with only
its person right goes to the correction.

**Tell Josh he could try:** Verb Essentials at Beginner, and plaindre's model from the Models
tab, in both languages and under VoiceOver's rotor order for the fourth row.

**How it differed:**

- **The list, and Josh's two answers (2026-11-28).** The rule reads the conjugator: a verb has a
  second présent stem when its ils form does not end in -ent (font, vont, sont, ont), or when the
  ils stem, less -ent, plus nothing, t, d, or e, does not give the il form. Each form's first
  spelling is compared, which keeps échoir (échoit, échoient) out though its échet beside échéent
  would have let it in. 240 of the 307 verbs Verb Essentials asks have it, in 49 of 68 models.
  Josh approved the list as read, rather than giving croire's kind (croyons) a nous blank or giving
  whole models the blank, so partir and sortir stay at three while dormir and servir in the same
  model get four. He put the row after the il présent rather than last. The list is recorded under
  [D7](#d7), and a test pins 240 of 307.
- **What "Known" counts.** D6 ruled out splitting the présent into items, so the ils présent is
  not an item. The record gains an optional field, `Entry.secondStemRight`, set by a right or
  slip-repaired ils présent of such a verb, and cleared when the item starts over: a wrong answer
  or a diagnosed repair on any of its cells, or a lookup from search. `ModelPractice` counts each
  such verb's présent a second time (`secondStemItems`), as climbed when the item is past the
  first box and the field is set. A round of plaindre's model is then 15 il forms of 40 parts
  without plaignent, and 20 of 40, known, with it. "A model answered right in its three il forms
  alone is not known" is read as a round's worth: all ten verbs' il forms would still be 30 of
  40. A stored record needs no migration, since the field is optional, and an old record decodes
  with it nil (tested).
- **What a fourth row touched.** `EssentialsRow.id` was the tense's article key, which the two
  présent rows share, so it is now the cell key. A round's length varies (15 to 20), so the scope's
  `questionCount` is the most five verbs can make, 20, which nothing but the ranked score's prefix
  reads, and Verb Essentials is not ranked. The analytics count stays the round's own; see the
  note added under [P1](#p1) for Phase 13.
- **L11** was labelled Reviewer and was confirmed by the grade test before the fix.
- **The Mixed line** says "An answer counts only when its conjugation is due for review, so that
  can take a second day." / "Une réponse ne compte que si sa conjugaison est à réviser, si bien
  que cela peut prendre un deuxième jour." The three hints that say "three conjugations" became
  "three or four", and the description's example became "prend · prennent · a pris · prendra".
  The French hints now say "chacun", which [I6](#i6) asked for. Five lines for Josh to review:
  `VerbEssentials.description`, `.startHint`, `.fiveMoreHint`, `ModelPractice.aloneEssentialsHint`,
  and `.mixedLocked`.
- **Tests.** Seven new `@Test`s: `aSecondPrésentStemAddsTheIlsFormAfterTheIlForm`,
  `aSecondPrésentStemIsReadFromTheConjugator` (26 cases, ouvrir among those with three),
  `theListHoldsTheVerbsJoshApproved`, `aRightIlsFormIsRememberedUntilItsItemStartsOver`,
  `aRoundOfPlaindresModelAloneAsksPlaignent` (20 seeds), `aModelIsNotKnownFromARoundOfItsIlFormsAlone`,
  and `anAnswerWithOnlyItsPersonRightGoesToTheCorrection`. About twenty existing tests were rewritten for
  steps of three or four, most by reading `essentialsTenses` rather than assuming three, and a few
  by choosing verbs with one présent stem (ouvrir, voir, croire). With the old behavior put back
  behind the new names (no second stem, and a person alone earning the second try), the new and
  changed tests recorded 100 issues. Final run: 1,132 tests in 103 suites, all passing, on
  Conjuguer's iPhone simulator. SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
  A probe suite printed every model's verbs for the list and was deleted before the final run.
- **Device.** iPhone 17 in English, with both plists backed up: Verb Essentials with the
  `essentials` fixture showed venir's four rows, "1 / 20", and after "vient" the rows read
  "indicatif présent, elle, singular, vient, right", "indicatif présent, elles, plural, blank",
  then the passé composé and the futur, so the rotor reaches the ils row second. In French,
  plaindre's model alone from its page (`conjuguer://model/5-12`) asked peindre in four rows, and
  the hub's row read "Cinq verbes irréguliers, trois ou quatre conjugaisons chacun : prend ·
  prennent · a pris · prendra", its hint "Commence un quiz sur cinq verbes irréguliers, trois ou
  quatre conjugaisons chacun". iPad Pro 11 in English: the hub's description and venir's four rows.
  Both devices' plists were put back with `defaults import`, which merges rather than replaces, so
  the iPad's leftover `quizzesInProgress` key was deleted by hand; both then matched their backups.
  The iPad was shut down. Not heard with VoiceOver; read from the accessibility tree.

## Phase 8: The Daily Challenge and the Choice Question

**Findings:** [L6](#l6), [L7](#l7), [L8](#l8), [T2](#t2), [F14](#f14), [F15](#f15).
**Depends on:** Phase 6, since [F1](#f1) changes what the challenge draws. **Decisions:**
[D11](#d11) (a), (b), (c), [D14](#d14) (a), [D15](#d15) (a), [D16](#d16) (a), (b). Josh reviews
every new or changed item and the reason's new wording.

- A challenge is taken from its first answer. Quitting it, or leaving the app during it, stores
  its outcomes with the unanswered questions wrong.
- A link opens yesterday's, today's, or tomorrow's challenge by the device's date and nothing
  else. Results are kept for a week. A link to a challenge already taken shows its result.
- The link carries a content version, and the app says when a friend's link comes from another.
  The docs say "the same within a version".
- A golden test: the five cells of one key a level, the widget's wrong answers for one key, and
  the generator's first outputs for two seeds. The cache-bound test calls the uncached draw.
- The quiz widget asks a cell of the challenge's first verb other than the challenge's own.
- A choice question's English shows after the choice, with the reason.
- The three history-book items go and three replace them, the three story items get a frame
  already in the passé simple, the reason is narrowed, and "Pourriez-vous" and "Sauriez-vous"
  are replaced. `scripts/choice_questions.py check` passes, and Josh reviews the items.

**Done when** tests pin: a challenge quit after one answer has a result of five outcomes and
cannot be started again; a link for the day after tomorrow and one for last month start
nothing; the golden values; the widget's cell differs from the challenge's first for 40 days;
and the choice view shows no English before `chosenIndex`.

**Tell Josh he could try:** today's challenge quit after one question, then its row on the hub;
a choice question at Elementary; the widget beside the challenge.

**How it differed:**

- **Taken from the first answer.** Each answer writes the result so far, the rest counted wrong
  (`Quiz.keepChallengeProgress`), so a quit needs nothing more and a crash leaves the challenge
  taken too. "Leaving the app" is read as Konjugieren's ruling words it: reaching the background,
  at the app's scene phase (so a second iPad window or Control Center does not count), quits the
  challenge (`Quiz.appDidEnterBackground`) and sends `quizQuit` as a quit does. A challenge left
  before its first answer is quit untaken. `PracticeStore.recordChallenge(_:replacing:now:)`
  replaces only what the same quiz kept, and the quiz decides it owns the challenge by whether a
  result existed before its first answer. The first build compared results instead, and the full
  run caught it: a second quiz whose first answer matched the kept result took it for its own and
  overwrote it.
- **A link's window, and its notes.** `DailyChallengeRequest.outcome(today:level:practice:)`
  decides with an injected date. A taken challenge shows its result whatever its date, which
  answers L8's last point. One outside yesterday, today, and tomorrow starts nothing and says why,
  rather than doing nothing, since a friend's week-old link that opened the app on no change would
  puzzle. One from another version starts after a note, with Start and Cancel. All three are one
  alert on the Quiz tab (`DailyChallengeNote`). A date that is not a date now changes nothing; it
  used to fall back to today's, and `DeeplinkTests` changed to say so. Share Result in the taken
  note waits half a second for the alert to leave, a commented hack, since a controller being
  dismissed cannot present the share sheet.
- **The content version** is derived, not bumped by hand: eight hex digits of FNV-1a over
  `DailyChallenge.drawRevision` (1), the level, its tenses, and its band's verbs in order. So a
  change to `verbs.xml` that moves a band changes it unaided, and a change to the draw's code fails
  the golden test, whose comment says to raise `drawRevision`. Elementary's is `11211923` today.
- **The widget** asks another cell of the challenge's first verb, in another tense where the level
  has one, and neither its answer nor its options are any of the five answers, compared lowercased
  since the conjugator's capitals mark irregular letters. The test runs 40 days at each level.
- **Golden values** were read with a probe suite, deleted before the final run, and pinned in
  `DailyChallengeTests` under a tripwire comment. SplitMix64's first outputs were checked against a
  Python reimplementation rather than read from the app.
- **The items.** Josh reviews eight drafts, in
  [`choice_question_redrafts.md`](choice_question_redrafts.md): the three reframed story items
  (entrer, ouvrir, répondre), three new story items of the history items' verbs (naître, prendre,
  devenir) so that their irregular passés simples stay, and two polite requests. Both are
  vouloir's, so all five polite requests are now vouloir's: I found no pouvoir or savoir request
  whose indicatif is plainly curt, and falloir's "il me faut" is direct rather than rude. The
  `history` setting went, `story` became "Dans un récit littéraire" / "In a literary narrative",
  and the reason reads "A literary narrative told in the passé simple keeps to it: each event that
  follows takes the passé simple too." / "Un récit littéraire mené au passé simple s’y tient :
  chaque événement qui suit se dit aussi au passé simple." `scripts/choice_questions.py check`: 0
  problems in 66 items. Josh approved all eight on 2026-11-28 with
  `python3 scripts/choice_questions.py approve --all`.
- **Lines for Josh** besides the items and the reason: `DailyChallenge.taken` ("You have already
  taken the Intermediate challenge of November 28, 2026. Right on the first try: …" / "Vous avez
  déjà relevé le défi du 28 novembre 2026, niveau Intermédiaire. Du premier coup : …"),
  `DailyChallenge.closed` ("A link opens only yesterday’s, today’s, or tomorrow’s challenge, and
  this one is for November 30, 2026." / "Un lien n’ouvre que le défi d’hier, d’aujourd’hui ou de
  demain, et celui-ci est du 30 novembre 2026."), and `DailyChallenge.otherVersion` ("This link
  comes from another version of Conjuguer, so its sender may have been asked other questions." /
  "Ce lien vient d’une autre version de Conjuguer : la personne qui l’a envoyé a peut-être eu
  d’autres questions."). The French note at first swapped its date and level, because reordering
  the English interpolation reordered the arguments; the simulator showed it, and a test now pins
  the English whole.
- **Tests.** Ten new `@Test`s: `aLinkOpensOnlyYesterdaysTodaysOrTomorrows` (7 cases),
  `aRequestStartsOnlyAChallengeALinkMayOpenAndNotTakenYet`, `theNotesNameTheChallenge`,
  `theGeneratorIsPinned`, `theDrawIsPinned` (4 levels), `theWidgetsOptionsArePinned`,
  `theCardShowsNoEnglishBeforeTheChoice`, `aChallengeQuitAfterOneAnswerIsTakenWithTheRestWrong`,
  `theResultIsKeptAsItGoes`, and `leavingTheAppQuitsAChallenge`. Rewritten: the widget's test
  (`theWidgetAsksAnotherCellOfTheChallengesFirstVerb`, 40 days), the store's (a week across a
  launch and a reset), the quit-before-an-answer test, the cache-bound test (the uncached draw
  under two levels, genders, and records), the shared text's link, and two `DeeplinkTests`. With
  the old behaviors put back behind the new names (no progress kept, leaving ignored, any date
  opened, the English always shown, the widget asking the challenge's own question, no pruning, a
  bad date falling back), the new and changed tests recorded 342 issues; `theDrawIsPinned` and
  `theGeneratorIsPinned` pin values and passed, as they should. Final run: 1,142 tests in 103
  suites, all passing. SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Device.** iPhone 17, with both plists backed up. In English: today's Intermediate challenge
  quit after one right answer left the hub reading "Done today: 10 / 50"; today's link showed the
  taken note, whose Share Result copied the text with `version=6b385292`; a link for 30 November
  showed the closed note; tomorrow's with `version=00000000` showed the other-version note, Start
  began it, and sending the app home after one answer left it taken, which tomorrow's link then
  showed. The choice fixture showed no English before the choice and the English after the reason,
  and naître's new item under "Dans un récit littéraire". In French: the taken note (after the fix
  above), cold-launched from a link too. The widget's snapshot for today asks "tu retournais"
  while the challenge asks "nous retournerons". iPad Pro 11 in English: the other-version note,
  then Cancel. Both devices' plists were put back with `defaults import`, extra keys deleted, and
  both matched their backups; the iPad was shut down. Not heard with VoiceOver; read from the
  accessibility tree, where the English follows the reason.

## Phase 9: The Sentences

**Findings:** [F16](#f16), [F21](#f21), [L19](#l19), and from [T9](#t9) the content checks and
from [S3](#s3) the two scripts' shared loop. **Depends on:** nothing. **Decisions:**
[D11](#d11) (d). Josh reviews every redraft.

- `scripts/gap_sentences.py check` warns when a subjonctif blank equals the indicatif of its
  person and when a passé simple blank equals the présent, checks elision before the blank,
  compares a `gender` key with a visible subject, and says so when it skipped the form check
  for want of the corpus dump. The two scripts share one loop.
- The 35 subjonctif sentences are redrafted with a person or verb that tells the moods apart,
  with the five unidiomatic sentences and the four whose English spells the blank. Lean the
  redrafts away from the third person and the présent.
- `GapSentenceTests` gains the elision assertion.

**Done when** the check reports no warnings, `GapSentenceTests` passes with the count of
sentences unchanged or explained, and Josh has approved the redrafts.

**Tell Josh he could try:** Phrases à trous at Intermediate, and the review sheet of redrafts.

**How it differed:**

- **The redrafts.** I drafted them myself rather than with Sonnet subagents: 45 items was a short
  enough list to write and read in one pass. All are in [`sentence_redrafts.md`](sentence_redrafts.md),
  each beside what it replaced, and all are drafts (`reviewed: false`), so a debug build asks them
  marked Draft and a release build skips them until Josh approves. The count is unchanged at 750. Josh approved all 45 on
  2026-11-29 with `approve --all` in both scripts.
- **A person tells the moods apart only outside the first group's singular.** No je, tu, il, or
  ils form of a first-group verb has a subjonctif présent that differs from its présent, so 31 of
  the 35 moved to nous or vous, which "lean away from the third person" asked for anyway. rendre
  (je rende) and mourir (tu meures) keep a singular. concerner and fonctionner take a thing for a
  subject, and a nous or vous subject read badly, so each changed tense within its group of the
  brief: concerner, a top-25 verb, to a conditionnel passé ("Si cette règle avait été votée, elle
  {aurait concerné} tous les élèves"), and fonctionner to a conditionnel présent. Their ids changed
  with their tense, and nothing referred to the old ones. The subjonctif sentences fall from 71 to 69.
  Triggers vary now: il faut que is 6 of the 33, against about half before.
- **The nous and vous redrafts equal the imparfait**, as the 20 older ones do. D11 (d) names the
  indicatif présent only, so the check does too.
- **The English.** "Lean away from the présent" I read as L19's note on the distribution, so the
  two présent sentences whose English spelled the blank (assurer, imaginer) kept their French and
  their tense and changed only the English. The script now reports an English that holds the blank
  as a whole word; that rule finds exactly L19's four in the old file.
- **F21's choice items.** `partir.passéComposé.1` got a cue too ("et elles rentrent demain"),
  though the finding suggested one only for `aller.imparfait.1`, since the same reviewer called its
  "partaient" acceptable in some readings.
- **The check reported five problems before this phase**, all false: an object nous or vous after
  a noun subject ("ce magasin vous {garantirait}") was taken for the subject. A nous or vous now
  counts as the subject only at the head of its clause or after que, quand, si, or the like. With
  that, the old file's report was exactly the 35, dire's passé simple, and L19's four.
- **The gender check is a word list.** Determiners and pronouns count in the blank's clause, names
  and nouns anywhere before it, so "Le soir, nous {sommes allées}" is not read as masculine. A new
  subject the lists lack goes unchecked; the script's comment says to add it. It agrees with all 19
  gendered sentences.
- **One shared module, not two loops.** `scripts/authored_content.py`. Both scripts' `review --all`
  sheets and an `approve --all` round trip were byte-identical to the old scripts'. Running a script
  now writes `scripts/__pycache__/`, so `.gitignore` gained `__pycache__/`.
- **Tests.** Two new `@Test`s in `GapSentenceTests`:
  `theWordBeforeTheBlankElidesAsFrenchDoes` (over the file, and on five fixtures: je {ai fini},
  j'{suis allé}, ne {aimes}, je {hache}, je {hésite}) and `noSubjonctifOrPasséSimpleIsAlsoThePrésent`
  (over the file, and on four fixtures). Against the old `gap_sentences.json` the second recorded
  36 issues, the 35 and dire. The first passes on the old file, which had no elision error, and its
  fixtures are what show it can fail. Final run: 1,144 tests in 103 suites, all passing. SwiftLint
  `--strict`: 0 violations. `check_docs.py`: 0 problems. `gap_sentences.py check`: 0 problems in 750
  sentences; `choice_questions.py check`: 0 problems in 66 items.
- **Device.** With `sentencesFixtureIDs` and the first two `choicesFixtureIDs` pointed at redrafts for
  the check, then put back. iPhone 17 in English: Phrases à trous showed empêcher's draft with the
  Draft label, and "fermez" for "que vous {fermiez}" drew "That is the indicatif présent. Try once
  more.", which the old "que tu {fermes}" frame could not; the round's ten redrafts took their
  answers. In French: the choice fixture's aller and partir items with their reasons and English,
  and a held correction completing "Il fait froid : j'aimerais que vous fermiez la fenêtre." iPad
  Pro 11 in English: the same fermez diagnosis, on one line; the iPad was shut down. These runs
  added answers to both devices' practice records, which I did not back up or restore.

## Phase 10: Clocks, Calendars, and the Reminder

**Findings:** [L10](#l10), [L12](#l12), [L13](#l13), [C5](#c5), [C6](#c6), [C7](#c7),
[T6](#t6), and from [S3](#s3) the day helpers and from [C10](#c10) the Live Activity's timer.
**Depends on:** Phase 1. **Decisions:** [D16](#d16) (c), [D17](#d17) (a). Josh reviews the
notification's new line.

- The Speed Round's minute is measured against a deadline, so time away counts.
- A daily session counts for the day it began.
- The streak's keys and the reminder's dates are Gregorian in the current time zone. One day
  helper serves the streak, the record, and the verb of the day.
- Reschedules are serialized, replace by identifier, and finish under a background task.
- The reminder counts what its session would ask, and the repair day's notification opens with
  the offer, in a line Josh reviews in both languages.
- A miss in a round's last two questions is not re-asked in the round.
- The Live Activity's timer stops while a correction is held, and `correctCount` is shown or
  goes.
- The two wall-clock tests take a fixed `now` and calendar.

**Done when** tests pin: a Speed Round started, left for 90 seconds by the injected clock, and
resumed is over; a session begun at 23:56 and finished at 00:02 counts for the first day; the
streak's keys round-trip in the Chinese calendar through 2028's leap month; the reminder's
count for a learner with due items beyond the level; a miss on question 9 or 10 adds no
question; and both formerly wall-clock tests pass at any hour.

**Tell Josh he could try:** a Speed Round with a trip to the Home screen; the reminder turned
on, then its time changed twice quickly.

**How it differed:**

- **Every quiz clock measures time** (Josh, 2026-11-29, asked because C10's jump back had two
  fixes). `Quiz.clockStartDate` moves later by each stop (`clockStopDate`), the timer only reads the
  clock, and the Live Activity counts from the same start. A held answer and a round's results stop
  the clock; time away from the app does not. So the Speed Round's deadline and the Live Activity's
  timer are one mechanism. A Speed Round's `elapsedTime` stops at 60, and `process(proposedAnswer:)`
  reads the clock first, so an answer typed on the return before the next tick finds the round over.
- **The re-ask rule counts first-asked questions.** A miss is re-asked only when at least two of the
  round's first-asked questions follow it (`Quiz.reaskMinimumFollowing`), so an earlier miss's
  re-ask waiting at the end does not make room for question 9's. A Verb Essentials blank keeps its
  step rule wherever it falls, since D16 (c) was written about a lone question.
- **The Live Activity.** Held, the state has no start date and carries the time stopped at, which
  the widget now shows for any state without a start date, not only a finished one. Holds update the
  activity, so `QuizLiveActivityTests` counts one update per answer that holds. `correctCount` went.
- **The days.** The one helper went into `WidgetDateHelper`, which already held the Gregorian
  calendar, rather than a new type; it is now nonisolated and serves the app as much as the widgets,
  so the name undersells it. Every function takes a calendar and reads only its time zone. The
  streak's epoch is a fixed instant. `PracticeRecord.daysBetween` is gone, and `PracticeStore.calendar`
  is no longer private, so that `World.rescheduleReminders` plans in the store's calendar.
- **The repair line** replaces only "two sessions" days. A day with one repair session done, which
  only today's reminder can be, keeps "One more session today keeps your 3-day streak.", which
  already opens with the offer.
- **C7** is fixed as suggested and stays Suspected, since the notification center is out of a test's
  reach. `SerialTasks` (new, `Conjuguer/Utils/`) is tested for order, `staleIdentifiers` for what is
  removed, and `triggerComponents` for a date in the Chinese leap month. The background task waits
  for a device, in `docs/release.md` item 13 with the Live Activity's Lock Screen.
- **Tests.** `TestClock` in `TestUtils.swift`. New: `timeAwayFromTheAppCounts`,
  `timeAwayFromTheAppCountsTowardTheMinute` (started, left 90 s, over at the next tick),
  `anAnswerAfterTheMinuteIsNotCounted`, `aMissInTheRoundsLastTwoQuestionsAddsNone` (questions 8, 9,
  10), `aPendingReaskLeavesTheLastTwoQuestionsUnreasked`, `theLiveActivitysTimerStopsWhileACorrectionIsHeld`,
  `aSessionCountsForTheDayItBegan` (23:56 to 00:02), `aStreakKeepsItsDaysInTheChineseCalendarThrough2028sLeapMonth`,
  `aReminderCountsNoMoreThanItsSessionAsks`, `aRepairDaysReminderOpensWithTheOffer`, and the three in
  `ReminderSchedulerTests`. Changed: the clock tests, the Speed Round suite, the lifecycle test, the
  last-answer test, the Live Activity count test, and T6's two. Each fix was put back to the old
  behavior one at a time and the tests run: every one failed (29 issues in the first run, 9 in the
  second), then passed restored. Final run: 1,157 tests in 104 suites, all passing. SwiftLint
  `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Device.** iPhone 17 in English: a Speed Round answered once, left at the Home screen for 80
  seconds, came back as its results; a default Intermediate round answered wrong throughout asked
  17 questions, re-asking 7 of the 9 typed misses, none after questions 9 and 10. In French: the
  hub's daily row with a seeded repair day, then a reminder two minutes ahead that arrived as "C’est
  l’heure de conjuguer / Deux séances aujourd’hui, et votre série de 2 jours continue." through the
  new scheduler. iPad Pro 11 in English: the same seed, but notifications had been refused on that
  simulator, so the app turned the reminder Off with its red line, as it should; I did not reset its
  privacy settings, and the English line is checked only by test. Both simulators' streak and
  reminder settings were put back (the streak key removed, the reminder Off at 18:00), and the iPad
  was shut down. The wrong-answer round and the Speed Round wrote to the iPhone's practice record
  and last result, which I did not restore. No quiz fixture default was set.

## Phase 11: The Hub

**Findings:** [C1](#c1), [S2](#s2), [I2](#i2), and from [C10](#c10) the tile, the Last Quiz
row's title, and the tip. **Depends on:** Phases 5 and 8, which change what rows show.
**Decisions:** none.

- A `QuizHubView` over a model that computes every row from one injected date and refreshes
  when the scene becomes active and when the day changes. The challenge's key is computed when
  its row is tapped.
- The rows' decisions are the model's, with tests: Review's and My Mistakes' lines, the Speed
  Round's lock, the challenge's start or share, the Last Quiz row's lines.
- `CustomQuiz` returns why Start is disabled, and one place words it.
- "10 Questions" shows what the list can ask. A Last Quiz row whose collection no longer
  resolves has a title that fits. `TryQuizTip` is retired in one place.
- At the results, VoiceOver hears the score before the best, the streak, or the challenge's
  line, and each row's mark has a label.

**Done when** the model's tests pin each row across a change of day, with the confirmation
[C1](#c1) describes tried on the simulator across a real midnight if a session is open then, or
left in `docs/release.md` if not; `QuizView.swift` holds the question alone; and the hub looks
as it did on both devices.

**Tell Josh he could try:** every row of the Quiz tab in both languages, and the results under
VoiceOver.

**How it differed:**

- **The shape.** `QuizHub` (new, `Conjuguer/Models/`) is a value built from a date, the level, the
  practice store, My Verbs, and the custom quiz, and each row is a property or function of it:
  `dailySession`, `challenge` (`.start(key)` or `.share(result)`), `recordSession(_:)`,
  `masteryDetail`, `sentences`, `speedRound`, `lastQuiz` (its `daysAgo` counted in the store's
  calendar), `questionCount(for:)`, `canStart(_:)`, `myVerbsNote`, and `customQuizNote`.
  `TabQuizScope` moved there. `QuizHubView` keeps the date in `@State` and moves it on appearing,
  on the scene becoming active, and on `NSCalendarDayChanged`. Due dates fall at midnight
  (`ReviewSchedule`), so a date moved only then stays right all day, and a redraw from a changed
  record still reads the hub's date rather than the clock. The challenge row's tap sets the date to
  now and asks that hub, which is "the key computed when its row is tapped". The work each render
  does is the same as before; what changed is that it is one value with tests, not view code.
- **What stayed in `QuizView`.** "Holds the question alone" is nearly true: `QuizView.swift` went
  from 1,615 lines to about 800, and besides the question and the results sheet it keeps the
  picker's choice and the challenge row's frame (as bindings the hub takes, so that the choice
  outlasts the quizzes it starts, since the hub's own state is rebuilt after each), Game Center's
  sign-in, and the reminder's and links' requests with the challenge's note. The requests stay
  because they arrive while a quiz may be under way, and the hub is not on screen then to drop
  them. `QuizSheet` stays too.
- **The rows** went to `QuizHubRows.swift` and became internal. `LastQuizResultRow` is gone: the
  Last Quiz row is a `QuizHubRowContent` with a new `subject` line and a monospaced detail, so it no
  longer repeats the layout. Its accessibility frame now spans the row, as every other row's does;
  it looks the same.
- **The blocker.** `CustomQuiz.blocker(at:myVerbs:)` returns `.nothingChosen`, `.noMyVerbs`,
  `.noCells`, or `.tooFewCells`, and `Blocker.line` is the one place that words them.
  `canBeAsked` is `blocker == nil`; `hasTooFewCells` is gone. The tab's note and the practice set's
  sheet both read `line`.
- **The tile** shows `askableCellCount(at:limit: 10)` of the picker's scope: 9 for aller alone at
  Beginner, 0 for an empty My Verbs (beside the note that says why Start is disabled).
- **The title** of a collection that no longer resolves is "Collection", a new key,
  `VerbCollection.fallbackTitle`, the same word in French. **Josh reviews it.** The verb page's
  fallback, the stored key itself, was left alone.
- **The tip** retires in `QuizView.start(scope:)`, which a sheet's quiz also passes through, and
  nowhere else.
- **I2.** `Quiz.completeRound` speaks "Score: 80, Correct: 8 / 10" first, from existing strings,
  before a best, a streak, or a challenge's line, for every round but the Speed Round's, whose
  time-up line already says its right answers. Each mark in the results list reads right, right on
  the second try, or wrong (`ConjugationResult.spokenName`, the strings Verb Essentials' rows
  already spoke, which now use it too), combined with the verb: "mauvaise réponse, aller".
- **Tests.** New `QuizHubRowTests` (12, at noon UTC on two days so that the challenge's key, read in
  the device's zone, differs anywhere): the streak, the challenge started, shared, and at another
  level, Review after the midnight that follows a miss, the last quiz's days, a Speed Round's last
  quiz, the Speed Round's lock, the My Verbs tile, the custom note, the collection's title, the
  marks' names, and the spoken score; nested in `QuizTests`, the tile against the round it starts.
  `CustomQuizTests` asserts the blocker in place of `hasTooFewCells`, plus a test that each blocker
  has its own line. Reverting the hub's date to `.now` in each row, the tile to 10, and the title to
  Practice Set failed eight tests, each where expected, and they passed restored. Full run: 1,171
  tests in 106 suites, all passing. SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Midnight.** No session was open at midnight (the work ran at 08:30), so C1's confirmation waits
  in `docs/release.md` item 14.
- **Device.** Before any change, the hub was screenshot and its accessibility tree saved on the
  iPhone 17 (top and three scrolls) and the iPad Pro 11 (top), both in English. After: every label
  and identifier the same on both, and the pixels the same apart from the pulsing Start button,
  the scroll indicator, one swipe that stopped at another offset, and the Last Quiz row's wider
  accessibility frame. In French on the iPhone every row read as before, and the My Verbs tile read
  10 for the simulator's 21 verbs. A Test Me on aller, answered wrongly, showed each result as
  "mauvaise réponse, aller"; it wrote three misses to the iPhone's practice record and its last
  result, which I did not restore. VoiceOver was not heard. The iPad was shut down.

## Phase 12: Links, Sheets, and Shared Sets

**Findings:** [C2](#c2), [C3](#c3), [C9](#c9), [L14](#l14), and from [C10](#c10) the
`quiz/start` link. **Depends on:** nothing. **Decisions:** [D19](#d19) (a), [D20](#d20) (a),
[D21](#d21) (a).

- A sheet's quiz that disappears while a question waits quits: the signal is sent, the
  abandonment entry cleared, the timer stopped.
- A link that arrives while a sheet's quiz is under way waits and opens when the quiz is quit
  or finished. A `quiz/start` link does not discard results on screen.
- A link that arrives during onboarding is kept and opened when onboarding closes. Decide by
  trying it what a results sheet needs.
- A set over a collection always carries the sharer's level.
- A shared My Verbs carries the starred verbs alone. A QR code carries up to 30 verbs and a
  link up to 100, a received list is capped on the way in, and the QR screen says so when the
  list is longer than its code carries.
- A set that lost verbs or its model on the way in says so above Start.
- Correct the comments and the doc lines [C9](#c9) and [G1](#g1) name.

**Done when** tests pin: a routed sheet replaced mid-question sends `quizQuit`; a link sent
during a sheet's quiz is pending until it ends; a set over the verbs taking être asks a
Beginner and an Advanced opener the same band; a link of 200 verbs is cut to 100; the capacity
test sorts by encoded length and holds at 30; and the first-launch steps of [C3](#c3) show the
set on a scratch simulator.

**Tell Josh he could try:** a set's code scanned with the Camera, which also settles
[G2](#g2)'s first item; a set opened mid-quiz.

**How it differed:**

- **One slot, three holds.** `SceneRouter.pendingDeeplink`, which held a cold launch's link, now
  holds any link that cannot show yet, the latest replacing an earlier one, and `handle(_:)` is
  the one gate: the verbs not loaded, the onboarding showing (`SceneRoot.showsOnboarding`,
  injected so that tests can hold it), or a sheet's quiz under way (`Quiz.isUnderWay`: a question
  waiting or its results showing, since closing the results loses Ten More too). A link that opens
  a page also waits over the Quiz tab's results. Each hold drains where it ends: the verbs' load,
  the cover's `onDismiss`, the sheet's disappearance, the results' `onDismiss`. `QuizSheet` tells
  its window's router when it appears and disappears, and the tab's `QuizView` names its quiz on
  appearing, because reading `World.quiz` would have tied every router test to whatever results an
  earlier test left on `Current.quiz`. A request (`quiz/daily`, `quiz/challenge`) does not wait
  over the tab's results: the tab drops it, as before.
- **A sheet gone mid-question** quits through `SceneRouter.sheetQuizDidDisappear(_:)`, with
  `Quiz.quit(playsSound: false)`, since a trombone for a sheet the learner did not close would be
  wrong. The plan's test, "a routed sheet replaced mid-question sends `quizQuit`", became that
  method's test: with links waiting, a link no longer replaces a sheet mid-question, so the
  disappearance is what remains to pin. Command-F does nothing during a sheet's quiz rather than
  wait, since it is a keystroke, not a link.
- **C3 tried.** On a scratch simulator (created for it and deleted after), the old build did not
  lose the set: it presented the set over the onboarding, which came back beneath it after Done.
  The fix changes that order to onboarding, then the set over the tabs. The results sheet,
  tried on Conjuguer's iPhone, was the real loss (C3's note under the finding).
- **Sharing.** `PracticeSet(sharing:level:starredVerbs:)` is failable: nil when My Verbs has
  nothing starred, or when the shared set would have too little to ask. The hub then shows no
  Share. It says nothing about why, which seemed better than a line about stars under every
  custom quiz; Josh may want one. He kept it silent on 2026-11-29. A kept list is cut to 100 when shared too.
- **The QR code.** `carriedByQRCode` cuts a list to 30, and the QR view shows that set's summary
  ("Verb List · 30 verbs") with the note under it. Measured by a probe since deleted: the thirty
  longest infinitives by encoded length, with every tense, make a version-27 code (125 modules a
  side); fifty, version 33; a hundred, none. Thirty is D20's number and still a dense code for a
  projector. A class list of ordinary verbs at one tense is far smaller.
- **What was left out.** `PracticeSet.leftOut` is `.someVerbs` (a list lost unknown verbs or was
  longer than 100) or `.verbs` (the whole list, or the model). Two lines, above Start. The cap's
  case says "could not be opened in this version", which is true of a list past 100 as well.
- **New strings, for Josh to review:**
  - `PracticeSet.someVerbsLeftOut`: "Some of this set’s verbs could not be opened in this version
    of Conjuguer and were left out." / "Certains verbes de cette série d’exercices n’ont pas pu
    être ouverts dans cette version de Conjuguer et ont été laissés de côté."
  - `PracticeSet.verbsLeftOut`: "This set’s verbs could not be opened in this version of
    Conjuguer and were left out." / "Les verbes de cette série d’exercices n’ont pas pu être
    ouverts dans cette version de Conjuguer et ont été laissés de côté."
  - `PracticeSet.qrCodeCarries`: "This code carries the first 30 of the 45 verbs, since a fuller
    code is hard to scan from across a room. Share the link to send them all." / "Ce code
    contient les 30 premiers des 45 verbes, car un code plus chargé se lit mal de loin. Partagez
    le lien pour les envoyer tous."
  "Série d’exercices" is today's word; [D22](#d22) makes it "fiche d’exercices" in Phase 15.
- **Tests.** New `LinkWaitingTests` (7, nested in `DeeplinkTests`): a link during a sheet's quiz
  waits through its results until the sheet goes, the later link winning; a daily link waits and
  Command-F does nothing; a sheet gone mid-question sends `quizQuit` and clears its abandonment
  entry; one gone after its quiz ended sends nothing more; the onboarding holds a link; a page
  waits over the tab's results and a request does not; `quiz/start` leaves results on screen.
  `PracticeSetTests`: the starred verbs capped at 100, nothing starred or nothing to ask shares
  nothing, the level carried with a collection and a model, a link of 200 cut to 100, five links
  and what each left out, and the capacity test sorted by encoded length, holding at 30, with a
  hundred fitting no code; in `QuizTests`, a set over the verbs taking être asks a Beginner and an
  Advanced opener the same questions over five seeds. With the holds, the quiet quit, the
  results' guard, the collection's level, and the cap each reverted and 30 put back to 100, every
  link test, the level tests, the 200-verb test, and the capacity test failed, and the old tests
  passed; restored, all passed. The starred-only sharing and `leftOut` are new API, with no old
  code to fail against. Full run: 1,183
  tests in 107 suites, all passing. SwiftLint `--strict`: 0 violations. `check_docs.py`: 0
  problems.
- **Device.** On the iPhone 17 in English: a set with an unknown verb showed the line; its quiz,
  one answer in, kept its question when a `verb/parler` link arrived, and Quit opened parler's
  page; a default quiz swept to its results kept them when a set's link arrived, and Done opened
  the set. In French, a set whose model is unknown showed the French line. On the iPad Pro 11 in
  English, the same line, and the same wait through a set's quiz. On the scratch iPhone, the
  first launch and the QR view with 45 starred verbs. The iPhone's practice record gained the
  misses of two swept quizzes and one answer of a set's, which I did not restore. VoiceOver was
  not heard; the new lines are plain text read in order before Start or under the summary. The
  iPad was shut down.

## Phase 13: Privacy in the Code

**Findings:** [P1](#p1), [P2](#p2), [P3](#p3), [P5](#p5), and from [C10](#c10) a link's source
and from [P8](#p8) Reset Practice. **Depends on:** Phase 5, which settles [P6](#p6).
**Decisions:** [D18](#d18) (a), (b), (d).

- No question count, on completion, quit, or abandonment, for a model's practice in either
  mode or for a scope whose verbs are a list.
- A Review or My Mistakes session sends one `quizCompletion`, at its first round, and no
  `duration`.
- Each link's route accepts only the sources it can carry and falls back to `deeplink`.
- Reset Practice resets the Game Center achievements too, and its alert and description say so
  in both languages.
- The spy asserts that every key is a `ParameterKey` and every value comes from its key's
  closed set, and one test drives a session of every `QuizScope.Kind` through it.
- The four sources stay, and the ruling is recorded in `docs/feature_architecture.md`
  § Analytics.

**Done when** tests pin: no count is sent for a one-verb model's quiz at any level; a
three-round My Mistakes sends one completion with no duration;
`quiz/start?source=review` reports `deeplink`; and adding an unknown key anywhere fails the
allow-list test. Every change is staged in both languages.

**Tell Josh he could try:** Reset Practice, and then Game Center's achievements.

**How it differed:**

- **No count, not a band, for a list.** P1 offered either. A band of a one-verb model's three or
  five questions would still have been unique to it at some level, and the counts serve only to
  show how far Ten More carried a session, which a list's sessions rarely reach. So a model's
  practice in both modes, a collection's quiz, My Verbs, Test Me, and a custom quiz or practice set
  whose verbs are a list send neither count. "A scope whose verbs are a list" became
  `verbs == nil` for the custom quiz and the set, and an explicit case for the rest, so a custom
  quiz over a featured collection (whose verbs are a list) sends none either.
- **A record session: no duration on the quit too.** D18 (b) named the completion. A first-round
  quit's band says roughly how many items were asked before it, so `sendsDuration` drops it from
  every signal of Review and My Mistakes. A later round sends nothing at all: no completion, no
  quit, and no abandonment entry, as Konjugieren's `signalsLaterRounds` does.
- **The allow-list is structural and runs in every quiz test.** The protocol takes
  `[ParameterKey: String]`, so "adding an unknown key anywhere" is now a compile error rather than
  a test failure, which is the stronger form of the Done-when. The spy records values outside
  `ParameterKey.admits(_:)`, and the `.testWorld` trait fails the test, so every suite that holds
  the trait, which is every suite that starts a quiz, checks each value it causes. `TestWorldTests` pins that the trait
  catches one (a known issue). Three loose strings became types along the way:
  `PracticeSetOutcome` (`viewPracticeSet`'s "opened"/"invalid"), `PracticeSetShareMethod`
  (`tapSharePracticeSet`'s "link"/"qrCode"), and `CustomQuiz.Choice`. A band's closed set is its
  outputs over inputs past its edges (`AnalyticsBand.outputs(of:)`), so a band's strings are
  written once. `viewName` admits a type's name, which `.recordsAppearance(as:)` now takes as a
  type rather than a string. The producers that built `[String: String]` (`SearchReport`,
  `VerbVisit`, `VerbCollection.viewParameters`, `VerbVisitTracker.Effect`) now build
  `[ParameterKey: String]`; the spy still records the raw-keyed dictionary TelemetryDeck receives,
  so the seventy existing assertions stand.
- **A link's sources.** Each route names its own: `verb/` `widget`, `control`, `shortcut`,
  `lookup`, `spotlight`; `search` `control`, `lookup`, `quickAction`; `model/` and `list/`
  `sharedLink`; `quiz/set` `sharedLink`, `qrCode`; `quiz/daily` `reminder`; `quiz/challenge`
  `challengeLink`, `challengeWidget`. Spotlight and the quick action hand the router a value, not a
  URL, but are named so that their links round-trip. `quiz/start` carries none, and its case lost
  its `source`, since no surface sends one. The two tests that sent `quiz/start?source=control` or
  `?source=widget` now expect `deeplink`.
- **Reset Practice and Game Center.** `GameCenter.resetAchievements()`: `GameCenterReal` calls
  `GKAchievement.resetAchievements` only while signed in, since the next player to sign in may be
  someone else, and clears its cache of what Game Center holds so that progress rises again.
  Leaderboard scores cannot be withdrawn, and the text says so. A reset made signed out changes
  nothing in Game Center; the text says "if you are signed in". The description's "is never sent"
  was untrue (P8) and is gone. Not tried against a real Game Center account: the simulator runs
  `GameCenterSpy`.
- **New and changed strings, for Josh to review:**
  - `Settings.resetPracticeDescription`, its last sentences: "It also forgets which verbs you have
    opened, which the collections count as looked up, and resets your Game Center achievements if
    you are signed in. The record stays on this device. Game Center receives only your
    achievements’ progress and your leaderboard scores, and a score already on a leaderboard stays
    there. Your starred and recent verbs stay." / "Il oublie aussi les verbes que vous avez
    ouverts, que les collections comptent comme consultés, et réinitialise vos succès Game Center
    si votre compte y est connecté. Ce suivi reste sur cet appareil. Game Center ne reçoit que la
    progression de vos succès et vos scores de classement, et un score déjà au classement y
    reste. Vos verbes favoris et récents restent."
  - `Settings.resetPracticeConfirmMessage`, its first sentence: "… and the verbs each collection
    counts as looked up will be forgotten, and your Game Center achievements will be reset if you
    are signed in." / "… et les verbes que chaque collection compte comme consultés seront oubliés,
    et vos succès Game Center seront réinitialisés si votre compte y est connecté."
  The device's backups (P8) are left to Phase 14, which rewrites the practice record's paragraph.
- **Staged.** A new section of `docs/privacy_policy_pending.md`, in both languages, with U+202F in
  the French: the progress and duration bullets (the list of counts now complete: 10, 20 or more,
  15 to 20 a round in Verb Essentials, 5 in the challenge), a paragraph on what the four sources
  imply, and section 6's paragraph with the reset. Phase 14 reads it whole.
- **Tests.** New `AnalyticsPrivacyTests` (5): every one-verb model's quiz at every level, quit and
  finished, sends neither count; six list scopes send no count and a tenses-only custom quiz does;
  the spy flags four bad values; each key admits what the app sends and rejects nine others; a
  session of every one of the fourteen kinds passes the allow-list. In `QuizRecordSessionTests`, a
  three-round My Mistakes over 24 missed items sends exactly `quizStart` and one `quizCompletion`,
  without `duration`, and leaves no abandonment entry in its second round; in `DeeplinkTests`,
  every route against every source; in `LearnerVerbsTests`, Reset Practice resets the
  achievements; in `TestWorldTests`, the trait catches a bad value. `ModelPracticeTests`' two
  expectations of a count for a model alone now expect none. With the scope rules, the source
  filter, the reset, and `admits` each reverted, every new test failed and the older ones passed;
  restored, all passed. `--only-testing ConjuguerTests/QuizRecordSessionTests` does not run its
  nested suites, so the record-session and model-practice reverts were run in the full suite.
  Full run: 1,191 tests in 108 suites, all passing (one known issue, the trait's own test).
  SwiftLint `--strict`: 0 violations. `check_docs.py`: 0 problems.
- **Device.** On the iPhone 17 in English and French, Settings' description and the Reset
  Practice alert, cancelled each time so that the practice record stays; on the iPad Pro 11 in
  English, the description, and the iPad was shut down. Signals are not visible on a device, so
  the rest is the tests'.

## Phase 14: The Staged Policy and the Docs

**Findings:** [P4](#p4), [P7](#p7), [P8](#p8), [G1](#g1), [G2](#g2), [G3](#g3).
**Depends on:** Phase 13. **Decisions:** [D18](#d18) (c). Josh reads the staged text.

- The lifecycle bullet says which collections are named. The duration bullet's list of counts
  matches what Phase 13 left. The practice record's paragraph mentions backups.
- A new staged section names the SDK's default parameters, in both languages, from the SDK's
  source at the pinned version.
- The French is normalized to U+202F, in the pending file and in `docs/privacy_policy2.txt`,
  with a release-day step to check it.
- Every doc line and comment [G1](#g1) lists that no earlier phase corrected. The comments
  [G3](#g3) lists go.
- `docs/release.md` gains [G2](#g2)'s checks.

**Done when** a table in **How it differed** sets each signal, key, and value in
`Analytics.swift` at HEAD beside its staged line in each language, and `check_docs.py` reports
0 problems.

**Tell Josh he could try:** reading the staged sections that changed.

**How it differed:**

- **One gathered section, not one more patch.** The staged text was thirty-two sections, many
  replacing a passage an earlier one gave, so the lifecycle bullet existed in thirteen versions and
  release day meant applying them in the right order. Phase 14 added a last section, "The staged
  text as it will read", that gives every passage of the policy the sections change in its final
  form, both languages, and the file's release-day step now applies that section alone. The earlier
  sections stay as the record of why, and the step for a new signal now adds a dated section
  before the last and brings the last up to date. The bullets of section 2 are in one order of
  topic (screens, the quiz's five, the set's three, actions, the browse signals, then the Quiz tab's
  later ones), where the patches' "after the last" had left it to whoever spliced them.
- **P4.** The bullet names a collection "for the four featured ones and for a custom quiz or
  practice set whose verbs are the verbs taking être, the irregular futur stems, or the pronominal
  verbs", says a model is named only as a model and no other choice of verbs is named, and keeps
  "but not which tenses". The editor's top 100 is a band (`QuizVerbSet.band(.top100)`), so it sends
  no `collection`, which the bullet's wording allows.
- **P8.** The counts now allow a round shorter than ten, since a short pool, such as a level's
  Phrases à trous, makes one. "Reports only its first ten questions" became "reports nothing after
  its first ten questions", true also of a first round shorter than ten. The backups have a
  paragraph of their own covering the list of verbs, the practice record, and the challenges'
  results, all in the App Group's defaults. The practice-record paragraph no longer says the record
  "is never sent", since the achievements' progress goes to Game Center. Phase 5's review-card
  dismissal date is not named: the paragraph does not list the record field by field, and the
  backups paragraph covers it with the settings.
- **A gap the table found.** `viewPracticeSet` sends `deeplink` for a set's link without a source,
  and its bullet named only a shared link and a QR code. It now says "or another link".
- **P7, and the salt.** The SDK's defaults are named from its source at 2.14.1, in one paragraph
  after the list. Reading `SignalManager` found that `TelemetryDeck.Config(appID:)` leaves the salt
  empty, so the shipped policy's "On your device, any identifiers are salted and hashed" is untrue
  of the device's step; the staged bullet says "hashed". Setting a salt in `AnalyticsReal` would
  make the old words true again, at the cost of every install's hashed identifier changing once,
  so TelemetryDeck would count each install as new. Josh left it to the session's judgment on
  2026-11-29, and the code stays unchanged: the servers salt and hash again, so "hashed" is true
  and enough, and a one-time count of every install as new would spoil the history.
- **The French spaces.** A script replaced every plain or no-break space before `:`, `;`, `!`, and
  `?` and inside « » with U+202F, in the French sections only: 208 marks in the pending file (84 were
  already right, as the review counted) and 11 in `privacy_policy2.txt`. It found none of either
  kind outside the French. The release-day step says what to search for.
- **G1.** Already true: § Levels' cap and overload (Phase 6), the slip line of § The Practice
  Record (Phase 4), § Daily Challenge's headline (Phase 8), and the three comments. Corrected here:
  `CyclingDeck` twice, § Practice Sets' `collection`, the widget line, § One More Try's limit,
  § Analytics' SDK paragraph, its `tab` row, and its list of counts, the leaderboard line in
  `docs/game_center_setup.md`, and `AnswerSlip`'s comment. Left for their phases: § Speed Round's
  "across batches too" (T9, Phase 17) and `docs/voiceover.md`'s correction (I1, Phase 15).
- **G3.** The ten comments named, deleted or, for the attributions and the citation, cut to their
  rationale. The test's phase narration went whole, since the test's name says what it checks.
- **G2.** `docs/release.md` items 15 to 19: the Camera and a set's code (which a development build
  settles), the challenge on two devices, a delivered reminder tapped killed and in the background,
  a first launch from a set's link and a set's link over the results, and App Store Connect's App
  Privacy answers, with a newer SDK's defaults read first. Item 14, the midnight hub, was Phase 11's.
- **Two more gaps, closed on Josh's word to use judgment (2026-11-29).** `MainTabView` has reported
  itself through `viewAppeared` at each launch since 2021, and the screens bullet, shipped and
  staged, did not name it (`privacyPolicy4.md` calls it "Launching the app"); E1 and F1 now begin
  with "the app's tabs when it opens" and « les onglets de l'application à son ouverture ».
  `quizAbandon` carries `level`, which the level bullet covered only as a quit; E3 and F3 now add
  "or leave the app during one" and « ou quittez l'application pendant celui-ci ».
- **Checks.** No behavior changed: the Swift edits are comments. Full run: 1,191 tests in 108 suites, all passing (one known issue, the trait's own test), as at Phase 13. SwiftLint
  `--strict` on the nine changed Swift files: 0 violations. `check_docs.py`: 0 problems. Nothing a
  learner sees changed, so no simulator check was made.

**Each signal at HEAD beside its staged line** (the last section of
`docs/privacy_policy_pending.md`; "E" and "F" number its bullets in list order, and "¶" names a
paragraph after the list). Every one of the 26 `AnalyticsName` cases, 19 `ParameterKey` cases, and
their values appears.

| Signal | Keys: values at HEAD | English | French |
|---|---|---|---|
| `viewAppeared` | `viewName`: `VerbBrowseView` | E1 "verbs" | F1 « verbes » |
| | `ModelBrowseView`, `ModelView` | E1 "verb models" | F1 « modèles de verbes » |
| | `RelatedVerbListView` | E1 "lists of related verbs" | F1 « listes de verbes apparentés » |
| | `VerbCollectionView` | E1 "collections of verbs" | F1 « collections de verbes » |
| | `QuizView`, `QuizResultsView`, `CustomQuizEditor`, `ModelPracticeListView` | E1 "quiz" | F1 « quiz » |
| | `MasteryView` | E1 "your mastery of conjugations" | F1 « votre maîtrise des conjugaisons » |
| | `InfoBrowseView`, `InfoView` | E1 "info articles" | F1 « articles d'information » |
| | `SettingsView` | E1 "settings" | F1 « paramètres » |
| | `TutorView` | E1 "the tutor" | F1 « le tuteur » |
| | `MainTabView` | E1 "the app's tabs when it opens" | F1 « les onglets de l'application à son ouverture » |
| `viewAppeared` of `VerbView` | `viewName` `VerbView`; `source`: `browse`, `search`, `searchGuess`, `modelPage`, `infoLink`, `widget`, `control`, `shortcut`, `deeplink`, `resume`, `related`, `spotlight`, `lookup`, `recent`, `myVerbs`, `reviewCard`, `mastery`, `list`, `quizCorrection` | E1 "verbs"; E12 "How you reached a verb's page: for example …", whose examples name the kinds | F1; F12 « La façon dont vous avez atteint la page d'un verbe » |
| `leaveVerbView` | `deepestSection`: `header`, `simple`, `compound`, `etymology`, `example`, `related`; `dwell`: `0-5s`, `5-15s`, `15-60s`, `60s+` | E13, the six sections and four times | F13, the same |
| `finishSearch` | `source`: `tab`, `control`, `quickAction`, `lookup`, `deeplink`; `outcome`: `opened`, `abandoned`, `noResult`; `matchKind`: thirteen kinds; `queryLength`: `1-2`, `3-5`, `6-9`, `10+`; `resultCount`: `0`, `1`, `2-10`, `11+`; `resultPosition`: `1`, `2-5`, `6+`, `none` | E14, "where it began (the verb list, Control Center, a Home Screen quick action, a shortcut, or a link)", "whether you opened a verb", "the kind of match … (for example …)", and the three bands | F14, the same |
| `quizStart` | `level`: `beginner`, `elementary`, `intermediate`, `advanced` | E3 | F3 |
| | `source` (quiz values, below) | E2 | F2 |
| | `collection`: `top100`, `etre`, `irregularFutur`, `pronominal`, `model` | E2 "which collection, for the four featured ones and for a custom quiz or practice set whose verbs are …", "named only as a model" | F2 « le nom de la collection, pour les quatre collections mises en avant et pour un quiz sur mesure … », « désigné seulement comme un modèle » |
| | `customChoice`: `tenses`, `verbs`, `both` | E2 "whether it chose tenses, verbs, or both, but not which tenses" | F2 « s'il porte sur des temps, des verbes ou les deux, sans dire quels temps » |
| `quizQuit` | `level`, `source` | E2 "quitting", E3 "quit" | F2 « abandon », F3 |
| | `lastQuestionIndex`: digits, not for the scopes `sendsQuestionCounts` excludes | E4, with its exceptions | F4, the same |
| | `duration`: `0-3s`, `3-15s`, `15-40s`, `40s-2m`, `2m+`, not for Review or My Mistakes | E5's five bands, "except for a review or practice of your mistakes" | F5, the same |
| `quizCompletion` | `level`, `source`, `duration` as above | E2, E3, E5 | F2, F3, F5 |
| | `questionCount`: digits, as `lastQuestionIndex` | E5 "(10, or 20 or more …, or fewer when a round runs out …; 15 to 20 … Verb Essentials; 5 in the daily challenge)", its exceptions, and "reports nothing after its first ten questions" | F5, the same |
| | `streak`: `1`, `2-6`, `7-29`, `30+` | E2 "roughly how many days in a row … (1, 2 to 6, 7 to 29, or 30 or more)" | F2, the same |
| `quizAbandon` | `level`, `source`, `lastQuestionIndex` | E2, E3 "or leave the app during one", E4 "or leave the app during it … reported the next time you open the app" | F2, F3 and F4 « ou quittez l'application pendant celui-ci » |
| `gameCenterAuthSucceeded`, `gameCenterAuthFailed` | None | E9 "whether Game Center sign-in succeeded" | F9 « la réussite ou l'échec de la connexion à Game Center » |
| `tapPlayGame` | None | E9 "opening the game" | F9 « l'ouverture du jeu » |
| `tapShowOnboarding` | None | E9 "reshowing the onboarding" | F9 « le réaffichage de l'introduction » |
| `tapTenseArticle` | None | E9 "opening a tense's article from a verb's page" | F9 « l'ouverture de l'article d'un temps » |
| `tapShareVerb` | None | E9 "tapping the button that shares a verb's page" | F9 « un appui sur le bouton de partage de la page d'un verbe » |
| `tapStarVerb` | `starred`: `true`, `false` | E9 "starring a verb or removing its star" | F9 « l'ajout ou le retrait de l'étoile d'un verbe » |
| `viewReviewCard` | None | E10 | F10 |
| `tapRevealReviewCard` | None | E9 "revealing the conjugations on a review card" | F9 « l'affichage des conjugaisons d'une carte de révision » |
| `viewCollection` | `collection`: the four featured; `source`: `tab`, `sharedLink`, `deeplink` | E11 "which one, and whether you reached it from the Models tab or a link" | F11, the same |
| `tapShareCollection` | `collection`: the four and `model` | E11 "with which collection (a model's collection is named only as a model)" | F11, the same |
| `tapSharePracticeSet` | `method`: `link`, `qrCode`; `customChoice` | E6 | F6 |
| `viewPracticeSet` | `source`: `sharedLink`, `qrCode`, `deeplink`; `outcome`: `opened`, `invalid` | E7 "a shared link, a QR code, or another link, and whether the app could read it" | F7, the same |
| `tapKeepPracticeSet` | None | E8 | F8 |
| `tapResetPractice` | None | E15 | F15 |
| `tapViewLeaderboard` | `source`: `tab` | E16 "from the Quiz tab" | F16 « depuis l'onglet Quiz » |
| `tapViewAchievements` | `source`: `tab` | E18 "from the Quiz tab" | F18, the same |
| `tapDailyReminder` | `enabled`: `true`, `false`, `denied` | E17 "on or off …, and whether you allowed notifications" | F17, the same |
| `tapShareChallenge` | `level` | E19 "and the challenge's level, but not the result" | F19 « avec le niveau du défi, mais pas le résultat » |

The quiz signals' `source`, beside E2 and F2:

| `source` | English | French |
|---|---|---|
| `tab` | "the Quiz tab, over every verb" | « l'onglet Quiz, sur tous les verbes » |
| `myVerbs` | "over My Verbs" | « sur « Mes verbes » » |
| `custom` | "over a custom choice" | « sur mesure » |
| `review` | "as a review of what is due" | « en révision de ce qui est à revoir » |
| `mistakes` | "as practice of your mistakes" | « pour revoir vos erreurs » |
| `daily`, `reminder` | "as the daily session, and whether you began it from its reminder" | « en « Séance du jour », et si vous l'avez commencée depuis son rappel » |
| `challenge`, `challengeLink`, `challengeWidget` | "as the daily challenge, and whether you opened it from a shared result or from the quiz widget" | « en « Défi du jour », et si vous l'avez ouvert depuis un résultat partagé ou depuis le widget du quiz » |
| `verbEssentials`, `recognition`, `sentences`, `speedRound` | "the Verb Essentials, Name the Conjugation, Sentences, or Speed Round exercise" | « L'essentiel du verbe », « Identifier la forme verbale », « Phrases à trous », « Contre-la-montre » |
| `verbPage` | "a verb's page" | « la page d'un verbe » |
| `list` | "a collection" | « une collection » |
| `sharedLink`, `qrCode` | "a practice set opened from a shared link or a QR code" | « une fiche d'exercices ouverte depuis un lien partagé ou un code QR » (« série » until Phase 15) |
| `modelAlone`, `modelMixed` | "the practice of a conjugation model, alone or mixed with models you know" | « l'exercice d'un modèle de conjugaison, seul ou mélangé aux modèles que vous connaissez » |
| `deeplink` | "a link from outside the app, Control Center, or a shortcut" | « un lien venu de l'extérieur de l'application, le Centre de contrôle ou un raccourci » |

The four sources that follow the record (`mistakes`, `quizCorrection`, `speedRound`, `modelMixed`)
also have the second ¶ in each language. TelemetryDeck's own parameters and signals have the third.

## Phase 15: Interface Text and VoiceOver

**Findings:** [I1](#i1), [I3](#i3), [I4](#i4), [I5](#i5), [I6](#i6). **Depends on:** nothing.
**Decisions:** [D22](#d22) (a). Josh reviews every line.

- The held correction, the choice's sentences and reason, the Speed Round's miss line, and a
  spoken diagnosis give their French in a French voice. Confirm [I1](#i1) by ear first.
- "Série" is the streak alone, a round is a "manche", and a practice set is a "fiche
  d’exercices", in the catalog, the docs, and the staged policy.
- The lines [I3](#i3), [I4](#i4), and [I6](#i6) name. A test loads the catalog and checks that
  every key has a translated French value, that French punctuation carries U+202F outside the
  listed exceptions, and that specifiers agree ([T9](#t9)). The two dead `Info.purposeAndUse*`
  accessors go.

**Done when** Josh has approved the lines, the catalog test passes, and `docs/voiceover.md`
describes the correction as built.

**Tell Josh he could try:** a missed question under VoiceOver with an English interface; the
Quiz tab in French.

**How it differed:**

- **Four answers from Josh, 2026-11-29.** The plan left the shape of the fix open, so the session
  asked before building. (1) The correction is split into elements, not kept as one UIKit element
  with a speech language on each range, a mechanism neither app has tried. (2) A diagnosis, the
  choice's reason, and the second attempt's announcement stay whole sentences in the interface's
  voice, as the Info articles read their French terms; only a French value standing alone is
  marked French. (3) A wrong choice's verdict is "Incorrect." and the reason, without the right
  sentence, which is one swipe back, read in French and marked "The right choice". (4) The French
  verdicts are "Bonne réponse." and "Mauvaise réponse.", the widget's "Correct !" and "Incorrect"
  included.
- **I1 confirmed by reading, not by ear.** The card's label was a plain `String` on an element
  that ignored its children, so it had one language by construction. SwiftUI's
  `AttributeScopes.AccessibilityAttributes` has no speech-language key (read in the iOS 26.2 SDK),
  so no span of one label can be marked French. AXe reports no language, so the simulator shows the
  split but not the voices; `docs/release.md` item 20 is the check by ear.
- **What the split looks like.** Focus lands on "Incorrect. Your Answer:" (identifier
  `quiz_correction`, hint "Swipe right to hear both answers, then the links and Continue."); the
  answer, French; "Correct Answer:" with the differing letters as its value; the right answer,
  French and lowercased; the sentence, French; the diagnosis and the re-ask line. A choice's card
  is no longer a `Button`, which would flatten the sentence and its mark into one language: the
  sentence and tense are one French element with the button trait and an action, and the mark is
  an element in the interface's language. Its hint, "Chooses this sentence.", went with
  `Choice.rightChoiceSentence`, since a hint is read in its element's voice. The "Also spelled"
  line, which the finding did not list, had the same fault and got the same split.
- **Plurals by variation.** `PracticeSet.moreVerbs` and `QuizView.elapsed` use the catalog's plural
  variations, not the separate Singular and Plural keys the other counts use, because French puts 0
  in the singular ("0 seconde") and the count is the number interpolated. A test reads the French
  bundle and checks 0, 1, and 2.
- **The catalog test** (`LocalizationCatalogTests`) reads both catalogs from the source tree through
  `#filePath`. It checks the French, the specifiers, the U+202F, and that every key `L` and
  `WidgetL` name exists. Against the old catalog it recorded 56 issues: 23 keys with no French,
  which are not text (emoji, `%@`, the app's name, the test host's two lines) and now carry
  `shouldTranslate: false`; the six `TenseSecondName` keys whose French is deliberately empty, now
  named in the test; the missing elided key; specifiers; and the plurals. The rules' punctuation
  exceptions are listed by key. `.claude/rules/localization_catalog.md` says what the test checks.
- **I4 not as suggested.** "le c de %@" needs "d’" before avancer and acheter, so the lines follow
  `graveForEAcute`'s "change é en è". `softG` said "a et o" too.
- **`otherGroup` names the tense in every case**, not only for ouvrir's kind, since naming it is
  never false. A tense beginning with a vowel takes `Diagnosis.otherGroupElided`, and
  `AnswerDiagnosis.elides(_:)` now serves this line and `otherTense`.
- **The simulator.** iPhone in English, `corrections`: parler, être, finir, aller, and their
  re-asks read as the elements above; `choices`: each sentence one element with its mark after it;
  `sentences`: the completed sentence its own element. iPhone in French: the same card, "Mauvaise
  réponse. Votre réponse :", and the Quiz tab's lines. iPad in English: the same card and order,
  then shut down. Not driven: a recognition correction, a Speed Round miss, and "Also spelled",
  whose code paths are the ones above; and Another Round's "Encore une manche", a plain string.
- **The suite:** 1,198 tests in 109 suites, passing with the one known issue. The staged policy has
  a dated section, and its last section's French says "fiche d’exercices" and "manche".

## Phase 16: One Shape for a Quiz's Modes

**Findings:** [S1](#s1), [S3](#s3) (what is left), [S4](#s4), [C8](#c8), and from [C10](#c10)
the orphaned pattern. **Depends on:** Phases 2, 4, and 10, which edit the same paths.
**Decisions:** none. This phase changes no behavior.

- The fixtures and the announcements move out of `Quiz.swift`. The fixture's key is named once.
- A question carries one payload in place of three optionals, and the Speed Round has a submit
  path of its own that shares grading with the typed one.
- `QuizScope` says "Test Me" and "mixed" by its kind, not by a count or a nil.
- `SeededRandomNumberGenerator` moves to `Shared/` and the widget's copy goes.
- A record that fails to decode is copied aside before anything saves. `ReviewSchedule` and
  `DailyStreak` carry the "must be optional" note. A pattern no verb fits is not askable.
- Measure the save with a 2,000-entry record and coalesce it only if it shows.

**Done when** the suite passes with no test changed but for moved names, and
`Quiz.swift` holds the session alone.

**Tell Josh he could try:** a quiz of each kind, which should behave as before.

**How it differed:**

- **One caller did send a recognition question to `process`: a test helper.** S1 said no caller
  did. `Quiz.answerRightly()` in `TestUtils.swift` typed a recognition question's conjugation
  into `process`, which graded it as a typed answer and wrote the practice record, so
  `AnalyticsPrivacyTests.aSessionOfEveryKindSendsOnlyAdmittedValues` had never answered its Name
  the Conjugation session as a learner would. With the guard, nothing happened, and
  `finishRightly()` looped forever: the first full run hung in that test at 100% CPU. The helpers
  now answer a recognition question through `submitRecognition` (`RecognitionQuestion.rightAnswer`,
  and a wrong infinitive twice for `miss()`). That is the one test change beyond the moved names,
  and `.claude/rules/swift_testing.md` says how the helpers route each kind.
- **The moved names** are `QuizFixture.key` and `.current` (for `Quiz.fixtureKey` and
  `.fixtureName`), `QuizFixture.speedRoundItems` (for `SpeedRound.fixtureItems`, which moved too,
  so that every fixture is in one file), and `QuizFixture.choiceIDs` and `.sentenceIDs`. The fixture
  names became the enum's cases, so a mistyped name is a compile error rather than a fixture that
  never applies.
- **`QuizCorrection` left `Quiz.swift` too**, so that the file holds the session and its private
  generator alone. `asksListedVerbs` moved from `Quiz` to `QuizScope`, where `askableCellCount`,
  `hasUnaskedCell`, `questions`, and `band(at:)` now ask it. A model's practice has `verbs` but is
  not a list, and none of those callers is ever given one, so the counts are unchanged.
- **C8 keeps the older copy.** A second unreadable record does not replace the first copy, which
  holds the longer history, and Reset Practice removes the copy, so the staged policy's "Reset
  Practice in Settings erases it" stays true. A streak that fails to decode is still replaced
  without a copy; it carries the note now.
- **The orphaned pattern** is checked against every verb, less `QuizDraw.excludedEntries`, as
  Review's fallback draws, and the answer is kept by item key.
- **S4 was measured, not changed.** See its line: about 2 ms a save today and 17 ms at 2,000
  entries in Debug on the simulator, so `docs/release.md` item 21 asks for the measure on a device.
- **S3's test loops** in `GapSentenceTests` and `ChoiceQuestionTests` wait for Phase 17.
- **New tests**, each seen failing against the old code first: an unreadable record copied aside
  and a readable one not (`PracticeRecordTests`), a pattern no verb fits (`QuizRecordSessionTests`),
  and a typed answer to a recognition question graded not at all (`RecognitionTests`).
- **The simulator**, iPhone in English: `-CONJUGUER_QUIZ_FIXTURE corrections` started the default
  quiz on its first question, and a wrong answer held its correction with the re-ask (1 / 9);
  `recognition` opened Name the Conjugation on fûmes, and être, passé simple, nous scored 10;
  `speedRound` opened the round, a right answer counted, and a miss rode on the next question
  without holding. The fixtures were launch arguments, so no default was left. French and the
  iPad were not tried, since nothing a learner reads or sees changed.
- **The suite:** 1,202 tests in 109 suites, passing with the one known issue. Phase 15 left 1,198.
  `swiftlint --strict` is clean on every changed Swift file, and `check_docs.py` reports 0 problems.

## Phase 17: Tests That Prove What They Claim

**Findings:** [T3](#t3), [T4](#t4), [T5](#t5), [T8](#t8), [T9](#t9), whatever of each the
earlier phases left. **Depends on:** every earlier phase. **Decisions:** none.

- Each single-seed test of [T3](#t3) is rebuilt on a pool that forces its rule or over many
  seeds.
- Each test of [T4](#t4) can fail for what its name claims. Show it failing once.
- The dominance test asserts a predicted share ([T5](#t5)).
- The corpus-tied counts carry a tripwire comment. The scheme's language is tried with the
  simulator in French, and `CLAUDE.md` says what was found ([T8](#t8)).
- [T9](#t9)'s list: a literal JSON of each stored record in today's shape, the Speed Round
  across batches, the challenge's key at midnight and across a time zone, the choice's exclusion
  over two rounds of Ten More, the twenty-attempt fallback, a mixed practice whose known models
  change, and whether every Advanced pattern can be drawn.

**Done when** each item is done or carries a line saying why not.

**Tell Josh he could try:** nothing on screen.

**How it differed:**

- **Two tests found real defects, and both were fixed in the code.** T4's check of every
  defective verb's askable cells found bruire's compound tenses, which F5's rule missed because
  bruire's group lists what it uses. The rule now applies to both kinds of group (F5's line). The
  group's own description leaves the participe passé out, and the conjugator wrote "il a bruit",
  so the page and the quiz now agree with the description. Josh kept the ruling on 2026-11-29. T9's Speed Round across batches
  had a doc that said more than the draw did. The draw now takes the session's questions
  (`after: questions`) and meets the doc, rather than the doc being cut back.
- **The time-zone test found the link's window is a day short at the edges.** The comment that
  said yesterday, today, and tomorrow span every time zone was wrong for an hour a day between
  UTC+14 and UTC−11. That is left as it is and said in the comment, the doc, and a test.
- **Seams for the tests.** `DailyChallenge.Key(date:level:calendar:)`,
  `opensFromALink(on:calendar:)`, and `DailyChallenge.firstDrawOfDistinctVerbs(_:)`. The defaults
  keep every caller as it was, and the challenge's golden tests show the draw unchanged.
- **Every rebuilt or new test was seen failing** with its rule taken out for a run, and the
  rule then restored from a copy: `freshVerb` taking its first draw, Verb Essentials and the
  sentences ignoring what was asked, the compound-tense rule off, the Speed Round ignoring the
  batch before, an extra key on a completion, connaître without variants, the choice excluding
  only the last round's, the twenty attempts stopping at one, the key ignoring its calendar, an
  outcome's raw value renamed, the mixed draw reading an empty record, and the futur's irregular
  pool removed. The widget sweep's and the custom quiz's fixes make silent passes fail loudly and
  were not mutated.
- **One expectation was mine and wrong.** Aller's model is one verb, so a mixed venir round that
  knows only aller's model fills with four of venir's, as `aShortSideLeavesTheRestToTheOther`
  already said. The choice test first ran six rounds, which a mutation failed in only 3 of 20
  seeds, so it runs ten.
- **The French run** is T8's line. Nested suites with a display name are not reached by
  `--only-testing` with their type's name, which `.claude/rules/swift_testing.md` now says, along
  with a section on seeded tests and tripwires.
- **The simulator.** Bruire's page in English and French on the iPhone and in English on the iPad:
  every compound cell is struck through, il and ils included. The iPad is shut down again.
- **The suite:** 1,217 tests in 110 suites, passing with the one known issue (Phase 16 left
  1,202). `swiftlint --strict` is clean on every changed Swift file, and `check_docs.py` reports 0
  problems.

## Closing

- Run the full suite, `swiftlint`, and `check_docs.py`.
- Confirm that every finding in this file carries a line: fixed, found not to be real, or left
  with its reason.
- Re-read this plan's phase notes for anything a phase deferred, and either do it or list it in
  `docs/release.md` or as a `// TODO:`.
- Confirm that Phase 14's table agrees with `Analytics.swift` at HEAD.
- Write what would carry over to Konjugieren and Conjugar, as the earlier plans' Closings did.
  [The comparison](#konjugierens-findings-checked-here) lists what this review found that
  Konjugieren's did not, and several of those would apply there (the hub across midnight, a
  link during a sheet's quiz, the allow-list for signals). Neither sibling is to be changed.
- Mark this plan finished in its Status section.

**How it differed:**

- **The checks.** `run_tests.sh` ran 1,217 tests in 110 suites, all passing with the one known
  issue (the trait's own test), the count Phase 17 left, on the Conjuguer iPhone 17 simulator.
  `swiftlint lint --strict` over the whole tree found no violation, and `check_docs.py` found 0
  problems before the Closing's edits and after them. The Closing changed no Swift.
- **Every finding carries a line.** A scan of the 81 findings for a "fixed", ruled, or left line
  found three without one, all Phase 11's: [C1](#c1), [S2](#s2), and [I2](#i2). Phase 11's note
  said what it did, but under the phase only. Each now has its line, from that note. [G1](#g1)'s
  last two items, which Phase 14 left for Phases 15 and 17, were done and now say so. Every
  multi-part finding (L8, C9, C10, P8, G1, I6, S3, T4, T9) was read bullet by bullet. Of the 81,
  one was ruled rather than fixed ([P2](#p2), the four sources that stay) and one measured and left
  ([S4](#s4), with the device's measure in `docs/release.md` item 21). The review's opening, which
  still said "Nothing was fixed", now says that.
- **What the phases deferred.** Each phase's note was searched for what waits, and every deferral
  is done or in `docs/release.md` (items 12 to 21), but one: Phase 13's Reset Practice was tried
  only against `GameCenterSpy`, so whether `resetAchievements` clears a real player's progress, and
  whether it rises again, is new item 22. No deferral needed a `// TODO:`, and the Swift sources
  hold none. Four choices the phases made were Josh's to overrule, and none blocks anything. **Josh
  kept all four as they are on 2026-11-29:**
  - **Phase 5:** a verb opened from the recent lookups counts as a visit, as in Konjugieren, not
    as a search.
  - **Phase 12:** when nothing in My Verbs is starred, the hub hides Share and says nothing about
    why.
  - **Phase 17:** bruire has no compound tenses, since its group's description leaves out the
    participe passé, so the verb page strikes them through and the quiz does not ask them.
  - **`docs/release.md` item 12:** the four pattern achievements' new descriptions, drafted in both
    languages, stand as drafted.
- **Phase 14's table agrees with `Analytics.swift` at HEAD.** The file is unchanged since Phase 14
  (`dd5d5b2`), and nothing since has added a `.signal(name:` site or a parameter. The 26
  `AnalyticsName` cases, the 19 `ParameterKey` cases, the 38 `AnalyticsSource` cases, and the 16
  `viewName` values the app sends (the 14 `recordsAppearance` screens, `QuizView`, and
  `VerbView`) each have their row. One cell was stale: Phase 15 renamed a practice set « fiche
  d’exercices » in the staged text, and the table still quoted « série ». The cell now quotes the
  staged text and says what it was.
- **For Konjugieren and Conjugar,** below. Two read-only subagents each checked one sibling's code
  at HEAD and its own `plans/pedagogy_fixes.md`, and the three claims that matter most for each
  (the salt, the correction's single element, the reset) were confirmed here by search. Neither
  sibling was changed.

### For Konjugieren and Conjugar

What this review found that would carry over, checked on 2026-11-29 against Konjugieren at
`421ed70` (its fixes plan through Phase 13) and Conjugar at `7f5a6c2` (through Phase 12, with
Phase 13 uncommitted in its working tree). "Their" labels are the sibling plan's own.

**Both apps:**

- **The salt** ([P7](#p7)). Each calls `TelemetryDeck.Config(appID:)` with no salt, and each shipped
  policy says "On your device, any identifiers are salted and hashed before leaving the app"
  (Konjugieren's `docs/privacy_policy.txt`, Conjugar's `docs/privacy_policy3.txt`, and the German and
  Spanish lines). Neither plan names it. Conjuguer's staged text says "hashed" and leaves the code
  alone, since a salt set now would count every install as new once. Conjugar's policy also lists
  fewer SDK defaults than 2.14.1 sends, which Konjugieren's already lists.
- **The held correction is one element** ([I1](#i1)). Both `QuizCorrectionView`s use
  `.accessibilityElement(children: .ignore)` with one label, so the German or Spanish answer is read
  in the interface's voice. Conjugar tags its Spanish runs with an attributed language, and its
  Phase 13 assumes VoiceOver honors them. Conjuguer found no speech-language key in SwiftUI's
  accessibility attributes, and split the card. Neither plan has it as a finding. Conjugar's A2
  says no one has listened.
- **Reset Practice leaves the achievements** ([P8](#p8)). Neither calls `resetAchievements`.
  Konjugieren's staged policy says the record "is never sent" though achievement progress goes to
  Game Center. Conjugar's text already says the progress goes there. Neither plan resets them.

**Konjugieren only:**

- **A link during a practice set's quiz** ([C2](#c2)). `World.handleURL`'s `clearDeeplinkTargets()`
  sets `practiceSet` to nil, which closes the set's sheet and its quiz, and no `quitQuiz` is sent.
  Not in its plan. Conjugar fixed this in its Phase 1 (`AppRouter`'s `heldLinks`).
- **A set's link under onboarding** ([C3](#c3)), probably, not run: the set's sheet hangs off
  `MainTabView` and onboarding is a cover above it. Not in its plan. Conjugar waits for its covers,
  and Josh ruled on 2026-11-24 not to fix the case of another, non-quiz sheet.
- **An empty Return is graded** ([C4](#c4)). `Quiz.submitAnswer` has no guard. Not in its plan.
  Conjugar returns early, and its Phase 13 keeps the field's focus.
- **The calendar of the streak's keys** ([C5](#c5)). `DailyStreak.dayKey` formats in
  `Calendar.autoupdatingCurrent`, so a Buddhist or Chinese calendar writes other keys, and the
  reminders' identifiers use them. Its challenge keys are already Gregorian. Their C2 fixed time
  zones, not the calendar. Conjugar fixed this in its Phase 9.
- **The overdue record between suites** ([T1](#t1)) is their T6, Phase 14, not started.
- **`docs/game_center_setup.md`** still says "a week or more away" in two places, the App Store
  Connect copy that Conjuguer's `docs/release.md` item 12 redrafts.

**Conjugar only:**

- **The hub across midnight** ([C1](#c1)). The challenge's key is read at the tap, but the daily
  session's row, the challenge's done state, and Review's count read `.now` at render, and nothing
  redraws them when the day turns. Their S2, Phase 15, not started, is the place for it.

**Does not carry over:** [L14](#l14) (in both, a set over a collection is a fixed list), the
second round's count ([P3](#p3), fixed in both), the allow-list ([P5](#p5), both have one, per
signal rather than per key), and the challenge link's window: both refuse only a day that has not
begun anywhere, and accept any past day, so Conjuguer's hour short at the edges does not arise.
Konjugieren already redraws its hub on `significantTimeChangeNotification`.
