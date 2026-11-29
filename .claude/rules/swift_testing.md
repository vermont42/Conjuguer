---
paths:
  - "ConjuguerTests/**"
---

# Testing (Swift Testing)

The unit tests use **Swift Testing** (`import Testing`): suites are `struct`s,
tests are `@Test func` methods, and assertions are `#expect(...)` / `Issue.record("…")`
(reach for `try #require(...)` when a later line depends on an unwrapped value). Tests live
in `ConjuguerTests/`, a synced folder — a new `*.swift` test file is compiled into the
target automatically, no `project.pbxproj` edit (see *Project Layout* in `CLAUDE.md`). Run them with
the `ios-build-verify` scripts documented under *Build and Test Commands*; the
`Target/Suite/method()` filter form (note the trailing `()`) is the Swift Testing spelling.
A suite nested in another under a display name, such as `ChoiceQuestionTests`'
`ChoiceSessionTests`, is not reached by `--only-testing` with either type's name (tried on
2026-11-29), so run the full suite to see its tests.

## Shared conjugation helper

`T.testConjugation(...)` in `TestUtils.swift` is the shared assertion for conjugation tests:
it conjugates and `#expect`s the result, recording an `Issue` on failure. It threads
`sourceLocation: SourceLocation = #_sourceLocation` so a failure points at the *calling*
test, not at the helper line. `VerbModelTests.swift` (one `@Test func` per model) is
**generated** by `T.generateVerbModelTests()`, which emits Swift Testing source — regenerate
it rather than hand-editing the 5,000-plus lines.

## Suites that touch `@MainActor` code need `@MainActor`

The app module defaults to `MainActor` isolation, so a suite that calls into app code — or
even just compares two app values inside `#expect` whose `Equatable` conformance is
main-actor-isolated (e.g. `RichTextBlock`, `TextSegment`, `ConjugationPart`) — must be
annotated `@MainActor`. Swift Testing runs tests off the main actor by default, and
**`@MainActor` does not propagate into nested `@Suite` structs** — annotate each one.
Symptom when it's missing:
`main actor-isolated conformance of '…' to 'Equatable' cannot be used in nonisolated context`.

## `import Foundation` explicitly

`import Testing` does **not** re-export Foundation transitively. A test file
that uses `URL`, `Date`, `JSONEncoder`, or Foundation string APIs (`replacingOccurrences`,
`.capitalized`, …) must `import Foundation` itself, or it fails with `cannot find 'URL' in
scope` / `property '…' is not available due to missing import of defining module 'Foundation'`.

## Give a suite that starts a quiz the `.testWorld` trait

Swift Testing runs suites and tests in parallel by default, and a quiz reads and writes the
global `Current`: the practice record, the quiz level, the pronoun gender, and the analytics
double. Any suite that starts a `Quiz` or sets the level or gender takes `.testWorld`
(`TestWorld.swift`), as in `@Suite(.serialized, .testWorld)`. Each test, and each case of a
parameterized test, then gets an empty `PracticeStore`, its own `AnalyticsSpy`, and the default
level and gender, and `Current` gets back what it held afterward. The test fails if its spy
recorded a value outside its key's closed set (`ParameterKey.admits(_:)`), so a new signal value
must be named there. The trait is recursive, so
the suites nested in `QuizTests` and `DeeplinkTests` inherit it. Tests that hold it take turns
across suites. Do not swap `Current.practice` back by hand. A test that needs a seeded store,
such as one with mastered items or a Paris calendar, installs it, and the trait puts the old one
back. `TestWorld.scope { @MainActor in … }` runs a block as the trait runs a test, which is how
`TestWorldTests` checks the trait itself.

The answering helpers are in `TestUtils.swift`, written once: `QuizQuestion.rightAnswer` (the
first spelling, in the question's own gender), `RecognitionQuestion.rightAnswer` (its first right
cell), and `Quiz.answerRightly(count:)`, `finishRightly()`, `miss()`, `finishWrongly()`, and
`skipChoice(rightly:)`. Each answers a question by its own submit path: a choice by
`submitChoice`, a recognition question by `submitRecognition`, and only a typed one by `process`,
which ignores the others. Use them rather than writing a suite's own `correctAnswer(for:)`.
`SentenceChecks`, in the same file, holds the typesetting and conjugation checks that the gap
sentences' and the choice questions' tests share.

Other shared static state (`SettingsTests`, the game suites) still relies on
`@Suite(.serialized)`. There is no `setUp`; do per-test setup at the top of each `@Test`. Note a
parameterless `init()` used only for reset trips SwiftLint's `unneeded_synthesized_initializer`
on a struct with no stored properties, so use an explicit helper (e.g. `resetCurrent()`) called
from each test instead.

## A seeded test must fail without its rule

A property that holds by chance most of the time proves nothing on one seed. Test it on a pool
small enough that the rule is forced (twelve sentences, ten asked, and the next round opens with
the other two), or over many seeds against what chance alone would give
(`QuizSessionTests.tenMoreDrawsVerbsNotYetAsked`). Before trusting such a test, put the old
behavior back for one run and watch it fail. A count that today's `verbs.xml` sets, such as a
level's patterns, carries a tripwire comment saying so.

## Parameterized tests

When several tests differ only in input values, collapse them into one
`@Test(arguments: [...])` taking the tuple destructured across parameters —
`ConjugationResultTests` does this for its scoring cases, and a failure reports the offending
row. (Mind the `trailing_comma` lint rule: no comma after the last element of the arguments
array.)
