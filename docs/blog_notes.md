# Blog notes

## Large widget: real source attribution + fuller use of space (2026-07-13)

The large "Verb of the Day" widget had two rough edges, both visible in a `paraître`
screenshot. First, the example-use source read as a bare corpus filename —
`— zola-lassommoir-1877.txt` — instead of a human-readable citation. Second, the
example and etymology were clamped to 2 and 3 lines, so both truncated with "…" while
the bottom ~third of the widget sat empty (measured ~5–6 caption2 lines of dead space
below the etymology).

Fixes:

- **Real book/author.** The app already had the machinery: `ExampleSource.attribution`
  (in `Conjuguer/Models/ExampleSource.swift`) maps a raw corpus source like `zola-…` to
  `— Émile Zola, « L'Assommoir » (1877)`, and `VerbView` renders
  `example.provenance.attribution` directly. The widget path just never used it —
  `WidgetSnapshotWriter.generateSnapshot` stored `example?.source` (the filename)
  verbatim. Since `ExampleSource` is app-only (not in `Shared/`) and its `attribution`
  reaches into the app's `L` localization, computing the attribution at *snapshot-write
  time* in the app is the natural place: `exampleSource: example.map { $0.provenance.attribution }`.
  The widget then renders it verbatim (the string already carries the "— " lead-in), so
  `LargeWidgetView` dropped its old `"— \(source)"` re-prefixing. Updated the
  `SnapshotReader` placeholder's `exampleSource` to `"— Exemple"` to match the new
  convention. The `WidgetSnapshot.exampleSource` field now holds an attribution rather
  than a filename; left the field name as-is to avoid churning the Codable key (snapshots
  regenerate daily anyway).

- **Fill the space.** Bumped the example French `lineLimit` 2→4 and the etymology
  `lineLimit` 3→6, and gave the source line a 2-line cap (Wikipedia attributions can
  wrap). Geometry check against the screenshot: etymology lines were ~50px tall and there
  were ~290px of empty widget below them (~5.8 lines), so +5 content lines (example +2,
  etymology +3) fills to within ~40px of the bottom in the common single-line-source
  case — full without routinely overflowing. Worst case (long example + 2-line source +
  long etymology all at once) may clip the final etymology line, which degrades
  gracefully. The etymology write-time cap (360 chars, sentence-boundary-truncated) is
  already enough to feed 6 lines, so it was left alone.

Not touched (out of scope): the example text still shows the corpus's literal
`_Assommoir_` underscore markup in the quotation — a separate cosmetic issue.

Build green (app + widget). No tests referenced the old raw-filename `exampleSource`.
Widget rendering was reasoned from geometry rather than screenshotted (driving a home-
screen widget on the simulator is not part of the ios-build-verify flow).

## A kill switch for a screenshot that was already shipping (2026-07-18)

Ported from Conjugar, where the same switch shipped earlier today. The premise was not
hypothetical, which is what made it worth doing: the "Apple Intelligence is still getting
ready. Please try again later." cell was *already sitting in the `version_3` bundle on
disk*, in both iPad `info_browse` shots. I opened `version_3/iPad_English/6.png` to check
rather than take the claim on faith, and there it was — and worse than a stray notice, it
skews the Concepts grid, pushing Defectiveness down and out of alignment with its row.

The mechanism is structural, not a fluke. `World.simulator` injects the *real*
`LanguageModelServiceReal`, so even in the simulator the app asks
`SystemLanguageModel.availability`, resolves against the host, and gets `.unavailable`.
There is no simulator configuration that makes the tutor available; the fallback cell is
the only thing a sim can ever render there.

Two things about the port surprised me.

**Conjuguer needed two branches gated where Conjugar needed one.** Conjugar has a single
`@ViewBuilder tutorSection`; Conjuguer splits it by size class into `tutorListRow`
(iPhone `List`) and `tutorGridCell` (iPad `LazyVGrid`). Gating only the list row would
have left the iPad — the one device where the bug is actually visible — unchanged, and
would have been trivially easy to "verify" on iPhone and call finished. So I checked all
four combinations (two size classes × switch on/off) rather than the two that would have
looked convincing.

**The iteration I budgeted for never happened.** The plan flagged the iPhone call site as
the risky part: when `tutorListRow` resolves to empty, SwiftUI's `List` might still emit a
row container, leaving a ghost cell with a background and separators. It doesn't. The
AXTree settles it — Concepts holds exactly four 51pt rows, contiguous, and the gap to the
"Tenses" header is 22pt, identical to the About→Concepts gap. No hoisting of the condition
into the `if` was needed. Worth recording because the plan's guess about where the risk
lay was wrong, and the cheap measurement beat the reasoning.

The switch only ever gates the `else if let reason = …` branch, never the `isAvailable`
branch, so it structurally cannot hide a *working* tutor. That constraint is the whole
reason this is a safe thing to leave in the codebase.

Two incidental findings, both of the "documentation confidently describes something that
does not work" variety:

- **The `sed` commands in the plan are broken on macOS.** They split one expression across
  lines with a trailing backslash; BSD `sed` answers `newline can not be used as a string
  delimiter` and changes nothing. I only caught it because I ran the round-trip and the
  sha "matched" — a false pass, since *both* directions had no-opped. The `-e`-per-
  substitution form works, and the playbook now carries that plus a `grep` verification
  line, because `sed` exits 0 when a pattern matches nothing: rename a switch and the
  sweep quietly proceeds with tips and the tutor row still on.
- **The bundle projection loses a screenshot.** `version_3` had ten PNGs per folder where
  the playbook documented nine. Slot 10 is a hand-captured arcade-game shot the driver has
  never produced (its status bar reads `100%` and an unrelated date, so it visibly isn't
  from a sweep). Regenerating a bundle straight from `latest/` would have silently dropped
  it — ten screenshots down to nine, no error. `version_4` carries it forward explicitly
  and the playbook now says so.

Also corrected the stale playbook claim that "none of the 9 target screenshot views depend
on the Tutor row." It is wrong for iPad. iPhone escapes only by accident: `scroll_until_top
info_row_participe_passe 170` happens to push Concepts off the top. That is a calibration
number, not a guarantee — retune it and iPhone inherits the problem.

Re-shot the two iPad cells and cut `version_4`. A sha diff against `version_3` shows
exactly two files changed and the other 38 byte-identical. The sim needed handling first:
it was left in **Spanish** (`es_ES`) with a bogus `Carrier` override by the concurrent
Konjugieren session, and the iPad status bar renders its date in the *system* language,
independent of the app's `-AppleLanguages`. So each language is a set-language → reboot →
re-apply-override cycle before its capture. The driver's `scroll_until_top … not at/above
y=200 after 15 swipes` warning on both iPad runs is benign — the whole Info screen fits on
a 13-inch iPad, so there is nothing to scroll. I read both PNGs rather than trusting the
exit code, per the Conjugar lesson that a clean exit says nothing about which screen was
captured.

Both switches are restored to `true`; `git diff` on `ConjuguerTips.swift` shows only the
new `TutorDisplay` enum.

## InfoView: the article heading was a truncating navigation title (2026-07-25)

Josh sent a screenshot of the *Conditionnel Passé* Info article on a 375pt-wide phone at a
raised Dynamic Type size. The navigation bar read **"Conditionnel Pas…"**. The cause was
`InfoView`'s `.navigationTitle(shouldShowInfoHeading ? "" : info.heading)`: a UIKit large
title truncates rather than wraps, and it scales with Dynamic Type, so it runs out of width
twice over — narrow screen *and* big text. The longest heading, "Subjonctif
Plus-que-parfait", would truncate even at default type on a modern phone.

Reproducing took a detour. On the configured simulator (iPhone 17, 402pt) at default type,
"Conditionnel Passé" fits exactly, so the first capture looked fine. Bumping the sim to
`xcrun simctl ui <udid> content_size extra-extra-extra-large` reproduced it — note the
option is spelled `content_size` with an underscore, while `simctl`'s own usage text lists
it that way but the obvious `content-size` guess silently prints the usage block and
returns success, so a compound command sails past the failure.

There was no clean way to make a large title wrap — SwiftUI gives no hook into the
navigation bar's title label, and `.navigationBarTitleDisplayMode(.inline)` merely shrinks
the font and truncates later. The better answer was already in the codebase: `VerbView` and
`ModelView` set no navigation title at all and render their heading as the first `Text` of
the scrolling content, where it wraps. `InfoView` was the outlier, and it already had that
exact layout behind `shouldShowInfoHeading` — which the two sheet call sites passed `true`
and only the pushed nav destination left `false`. So the fix was to delete the flag, always
show the in-content heading, and drop `.navigationTitle`. (This also resolves a standing
code-review note in `prompts/code-review-suggestions-union.md`, which had flagged
`VerbView.shouldShowVerbHeading` as vestigial and pointed at `InfoView` as the version that
honored its flag. Now neither has one.)

Small bonus while the heading moved: it now carries
`.frenchPronunciation(forReal: info.alwaysUsesFrenchPronunciation)`, matching what
`InfoBrowseView` already does for the identical string in its rows. A navigation title
could never get that, so VoiceOver had been reading "Conditionnel Passé" with English
phonology on this screen.

Verified by pushing the worst-case article at XXXL type and at default: the full heading
renders on both, wrapping when it must. 219 tests pass; SwiftLint `--strict` clean.

## App Store description refreshed for 2.0 (2026-07-25)

`docs/description.txt` had been carrying launch-era numbers. Rather than trust them, every
numeric claim got re-derived from the shipping data files:

- **5,222 regular / 1,098 irregular** (was 5,217 / 1,097). Computed by walking
  `verbModels.xml`'s `pa` inheritance chain and treating a model as regular when no ancestor
  contributes a stem alteration (`p`) and the participe ending is lowercase — the same two
  inputs `VerbModel.computeIrregularities()` uses. Exactly three models qualify: `1-1`
  (parler), `2-1` (finir), `5-1A`. Total checks out at 6,320, matching CLAUDE.md.
- **Seventy-seven defective verbs** (was sixty-six). 73 verbs carry a `dg` attribute
  directly; four more (chauvir, contrefoutre, déclore, refoutre) inherit defectiveness from
  their model, and the parser resolves both, so 77 is the honest number. The three exotics
  named in the copy — ester, issir, gésir — are all verb-level `dg`, so they survive the
  recount.
- **981 frequency ranks, être → ancrer** — still exactly right (`Verb.maxFrequency = 981`;
  rank 1 is être, 981 is ancrer). Aside: 982 verbs carry an `fr` attribute because *sortir*
  appears twice at rank 56. Not worth mentioning in marketing copy, but noted here in case a
  future session sees the off-by-one and thinks the constant is stale.
- **réaliser has eight translations** — verified against its `tn` attribute. Claim holds.
- Etymologies: 986 verbs (`Etymologies.json`, en + fr both 986) → "nearly a thousand".
  Examples: 1,126 verbs in `literature_examples.json` → "more than 1,100"; 332 nested
  *Chanson de Roland* entries.

Added the four features Josh asked for (Tutor, widgets, etymologies, example uses). The
widget paragraph goes beyond the release notes deliberately: the notes mention only the
Verb of the Day widget, Control Center, and the Live Activity, but the target also ships
`QuizWidget` (answerable in place via `AnswerQuizIntent`) and `RandomVerbControl` alongside
`QuickQuizControl`, so the copy names all four surfaces.

Deliberately left out, since the ask was scoped to those four: the Arc de Triomphe game,
alternate app icons, and the first-launch tour. Easy to add if Josh wants the description to
mirror the release notes more closely.

Max length: App Store descriptions cap at **4,000 characters** (subtitle 30, promotional
text 170, keywords 100). The new copy is 1,829 — no pressure at all, and room to grow if the
omitted features get added. French translation deferred at Josh's request.

## French for the description; release-notes game paragraph resynced (2026-07-25)

Josh added an arcade-game paragraph to `docs/description.txt` and softened the same
paragraph in `docs/release-notes-2.0.txt` ("family-friendly", and combat / high score
dropped from the feature list). Two jobs: retranslate that one release-notes paragraph, and
translate the whole description.

`git diff` confirmed the release-notes edit was a single line, so only the French game
sentence moved: `combat` and `meilleur score` deleted, `familial` added. Nothing else in the
French half needed touching — worth checking rather than assuming, since the English summary
paragraph (line 6) also mentions the game and could have picked up "family-friendly" but
didn't.

For the description translation, terminology came from the app's own catalogs rather than
from invention:

- Tab names from `Localizable.xcstrings`: the Info tab is **Info** in French (not "Infos")
  and Settings is **Paramètres** (not "Réglages"). `Tutor.heading` is "Tuteur de
  Conjugaison", so the description says *le tuteur de conjugaison*.
- Widget names from `ConjuguerWidget/Localizable.xcstrings`: « Verbe du jour », and the quiz
  widget is "Quiz de conjugaison".

**Known divergence, left alone deliberately:** the release notes' French says *l'onglet
Infos* and *les Réglages*, which don't match the app's actual French UI. Fixing that wasn't
part of the ask, and it's Josh's copy, so it stayed — flagged in the reply instead.

Typography follows each file's existing house style, which differs between them:
`release-notes-2.0.txt` uses straight apostrophes throughout, `description.txt` uses curly
(`’`) plus curly double quotes in the English half. The French translation therefore uses
curly apostrophes and guillemets « », and French thousands separators (5 222, 1 098, 1 100).
The `_all_` / `_full_` underscore emphasis carries over as `_tous_` / `_complètes_`.

Lengths after the edit: English 1,993 characters, French 2,309 — each independently under
the 4,000-character App Store cap, which is what matters, since the two localizations are
submitted as separate fields rather than as one file. Twelve paragraphs on each side.

### Follow-up: release-notes French aligned to the app's tab names (2026-07-25)

Josh said align, so the divergence flagged in the previous entry is gone. Four sites in
`docs/release-notes-2.0.txt`, all in the French half:

- l'onglet **Infos** → l'onglet **Info** (twice: the Tutor paragraph and the sources
  sentence)
- se cache dans les **Réglages** → dans les **Paramètres**
- articles d'Infos regroupés → **articles de l'onglet Info regroupés** — a literal "articles
  d'Info" reads wrong in French, so this one needed rephrasing rather than a token swap

Done with a Python pass that asserts each old string occurs exactly once before replacing,
so a silent no-op or an over-broad replace would have thrown instead of quietly producing
plausible-looking output. The two marketing files now agree with each other and with
`Localizable.xcstrings`.

Not touched, and worth a decision before the next French copy is written: the French half
says « l'île dynamique » for Dynamic Island, which Apple France leaves untranslated. Outside
the alignment ask, and a different question (Apple's own terminology, not Conjuguer's), so
it stayed.

### Follow-up: Dynamic Island left in English (2026-07-25)

« l'île dynamique » → « la Dynamic Island » in both marketing files (release notes line 33,
description line 40), matching Apple France, which ships the name untranslated. Feminine
article, per Apple's own French copy.

Deliberately *not* untranslated alongside it: « activité en direct » and « centre de
contrôle ». Those look like the same case but aren't — Apple France does translate Live
Activities and Control Center, so the French there is already the correct localized name.
Dynamic Island is the outlier.

## App Store media rejected: two different problems wearing one error (2026-07-25)

Josh hit "The dimensions of one or more previews are wrong" on the 2.0 version page and
read it as one problem — sizes are off. It was two, and only one of them is what the banner
says.

**The video.** The banner is about the preview only: it wants 886 × 1920, and
`English iPhone.mov` was 1320 × 2868. Probing the file turned up three more violations the
banner never mentions, all of which would have bounced it on the next upload:

- H.264 **Level 5.0**; Apple caps app previews at High Profile **Level 4.0**
- **15.2 Mbps**; the spec's target is 10–12
- audio at **126 kbps**; the spec asks for 256 kbps stereo AAC (48 kHz was already fine)
- a stray **data track** (stream 2), and Apple requires all tracks be enabled

Re-encoded to `~/Desktop/ASC-upload/video/`. Two traps in doing it. First, `-map 0:v:0 -map
0:a:0` alone did *not* drop the data track — `-dn` was needed. Second, and easy to miss: the
first re-encode came out **30.014 s** against a hard 30 s maximum, from a source that was
exactly 30.000. Fixed with `-frames:v 900` (900 ÷ 30 fps = exactly 30.000 s) plus
`-shortest`. Worth re-probing every output rather than trusting the command; the first
attempt looked clean and was over the limit.

Aspect ratios don't quite match — 1320:2868 is 0.4603, 886:1920 is 0.4614 — so
`scale=886:-2,crop=886:1920` scales by width and trims ~3 px off each end rather than
stretching by 0.24%.

**The screenshots.** Not what Josh assumed. 1320 × 2868 is a *valid* App Store size — for
the **6.9" display**. The tile he dropped onto is the **6.5" Display** tile, which takes
only 1242 × 2688 or 1284 × 2778. The version page shows just that one iPhone tile (1.5
shipped 6.5"); the 6.9" slot is behind "View All Sizes in Media Manager".

Independently, all ten PNGs are **RGBA**, and Apple's spec is explicit: "Images can't
include alpha channels or transparencies." They'd have failed in the 6.9" slot too. This one
was invisible from the error banner and only surfaced from `file`/`sips` on the originals —
worth checking first on any future screenshot batch, since the capture pipeline evidently
produces alpha by default.

Built both sets under `~/Desktop/ASC-upload/`: a 6.9" set (same pixels, alpha stripped) and
a 6.5" set (scaled to 1284 wide, 12 px center crop, alpha stripped). Spot-checked the 6.5"
crop at thumbnail size — status bar and tab bar both survive.

Originals untouched; everything written to a new Desktop folder. Nothing uploaded — that's
Josh's call. Still to do if he wants them: the French iPhone set and both iPad sets, which
almost certainly carry the same alpha flaw and the same preview-encoding flaws.

Aside, from reading the live page: the Description field already holds the new English copy
at 2,007 characters (our file is 1,993 — the field appears to count slightly differently),
so that part of the listing is in place.

### Follow-up: remaining previews converted, French screenshots fixed (2026-07-25)

The iPad question answered itself on probing: `English iPad.mov` and `French iPad.mov` are
**2048 × 2732**, and iPad app previews must be **1200 × 1600**. They also repeat every
secondary flaw the iPhone video had, one of them worse — **Level 5.1** (cap is 4.0), 12.6 /
13.8 Mbps (target 10–12), 126 kbps audio, and the same stray data track. So: yes, all three
needed converting, and none of them for the reason the App Store Connect banner gave, since
that banner only ever mentioned dimensions.

Convenient accident: iPad's 2048 × 2732 is 0.7496 against 1200 × 1600's 0.7500 — near-perfect
4:3, so the scale-and-crop trims about one pixel. The iPhone pair loses ~3 px per end.

All four previews now: 30.000 s exactly (900 frames), H.264 High L4.0, 30 fps, AAC stereo
48 kHz ≈ 249 kbps, two streams each, 21–28 MB. Video bit rates land at 5.7–7.6 Mbps against
Apple's 10–12 "target" — flat UI content gives x264 nothing to spend bits on. It's a target
rather than a limit, and it can be forced higher if a reviewer ever objects.

French iPhone screenshots had the identical RGBA flaw as the English set, so both variants
were built the same way. English output folders got renamed to `screenshots_English_*` to
match.

**Open, and not done because it wasn't asked:** the iPad screenshots
(`version_4/iPad_English`, `iPad_French`) are **2064 × 2752** — a valid 13" size, so no
resize needed — but they are **RGBA** too and will be rejected on that alone. One flatten
pass away from usable.

### Follow-up: iPad screenshots flattened (2026-07-25)

Both iPad sets flattened to RGB. No resize was strictly needed — 2064 × 2752 is a valid 13"
size — but a 2048 × 2732 (12.9") variant went alongside it, for the same reason the iPhone
upload failed in the first place: the version page exposes exactly one tile per device
family, and which size that tile wants depends on what the app shipped last time. The iPhone
tile turned out to be 6.5" rather than 6.9". Having both iPad sizes on disk means whichever
tile the iPad section shows, a matching set is ready without another round trip.

2064 × 2752 is exactly 3:4; 2048 × 2732 is 0.74963, so the 12.9" variant scales by height
and loses one pixel of width.

`~/Desktop/ASC-upload/` is now complete: 8 screenshot folders (2 languages × {iPhone 6.9,
iPhone 6.5, iPad 13, iPad 12.9}, 10 images each) plus 4 previews. Every file verified for
dimensions and absence of alpha by assertion rather than by eye — `file`/`sips` output
filtered for anything that *doesn't* match the expected value, so a silent miss shows up as
output instead of as a clean-looking run. Nothing uploaded; all originals untouched.

## Hardening the App Store media pipeline against a repeat (2026-07-25)

After fixing the rejected 2.0 media by hand, Josh asked for doc changes so it doesn't
happen again. Reading the four media docs turned up something better than a gap: a
**factual error** that actively caused the failure.

`docs/app-store-preview-videos.md` specified Final Cut projects at 1320 × 2868 (iPhone)
and 2048 × 2732 (iPad) and asserted "These are Apple's standard App Store app-preview
sizes." They are *screenshot* sizes. Previews take **886 × 1920** (every current iPhone
class — 6.9/6.5/6.3/6.1, one file serves all) and **1200 × 1600** (iPad). The doc even
reasoned its way there explicitly, rejecting 886 × 1920 as "the legacy 6.5″ size, still
accepted" in favor of the size with an exact-pixel simulator match. Pixel-exactness with
the simulator is worth nothing when the delivered file is a size the store refuses —
Konjugieren, which the doc was ported from, had it right all along. That note is now
inverted into a warning that names the mistake, so a future reader hits the correction
where the error used to live.

Six changes, all applied:

1. **Preview doc**: project table corrected to 886 × 1920 / 1200 × 1600; simulator table
   reframed around "record native, scale down in the project" with Spatial Conform =
   **Fill** on iPhone (0.4603 vs 0.4614 — *Fit* would letterbox).
2. **Preview doc, new "Export settings and conformance" section**: the four violations
   FCP's default export produced that the error banner never mentioned (Level 5.0/5.1,
   15–16 Mbps, 126 kbps audio, stray timecode track), plus the ffmpeg normalization pass
   as a guaranteed-conformance final step. Called out the two non-obvious flags: `-dn` is
   required because `-map 0:v:0 -map 0:a:0` does *not* drop the data track, and
   `-frames:v` is how duration gets pinned.
3. **`video_script.md`**: was engineered to land at exactly 30.000 s — the hard maximum,
   zero margin. Retargeted to 29 s, citing the 30.014 s re-encode that would have been
   rejected.
4. **`take_screenshots.sh`**: flatten each capture at `take_screenshot()`. `axe screenshot`
   writes RGBA and Apple forbids alpha, which is why all 40 `version_4` files failed. The
   driver warns rather than dying if `magick` is missing.
5. **`screenshot-plan.md`**: new section on confirming which display-size *tile* App Store
   Connect is offering. This was the subtler half of the failure — 1320 × 2868 is a
   perfectly valid size that was rejected because the page showed a 6.5" tile (1.5 shipped
   6.5"). Includes downscale recipes for both device families.
6. **`scripts/verify_store_media.sh`** (new): the durable fix, since docs get skimmed and
   an executable check does not. Asserts accepted dimensions, no alpha, duration bounds,
   H.264 level ≤ 4.0, exactly 2 streams, frame rate, audio bit rate.

The verifier was tested against known-bad and known-good inputs rather than assumed
correct: `version_4` → 40 alpha failures, exit 1; the original `.mov`s → wrong dimensions
+ Level 5.0 + 3 streams + 126 kbps audio, exit 1; `~/Desktop/ASC-upload` → all clear,
exit 0; bad path → exit 2. It also emits a WARN (not a failure) on the four fixed videos,
since I encoded them at exactly 30.000 s before writing the 29 s guidance — accurate, and
a good demonstration that the margin check fires.

One judgment call: the accepted-size lists are hardcoded, so a genuinely new Apple display
class will look like a broken export. There's a comment at the list saying so, and both
docs now say to re-read Apple's spec pages each release rather than trusting local tables.

### Follow-up: ported to Konjugieren, and the severity split was wrong (2026-07-25)

Porting today's media hardening to the sibling app turned up evidence that corrected work
done here earlier in the session.

Konjugieren's shipped 1.2 previews (on disk at `~/Desktop/Final/Konjugieren`) carry H.264
**Level 5.0/5.1**, **125 kbps** audio, and a **third timecode stream** — and they are live
on the App Store. So App Store Connect enforces *dimensions* strictly and tolerates the
codec-detail deviations. `verify_store_media.sh` as first written failed all of those,
which would have blocked files that demonstrably shipped, and the playbook line claiming
"everything it checks is something that has actually been rejected or nearly rejected
here" was simply false.

Both were corrected: the script now grades **blocking** (wrong dimensions, alpha, duration
outside 15–30 s) versus **advisory** (level, audio bit rate, stream count, no-margin
duration), with the evidence recorded in a comment at the split so a future reader can
promote an item if one ever does block an upload. `app-store-preview-videos.md` gained a
paragraph saying plainly that of its conformance table, dimensions and duration are
enforced and the rest is cleanup.

Re-tested after the change: `~/Desktop/ASC-upload` → 0 blocking / 4 advisory, exit 0;
`~/Desktop/Final/Konjugieren` → 3 blocking (two superseded 2048 × 2732 iPad masters plus a
**30.015 s** file that is genuinely over the cap) / 21 advisory, exit 1; Conjuguer's
original previews → 12 blocking.

Konjugieren also had two latent problems of its own — every driver-produced `version_2`
screenshot is RGBA (its four hand-made `10.png` slots are RGB, which is what identifies the
driver as the source), and that 30.015 s preview. Its `video_script.md` had the same
zero-margin arithmetic this repo's did. Details in that repo's journal.

### Follow-up: the second rejection — non-square pixels (2026-07-25)

The iPad preview was rejected again after the dimension fix, from the correct Media
Manager tile, with the same "dimensions are wrong" wording. The file was 1200 × 1600. The
file was also wrong.

`ffmpeg`'s `scale=W:-2` rounds the computed height to an even number and then **preserves
the source display aspect by writing a compensating sample aspect ratio** rather than
accepting the rounding. So the output carried `SAR 2048:2049` — non-square pixels — and a
*display* aspect of 512:683 instead of 3:4. `width`/`height` read 1200 × 1600 to every
check I had. App Store Connect evaluates display dimensions and refused it, using the
identical error message a genuinely mis-sized file produces. The iPhone files had it too:
`SAR 105930:105877`.

What made this diagnosable was the sibling app: Konjugieren's *accepted* previews probe as
`SAR 1:1, DAR 3:4`. Comparing a known-good file against a known-bad one field by field
found in one step what reading the spec would not have — Apple's page says nothing about
pixel aspect ratio.

Fix is `setsar=1` between the scale and the crop. All four re-encoded; they now match
Konjugieren's accepted geometry exactly, at 29.000 s (the new guidance) rather than the
earlier 30.000 s, so the bundle is 0 blocking / 0 advisory.

**The verifier's failure is the more useful lesson.** It checked `width`/`height` and
passed the file — a check that confirms the thing you thought to measure while the actual
requirement sits one field over. It now fails on any SAR that isn't 1:1, with the ffprobe
incantation and the fix in the message.

Also worth recording: my first regression test for the new check was worthless. I re-scaled
an already-square file and watched it stay square, which proves nothing. The real test
re-derives the bad file from the original 2048 × 2732 master with the old command,
confirms `SAR 2048:2049` came back, and then checks the verifier blocks it. A regression
test that can't reproduce the bug isn't a regression test.

Both repos updated: `setsar=1` in the ffmpeg recipe, the SAR check in both copies of
`verify_store_media.sh`, and the trap written up in both video docs.

### Outcome: 2.0 media accepted, submission succeeded (2026-07-25)

The `setsar=1` re-encode was accepted and Conjuguer 2.0 went in. Recording what that
does and does not prove, since the docs written today were based on inference:

**Confirmed.** 886 × 1920 / 1200 × 1600 are the right preview sizes. Square pixels matter.
Flattened screenshots pass. A 29.000 s preview at H.264 High L4.0 with 256 kbps stereo
audio and exactly two streams is accepted.

**Not isolated.** The accepted re-encode changed *two* variables at once — it added
`setsar=1` and moved duration from 30.000 s to 29.000 s. SAR is much the likelier culprit
(Konjugieren shipped a 30.015 s preview, so the cap clearly isn't enforced to the
millisecond), but the upload didn't separate them. Noted in the preview doc rather than
quietly claiming a clean causal result.

**Still unmeasured.** The advisory tier remains advisory on Konjugieren's evidence alone.
Today's files were conformant on every advisory item, so nothing new was learned about
whether Level 5.0, 125 kbps audio, or a stray timecode track would block an upload today.

Josh asked why App Store Connect rejects alpha at all. Worth checking rather than
speculating: the `version_4` captures were **fully opaque** — `magick … -alpha extract`
reports max alpha at every pixel — so Apple refused a channel containing no information.
That reframes the rule usefully: it is a *format* check, not a *content* check. Apple
publishes no rationale, but the plausible one is that screenshots get re-derived into
scaled variants and JPEG representations, JPEG has no alpha, and partial transparency
would need a compositing rule that differs between the store's light and dark chrome —
so refusing the channel outright is cheaper and more deterministic than proving every
pixel opaque. Written into `screenshot-plan.md` in both repos, because "but it looks fine"
is the natural (wrong) reaction to this rejection.

## Six screenshot-driver fixes ported from Konjugieren, plus a seventh found while verifying (2026-07-26)

Konjugieren — the German sibling app — ran its 1.3 screenshot sweep and wrote up six
defects the sweep exposed, all in a driver that had been ported from *this* repo. Josh
asked to port the fixes back. The through-line worth keeping is not the six diffs: it is
that **not one of those failures announced itself**. No non-zero exit, nothing in the log,
no missing file. Each produced a plausible-looking screenshot of the wrong thing, and two
had been shipping in Konjugieren's App Store listing for two releases. A green sweep is
not evidence of a correct sweep. That is the whole argument for doing this work *before* a
release shoot rather than after.

**Plugin resolution was picking an arbitrary release.** `resolve_ibv_scripts` searched
`~/.claude` broadly for `ios-build-verify`. That glob matches the marketplace clone *and*
every version under `plugins/cache/ios-build-verify/<version>/`, which holds several at
once and is shared across Josh's apps. Confirmed live here: the cache held 0.2.1 and 0.3.1,
and `find` — whose directory order is unspecified — returned a cache copy first. So which
release built the App Store screenshots was luck. Narrowed the search to
`~/.claude/plugins/marketplaces`, which has no version segment and yields exactly one
match. Fixed the same glob in CLAUDE.md, which had it too.

**`frame_of` now takes the largest-area match, and this one is a safety net here rather
than a live fix.** An id can match several AXTree elements; `[0]` took whichever
depth-first reached first. In Konjugieren an iPad Info row exposed its heading as an
`AXStaticText` sitting *above* the tappable `AXButton`, and tapping non-interactive static
text does nothing at all — silently — so four cells captured the Info list instead of the
article. Worth recording that **preferring `AXButton` is the obvious fix and is wrong**:
Konjugieren tried it first, and on iPad a verb row exposes its translation as a button
while the infinitive is static text, so that rule taps the translation and stops
navigating. It fixed `info_view` and broke `verb_view`. Largest-area is the only rule
correct at all five tap sites, and it has a reason rather than merely fitting the data —
the element standing for the whole row is the widest one. Then I checked whether Conjuguer
actually needs it: tabulated every tap site (`verb_row_avoir`, `model_row_être`,
`quiz_start_button`, `input_quiz_conjugation`, and the three `info_row_*`) on both devices
in both languages, and **every single one has exactly one match**, so old and new selectors
agree everywhere today. Kept the change anyway — it costs nothing and it degrades to the
old behaviour wherever the old behaviour worked — but labelled it honestly in the playbook
so nobody later reads it as having fixed a bug here.

**The tab coordinates really were another app's measurements.** The iPad row
(`355 / 441.5 / 523 / 587.75 / 667.25`) was byte-identical to Konjugieren's, which is a
measurement of *German* labels. Conjuguer's second tab is Models, not Familien. Measured
from the AXTree: English centres are `386.25 / 469.5 / 547.75 / 612.5 / 692`, so every
inherited number was 20–30 pt off. They all still *landed inside* the right segment —
which is exactly why this survived; `Info` cleared its boundary by 6.25 pt. French differs
again (`Verbes` 369, `Paramètres` 701.5), because the iPad's regular size class sizes each
segment to its label, so one longer word displaces every centre after it. `tab_coords_for()`
now takes a language as well as a device, resolved inside the language loop. The iPhone
needs no equivalent and the reason is structural, not luck: the compact pill distributes
items into equal-width slots, so a localized label changes the text without moving the slot
centre. Verified by reverse-probing all five iPhone coordinates in both languages, which is
the only way — the pill exposes no `AXRadioButton` children at all.

**Waiting for the screen to stop moving is the fix with the broadest reach, and no
accessibility check can substitute for it.** Switching tabs on iPad cross-fades. The
outgoing screen's anchor leaves the AX tree within ~0.3 s of the tap while the fade is
still plainly visible, because AX state answers "has the hierarchy changed" while a
screenshot is graded on "has the image stopped moving" — and those diverge precisely
during animation, which is exactly when a capture goes wrong. Konjugieren shipped captures
with the previous screen's verb list ghosted through them. `wait_for_stable_screen` now
samples screenshots 0.35 s apart and compares with `magick compare -metric AE` until
consecutive frames settle. Two implementation details that bite: `magick compare` **exits 1
whenever the images differ**, which is the normal case, so under `set -o pipefail` the
assignment fails and `set -e` kills the sweep — hence the load-bearing `|| true`; and the
metric comes back in scientific notation (`1.53e+10`), so the comparison has to go through
`awk`, not `[[ -le ]]`.

The tolerance was **measured here, not copied** — Konjugieren's 1e8 is a measurement of a
different app. It cannot be zero, because Conjuguer's quiz screen never settles: the
elapsed-time counter ticks with a `.snappy` animation and the cursor blinks. 18
consecutive-frame samples on the iPhone quiz screen ran 6.4e6–2.5e7 (iPad 2.4e6–6.9e6; a
static screen such as Settings scores exactly 0). Against that, an iPad tab cross-fade
sampled 1.2e8 just after the tap, 2.8e10 at the content swap, and 7.4e8 still fading
0.35 s later. `5e7` is the geometric middle of the 2.5e7 ↔ 1.2e8 gap. Worth flagging that
this gap is only ~5×, narrower than Konjugieren's, so the honest instruction in the code is
to re-measure rather than nudge the constant if the "still changing" warning starts
appearing. An instrumented run proved the mechanism rather than just its silence: tap
Settings on iPad → sample 1 = 1.53e10 (mid-fade, correctly rejected), sample 2 = 2.36e7
(settled), 4.42 s total.

**`latest/` accumulated across releases.** The playbook built it with `mkdir -p` and no
clearing, so a re-shoot left the previous release's files beside the new ones (Konjugieren's
went 36 → 72), and the numbered-bundle snippet that follows maps `latest/*.png` to slot
numbers — two candidates per slot, winner decided by glob order. It resolves correctly only
while timestamps happen to sort in release order. Added the `rm -rf`, and said in prose that
`latest/` is a per-release *projection*, not an archive; the timestamped originals stay put.

**Fixture answers are now lowercased on the way out of Swift.** `exportFixtureAnswers`
wrote `Conjugator.conjugatedString(...)` verbatim, which is mixed-case by design —
uppercase marks irregular characters for red highlighting. Those capitals are correct
*output*, not a defect, and nothing in the conjugator changed. The problem is narrower and
purely about the screenshot: the answer field depicts what a *user* typed, and no human
types `aI faIT`. Checked the two things worth checking before a blanket `.lowercased()`.
First, grading: `ConjugationResult.score` lowercases both sides and the app compares
against its own in-memory value, never this file — so scoring is unaffected, and the
re-shot results screens still read 30/30. Second, whether any of the 30 answers is
legitimately capitalized — dumped the fixture and none is. Done in Swift rather than the
driver on purpose: shell `tr '[:upper:]' '[:lower:]'` works on bytes and silently skips
every accented capital, which in French is most of them.

### The seventh fix, which the verification sweep handed over

Mid-verification Josh mentioned a concurrent session in `../Conjugar.mig` was also driving
simulators. That turned into a diagnosis rather than a nuisance. The full sweep had logged
exactly one complaint — `soft keyboard still not visible after Cmd+K`, on both iPhone
`quiz_mid` cells — and `ensure_soft_keyboard` raises `first window whose title contains
"iPhone"`, a *family* substring. The other session had `iPhone 17` booted alongside this
sweep's `iPhone 17 Pro Max`, and System Events enumerated the foreign window first, so
Cmd+K went to the wrong simulator. Confirmed directly rather than by inference: `contains
"iPhone"` returns `iPhone 17 – iOS 26.3`, `contains "iPhone 17 Pro Max"` returns the right
one. Simulator titles its windows `<device name> – iOS <version>`, so matching on the full
`$DEVICE` removes the whole ambiguity class; the old comment had even predicted this
failure and left it unfixed. iPad escaped only because its family match happened to hit the
right window first. This is the same shape as the ported six — a silent degrade that still
reports success — which is why it was worth fixing rather than just noting.

The two iPhone `quiz_mid` cells from this sweep are therefore keyboard-less and want a
re-shoot on an uncontested simulator. The re-shoot attempt failed on its own evidence of
interference: `wait_for_render` timed out because a system modal, **`Open in "Conjugar"?`**,
was sitting on top of my app on that same simulator. Left it alone rather than tapping
Cancel — that dialog belongs to another session's run.

**Verification.** All 36 cells captured, exit 0, and **zero** `wait_for_stable_screen`
warnings across the sweep. Reviewed all 36 as four contact sheets; every cell shows the
right screen in the right appearance and the right language, with no ghosting, and every
iPad tab highlight confirms the new per-language coordinates land correctly. One
false alarm worth recording so the next reader doesn't repeat it: iPad `info_view` looked
*light* to me in a 320px-wide montage cell and is specced dark — `magick -format
'%[fx:mean]'` says 0.0695, i.e. plainly dark, and the full-size file confirms it. Don't
grade appearance from a thumbnail. `verify_store_media.sh` reports 0 blocking / 0 advisory
on all 36. Full test suite: 219 tests in 19 suites pass. Kill switches restored and
`git diff --stat` on `ConjuguerTips.swift` is empty.

**Not done, deliberately.** This is not the extraction. Josh plans to factor screenshot
generation out of Konjugieren, Conjuguer, and Conjugar so the three stop drifting; a
half-extraction done while applying these would make that harder. Also left alone: the
iPad status bar in this sweep carries a French date (`Dimanche 26 juillet`) even in the
English cells, because `status_bar override` cannot set the date's language — that is the
already-documented workaround #14 (a per-language system-language change plus reboot), an
operator step for a real release shoot, and this was a verification sweep.

## Two fixes back from Conjugar's port session (2026-07-26)

Conjugar spent a session porting this repo's and Konjugieren's screenshot fixes forward. It
found two things worth sending back.

**The stored bundles were still RGBA — `version_3` and `version_4`, 40 of 40 each.** The
flattening added to `take_screenshot` on 2026-07-25 only affects captures taken *after* it,
and this repo has not re-shot since. `version_4` is the bundle App Store Connect actually
rejected for alpha; whatever flattened copies were uploaded live outside the repo, so the
files on disk were the rejected originals with nothing marking them as such. Konjugieren had
the same situation and handled it deliberately, leaving `version_2` as-is with a "flatten
then" note in its journal; here there was no note at all, so the next person reusing
`docs/screenshots/version_4` would have walked straight back into the rejection.

Both bundles are now flattened in place. The check that made this safe rather than
destructive: every file was confirmed fully opaque first (`%[opaque]` true and minimum alpha
1 at every pixel), and each flatten was verified to leave the colour data untouched —
`magick compare -metric AE -alpha off original flattened` returns 0 for all 80 files — before
the result replaced the original. The archived artifacts still depict exactly what shipped;
only the empty channel is gone. Both now pass `verify_store_media.sh` clean.

**The Cmd+K keystroke is now gated on Simulator being frontmost.** Workaround #10 was fixed
on 2026-07-26 by matching the full device name so AXRaise picks the right *window*. The gap
that remained is one level up: if Simulator is not the frontmost *application* at all, the
keystroke goes to a different program entirely. Retrying cannot catch it, because
`keystroke` succeeds — it lands wherever focus happens to be, `osascript` returns 0, and
workaround #6's post-toggle check reports only that the keyboard is missing, never that the
keystroke went somewhere else.

This is not theoretical. During Conjugar's measurement session a stray Cmd+K launched the
**Fitness** app on Josh's Mac; he noticed and asked why, which is the only reason it was
caught at all. In a real sweep the same misfire costs two keyboard-less `quiz_mid` cells and
says nothing about the cause. The guard reads `name of first process whose frontmost is true`
after the AXRaise and, on anything but Simulator, logs the offending app's name instead of
firing blind.

Not ported here: Conjugar measured its own `STABLE_PIXEL_TOLERANCE` at 7.5e7 over 112
quiz-screen samples and found a benign-motion outlier at 4.6e7 — well above the 2.5e7 max
this repo recorded over 18 samples. If that distribution is representative, this repo's floor
is understated and 5e7 has less headroom than its comment claims. Worth a longer sampling run
before the next sweep; not changed here on another app's evidence.

## The Cmd+K guard becomes a retry loop (2026-07-26)

A third round-trip with the Conjugar session, and this one flows the other way: the frontmost
guard this repo contributed came back improved.

Recap of the guard, added earlier today: `ensure_soft_keyboard` raises the target Simulator
window and then, before typing, asks System Events which application is actually frontmost —
because when AXRaise silently fails to take focus, `keystroke` still *succeeds* and lands
wherever focus happens to be. Conjugar hit that live, sending a stray Cmd+K into the Fitness
app while the sweep reported nothing wrong.

What that version got wrong was the *shape*, not the check. It did one raise, one frontmost
check, and gave up if the check failed. But the failure it guards against is not always
permanent: Simulator may still be coming forward, or another app may be frontmost for a
moment. Treating a momentary steal as fatal turns it into a keyboard-less `quiz_mid` cell when
waiting a second would have fixed it. Konjugieren had already folded the identical check into
a 3× retry loop, which handles both shapes of the problem, and that is now what all three apps
run.

The subtlety worth writing down is why the loop is not just "retry the thing that failed."
Retrying a *bare* keystroke is useless — it misfires three times instead of once, because
`osascript` returns 0 each time. The loop is correct only because the frontmost check lives
inside it, so every attempt re-raises, re-checks, and types only on success. A persistent
steal therefore ends with three log lines naming the offending app and **zero** keystrokes
sent.

Verified with a stubbed harness (fake `osascript` returning a scripted sequence of frontmost
answers, counting attempts and keystrokes), in this repo and in Conjugar, with identical
results: clean 1/1, persistent steal 3 attempts and 0 keystrokes, transient steal recovering
on attempt 2 with 1 keystroke.

One intentional divergence survives, and it should: this repo matches its Simulator window on
the whole `$DEVICE` string, while Conjugar and Konjugieren use a device-family substring. That
is the fix from earlier today for the "iPhone" prefix selecting the wrong window here, and it
is documented in workaround #10 in all three playbooks so nobody "harmonizes" it away. Only
`scripts/take_screenshots.sh` and `docs/screenshot-playbook.md` changed; no app code, and the
script passes `bash -n`.

## Ported from Conjugar: the status-bar prep script, and a guard for windowless simulators (2026-07-26)

Conjugar shot its `version_2` App Store bundle today and lost one cell to a failure worth
importing the defenses for. Its iPad came back from a per-language reboot **booted but with
no Simulator window**, so `ensure_soft_keyboard`'s `AXRaise of (first window whose title
contains …)` had nothing to raise, failed three times with `-1719 "Invalid index"`, and the
`quiz_mid` cell captured without a keyboard. The driver's own warning named two causes —
missing accessibility permission, Simulator never frontmost — and both were false.

Conjuguer is squarely exposed to this. It has the same `ensure_soft_keyboard`, the same
`quiz_mid` cell, and — the part that makes it likely rather than theoretical — a playbook
that prescribes exactly the set-language → `simctl shutdown` → `simctl boot` sequence that
produces the windowless state, as hand-typed commands.

Two things landed. First, `scripts/prep_screenshot_sim.sh`, which did not exist here: it does
the *Clean Status Bar* steps in the order that matters (set system language → reboot →
**re-apply** the override → verify) and prints proof that each landed. That ordering is the
whole reason the script exists — `status_bar override` survives install/launch but is cleared
by every reboot, while a language change requires one, so an override set first is silently
wiped and that language ships with a live wall clock. It also checks the rebooted device has
a Simulator window and, if not, quits and relaunches Simulator.app, which is the only thing
that reattaches one (`open -a Simulator --args -CurrentDeviceUDID` is ignored when Simulator
is already running, and File ▸ Open Simulator clicks without effect).

Second, a window check in `ensure_soft_keyboard` itself, inside the existing 3× loop, right
before the AXRaise. Detection belongs in the driver even though recovery belongs in prep,
because the driver is what needs the window and what was reporting the wrong cause. Its
position inside the loop matters for the same reason the frontmost guard's does: the window
list is briefly unenumerable just after Simulator activates, so a transient recovers on the
next attempt while a real windowless device burns all three and sends zero keystrokes. The
driver does not attempt recovery — quitting Simulator mid-sweep is too blunt.

One deliberate difference preserved: this repo matches the Simulator window on the full
`$DEVICE` string rather than a family substring, dating from the day a stray `iPhone 17`
stole this sweep's Cmd+K. The prep script matches the same way, and the executable body of
`ensure_soft_keyboard` still differs from Conjugar's and Konjugieren's only in that one line.

Also imported: a correction to this playbook's claim that the language dance is iPad-only.
The *date* is, but the pinned clock is locale-formatted — `en_US` renders `9:41` and `fr_FR`
renders `09:41` from the identical `--time "9:41"` — so treating only the iPad makes the two
devices disagree inside the same language.

Verified with a stubbed-`osascript` harness: window present → 1 raise, 1 keystroke; missing →
3 attempts, 0 keystrokes, three accurate log lines; missing-then-present → recovery on
attempt 2. Identical output across all three repos, both scripts pass `bash -n`, and no app
code was touched. Not verified anywhere: the *recovery* branch, because the windowless state
proved intermittent and would not reproduce on demand after the fact.

## Reviewing the ported video script (2026-07-26)

Josh rewrote `docs/video_script.md` from Konjugieren's version and asked for an error check.
Most of the port was faithful and the app-facing claims all hold up against the source of
truth: 6,320 verbs in `verbs.xml`, `abaisser` first and `zyeuter` last, seventeen tenses in
`Tense.swift` (eight simple plus nine compound), `avoir` a real model (`id="4-10"`) among 95,
"Show Compound Tenses" byte-identical to `VerbView.showCompoundTenses`, "Indicatif Présent"
byte-identical to `Info.indicatifPrésentHeading` (the *French* catalog value lowercases the
`p`, which matters only for the French clips), and "timed" honest because `Quiz` runs an
`elapsedTime` counter that feeds `bonusForElapsedTime`.

The real defect was arithmetic. The header asserted 34 seconds of raw footage minus
half-second transitions landing at 30. Five clips means four transitions, and an FCP
transition overlaps its own duration of media, so four half-second transitions cost two
seconds, not four. The stated numbers only cohere with one-*second* transitions — FCP's
default. The version Josh replaced had said 32/0.5/2 correctly *and* carried the note that
the library must be switched to 0.5 s in Settings ▸ Editing; dropping that note is what let
the mismatch look plausible. Restored both. Josh chose 32.

Second regression: the port dropped every per-clip duration and every French label. The
durations matter because without them there is no way to hit any stated total; the old
6/6/6/7/7 sums to exactly 32, so they went back verbatim. The French labels matter because
`app-store-preview-videos.md` says the deliverable is four videos — English and French, iPhone
and iPad — so half the deliverables had no script. Retranslated, reusing the prior French for
clips 1, 2, and 4 and writing new lines for the two labels Josh had rewritten. Clip 3's first
pass rendered "every conjugation model of every French verb" literally, which is redundant in
French; Josh took the alternative built on the verified count instead, so both languages now
name the number — `All 95 French conjugation models.` / `Les 95 modèles de conjugaison du
français.`

On duration policy: Josh wants 30 s and the evidence backs him. The 2.0 rejection was almost
certainly `setsar=1`, not length — Konjugieren shipped a **30.015 s** preview that App Store
Connect accepted. The one caveat worth recording is that `-frames:v 900` alone does not
guarantee a ≤30 s file: it bounds the video stream only, `-shortest` does not retroactively
trim audio against it, and AAC's 1024-sample frames (~21.3 ms) can push the container past
30.000 — which is exactly how the earlier 30.014 s file happened. A hard `-t 30` alongside it
fixes that. Moot for this file in the end: Josh deleted the whole spec section, so the encode
guidance now lives only in `app-store-preview-videos.md`, and the two docs no longer
contradict each other on frame count. Josh then asked for that file to be updated, so 30 s is
now the standard everywhere — see below.

Small fixes: `QuizVew` → `QuizView` (a typo inherited from Konjugieren), the clip-4 label's
hyphen back to the colon the source used, an `#` on the title so it outranks the `##` below
it, and a trailing newline.

## Retargeting the preview pipeline to 30 seconds (2026-07-26)

Josh's position throughout was that 30 s is fine, and the evidence agrees with him more than
the docs did. `app-store-preview-videos.md` had retreated to 29 s after a 30.000 s master
re-encoded to 30.014 s — but that retreat treated the symptom. The 2.0 rejection was almost
certainly `setsar=1`, and Konjugieren shipped a **30.015 s** preview that App Store Connect
accepted, so the cap is demonstrably not enforced to the millisecond. Backing off a full
second bought margin against a bug rather than fixing it.

The bug is worth writing down precisely, because `-frames:v` looks like it should be
sufficient and isn't. It bounds the *video* stream only. `-shortest` does not retroactively
trim audio against it. AAC codes 1024 samples per frame — about 21.3 ms at 48 kHz — so the
audio track runs on to the next whole frame past the last video frame, and the **container**
duration, which is what `ffprobe` and App Store Connect actually read, lands over. 30.014 and
Konjugieren's 30.015 are both that same ~14 ms tail. `-t 30` truncates every output stream and
removes it. So the pass is now `-frames:v 900 -t 30`, with a `format=duration` check (not a
video-stream check) as the verification step.

`verify_store_media.sh` had to move with the doc, and this was the part that would have bitten
silently: its advisory branch warned whenever duration fell in `(29.5, 30.0]` with the message
"aim for 29s". Under the new target that fires on *every* conformant file, which is how a
verifier trains people to ignore it. Deleted the branch rather than retuning it — >30.0 already
fails, 30.000 is now deliberate, and there is no remaining band that means anything. The
blocking message now names `-frames:v 900 -t 30` and says why `-frames:v` alone is not enough,
so a future reader hitting a 30.014 s file gets the mechanism at the point of failure instead
of having to find it in the doc.

Left the historical caveat at `app-store-preview-videos.md:182` intact — the accepted upload
really did change two variables at once, and that remains true and worth not over-trusting.
Added a pointer under it recording that the 30 s target is deliberate as of today. Also left
the older blog entries' 29 s guidance alone: they are dated memory of what was believed then,
and rewriting them would destroy the only record of why the number moved.

## video_script.md gains the simctl recording commands (2026-07-30)

Josh asked which simulator to record the app-preview clips on, and the answer already
existed — `app-store-preview-videos.md` § "Simulators to record from" names
`iPhone 17 Pro Max` (1320 × 2868) and `iPad Pro 13-inch (M5)` (2064 × 2752). Both are
installed on the iOS 26.3 runtime, so there was nothing to download. But the answer lived
one document away from `video_script.md`, which is the file actually open while recording,
so the follow-up was to put the invocations in the script itself — and in the sibling
scripts in Konjugieren and Conjugar, neither of which has an `app-store-preview-videos.md`
at all. For those two the script is now the *only* place the recording procedure exists.

The one design decision worth recording: **resolve UDIDs by name at run time, don't paste
them.** Konjugieren's `take_screenshots.sh` hardcodes `E73F9CB3-…` under the label
`iPad Pro 13-inch (M4)`, and that UDID today belongs to a device *renamed*
`Konjugieren iPad Screenshots`. The map still works, but its label is now a lie, which is
exactly the failure a doc full of pasted UDIDs invites. The resolver added to all three
scripts is:

```bash
udid() { xcrun simctl list devices available | sed -n "s/^ *$1 (\([0-9A-F-]\{36\}\)) .*/\1/p" | head -1; }
```

Verified before shipping it, including the prefix hazard — `iPhone 17` is a prefix of
`iPhone 17 Pro Max`, and because the pattern requires the name to be followed by ` (` it
returns the plain 17, not the Pro Max. The parentheses in `iPad Pro 13-inch (M5)` are
literal in a BRE, so no escaping was needed there either.

Two capture flags that are not the defaults and matter: `--codec h264` (simctl defaults to
HEVC; H.264 masters drop into Final Cut without transcoding) and `--mask black` (otherwise
the unmasked framebuffer is written, corners and all — and Apple rejects alpha, the flaw
that sank the `version_4` screenshots). Also documented that `recordVideo` captures at
native pixel resolution regardless of how small the Simulator window is drawn, that Ctrl-C
is the only correct way to stop it (SIGINT is what finalizes the file), and that captures
are variable-frame-rate up to 60 — the 30 fps cap is an export concern, not a capture one.

Each script now ends its recording section with an `ffprobe` check for `1320,2868,1:1`,
because dimensions are the one defect the export can't repair, and wrong dimensions are
what got all four 2.0 previews rejected in the first place.

Konjugieren needed one deviation: its fifth clip carries a standing note that a simulator
bug forces real hardware, so `simctl` doesn't apply there. That section now says so
explicitly and points at QuickTime movie recording, with the caveat that a physical device
records at its own native size (changing the Spatial Conform the clip needs) and shows a
live clock instead of the pinned 9:41.

**Follow-up the same day: rewritten around hand recording.** Josh doesn't want to drive
the recording from the shell — he launches the simulator and records by hand — and asked
the question the whole section should have answered first: does the invocation affect App
Store Connect at all, or is conformance purely a post-processing concern?

Purely post. Worth stating plainly because it collapses a lot of anxiety: only two
capture-time facts matter, and neither is a flag. *Which device* you record fixes the
native pixel size and therefore the aspect and the Spatial Conform; and the capture has to
be the device framebuffer rather than the Mac screen. Everything ASC enforces — 886 × 1920,
SAR 1:1, H.264 High ≤ L4.0, ≤ 30 fps, 15–30 s, an AAC track — is imposed by Final Cut and
the ffmpeg normalize, and the master violates nearly all of it by construction (Simulator
writes HEVC, variable frame rate up to 60, at native size). So `simctl io recordVideo` and
File ▸ Record Screen produce equally acceptable masters; the choice is convenience.

So the sections in all three scripts were rewritten: `open -a Simulator` (or `simctl boot`
plus `open`), Run from Xcode to install, `prep_screenshot_sim.sh` for language + 9:41, then
**Simulator ▸ File ▸ Record Screen** / **Stop Recording**. Verified those menu items still
exist in Xcode 26.3 by pulling the strings out of `Simulator.app/Contents/Resources/
Base.lproj/MainMenu.nib` — "Record Screen" and "Stop Recording" are both there, and
`Localizable.strings` confirms the output is named `Simulator Screen Recording %@`. The
`simctl` route survives as one sentence, framed as scriptable-but-equivalent.

One hazard the hand path introduces that the scripted one didn't have: **macOS screen
recording is the trap.** ⌘⇧5 or QuickTime ▸ New Screen Recording aimed at the Simulator
*window* captures at point size × display scale with window chrome baked in — on the order
of 860 × 1864 instead of 1320 × 2868 — and no conform fixes that without upscaling.
Simulator's own Record Screen is framebuffer-based and immune. That is the one way "record
it by hand" produces a rejectable file.

I had also written up a second hazard — that a silent capture carries no audio stream and
`verify_store_media.sh` grades a missing AAC track as blocking — and Josh cut it: the
previews always carry a music track and he always exports video and audio. The check is
real, the scenario isn't, so the paragraph came back out of all three scripts. Worth
remembering as a pattern: a verifier's failure modes are not automatically warnings worth
printing, and guessing at someone's editing habits is how a playbook accumulates noise.

**Correction, from Josh's actual captures.** He recorded the five English iPhone clips with
Simulator's built-in Record Screen and left them in `~/Desktop/Clips/English/iPhone/`.
Probing them settled a claim I had asserted in all three scripts without checking: the
recordings are **H.264 High, Level 5.0**, not HEVC. The HEVC default I cited is
`simctl io recordVideo`'s, documented in its `--help`; Simulator's GUI recorder evidently
differs, which is why `--codec h264` matters on the `simctl` path and is moot on the menu
path. All three docs corrected.

The rest of the probe is a clean confirmation of the playbook: 1320 × 2868, SAR 1:1,
yuv420p, no audio track, durations 11.8–38.9 s against 6/6/6/7/7 s targets. Right device,
right size, generous trim slack.

Frame pacing was the one thing that looked alarming and wasn't. Average frame rates ran
9.8–52.5 fps, and clip 2 has a **7.3-second stretch with zero frames**. That is variable-
rate capture working as designed — frames are written when pixels change — and Josh
confirmed the scrolls varied in speed. Final Cut conforms it to 30 fps and holds the
stills. Worth writing down because "avg_frame_rate = 9.8" on a 20-second clip reads like a
broken capture and isn't; the diagnostic that actually answers the question is the
per-second frame histogram, not the average.

A frame-by-frame content check (four stills per clip, tiled into one contact sheet) matched
the script: frequency-sorted browse, être with compound tenses through etymology, model
browse → avoir (4-10), quiz with typed answers, Info → Indicatif Présent. Status bar pinned
at 9:41 in every clip. One editorial flag raised for Josh: near the top of InfoBrowseView,
where clip 5 begins, the Conjugation Tutor row reads "Apple Intelligence is still getting
ready. Please try again later." — a true state of that simulator, and not something to show
in a store preview.

**Two switches flipped for a re-shoot, and a stale status corrected.** Clip 5 needed the
tutor-unavailability row gone, and the mechanism already existed — no new code, just
`TutorDisplay.tutorUnavailableRowEnabled = false` (plus `TipDisplay.tipsEnabled = false`,
which the playbook always pairs with it, since a TipKit card popping into a browse clip
would be worse than the tutor row). Verified in the built UI that CONCEPTS drops to its
four concept rows with no ghost row or separator gap — the specific failure the kill-switch
plan predicted for the iPhone `List` path. Both must go back to `true` after recording.

While there: `prompts/tutor-row-killswitch.md` still read "Status: proposed, not
implemented" — and `git log` shows why. Commit `05e8da6` (2026-07-18) *added that file and
implemented the switch in the same commit*, so the status line was stale the moment it
landed. A plan document that ships alongside its own implementation will always say
"proposed" unless someone edits it in that commit, which is an easy thing to miss and a
mildly dangerous one: the next reader either re-implements a shipped feature or, as nearly
happened here, distrusts the mechanism and works around it. The file now states the
implementing commit, marks itself as design rationale rather than a work order, and points
at `docs/screenshot-playbook.md` for the operating instructions. Checked the one claim
that could have been wishful — step 5's re-shoot — against `version_4/iPad_English/6.png`:
CONCEPTS renders four cells, no tutor row.

## Browse rows, unified — and the chevron that wouldn't leave (2026-08-01)

Four small asks against `VerbBrowseView` and `ModelBrowseView`, from
`prompts/verb_browse_updates.md`, plus a fifth that arrived mid-flight.

**The sort picker moved to the bottom on iPhone**, mirroring Conjugar (Josh's Spanish
sibling app), where the Frequency/Alphabetical control sits just above the tab bar — a
thumb's reach from where the hand already is, instead of a screen away at the top. The
implementation is a plain `if horizontalSizeClass == .regular` fork inside the `VStack`:
the picker is bound once into a local `let` and placed either above the tip or after the
collection, so there's no duplicated `Picker` body. iPad keeps it at the top, where it
reads as a filter over the adaptive grid; on a large canvas, banishing it to the bottom
edge puts it nowhere near the content it governs. `ModelBrowseView`'s picker was initially
left at the top, because the prompt named only `VerbBrowseView`; that made the two browse
screens inconsistent, so it was flagged rather than changed unilaterally, and Josh asked
for it to move too. Same treatment, same size-class fork — the Irregularity /
Alphabetical / Identifier control now sits above the tab bar on iPhone.

**The chevrons were the interesting part.** `List` adds a disclosure indicator to any row
containing a `NavigationLink`, and no modifier turns it off; the folklore fix is a `ZStack`
with an opacity-0 link behind the row, which works but leaves the row's real content
outside the tappable/announced element. The deterministic fix was to stop using
`NavigationLink` in these two screens entirely: rows are `Button`s that set a
`@State selectedVerb` / `selectedModel`, and the push happens through
`.navigationDestination(item:)` (iOS 17+). Both the compact `List` and the regular-width
`LazyVGrid` use the same mechanism now, so `navigationDestination(for:)` is gone from both
files. VoiceOver reads the row and announces "Button"; the chevron is gone.

That change surfaced a latent accessibility bug. With the identifier on the row *inside*
the button's label, SwiftUI merges the two elements and **concatenates their identifiers** —
`describe_ui` showed `verb_row_avoir-verb_row_avoir`, which means `tap_id.sh verb_row_avoir`
had never worked, chevrons or not. Moving `.accessibilityIdentifier` onto the `Button`
itself (via a small `rowIdentifier(_:)` helper, since it's applied in both the list and grid
branches) produced clean ids, verified by tapping through to `VerbView` and `ModelView`.
CLAUDE.md's identifier table gained the row ids and the gotcha.

**The shared row** is `BrowseRow` (`title`, optional `subtitle`, optional `Badge` of text +
tint + optional a11y label). The old `IrregularityBadge` in `ModelView.swift` was its only
badge implementation and is now dead code, deleted; `irregularityBadgeFont` became
`browseBadgeFont`, since verb ranks wear it too. The verb rank picked up that same pill
treatment — Conjuguer blue on a 15%-opacity capsule, vertically centered (the old row used
`HStack(alignment: .firstTextBaseline)`, which pinned "#1" to the infinitif's baseline and
left it hanging above the two-line row's center). A nil accessibility label means the badge
is hidden from VoiceOver, which is what the rank wants (it's already in the row's visual
order and adds nothing spoken); the irregularity badge keeps "73% Irregular".

**Then: a count header, "6,320 VERBS".** Both sibling apps show one, and the number has to
be locale-formatted — French groups with a narrow no-break space, not a comma. First
attempt used a String Catalog plural variation selecting on a second `%lld` argument while
rendering `%2$@` (the formatted string). The build refused it outright: *"Plural variation
requires referencing the number in the string… use separate top-level strings for one and
greater than one."* Which is the answer — `verbCountSingular` / `verbCountPlural`, with the
`count == 1` test in `L.swift`. That test is correct for both shipped languages (French
would need `count <= 1` if zero were reachable, since French treats 0 as singular, but the
header is hidden when the search finds nothing). Verified in the simulator: `6,320 VERBS`
in English, `6 320 verbes` in French (narrow space confirmed via `describe_ui`), and
`1 verb` after narrowing the search to `rabaisser`.

**The count header was in the wrong container.** Sitting in the screen's `VStack`, above
the `List`, it was outside the scroll view — so a rubber-band drag at the top of the list,
which expands `.searchable`'s field downward, drew the search field straight through
"6,320 VERBS". Fixed by moving it *into* the scrolling content: the first row of the
`List` (`listRowSeparator(.hidden)`, matching row background) in compact width, and the
first child of the `ScrollView` above the `LazyVGrid` in regular width. A pinned `Section`
header would have been the wrong fix — it would stop overlapping the search bar, but it
still wouldn't move with the verbs, which is what Josh asked for. Verified by dragging the
list: the count scrolls out of view along with the first rows.

Not verified: the iPad grid path. No iPadOS 26 runtime is installed — the available iPad
simulators are iOS 17 and the install fails on `MinimumOSVersion`. The regular-width change
is mechanical (`NavigationLink` → `Button` with the same label), but it is unexercised.
219 tests pass; SwiftLint `--strict` is clean on every touched file.

## réaliser etymology: loosen the opening comparison (2026-08-01)

The `réaliser` gloss opened "Unlike the other verbs here, …", which asserted more than it
could support: the etymology corpus now covers hundreds of verbs, several of which are
also post-Latin French formations rather than direct inheritances, so "the other verbs
here" was quietly false. Softened to "Unlike many commonly used verbs," in `en` and
"À la différence de nombreux verbes courants," in `fr` — same rhetorical setup for the
"not inherited, but built from ~réel~ + ~-iser~" point, without the universal claim.

Edited `Conjuguer/Models/Etymologies.json` via Python (raw-text replace with a
`count == 1` assertion per language, then `json.load` to validate) rather than the Edit
tool. The Etymologies corpus is plain JSON, not a String Catalog, but it carries the same
hazard: the prose is full of curly quotes and guillemets that are fine, while any ASCII
`"` touched through a rendered-text editor would land unescaped.

Noticed in passing: the working tree also showed `Localizable.xcstrings` losing an empty
`"%@%%"` entry — not from this change, and consistent with the documented Xcode-IDE
re-serialization. Left alone rather than reverted, per the catalog guidance.

## iPad grid path verified at last — iPadOS 26.3 is installed now (2026-08-01)

The previous entry closed with "the iPad grid path is unverified: no iPadOS 26 runtime is
installed, the available iPad simulators are iOS 17, and the install fails on
`MinimumOSVersion`." That is no longer true — iOS 26.3 (23D8133) is present with eight iPad
devices, so the regular-width path finally got exercised on iPad Pro 13-inch (M5).

Everything the last change touched holds up on iPad. The three-column `LazyVGrid` renders,
`verb_browse_count` reads "6,320 VERBS" above it, and 72 `verb_row_<infinitif>` buttons carry
clean single identifiers — no `verb_row_x-verb_row_x` concatenation, so the "put the id on the
`Button`, not the label" rule survives the grid path too. The scroll question the iPhone work
raised answers correctly here: after a swipe, `verb_browse_count` moves from y=201 to y=-738.5
while `verb_browse_sort` stays pinned at y=154. The count scrolls with the verbs; the sort
control is chrome. Tapping a grid cell pushes `VerbView`, confirming the `NavigationLink` →
`Button` conversion works in regular width.

Two traps worth recording, both costing a cycle:

**The skill's verify-half scripts cannot address a simulator whose name contains parentheses.**
`launch_app.sh` and `_resolve_udid.sh` interpolate `TARGET_SIM` straight into an ERE —
`grep -E "^[[:space:]]+${TARGET_SIM} \("` — so "iPad Pro 13-inch (M5)" is parsed with `(M5)` as
a capture group and matches nothing; the script reports "simulator not found" for a device that
plainly exists. `build_app.sh` is unaffected because `xcodebuild -destination name=` compares
literally, which makes the failure mode confusing: the build succeeds against the very device
the launcher then claims is missing. Every iPad and every recent iPhone Pro has parens in its
name, so this blocks the whole verify half on those devices. Worked around for the verification
itself by driving `simctl`/`axe` directly against the UDID, then fixed upstream the same day
(see the next entry).

**`axe describe-ui` fails for the first ~10–25 s after a simulator boots, and says something
untrue about why.** It exits 1 with "No translation object returned for simulator. This means
you have likely specified a point onscreen that is invalid or invisible due to a fullscreen
dialog" — no dialog anywhere, and no point had been specified. `axe screenshot` keeps working
throughout, which is what makes it feel like a UI problem: screenshots go through the device,
the accessibility bridge is a separate channel that simply is not up yet.

The first diagnosis here was wrong and is worth recording as such, because it was wrong in a
seductive way. Running an AppleScript `AXRaise` on the device's window appeared to fix it
instantly, so the entry originally claimed describe-ui needs the target window raised rather
than merely present, and filed it as a sibling of the windowless-simulator trap in
`prep_screenshot_sim.sh`. That survived one confirming observation and no disconfirming ones.
Testing it properly the next hour killed it: describe-ui works fine with the window backgrounded,
with it hidden, and with it minimized. What the AXRaise detour actually bought was *time* — two
tool round-trips, several seconds — during which the bridge finished coming up. A post-hoc
`simctl shutdown && boot` plus a poll loop showed 19 consecutive rejections before the first
success, which is the real shape of it.

The cost was never the wait. Every call site in the skill discarded stderr and captured stdout,
so a bridge that was merely not ready yet arrived downstream as an *empty AXTree* — which the
skill's own docs teach agents to read as launch-time modal gating. The failure mode is an agent
hunting for a review prompt or permission alert that does not exist.

Bonus: the first on-screen row after scrolling happened to be `réaliser`, so the same pass
confirmed the reworded etymology renders — "Unlike many commonly used verbs, ~réaliser~ is not a
direct inheritance from Latin…" — with markup and the Flaubert *Madame Bovary* example intact.

## Fixing both simulator traps upstream in ios-build-verify 0.3.2 (2026-08-01)

Both traps from the iPad verification got fixed in `../ios-build-verify` rather than worked
around here. Josh released them as 0.3.2 and bumped the plugin version.

**Literal device-name matching** (`scripts/_sim_udid.sh`, new). One awk pass replaces the
`grep -E` interpolation, comparing the name as text and requiring the UDID column's leading
`" ("` so `iPhone 17` still refuses to resolve `iPhone 17 Pro`. `tail -1` keeps preferring the
newest runtime. Both resolution sites — `_resolve_udid.sh` (booted) and `launch_app.sh`
(available) — now share it instead of duplicating a subtle pattern.

**A retry-aware AXTree reader** (`scripts/_axe_tree.sh`, new). `axe_describe_ui` retries while
AXe reports the bridge unreachable and passes every other error straight through with its stderr
intact, so a genuinely-not-booted device still fails in about a second. All 15 raw
`axe describe-ui` calls across 12 scripts route through it; past that helper, an empty tree
really is an empty tree. `_resolve_udid.sh` sources it, so anything resolving a UDID gets it
for free.

Two things worth remembering from the fixing:

The first version of the wrapper returned success on *every* error path. The cause is a bash
subtlety worth internalizing: `$?` read after `fi` carries the status of the **if statement**
(0 when no branch ran), not of the condition. The status has to be captured inside an `else`.
The bug was invisible in the happy path and would have silently converted every hard failure
into "empty tree, exit 0" — strictly worse than the problem being fixed.

Verification did not actually require the version bump. The skill scripts read their config from
`$(pwd)/.claude/ios-build-verify.config.sh` and resolve their helpers from `BASH_SOURCE`, so
running the *source repo's* scripts with the cwd set to Conjuguer exercises the edits against
this app while bypassing the plugin cache entirely. That gave a real end-to-end pass — cold-boot
launch on the iPad, `describe_ui` in both forms, `verify_screen_loaded`, `verify_label_visible`,
`read_value` including its exit-4 classification, `tap_tab`, `tap_id`, `verify_segment --point`,
plus an iPhone 17 regression and a bogus-name exit 3 — before anything was released.

**Housekeeping found along the way:** `~/.claude/skills/ios-build-verify` was a symlink pinned to
the *0.3.1 cache directory*, which is why the skill list showed `ios-build-verify` twice. It
silently served pre-fix scripts (regex bug included) and a SKILL.md 2.4 KB short of current, and
being pinned to a version directory it could never pick up an update. Deleted; the plugin
install covers Conjuguer, Konjugieren, and Calculator3 at the current version. What saved this
project in practice is the `IBV_SCRIPTS` resolver in CLAUDE.md searching
`~/.claude/plugins/marketplaces` rather than `~/.claude` broadly — written to avoid picking an
arbitrary cached version, and it dodged this too.

## KillSwitches.swift gains an onboarding switch (2026-08-02)

The screenshot kill switches — `TipDisplay.tipsEnabled` and
`TutorDisplay.tutorUnavailableRowEnabled` — had been living at the top of
`Models/ConjuguerTips.swift`, which was where the first one (tips) naturally belonged and
where the second one accreted by proximity. They now live together in
`Utils/KillSwitches.swift`, matching Konjugieren's layout. Pure move; the enum names are
unchanged, so no call site moved with them. (The file needs no `import Foundation`: two
enums of `Bool` constants depend on nothing but the language.)

The gap that prompted the move: Konjugieren has a **third** switch, `OnboardingDisplay
.onboardingEnabled`, and Conjuguer did not. Conjuguer has the same first-launch
`fullScreenCover` in `ConjuguerApp`, gated only on `!Current.settings.hasSeenOnboarding`
— so on a freshly-installed simulator the welcome tour auto-presents over whatever screen
a screenshot sweep or App Store preview recording is trying to capture. The fix is the
same one-token change Konjugieren uses:

```swift
get: { OnboardingDisplay.onboardingEnabled && !Current.settings.hasSeenOnboarding },
```

Two properties of that placement are deliberate and worth not undoing later. Only the
*automatic* presentation consults the switch — the Settings "Show Onboarding" button
presents `OnboardingView(isReshow: true)` directly and ignores it, so the flow stays
manually reachable while the switch is off (an App Store reviewer can still find it).
And because the cover never presents when the switch is `false`, `hasSeenOnboarding` is
never written — the sweep doesn't quietly consume the user's first-launch state, so
flipping the switch back to `true` restores the real behavior on the same install.

`docs/video_script.md` already carried the pre-recording checklist line "ensure that
values in `KillSwitches.swift` are `false`", phrased generically over the file rather
than naming each switch — so it covers the new one without an edit. That phrasing was
luck rather than foresight, but it's the right shape and should stay generic.

Build passes. Not verified in the simulator: exercising it means flipping the switch,
rebuilding, and uninstalling the app to reset `hasSeenOnboarding`, and the logic is a
single boolean `&&` on a binding that already worked.

## docs/project-structure.md: porting Konjugieren's file index (2026-08-02)

Josh asked me to add `KillSwitches.swift` to "the index of files" and guessed it lived in
CLAUDE.md or something CLAUDE.md references. It doesn't — not in this repo. Konjugieren
has `docs/project-structure.md`, a 299-line annotated tree wired into its CLAUDE.md with a
"this doc is a cache, update it on add/remove/rename" rule. Conjuguer had no counterpart;
the only directory tree in the repo was a small one inside the screenshot playbook. Worth
recording because the misremembering is the interesting part: a doc's existence doesn't
announce itself across repos, and two sibling apps that share an author, a skill, and most
of an architecture will keep inviting exactly this confusion.

What the move *did* break, and what nobody would have noticed until it silently misfired:
`docs/screenshot-playbook.md` referenced `Conjuguer/Models/ConjuguerTips.swift` in eleven
places, including the copy-paste `sed` commands an operator runs before a sweep. The doc
itself warns two paragraphs above those commands that `sed` exits 0 when its pattern
matches nothing — so a stale *path* fails the same quiet way a renamed *switch* would, and
the sweep proceeds with tips and the tutor row still on. Repointed all eleven, added the
new onboarding switch to the table and to both `sed` blocks, and verified the commands
round-trip against the real file (flip all three to `false`, restore, `diff` clean).
Deliberately left stale: `prompts/tutor-row-killswitch.md` and the journal's own account of
where the switches used to live. Those are records of what was true then, not instructions.

Then ported the index. 166 Swift files, and the annotations are the expensive part — the
tree regenerates with one `find`, but "GameState+Henyard.swift — Mechanic 4, La
Basse-Cour" required opening the file. That asymmetry is the argument for the doc and also
the argument for keeping it honest: the descriptions are what a future session will believe
instead of reading. Two entries exist specifically to stop a wrong guess a filename invites
— `frequencies.xml` looks load-bearing and is bundled but never parsed, and
`VerbModelTests.swift` looks hand-written and is generated. Verified coverage
programmatically rather than by eye: extracted every `*.swift` token from the doc and
diffed it against `find` output, both directions empty.

One nuance worth carrying forward, now also written into CLAUDE.md: the two staleness modes
are not equally bad. A missing entry costs a session one `find` — it sees the gap and reads
the file. A wrong entry gets believed. So when the budget for maintenance is short, fix
renames and repurposed files first and let adds-and-deletes drift.

## scripts/check_docs.py: making the index-staleness rule enforceable (2026-08-02)

Ported the link-and-coverage subset of Konjugieren's `check_docs.py`, and backported to
Konjugieren's CLAUDE.md the one sentence Conjuguer's cache note had gained in the
meantime — that a missing index entry and a wrong one are not equally bad. The two repos'
notes now differ only in Conjuguer's pointer to this script.

Three checks, all chosen because they are true-or-false regardless of when the text was
written: relative Markdown links resolve; every source file appears in
`project-structure.md`; every file that doc names still exists. Konjugieren's version also
asserts corpus counts, commit hashes, and a licensing invariant. Those were deliberately
left out — not as a first increment, but because the count check there needs a hand-maintained
CACHE_FILES allowlist to avoid reporting `blog_notes.md` and `roadmap.md` as broken for
faithfully recording what was true in June. Conjuguer has the same hazard in `prompts/`,
whose archived session prompts describe the tree as it stood. A count check here would need
the same allowlist, so it should be added deliberately or not at all.

The first run failed three times, and all three were the checker's fault rather than the
docs'. The README opens with an image carrying a title attribute —
`![Conjuguer](Images/Splash.png "Conjuguer's Launch Screen")` — and a naive `[^)]+` target
swallows the quoted title. `code-review-suggestions-union.md` *describes* Markdown, so the
literal `[text](url)` appears inside backticks; stripping inline code spans before scanning
fixes that precisely. And `corpus/grokked/chanson.md` is Old French verse where a bracketed
gloss abutting a parenthesis is ordinary orthography: line 1811 reads `cur[uçus](ius)`,
which is link syntax by coincidence and unparseable-around in principle. `corpus/` is source
text rather than prose about the app, so it joined the skip list. Worth noting that all three
false positives came from *other* repos' Markdown conventions not being this repo's — the
kind of thing a port inherits silently.

Then negative-tested all three checks rather than trusting a green run, since a checker that
cannot fail is worse than none: dropped an unindexed `.swift` into `Shared/` (coverage
fired), added a phantom filename to the index (phantom check fired), added a dangling link
(link check fired), restored, and confirmed zero problems and no leftover probe file. The
green run at the top of this entry means something only because of that.

Josh asked, mid-task, about `../Conjugar.mig`: it has neither the index nor the cache note,
and its only directory tree is the one inside its screenshot playbook — the same state
Conjuguer was in this morning. He's handling that repo in a separate session. Recording the
audit here so that session doesn't have to redo it: Konjugieren has both, Conjuguer now has
both plus the enforcement script, Conjugar.mig has neither.

## IBV_SCRIPTS becomes the dev/prod switch for ios-build-verify (2026-08-02)

Carried over from a Conjugar session. Conjugar had been invoking `ios-build-verify` through a
hand-made `~/.claude/skills/ios-build-verify` symlink pointing into the *versioned* plugin
cache — pinning a release, needing re-pointing on every update, and by then silently gone,
which broke the build command its CLAUDE.md documented. Conjuguer was never exposed to that:
it already resolved `IBV_SCRIPTS` against the marketplace clone, and `take_screenshots.sh`
already carried the comment explaining why the search is scoped to `plugins/marketplaces`
rather than `~/.claude` broadly. That comment is the reason the Conjugar fix was a five-minute
job instead of a rediscovery, which is a decent argument for writing the rationale down next to
the code rather than only in a doc.

The gap that did apply here: the skill is developed locally at
`~/Desktop/workspace/ios-build-verify` but consumed from GitHub, so both the marketplace clone
and the cache hold published code, and testing an unpublished change meant publishing it first.
Since every call site already resolves a scripts directory instead of hardcoding one,
`IBV_SCRIPTS` *is* the dev/prod switch — export it at the dev repo, unset it to go back. That
needed only documentation (a blockquote under "Build and Test Commands") and one change to
`scripts/take_screenshots.sh`, which called `resolve_ibv_scripts` unconditionally and so
ignored an override.

The tempting way to write that override is `: "${IBV_SCRIPTS:=$(resolve_ibv_scripts)}"`, and it
is wrong under `set -euo pipefail`. The `:` builtin always succeeds, so the resolver's `exit 2`
— which runs in a command substitution and therefore leaves only the subshell — is swallowed,
and the sweep runs on with an *empty* `IBV_SCRIPTS`, invoking `/build_app.sh`. A probe in
Conjugar confirmed it: `SURVIVED with X=[]`, exit 0. The plain assignment it would have replaced
aborts correctly, since a failing substitution in an assignment does trip errexit. The guard is
therefore a boring `if [[ -z "${IBV_SCRIPTS:-}" ]]`, and both branches were exercised against
this repo's own resolver before the edit was trusted.

One machine-state note for future sessions: `ios-build-verify` is now installed at **user**
scope in addition to the per-project scope this repo, Konjugieren, and Calculator3 each had —
that is `claude plugin install`'s default, and it covers every iOS project from one record. The
now-redundant project-scope entries were left in place; consolidating them is a separate call.

Same-session follow-up: the consolidation happened after all. The three project-scope entries
are gone and `ios-build-verify` is installed at user scope only, which `~/.claude/settings.json`
enables globally. Two things worth knowing if this is ever redone. `claude plugin uninstall`
defaults to `--scope user`, so removing a *project* entry requires an explicit `-s project` —
the bare command would have removed the one record worth keeping. And the uninstall edits the
repo: it dropped `"ios-build-verify@ios-build-verify": true` from `enabledPlugins` in this
repo's checked-in `.claude/settings.json`, which is the change committed alongside this note.
The `extraKnownMarketplaces` block in that same file was left alone, correctly — it says where
the marketplace lives, not that the plugin is installed, so a fresh clone still knows where to
fetch the skill from.

## Recovering from a media-services reset, ported from Konjugieren (2026-08-02)

Josh hit a silent-audio bug in Konjugieren: no sound when starting a quiz or answering a question,
with audio feedback on, the phone unmuted, and sound apparently still working in that app's game.
Instrumenting `play` and running the build on the device caught the cause in one line, with the
session category reading `AVAudioSessionCategorySoloAmbient` and `AVAudioPlayer.play()` returning
`false`. `.soloAmbient` is the system default that no code in any of these three apps ever sets.
That pair is the signature of an `AVAudioSession` media-services reset: `mediaserverd` restarts,
the session reverts to defaults, and every existing `AVAudioPlayer` becomes an orphan that refuses
to play. Konjugieren's `docs/blog_notes.md` entry "The quiz went silent, and the audio session was
the reason" has the full trace.

Conjuguer had the same exposure, for the same reason: nothing here observed
`mediaServicesWereResetNotification` or `interruptionNotification`, `AudioSession.configure` set a
category but never activated the session, and `sounds` caches an `AVAudioPlayer` per effect for the
life of the process. One reset would have silenced this app until relaunch too.

The one thing worth recording, because it looks like a defense and is not: `warmUpSounds()` runs at
every game start from `GameState`, so it is tempting to assume the players get refreshed regularly.
They do not. It filters to names *absent* from `sounds`, so orphaned players are skipped rather than
replaced. Nothing short of a relaunch would have recovered.

The fix follows Apple's documented recovery. `AudioSession.configure` now activates the session as
well as setting the category, and is re-invokable, since that is what recovery needs.
`SoundPlayerReal.setup` registers for both notifications: a reset triggers `rebuildAudio` (drop
every player, reconfigure, warm up again, resume the music if it was meant to be playing), and an
interruption ending just reconfigures, which covers the far more common phone-call and Siri cases
where the players survive but the session does not.

The in-band retry needed a different shape here than in Konjugieren. That app checks
`player.play()`'s `Bool` inline; this one dispatches `play()` to `playbackQueue` to keep the
blocking audio-server round trip off the game loop, and was discarding the result. Since that `Bool`
is the *only* in-band signal a reset produces, it is now checked on the queue and a `false` hops
back to the main actor to rebuild. The rebuild is throttled to one per five seconds, because
without that a game frame playing a persistently failing sound would reallocate every player every
frame. `isMusicActive` is tracked explicitly rather than read back from `musicPlayer.isPlaying`,
since an orphaned player's reported state is not trustworthy.

Verifying a real reset is not possible: the simulator delegates audio to the host Mac and has no
`mediaserverd` to kill, and a device will not restart one. Konjugieren's port of this code was
verified by posting the notification synthetically and watching the rebuild run, the category
return to `Playback`, and playback resume. 219 tests in 19 suites pass here.

## Re-shooting screenshots 1 and 3 for the new browse views (2026-08-04)

`2bae3b6` ("Browse views: bottom sort picker, shared row, verb count, no chevrons") changed
VerbBrowseView and ModelBrowseView enough that the `version_4` iPhone screenshots were stale: they
still showed the sort picker above the rows, chevrons on every row, and no verb-count header. Only
the iPhone shots needed replacing, and only slots 1 and 3, so this was a two-view re-shoot rather
than a sweep.

Two things cost most of the session, and neither was the app.

**A booted simulator can render nothing while insisting it is fine — cause never established.**
Stated carefully, because the obvious story is not supported: Simulator.app being absent was the
most visible anomaly, but *launching it did not fix anything*, so "boot it headless and captures go
black" is a correlation this session did not earn. `scripts/take_screenshots.sh` calls
`xcrun simctl boot` and never checks whether Simulator.app is running. It was not. The device
booted headless, `bootstatus -b` returned success, `axe describe-ui` returned a complete home-screen
accessibility tree — and then `simctl launch` hung for 21 minutes and had to be killed. Every
framebuffer capture came back pure black (mean pixel 0) from both `axe screenshot` and `simctl io`
while the AX tree kept insisting the UI was fine. That split is the diagnostic worth remembering:
**a live AX tree proves the device is running, not that it is rendering**, and the driver's
`wait_for_render` polls the AX tree, so it cannot detect this state at all. Launching Simulator.app,
quitting and relaunching it, `simctl shutdown all`, and `launchctl remove
com.apple.CoreSimulator.CoreSimulatorService` all failed to clear it; a host reboot did. There was
also a `screencapture` permission dialog sitting on the host — worth dismissing before blaming the
graphics stack, since a modal there can stall host-side capture attempts indefinitely.

**`status_bar override --time` renders through the device's system locale.** The existing
`version_4` iPhone shots show `7:29`–`7:35`, so the four replacements had to blend in rather than
jump to Apple's `9:41`. Setting `--time "7:30"` produced `07:30` — a leading zero the neighbouring
eight shots do not have. The sim had drifted to `AppleLanguages = ("en-ES","es-ES")` /
`AppleLocale = en_001`, which is 24-hour; `simctl status_bar list` echoes the normalized `07:30`
either way, so the override string is not the tell. Setting `AppleLocale = en_US` + `AppleLanguages
= ("en")` and rebooting the device (which clears the override — re-apply after) got `7:30` with no
leading zero. The playbook already documents the language dance for the *iPad date*; it matters on
iPhone too, for the *clock format*, and that is a distinct reason from the one written down.

Two findings about the app itself, captured rather than fixed:

- ModelBrowseView has no count header. Only VerbBrowseView got one (`verb_browse_count`), which
  matches the commit message but reads as an inconsistency between two otherwise-parallel screens.
- The new iPhone `List` draws a **separator above the first row**, so `être` sits under a stray rule
  where the old layout had the sort picker. Confirmed by cropping old and new captures at the same
  offset: the old shot has no such line. Minor, but it is in the shipped screenshot now.

The `latest/` projection was deliberately left alone — it still holds the 2026-06-26 sweep, so it
was already out of step with the July bundle `version_4` was cut from, and refreshing four of its
files would have mixed three sweeps rather than two. `scripts/verify_store_media.sh
docs/screenshots/version_4` reports 40 images, 0 blocking, 0 advisory.

## A preflight the AX tree could never provide (2026-08-04)

Follow-up to the black-framebuffer incident above. The driver had no way to notice that state, and
that gap is the interesting part: `wait_for_render` polls the accessibility tree, the accessibility
tree was *perfectly healthy* the entire time, and the pixels were black. A sweep in that condition
runs to completion, reports success, and writes 36 black PNGs. The failure is silent by
construction, because the only channel that can observe it is the one the driver never consulted.

So the guard asserts on pixels. `assert_framebuffer_live` grabs a probe frame and requires
`magick`'s `%[mean]` above 1 — a threshold rather than `!= 0`, since a nearly-black frame is just as
dead, while a live dark-mode screen clears it on white status-bar text alone. It retries 10× at 3 s
because a just-booted device legitimately renders black for a moment, then exits 2.
`ensure_simulator_app` launches Simulator.app when absent.

The placement mattered more than the check. Both run from `ensure_booted`, but `ensure_booted` was
only reachable from the per-device loop, which runs *after* `build_app.sh` — so a dead simulator
would still have cost a ten-minute build before anyone found out. `main` now runs a preflight pass
over every target device before building, honoring `--device`. Verified by log ordering:
`preflight: iPhone 17 Pro Max` precedes `building once`.

The abort path could not be verified against the real fault, because the condition never reproduced
after the reboot. It was verified by substitution instead: pointed at a shut-down device it exits 2
with the diagnostic; against a live one it returns in about a second. That is weaker evidence than
catching the real thing, and worth saying plainly rather than letting the tests imply more than they
show.

Ported verbatim to Konjugieren (workaround #18) and Conjugar.mig (#26), whose `ensure_booted` was
byte-identical to this one. The wording in all three refuses to claim headless boot as the cause —
launching Simulator.app did not fix the original failure, and a future session that reads a
confident causal story here will burn an hour re-testing remedies that were already tried.

## Release notes for 2.1, drafted from the post-ship diff (2026-08-05)

Josh confirmed from App Store Connect that 2.0 went live about a week ago, which settled a
question the repo could not answer on its own. `MARKETING_VERSION` was bumped to 2.0 on
2026-06-25, but the submission was not accepted until 2026-07-25 (`8cd8d83`) — a month later,
after the media rejections. Reading "since 2.0" off the version bump therefore credits the
release with a month of work it does not contain, and reading it off the ship date credits it
with none. The submission commit is the honest cut line, and everything before it — the
TelemetryDeck migration, all six code-review phases, the minigame fixes, the widget work — is
in the shipped binary.

That leaves a genuinely small 2.1: five commits touch app code after the submission, and only
three of them are things a user would notice.

The one that justifies a release at all is the audio recovery fix (`473e3f8`). A media-services
reset orphans every cached `AVAudioPlayer`, and this app caches one per effect for the life of
the process, so a single reset silenced it until relaunch. That is a bug worth shipping a
version for; the browse-view rework is the pleasant thing to put next to it.

Two changes were deliberately left out of the notes. The `réaliser` etymology edit (`5b1e553`)
is a four-word rewording of one clause — "Unlike the other verbs here" became "Unlike many
commonly used verbs" — and belongs in a diff, not on a version page. The `Quiz.swift` change
in `c51e223` lowercases the screenshot fixture's exported answers; it exists only so a driver
can type plausible-looking input, and no user reaches it.

The rank badge, the count header, and the moved sort picker all came from `2bae3b6`, but the
count header landed only in `VerbBrowseView` — `ModelBrowseView` has no equivalent. Checked
before writing, because "both lists now show how many results match" is the kind of sentence
that is easy to write and wrong.

Written English-only at Josh's request; he will edit the English, and French relocalization
comes after that rather than before. `MARKETING_VERSION` is still 2.0 — nothing here bumps it.

## French for the 2.1 notes, and a settings toggle that never existed (2026-08-05)

Relocalized the 2.1 notes after Josh approved the English. The translation was routine; the
useful part was what checking the terminology turned up.

The English claimed the app could fall silent "with audio feedback still switched on." Looking
up the French label for that setting found no such key, and `Settings.swift` has no sound
preference at all — Conjuguer has never had an audio toggle. The phrasing had come from the
audio-fix commit message, which describes Konjugieren's repro on Josh's phone ("audio feedback
on and the phone unmuted"), and that app's settings are not this one's. Replaced with "for no
apparent reason," which is both true and a better description of the symptom.

The obvious repair — "even with the device unmuted" — would have been wrong too. `AudioSession`
sets `.playback` with `.mixWithOthers`, so the app plays through the ring/silent switch by
design; inviting users to check the mute switch would send them after the wrong thing.

Tab names in the French notes are the app's own: `Navigation.verbs` is "Verbes" and
`Navigation.models` is "Modèles", read out of the catalog rather than translated freehand, so
the notes name what a French user actually sees. The sort control is "le sélecteur de tri" and
the rank badge "une pastille arrondie" — neither is a UI string, so both are prose choices.

Worth generalizing: a commit message is evidence about the commit, not about the app, and this
one was a port whose narrative belonged to a sibling app. Verifying user-facing claims against
the catalog and the source is cheap; App Store copy that describes a setting a user cannot find
is the kind of error that generates support mail.

## One knob for the build number (2026-08-05)

The 2.1 bump was correct — all four `MARKETING_VERSION` sites, app and widget, Debug and
Release — but checking it surfaced a separate problem in the neighborhood. The build number was
settable from two unrelated mechanisms: the app's `CFBundleVersion` was the literal string `1`
in `Conjuguer/Info.plist`, while the widget had no such key at all and generated its plist from
`CURRENT_PROJECT_VERSION = 1` in its own target settings. They agreed at 1 by coincidence, not
by construction.

That coincidence is load-bearing. An app extension whose `CFBundleVersion` disagrees with its
container fails validation at upload, so the failure mode is a rejected submission — and 2.0
already needed several upload attempts. Bumping to build 2 by editing the Info.plist alone
would have produced exactly that.

Consolidated onto `CURRENT_PROJECT_VERSION` at the **project** level, removed the widget
target's own copy so it inherits, and pointed the app's `CFBundleVersion` at
`$(CURRENT_PROJECT_VERSION)`. Xcode stores project-level settings per configuration, so the
value physically appears twice in the pbxproj (Debug and Release), but it is one row in Xcode's
project-level editor and one `replace` from a script. `MARKETING_VERSION` is untouched and
still lives in four target-level sites; the same consolidation would work for it and was left
alone as a separate change.

Verified by substitution rather than by reading the diff: set the project-level value to 42,
built, and confirmed **both** `Conjuguer.app` and the embedded `ConjuguerWidgetExtension.appex`
reported `CFBundleVersion` 42 with `CFBundleShortVersionString` 2.1 — which proves the widget
really is inheriting and not falling back to a default. Restored to 1 and rebuilt to confirm
the committed state. 219 tests in 19 suites pass.

Worth keeping in mind for the next release: `agvtool` also drives `CURRENT_PROJECT_VERSION`, so
this arrangement stays compatible with it, which an xcconfig holding the version would not have
been.

## README: de-versioned, re-shot, and put on a diet (2026-08-05)

The README had drifted into being a 2.0 press release: a "Version 2.0 Features" heading, and
six screenshots that predated 2.0 with an apologetic parenthetical admitting the quiz, minigame,
tutor, and widgets weren't pictured. Both problems compound with every release — the heading
goes stale on a version bump, and the disclaimer grows.

Retitled the section to plain **Features** and rewrote the bullets to describe the app rather
than a delta from some earlier version. That meant checking each claim against source instead
of carrying the old prose forward, which caught a real error: the 2.0 text said the arcade
minigame is "unlocked from the quiz." It isn't, and there is no unlock gate at all —
`SettingsView` presents `GameView()` from a plain button behind a `fullScreenCover`. Fixed to
"reachable from Settings." Also verified before asserting: the Info tense texts really do quote
both Proust and the *Chanson de Roland* (13 and 4 `Info.*` keys respectively, by a JSON scan of
the catalog); there are two Control Center controls (`QuickQuizControl`, `RandomVerbControl`);
and the VoiceOver claim is stronger than "it's localized" — `accessibilityLabel`s route through
`L`, and `.frenchPronunciation()` / `.englishPronunciation()` switch the speech language so
French forms aren't read aloud as English. Added a real *Building from Source* section (iOS 26,
Swift 6, the `Secrets.xcconfig` copy, the `core.hooksPath` one-liner) and a pointer into `docs/`.

Screenshots: deleted the six 750×1334 relics and rebuilt from
`docs/screenshots/version_4/iPhone_English` (slots 1–9) plus a hand-shot minigame capture. Used
the newer minigame shot from `~/Downloads` rather than the bundle's `10.png` — same scene, but
score 30 with ghosts, a robot, and power-ups on screen instead of an empty opening field.

Two things worth remembering about the image work:

**Layout beats resolution.** First pass kept the old two-column table. Rendered through GitHub's
own markdown API and viewed in Chrome, each row was over 1000px tall — ten screenshots meant
~5000px of scrolling. Switched to two five-column tables with `<img width="190">`; the whole
gallery now fits in roughly two screens. Markdown image syntax can't carry a width, so those
cells are HTML `<img>` tags, which GitHub renders fine inside a table.

**Dithering is not a free win, and it isn't uniform.** Resized to 800px wide and quantized to a
256-colour palette, which took the set from ~3.6MB to ~1.1MB. Dropping to 128 colours saved
another 15% but put visible speckle on the light-theme card backgrounds — rejected on sight.
Then tried `+dither` (dithering off) at 256 colours, expecting a uniform improvement, and got a
*split* result: the two light-theme conjugation tables halved (`verb.png` 182KB→90KB,
`model.png` 182KB→95KB) and looked cleaner, while the dark screens with gradient icon art got
*worse* (`tense.png` 125KB→157KB, `settings.png` 163KB→170KB). Flat UI colour quantizes exactly,
so dithering there only adds noise the PNG filter has to encode; gradients genuinely need it.
Took the smaller variant per image. Final: 45–163KB each, 964KB for all eleven including
`Splash.png`.

Verification was GitHub's `/markdown` API → a static HTML file → Chrome. Note the browser tool
refuses `file://` URLs, so the preview has to be served: a scratch directory with symlinks to
`Images/` and `apple.png`, `python3 -m http.server`, and the relative paths resolve exactly as
they will on github.com.

Post-review addendum. Josh rewrote the SwiftUI line to "The app is now entirely SwiftUI," which
is very nearly true and worth being precise about: `Views/GameCenterAuthView.swift` is still a
`UIViewControllerRepresentable`, and it is the only UIKit bridge left in `Conjuguer/`, `Shared/`,
and `ConjuguerWidget/`. Softened to "SwiftUI throughout, apart from a small UIKit shim that hosts
Game Center's authentication UI."

That raised a follow-up: is the shim still required, or is it debt? The shim is a zero-sized
representable mounted in `QuizView` for one reason — `GKLocalPlayer.authenticateHandler` vends a
`UIViewController` that the caller must present, so something has to own a presenter.

I first guessed that `GKAccessPoint` could take over, on the theory that activating it
authenticates the local player as a side effect, which would let `GameCenterAuthView`,
`GameCenterAuthCoordinator`, and the `onViewController:` parameter all go. **That guess was
wrong**, and it is recorded here so no future session rediscovers it as fact. Checked against the
iOS 26.2 SDK headers, which are authoritative for what this project compiles against:

- `GKLocalPlayer.h:255` — on iOS, `authenticateHandler` is still
  `void(^)(UIViewController *, NSError *)`, `API_AVAILABLE(ios(6.0))`, **not deprecated**.
- `GKLocalPlayer.h:48` — the watchOS variant of the same property is `void(^)(NSError *)`, with
  no view controller. The platforms are modelled differently on purpose, which is good evidence
  that the VC is intrinsic to the iOS presentation model rather than vestigial.
- `GKAccessPoint.h` — **no mention of authentication anywhere**. Apple's docs for `isActive` say
  only that the access point "appears after you initialize the local player." It displays; it
  does not authenticate.
- `GameKit.swiftmodule/arm64e-apple-ios.swiftinterface` — imports Combine, Foundation, and os.
  No SwiftUI, no `View` conformances, no async `authenticate` symbol. There is no SwiftUI-native
  GameKit surface as of this SDK.

There *is* a callback that could replace the `completion:` closure driving the analytics signals:
`GKPlayerAuthenticationDidChangeNotificationName` (`GKLocalPlayer.h:99`, iOS 4.1+, "posted
whenever authentication status changes"). But it only observes status — it presents nothing — so
the shim survives either way, which makes the swap churn without payoff.

Conclusion: `GameCenterAuthView.swift` is a genuine platform constraint, not technical debt. No
code changed. The lesson worth keeping is procedural: SDK headers settled in one grep what the
rendered docs could not (Apple's doc pages are JS-rendered, so `WebFetch` returns only the page
title — use `xcrun --sdk iphoneos --show-sdk-path` and read the headers instead).

## Reconciling two audit docs that had gone stale in opposite directions (2026-08-08)

Josh went looking for the SwiftUI audit material to cite in a job-application essay (a Waymo
prompt: "describe a time you used SwiftUI for a real-world deployment"). Finding it surfaced a
documentation problem worth recording, because the failure mode is one this repo is structurally
prone to.

There are **two** audits, four days apart in June 2026, and they are easy to conflate: the
SwiftUI-modernization audit (~30 numbered issues, Phases 0–8, landed in `fdee834`) and the
UI/design audit (30 ranked recommendations, Batches A–F, landed in `c67738a`). Their surviving
docs are `future-swiftui-fixes.md` and `conjuguer-ui-issues.md` respectively.

Both had drifted from the code, in opposite directions.

`conjuguer-ui-issues.md` **understated** what had shipped. The file carries an explicit
instruction to prepend `✅ DONE —` to each item as it's resolved — and nobody ever did, across
all six batches. So a document that was actually 29/30 complete read as entirely open. That's the
worse of the two failures: a stale to-do list doesn't merely fail to inform, it actively
misdirects, and it would have cost a future session a full re-derivation to discover the work was
already done. Reconciled by reading the current source view-by-view rather than trusting session
notes, and each item now carries a `**Shipped:**` line naming the symbol that resolves it, so the
claim is checkable rather than assertable. Several items shipped *better* than specced — the
sensory-feedback item, for instance, was specced as two triggers and shipped as one closure keyed
on the results count, which fires exactly once per submission.

`future-swiftui-fixes.md` **overstated** what remained. Of its four deferred parts, two had been
made moot by later work (the `UITextView`/`NSAttributedString` pipeline they concerned was deleted
outright in the code-review batches) and one was done. Only the nav-bar aesthetic decision is
genuinely open — and it turns out to be the *same* decision as the UI list's item #26, tracked
independently in two places without either knowing about the other. They're now cross-linked.

**The trap that nearly produced a wrong answer.** The deferred deep-link buffer (Part 2d) specced
a `@State private var pendingURL` in `ConjuguerApp`. Grepping `pendingURL` returns nothing, and
the first reconciliation pass duly marked it open. It had in fact shipped a month later in
`1f359d4`, as `World.pendingDeeplink` drained by `drainPendingDeeplink()` — put on `World` rather
than the app struct precisely because the widget `.widgetURL` path needed it too, which was the
bug that forced the fix. The lesson: **a spec's proposed identifier is not evidence of anything.**
Grepping the name a document *proposed* tests whether the document was followed literally, not
whether the problem was solved. Verify against behavior — or at minimum grep the concept, not the
identifier — before writing "still open" next to something.

That same class of drift is why the reconciliation added a *Stale anchors* table to
`quiz-best-score-followup.md` instead of just closing it: that doc's spec references
`GameCenterable.swift`, `TestGameCenter.swift`, `notStartedView()`, and `Localizable.strings`, all
of which have since been renamed (`GameCenter.swift`, `GameCenterStub.swift`,
`notStartedBriefing`, `Localizable.xcstrings`). The feature it specs also shipped by another route
entirely — the briefing's best score reads `Settings.bestScore`, persisted locally by `Quiz.swift`,
so none of the proposed GameKit work was needed. The doc is kept anyway, since a leaderboard-backed
score remains a real alternative if a cross-device best score is ever wanted.

No code changed. The essay prompt at `~/Desktop/workspace/Conjugar/prompts/essay.md` now carries a
background section drawn from this reconciliation, including the caveat that both audits were
AI-assisted and that the essay should characterize that deliberately rather than by omission.

## Frequency data for all 6,320 verbs: the research (2026-08-28)

The verb list has carried Sketch Engine ranks for 981 verbs since 2021, and Konjugieren's
DWDS success (permission granted 2026-08-26, ranks for all 3,572 verbs) made the gap in
Conjuguer look like a solvable problem rather than a fact of life. Josh's prompt
(`prompts/freq_prompt.md`) asked for a research pass: start with Lexical Computing and what a
paid plan costs, then search widely, using the Chrome MCP where it helped. The result is
[`verb-frequency-sources.md`](verb_frequency_sources.md).

**The first finding reframed the question.** The 1,000-item cap on word lists from Sketch
Engine's preloaded corpora is *identical* for trial and paid accounts — the account-limitations
page lists the same "1,000 items from one list" in both columns. So the €152.04/year freelancer
plan (found by driving the JS price calculator in Chrome and then reading its backing API at
`pay.sketchengine.eu/api.cgi?c=pricelist`, which also gave the academic rates) buys nothing
toward the goal. A longer list is a bespoke, quoted data product with no published price; the
sample research licence for academics has its fee redacted and forbids commercial use anyway.
The doc drafts the quote request, and asks in the same email whether one-lemma-per-request API
querying under a subscription — Konjugieren's DWDS pattern — would be acceptable instead.

**The second finding made paying optional.** GLÀFF, a CC BY-SA 3.0 lexicon built from
Wiktionnaire at Toulouse, carries lemma counts from FrWaC (1.25 billion words), Le Monde, and
Frantext. Downloaded from the CNRS mirror on Hugging Face (the Toulouse server refused
connections) and matched against `verbs.xml`: 6,265 of 6,316 distinct infinitives, and its
FrWaC ordering agrees with the existing ranks at Spearman 0.924. Lexique 4 — a 2026 release
that turned up mid-research, 316 million words of subtitles — covers 5,614 and correlates at
only 0.567, because subtitles rank *vouloir*, *parler*, *aimer*, and *tuer* where the web
ranks *permettre*, *consulter*, and *utiliser*. That register question is now the real decision,
and the doc lays it out rather than settling it.

**Things that failed, so nobody retries them.** `get_page_text` returned nothing on Sketch
Engine's pricing pages (the accessibility tree via `read_page` worked); screenshots came back
"omitted due to error" all session, so every price was read from the DOM or the API. Leipzig's
download site sat behind a proof-of-work bot check and answered "This language is not known
to us" for French at the URL tried. `corpus.leeds.ac.uk` timed out. COW's FRCOW16 is gone —
Roland Schäfer's May 2025 post says he and Felix Bildhauer paid for the server themselves
until 2024. And the tempting shortcut of summing a subtitle *form* list through GLÀFF's
form→lemma map produced *taire* as the third most common French verb, because *tu* is its past
participle; form lists need a tagger, full stop.

**Side effect.** The coverage runs caught seven `verbs.xml` entries that no dictionary knows:
five infinitives with a dropped *v* (`préenir`, `récidier`, `réolvériser`, `transaser`,
`désenaser`) and two missing accents (`eduquer`, `egorger`), plus common verbs the list lacks
outright (*alléger*, *éduquer*, *encaisser*, *perpétuer*, *égorger*). Those are logged in the
doc for a separate fix. No code changed; nothing was sent or purchased.

## Two plans out of the frequency research (2026-08-28)

Josh asked for two prompt files to act on the research. Neither has been run.

[`prompts/fix-and-add-verbs.md`](../plans/fix_and_add_verbs.md) handles the side finding:
the seven `verbs.xml` entries no lexicon knows. Reading them with their glosses settled what
each one is — `préenir` carries prévenir's exact gloss and model (`6-7`) and prévenir exists
forty lines later, so it is a duplicate to delete, while the other six are renames whose
existing `mo` values already fit the corrected spellings. The "five missing verbs" turned out
to be three net-new entries (*alléger*, *encaisser*, *perpétuer*) plus the two accent fixes
(*éduquer*, *égorger*); Josh then pulled the research doc's other ten into scope, so the plan
adds thirteen entries (6,320 → 6,332), one of them *dépourvoir*, which is defective and so
drags in `defectGroups.xml` — group 13, *faillir*'s, is the candidate, with a new group as the
fallback if the dictionaries say "unused" rather than "rare". It also inherits two
ground truths worth recording: the corpus originals are still on disk, so examples can be
mined rather than authored, and a grep of the Oxford Roland found no *alegier* or *esgorgier*,
so the Chanson-example step Josh asked for will most likely end in an honest "none" — the plan
requires the check anyway, because the reflex table is audited, not guessed. A trap it
defuses: `VerbView.sourceClaude` hard-codes "Claude (Opus 4.8)", so any example authored by
this session must not inherit that label.

[`prompts/glaff-frequency-ranking.md`](../plans/glaff_frequency_ranking.md) is the
implementation of the research's recommendation, with the decisions pinned so a future
session does not reopen them: FrWaC primary, LM10 → Frantext → Lexique 4 tie-breaks, counts
stored as `hi`/`hn`/`hl`/`hs` with absent ≠ zero, ranks derived in `VerbParser.ranked` the
way Konjugieren does it, duplicate `ex=` entries sharing a rank. Two consumers needed thought
beyond the parser: the widget's verb-of-the-day pool is "ranked verbs" today, which after the
change would mean all 6,328 distinct infinitives including *abcéder* with no example, so the plan switches it to
"verbs with a literature example"; and `Info.valuePropositionText` still promises rankings
"for the top 981 French verbs, from être to ancrer". Credits keep Lexical Computing as five
years of history, add GLÀFF and Lexique 4, and carry the line Josh asked for mid-turn: that
he studied at the Université de Toulouse, where GLÀFF was built. Two later instructions shaped
both files: neither plan commits (Josh does), and the second plan assumes the first has run
and says nothing about it — no ordering checks, no "if the other plan has landed" branches.

## Estimates for the verbs no corpus lists (2026-08-28)

Before signing off Josh asked what happens to ranks for verbs outside the corpus — he prefers
that frequency never be blank, and Konjugieren's estimated counts had served fine. Checking
the answer exposed a flaw in the second plan as written: its tie-breaker tuple put "absent
from GLÀFF" below "one FrWaC hit," and GLÀFF omits hyphenated compounds by design, so
*sous-estimer* — 11.5 per million in subtitles — would have ranked under *bêcheveter*. The fix
is Konjugieren's `hp`: an estimated count, flagged, clamped below the measured count at rank
1,000, and reported as a population. A log-log fit of FrWaC on Lexique 4 over the 5,572 verbs
both list (`7.57 + 0.76·log`, R² 0.69, ±2.6× typical) places the 24 hyphenated verbs Lexique 4
has in plausible company (*sous-estimer* ≈ #1,050, *tire-bouchonner* ≈ #5,100); base-verb
scaling covers the ten compounds in no source; a hand-maintained editorial file covers nine
rarities. The research doc gained a *Verbs no corpus lists* section and
`glaff-frequency-ranking.md` a rewritten decision 5 and pipeline steps to match.

## Seven bad infinitives, thirteen new verbs, and a defective verb that needed a new group (2026-08-28)

The frequency research turned up two side findings in `verbs.xml`: seven infinitives no
dictionary knows, and a shortlist of common verbs the file simply lacks. This session fixed
both, then gave the additions the same treatment their neighbours in the top 1,500 already
have — an etymology in both languages and an example sentence with honest provenance.

`préenir` was a duplicate: *prévenir* already sat 40 lines below with the same model and a
real frequency rank, so the line was deleted rather than repaired. The other six were
renamed after confirming each target on fr.wiktionary — including the two I least expected
to survive, *révolvériser* (« cribler de balles à l'aide d'un révolver », and the 1990
spelling of an older *revolvériser*) and *désenvaser*, which not only exists but has a
derivative, *redésenvaser*. Five of the seven had lost a *v* in what looks like one bad
transcription pass (`préenir`, `récidier`, `réolvériser`, `transaser`, `désenaser`); the
other two had lost an accent (`eduquer`, `egorger`). Three of the renames changed their
alphabetical home (`désenvaser`, `révolvériser`, `transvaser`), so the edit script re-inserted
every moved and new line at its French-collation position rather than editing in place. The
collation sweep afterwards reports exactly one out-of-order pair, `visionner > visibiliser`,
which predates this work and involves none of these lines.

`xmllint --valid` did not pass before this session and had nothing to do with the verb list:
the DOCTYPE declared `in tn mo ay fr dg` but the file also uses `re` (208 times), `ah` (60)
and `ex` (8). Three `#IMPLIED` declarations later it validates.

### dépourvoir and defect group 27

The plan proposed reusing defect group 13 (*faillir*'s "Impératif is not used. Rare outside
passé simple and participe passé"), on the strength of dictionaries that list *dépourvoir* in
the infinitive, passé simple, participe passé and compound tenses. The sources say something
narrower. The TLFi marks it *Vx.* and restricts it to "[Seulement à l'inf. et aux temps
composés]", adding the deflating note that its own examples "ne correspondent à aucun usage
attesté"; fr.Wiktionary says "il n'est guère usité qu'à l'infinitif et surtout au participe
passé". Neither mentions the passé simple, so group 13's description would have been wrong
about this verb in the one place it is most specific.

Encoding the right thing meant reading how the `uo`/`du` shorthand actually decodes.
`Tense.tensesForShorthand` knows only the *simple* tense families (`r x i f c b q h`, plus
`pp rr sf`) and bare person-numbers; there is no code for a compound family. So a `uo` group —
which starts from "everything is defective" and un-marks only what it lists — cannot express
"the compound tenses are used", and `uo="pp"` (groups 6 and 15) in fact marks every compound
tense defective. The plan anticipated this question and left the answer to be checked; the
answer is that `uo` can't do it. `du` can: group 27 is
`du="rA,iA,xA,fA,cA,bA,qA,hA,rr"` — strike every simple tense and the participe présent, and
what remains is the infinitif, the participe passé, and the eight compound families. That is
the TLFi's sentence, exactly. `hA` also strikes the impératif passé, via the
`mirrorImpératifToPassé` pass in `DefectGroup.applyDefect`, which is right: there is no
imperative at all. In the simulator *dépourvoir* now reads "Defective. Only participe passé
and compound tenses are used", with *dépourvu* live and *dépourvoyant*, *je dépourvois* and
the rest struck through.

The conjugation engine is untouched by defectivity, so `AddedVerbsTests` still pins
`il dépourvut` — *pourvoir*'s passé simple, not *voir*'s `dépourvit`. That was the one
conjugation worth a test: `mo="4-1C"` is doing real work.

### What the model says about alléger's future

The plan asked which spelling the app produces for *alléger*'s futur — `allégerai` or
`allègerai`. Model 1-6C (*protéger*) applies its é→è alteration only to `r1s,r2s,r3s,r3p,b1s,
b2s,b3s,b3p`, so the futur keeps the acute: **allégerai**, matching `protégerai` in the
generated model tests. Pleasingly, the subagent's etymology reaches the same fork from the
other side, noting that the traditional `allégera` competes with the 1990 rectifications'
`allègera` and that both are current — and the Flaubert example mined for the verb happens to
contain the finite form `allégera` itself.

### Examples: what the corpus had, and what it didn't

Thirteen of the fifteen were mined from the open tiers. The two best finds were literary and
both La Fontaine: *égorger* from *Le Cygne et le Cuisinier* ("Il alloit l'égorger, puis le
mettre en potage"), and — for *dépourvoir* — the opening of *La Cigale et la Fourmi*. That
second choice deserves a note, because the plan explicitly warned off "*dépourvu*-as-adjective".
There is no finite verbal use of *dépourvoir* anywhere in the corpus, and there could not be:
the verb is defective precisely down to its participle. "Se trouva fort dépourvue" is that
participle in predicative use — the verb's only living form — so it is the honest example, and
the alternative was inventing a sentence in a tense the dictionaries say nobody writes.

*alléger* came from Flaubert's comices-agricoles oration; *perpétuer* from a single clean
Wikipedia sentence ("Les guerres impériales ont perpétué la Révolution"); *impacter* from
France Stratégie, where the verb the Académie objects to appears without apology ("d'autres
facteurs que la technologie impactent le travail"). *acter* was the sneakiest to mine: a stem
regex on `act[eé]` returns 247 hits that are almost entirely the noun *acte* and Molière's act
headings, and the one genuine verbal use turned up as a side effect of the *éduquer* search —
"la planification écologique, dont la nécessité a été actée par le président de la République".

Two verbs had nothing. *bloguer* does not appear in any tier in any form; the corpus has
`blog`, `blogs`, `Blogger` and `blogosphère`, and no verb. *redimensionner* appears only as the
noun `redimensionnement`, four times. Both are therefore Claude-authored, which had a
consequence the plan flagged: `VerbView.sourceClaude` hard-coded "Claude (Opus 4.8)", and this
session is not Opus 4.8. `ExampleSource.claude` now carries the raw source string as an
associated value and `L.VerbView.sourceClaude(_:)` takes it as a parameter (`— example written
by %@` / `— exemple rédigé par %@`), so the 82 existing entries still render "Claude (Opus
4.8)" — verified on *plaire* in the simulator — and the two new ones render "Claude (Opus 5)".
Naming the wrong model would have been a small lie told 84 times.

### No Chanson examples, and that is the answer, not a gap

The reflex policy attaches a *Chanson de Roland* line only when it contains the modern verb's
own ancestor. Greps of `chanson-roland-oxford.txt` and the bracket glosses in `chanson.md`
found no `aleg-`, `esgorg-`, `desporv-`/`despurv-`, or even `porv-`/`purv-`: *alegier*,
*esgorgier* and *desporveir* are all absent from the Oxford text. The poem does carry `vestir`
fifteen times (knights donning mail), which is the ancestor of *vêtir*, **not** of
*réinvestir* — a learned borrowing of *investīre*, prefixed. Attaching it would have been
exactly the synonym-shaped mistake the policy exists to prevent. The other twelve verbs are
later borrowings or modern formations and could not appear in an eleventh-century poem;
spot-greps for `cadr`, `dessin`, `dimension`, `carte`, `blog`, `impact` and `educ`/`eduq`
returned zero.

### Recounted, not nudged

`verbs.xml` goes from 6,320 entries to **6,332** (−1 `préenir`, +13 new), over **6,328**
distinct infinitifs — the gap is the handful of verbs carrying two conjugation patterns
(*sortir*, *saillir*, …). The regular/irregular split was recomputed from
`VerbModel.irregularity` in a throwaway test rather than nudged: **5,235 regular / 1,093
irregular**, replacing a 5,217/1,097 pair that was already stale against a "6,314" total
nobody had updated. Defective verbs: **72** distinct infinitifs carry a `dg`, replacing
"sixty-six" / "soixante-six" in both languages. `Info.irregularitiesText`,
`Info.valuePropositionText`, `Info.creditsText`, both `Onboarding.browse*` strings, README,
CLAUDE.md and `docs/project-structure.md` all now agree.

Two documentation corrections fell out of the verification pass. `literature_examples.json`
and its `corpus/json/` twin were *not* byte-identical as the corpus doc claims — the bundled
copy had a trailing newline the other lacked; both are now written the way
`merge_classical.py` writes them (`json.dump(..., indent=1)`, no trailing newline) and `cmp`
is clean. And CLAUDE.md's note that the unannotated verb-search field sits at ≈ `201,191` on
iPhone 17 is wrong for the current layout: `describe_ui` puts the lone `AXTextField` at
`{{16, 70}, {315, 44}}`, centre ≈ `173,92`. The stale number cost two wasted taps before I
measured; the note now says to measure.

All 233 tests pass, including the 14 new ones in `AddedVerbsTests` — which, besides the
conjugations, assert that the seven old misspellings no longer conjugate at all.

## A frequency rank for every verb: GLÀFF replaces a capped 2021 export (2026-08-28)

Since 2021 Conjuguer has ranked verbs by frequency of use, and since 2021 it has ranked
exactly 981 of them. That was never a judgment about which verbs deserve a rank; it was
Sketch Engine's word-list export cap. The research that went looking for a replacement is
[`docs/verb-frequency-sources.md`](verb_frequency_sources.md) — the short version is that a
paid Sketch Engine subscription does not lift the cap (it is the same 1,000 items for trial
and paid accounts alike), a longer list is an individually quoted data purchase, and the best
free alternative is **GLÀFF 1.2.2**, a CC BY-SA 3.0 lexicon built from Wiktionnaire at
CLLE-ERSS in Toulouse that ships lemma counts from three corpora. This entry is the build.

**The shape of the change is Konjugieren's, not 2021's.** `verbs.xml` no longer stores a
rank. It stores counts — `hi` (FrWaC web hits, the primary key), `hn` (Le Monde), `hl`
(Frantext), `hs` (Lexique 4 subtitles ×1000) — and `VerbParser.ranked(_:)` derives the
1..6,328 rank once per parse. A rank is a property of the corpus, not of the verb: storing
ranks means adding one verb renumbers every verb below it, which is how a one-line change
becomes a 6,000-line diff. `Verb.maxFrequency = 981` became `Verb.rankCount`, which
`VerbData.publish` sets from the parse, so the denominator `VerbView` shows can't go stale
either.

**The numbers.** GLÀFF covers 6,284 of the 6,328 distinct infinitives. Spearman against the
2021 ranks over the 980 verbs both cover is **0.9236**, which is the whole reason web
register won over subtitle register: the top of the list barely moves. FrWaC's top ten is
*être, avoir, faire, pouvoir, devoir, aller, voir, dire, mettre, permettre* — the 2021 list
minus *consulter*. 116 verbs are measured at zero and take the last ranks alphabetically;
that is honest, since a corpus that could have seen them did not.

The biggest movers are almost all corrections rather than noise. *faillir* #22 → #900 and
*étayer* #128 → #1519 fall because Le Monde's lemmatizer had been collapsing *fallait* and
*étais* onto them; FrWaC is the sane one there. *poster* #461 → #54 is the web talking. The
three suspects the research flagged (*ligner* at 21,696 hits, *ouvrer*, *téter*) are FrWaC
tagger noise inflating rare verbs, and I left them measured as the plan said to — an oddly
high rank for a rare verb is a smaller lie than a hand-edited count.

**One count I did not leave alone.** *convaincre* carries 2 FrWaC hits against 503 in
Frantext, and *every* form including the bare infinitive shows zero occurrences — impossible
in 1.25 billion words of web text, so it is a failed join rather than a measurement. Shipping
it would have put *convaincre* at #6,074 of 6,328. Rather than hand-edit the number I added a
stated rule: a FrWaC count below 2% of the larger of the other two corpora, where that larger
one is itself at least 200, is treated as *unmeasured* and routed through the estimate tiers
like any verb GLÀFF lacks. The thresholds sit deliberately far from any honest register
difference, and on the build day they caught exactly one verb — *faillir* and *étayer*,
inflated elsewhere rather than depressed in FrWaC, stayed measured. *convaincre* now ranks
#1,001, clamped, flagged `hp="y"`. Still low for a verb that was #396, but the clamp exists
so no estimate can ever enter the top of the list, and I would rather it bind here than
special-case it.

**Nothing is blank.** GLÀFF omits hyphenated compounds by design, so absence from it is not
evidence of rarity — ranked by absence, *sous-estimer* (11.5 per million in subtitles) would
fall below *bêcheveter*. The 45 unmeasured infinitives get an estimated FrWaC-equivalent in
three tiers: 25 **calibrated** from Lexique 4 through a log-log fit
(`log(frwac) = 7.58 + 0.76·log(lex4)`, R² 0.69, typical error ±2.6×), 10 **scaled** from a
base verb by a measured prefix ratio, and 9 **editorial**, hand-assigned in
`frequency/editorial-counts.json` with a written reason each. The calibrated ones land in
plausible company: *sous-estimer* ≈ #1,050, *sous-entendre* ≈ #1,690, *pique-niquer* ≈
#2,190, *tire-bouchonner* ≈ #5,160. Every estimate is clamped to the measured count at rank
1,000 (13,773 hits) and flagged `hp="y"`, so the provisional population stays countable — 45
of 6,328.

Writing the editorial tier turned up two probable misspellings in `verbs.xml`: GLÀFF measures
`haubaner` and `ahaner`, one *n* each, where Conjuguer has `haubanner` and `ahanner`. The
counts are right either way and I used them, with the reason recorded; the spellings are a
note for the next verb-list audit, not this project's job.

**Two bugs the build found.** First, `VerbParser` keys its dictionary by
`infinitif + " " + extraLetters` (a space) while `Verb.infinitifWithPossibleExtraLetters`
formats the same thing with parentheses. My first `ranked(_:)` rebuilt the dictionary from
the latter and silently dropped `haïr France`, `ouïr`, `saillir`, and the Canadian `sortir` —
142 test failures, all conjugation, none of them obviously about ranking. Grouping by
dictionary *key* instead of by value fixed it, and the shared-rank test now pins the
behavior. Second, Python's French collation and Swift's disagreed on exactly one of 86 tie
groups: ICU expands `œ` to `oe`, so `œilletonner` sorts after *obvenir*, while stripping
combining marks leaves the ligature intact and sorts it after every *z*. I verified this the
direct way — dumped the tie groups, sorted them in a throwaway Swift script with
`compare(_:locale: Util.french)`, and diffed — and both `french_key()` functions now expand
the ligatures. 86 groups, 0 mismatches. `docs/frequencies.txt` and the app agree verb for
verb, which is the point: "verb 400" has to mean the same thing to a future subagent as it
does to the app.

**The widget pool moved on purpose.** `WidgetSnapshotWriter.eligibleVerbs()` filtered on
"has a rank", which was a proxy for "is one of the 981 that also have examples and
etymologies". With every verb ranked, that filter would have put *abcéder* on someone's Lock
Screen with nothing to show. The pool is now "has a literature example" — 1,144 entries
instead of 982 — so the verb of the day for a given date changes once, and then is stable.

**Credits.** Adam Kilgarriff's paragraph stays, in the past tense: Sketch Engine supplied the
rankings of the 981 most common verbs from 2021 to 2026, which is a true credit for five
years of a feature. Lexique 4 (New, Pallier, Schalchli, Bourgin & Gimenes) joins between
Nègre and Och; GLÀFF (Sajous, Hathout & Calderone) after Okada & Oguriso, with the note Josh
asked for — he studied at the Université de Toulouse, where GLÀFF was built. Both languages,
both rendering correctly in `RichTextView`. `Info.valuePropositionText` no longer says 981;
it says all 6,328, *from être to humoter*, which is the honest new pair.

The pipeline lives in `frequency/` at the repo root, outside both synchronized target folders
so nothing ships: three scripts, the tracked `verb-counts.json` and `editorial-counts.json`,
GLÀFF's own README (its licence asks that it travel with redistributed derived data), and
SHA-256s for the two 200 MB sources that are gitignored. `frequency/README.md` has the
re-download recipe. All 240 tests pass, `check_docs.py` is clean — after teaching it that
`verb-counts.json` is not a file called `counts.json`.

## The editorial tier was hiding two misspellings (2026-08-28)

The GLÀFF build left nine verbs in the editorial tier — the hand-assigned counts for verbs no
corpus lists. Writing a justification for each one is what caught the problem: two of the nine
reasons I wrote said, in effect, *this is the same verb as one GLÀFF measures, spelled
differently*. `verbs.xml` carried `ahaner` **and** `ahanner`, `haubaner` **and** `haubanner`
— identical translations, identical models (`1-1`), differing by one doubled *n*. TLFi,
Larousse and Wiktionnaire all give the one-*n* spellings; FrWaC has 95 hits for `ahaner` and
102 for `haubaner`, and has never seen either doubled form.

So these were not misspellings to correct in place — the correct spelling was already sitting
on the adjacent line. They were duplicate entries, and the fix was deletion. Both pre-date all
of this work; `git show fccc793` has them, and so does everything before it. Nine verbs of
editorial judgment became seven, and the unmeasured population went from 45 to 43 without a
single count changing. That is the shape a data-quality fix should have: the gap closed
because the gap was an error, not because I filled it in.

Worth stating for whoever runs the pipeline next. An estimate is where a data problem surfaces
whether you want it to or not. A verb that every corpus misses is sometimes genuinely rare and
sometimes just wrong, and the tier that forces you to write down *why* you chose a number is
the one that tells you which. The seven that survive — *anathémiser*, *bienvenir*,
*blistériser*, *coupasser*, *humoter*, *lock-outer*, *prompter* — each have a reason that
holds up: dictionary ghosts, an archaism, a packaging neologism, two anglicisms.

**The ripple.** Verb counts live in more places than feels reasonable, and the previous
session's "recount everything" pass mapped them, so this was mechanical rather than a hunt:
6,332 entries → **6,330**, 6,328 distinct infinitives → **6,326**, and the regular split
5,235 → **5,233** (both deletions were model `1-1`; the irregular 1,093 is untouched). That
covers `Info.irregularitiesText`, `Info.valuePropositionText`, both `Onboarding.browse*`
strings in both languages, README, CLAUDE.md, `docs/project-structure.md`, and
`frequency/README.md`. The value proposition still ends *from être to humoter* — the tail of
the list did not move, only its length.

`AddedVerbsTests.testMisspellingsNoLongerConjugate` grew from seven misspellings to nine, and
a new test asserts the survivors still conjugate, so a future data pass can't quietly
reintroduce either duplicate. 241 tests pass.

**Release notes.** `docs/release-notes-2.2.txt` covers the whole frequency change in both
languages: every verb ranked rather than the first 981, sorting by frequency now ordering the
entire list, the ranking computed before shipping so nothing is fetched over the network, and
the two duplicates removed — which is the honest explanation for why the app now advertises
6,330 verbs instead of 6,332, a number a returning user might otherwise read as verbs having
gone missing.

## A question about rengrener turns up five mis-modeled verbs (2026-08-28)

Josh asked whether `rengrener` and `rengréner`, both in `verbs.xml` with the same
translation, were a mistake. They are not. TLFi carries a single entry headed
*RENGRÉNER, verbe trans.* covering both spellings, noting that the Académie printed `-gré-`
from 1762 to 1878 and `-gre-` from 1935; Wiktionnaire, via GLÀFF, gives the two lemmas
identical conjugated forms and identical IPA, down to both infinitives being /ʁɑ̃.gʁe.ne/.
One verb, two spellings.

They earn separate entries here because the spellings conjugate differently: `rengrener`
sits on `1-4` (*peser*) and gives *je rengrène, je rengrènerai*; `rengréner` sits on `1-5`
(*céder*) and gives *je rengrène, je rengrénerai*. Same present, different futur. For an app
whose subject is conjugation that is information, not redundancy — and it is systematic, not
a one-off: six pairs share the shape (`assener/asséner`, `gangrener/gangréner`,
`liserer/lisérer`, `receler/recéler`, `receper/recéper`, `rengrener/rengréner`), which is the
standard French list of double-spelling verbs of this type. That also gives a clean test for
telling a deliberate pair from an accident, and it is what separates these from the
`ahanner`/`haubanner` duplicates deleted earlier today: those shared the *same* model, so the
second entry produced byte-identical conjugations and carried nothing.

**What the scan found on the way.** Listing every pair of infinitives differing only by
accents turned up `refréner` (`1-1`) beside `réfréner` (`1-5`). `1-1` is plain *parler* with
no stem alteration, so the app was producing *je refréne*. That is not possible French: an é
in the stressed final syllable has to open to è. Both spellings are one verb in TLFi
(*REFRÉNER, RÉFRÉNER*), both with é→è, so there was no reason for the two to differ.

**The test found four more, and nearly didn't.** Rather than pin one verb I wrote
`StemAlterationAuditTests`, which runs the conjugator over every -er verb whose stem ends in
é plus a consonant and fails if the présent still carries a lowercase é with no È anywhere.
The first version passed — and it passed because I had written a clever guard clause that,
read carefully, skipped precisely the broken verbs. What caught it was not re-reading the
code but asking a different question: *how many verbs does this audit actually examine, and
what models are they on?* 176 verbs, of which four were still on `1-1`. Rewritten without the
clever line, the audit flagged exactly those four: **`considérer` → *je considére*,
`interpréter` → *j'interpréte*, `décolérer`, `désaciérer`.** Two of them are common verbs, and
they have been wrong for as long as the file has existed.

The lesson is about audits, not about French. An audit that passes tells you nothing until
you know its denominator; a filter that silently matches nothing, or matches the wrong
things, reads exactly like a clean bill of health. The audit now asserts `examined > 150`
alongside `offenders.isEmpty`, so a refactor that breaks the filter fails loudly instead of
going quiet.

**Counts, and a correction to yesterday's.** All five verbs moved from `1-1` to `1-5`, which
moves them from the regular column to the irregular one. Recomputing with the app's own
measure (`VerbModel.irregularity == 0`, the method the earlier recount used) gives **5,227
regular / 1,099 irregular**, summing to 6,326. That is six fewer regular verbs than the
shipped text claimed, not five: the previous session's 5,235/1,093 was off by one against its
own method, and I propagated it as 5,233/1,093 after the dedupe. The measured pair is now in
`Info.irregularitiesText` and `Info.valuePropositionText` in both languages.

One wrinkle noted and deliberately left alone. That metric counts model `3-2A` — *assaillir*,
*défaillir*, *saillir*, *tressaillir* — as regular, because it scores stem alterations and
participe endings, and this family's irregularity lives in its endings group instead. Those
four verbs are not regular by any linguistic reading, and `Info.irregularitiesText` names only
`1-1`, `2-1` and `5-1A` as the regular models, so the prose and the metric disagree by four
verbs. That predates all of this work and is a separate decision — whether to fix the metric,
the prose, or the model — so it is recorded here rather than changed.

244 tests pass. `docs/release-notes-2.2.txt` gains a paragraph in both languages, since a
user who has been typing *je considére* into the quiz deserves to know the app was wrong
rather than assume they were.

## The irregularity metric learns to read endings (2026-08-28)

Yesterday's note recorded a disagreement and left it: `VerbModel.irregularity` scored model
`3-2A` — *assaillir, défaillir, saillir, tressaillir* — at 0, while `Info.irregularitiesText`
names only `1-1`, `2-1` and `5-1A` as the regular models. Josh asked for it settled. Of the
three ways out (fix the metric, fix the prose, fix the model), only the first is defensible:
*j'assaille* is not a regular -ir conjugation, and `VerbModel.description` prints
"N% irregular" for every id outside those three, so the model's own screen was reading
**"0% irregular"** — a sentence that argues with itself.

**The cause.** `computeIrregularities` scored two things: an uppercase participe ending, and
stem alterations. `3-2A` has neither. Its irregularity lives entirely in its *endings group* —
it is an -ir verb taking -er présent endings — and the metric never looked there.

**The fix reuses a convention already in the file.** `IndicatifPrésentGroup` and
`SubjonctifPrésentGroup` already mark the irregular variant by uppercasing the endings they
produce (`.e(appliesToErVerb: false)` yields `E, ES, E, ONS, EZ, ENT`), which is the same
uppercase-means-irregular rule the metric already applied to the participe ending and that
`RichTextView` renders in red. So each group gained a `marksIrregularEndings` property that
reads it back off the produced endings rather than pattern-matching the associated booleans —
worth doing because the two enums carry their regular case with *opposite* polarity
(`.e(appliesToErVerb: true)` is the regular indicatif; `.e(appliesToIrVerb: true)` the
irregular subjonctif), which is precisely the sort of detail a hand-written list gets wrong
later. `computeIrregularities` adds one point for each. `PasséSimpleGroup` needed nothing —
none of its cases produce uppercase.

**The ceiling nearly moved for no reason.** My first version raised `maxIrregularityCount`
from 41 to 43 on the assumption that the two new clauses could push the top model higher.
Measuring said otherwise: être's irregularity is all stem alteration, so it gains nothing from
the endings clauses and its raw count is still 41. With the constant at 43, être dropped from
a round **100% to 95%** and 69 of 95 models shifted — most of them *downward*, purely from
dividing by a bigger number. Left at 41, être keeps 100%, nothing exceeds the scale, and only
34 models change, every one of them *upward*, which is the correct direction for a metric that
learned to see more irregularity. The lesson is small but general: when a normalizing constant
is "the observed maximum", check whether the maximum actually moved before raising it.

**Results.** Models scoring 0 are now exactly `1-1`, `2-1`, `5-1A` — metric and prose agree.
`3-2A` reads 4%. The families that gained are the ones that should: `3-1` 4→9%, `3-2B` 2→7%,
`3-2C` 17→21%, `2-2` 46→51%, and the -oir/-re models a couple of points each.

**Counts again, a third time.** Four verbs move to the irregular column: **5,223 regular /
1,103 irregular**, summing to 6,326. `saillir` and `sortir` each carry one regular and one
irregular pattern, so the rule is now written down rather than assumed — a verb is
"completely regular", in the Info text's own words, only if *every* pattern it has is.

`IrregularityMetricTests` pins all of it: the zero set equals the three regular ids, `3-2A`
scores above zero and has no stem alterations (so it can only be the endings clause holding it
up), no model escapes 0...100 and something still touches 100, and the shipped split matches
the data. That last one is the important one. These figures have gone stale twice in two days —
once before I arrived and once by my own hand — and prose is exactly the kind of thing no
build checks. Now a verb added, removed, or re-modeled fails a test that names the numbers in
`Info.irregularitiesText`, which is the only moment anyone would think to update it.

248 tests pass.

## The App Store description had drifted a release behind (2026-08-28)

Updating `docs/description.txt` for the new frequency rankings turned up that it was stale in
four places, not one, and stale *differently* from the app: it claimed **5,222 regular / 1,098
irregular**, which sums to 6,320 — the verb total from before the 2026-08-28 additions. `git log`
explains it: the file was last touched by *App Store copy: refresh the description for 2.0* and
nothing since, including the recount that fixed the same figures inside the app. Two homes for
one number, one of them checked by a test and one of them not.

Everything was recomputed from `verbs.xml` rather than carried across from the app's strings:

| Claim | Said | Says now |
|---|---|---|
| regular / irregular | 5,222 / 1,098 | **5,223 / 1,103** |
| defective verbs | seventy-seven | **seventy-two** |
| verbs with an etymology | nearly a thousand | **more than a thousand** (1,001) |
| frequency rankings | top 981, *être* to *ancrer* | **all 6,326**, *être* to *humoter* |
| verbs with an example | more than 1,100 | unchanged — 1,141, still true |

The defective count is the interesting one: seventy-seven was never right. 72 distinct
infinitives carry a `dg`, which is what the app's own `Info.valuePropositionText` says after the
earlier recount moved it from sixty-six. The description had a third, unrelated number. Nothing
reconciled the two documents because nothing ever compared them.

`IrregularityMetricTests.testShippingSplitMatchesTheInfoText` already pins the regular/irregular
split against live data, so its comment now names `docs/description.txt` as a third place
carrying the same figures. That is deliberately a comment rather than an assertion: the file is
prose for a shop window, outside the test target, and the failure it needs to prevent is a human
forgetting it exists — which a named reminder at the exact moment the numbers change solves, and
a brittle text-scraping test would only half-solve while adding a new way to fail.

Worth remembering for the next time a count changes: `Info.irregularitiesText`,
`Info.valuePropositionText`, `Onboarding.browse*`, `README.md`, `CLAUDE.md`,
`docs/project-structure.md`, `frequency/README.md`, and `docs/description.txt` all quote verb
counts, in two languages for the first four.

## tanquer takes réaliser's crown, and 6,326 becomes the one verb count (2026-09-04)

Josh asked for the description's verb counts to be fixed after the conjugation fixes and the
frequency update. Recomputing every claim from `verbs.xml` showed they were already right: the
2026-08-28 refresh had landed after all of that work, and
`IrregularityMetricTests.testShippingSplitMatchesTheInfoText` passed on the live tree. What the
recount did turn up was two softer kinds of drift.

**réaliser was no longer the champion.** "In fact, réaliser has eight!" was still true, but the
verb with the most English translations is now *tanquer* with nine (*étendre* and *gâcher* tie
réaliser at eight). Splitting the `tn` attribute on commas outside parentheses is what makes
this countable; a naive split overcounts *réaliser*, whose glosses carry commas inside brackets.
The sentence now names *tanquer* and *nine* in `docs/description.txt` and in
`Info.valuePropositionText`, both languages. The Info text wraps the verb in `‡…‡`, which
deep-links to its screen, and *tanquer* resolves the same way *réaliser* did.

**The app quoted two totals.** The description, the Info texts, and the ranking said 6,326, the
number of distinct infinitives. The README, the onboarding cards, `CLAUDE.md`'s overview line, and
the 2.2 release notes said 6,330, the number of entries, which counts *haïr*, *ouïr*, *saillir*
and *sortir* twice for their second models. Both were defensible, and they had coexisted since
2.0. Josh chose 6,326 everywhere, so every user-facing total now agrees. The two lines that
describe the file itself, `CLAUDE.md` and `docs/project-structure.md`, say "6,330 entries /
6,326 distinct infinitives". Those are facts about `verbs.xml`, not copy, and stay.

One place still showed the entry count: the "N VERBS" header on the Verbs tab printed
`searchResults.count`, 6,330 with an empty search field. Josh asked for it fixed, so the header
now counts distinct infinitives (`Set(searchResults.map(\.infinitif)).count`) and reads
"6,326 verbs" in the simulator. Searching *sortir* still lists both rows but counts one verb,
which matches how the rest of the app talks about it.

**The release notes explained a number nobody saw.** Their last paragraph said the duplicate
deletions were "why Conjuguer now says 6,330 verbs rather than 6,332" (then, after the
6,326 pass, "rather than 6,328"). Both are internal waypoints. Version 2.1 shipped saying
6,320, so a returning user sees the count rise by six, and the reason is the whole of
`fccc793`, which the notes had skipped: thirteen verbs added, six misspelled infinitives
renamed, préenir deleted as a duplicate of prévenir, plus the two later duplicate deletions.
The paragraph now lists the thirteen newcomers, mentions the accent-less *eduquer* and
*egorger* as the recognisable misspellings, names all three deleted duplicates, and ends
"6,326 rather than 6,320", in both languages. Lesson for the next release: write the count
sentence against what the previous version *shipped*, not against the last commit.

## Version 2.2 shipped (2026-09-04)

Josh reports that version 2.2 has shipped: build 1, with every verb ranked by frequency, the
five é→è fixes, the assaillir rescoring, the thirteen new verbs, and 6,326 as the one verb
count the app quotes everywhere. The release notes in `docs/release-notes-2.2.txt` and the
description in `docs/description.txt` are the copy that went with it. The 2.1 baseline for
the next set of notes is therefore gone; whoever writes the 2.3 notes should diff against
this commit and remember that 2.2 shipped saying 6,326 verbs, 5,223 regular and 1,103
irregular, seventy-two defective, from être to humoter, with tanquer as the verb with the
most translations.

## Designing the verb pass: Wiktionary as a reference finds engine errors before any subagent runs (2026-09-20)

Josh's brief in `prompts/verb_pass.md` asks for a subagent pass over all 6,326 verbs: check
each gloss for typos and correctness, verify that each of the 1,140 existing examples matches
its gloss, and mine or author an example for the 5,186 verbs without one. He asked what the
gloss check should be grounded on, what else subagents could usefully do, and how to keep the
cost down (Sonnet for subagents, the `omitClaudeMd` frontmatter key). This session answered
those questions by measuring rather than by opinion, and the measuring turned up engine
errors in top-200 verbs. The design is in `prompts/verb-pass-plan.md`; this entry records
how the numbers were obtained.

**The grounding question.** Three options: the model's own knowledge, a live Wiktionary fetch
per verb, or bulk extracts. kaikki.org publishes machine-readable extracts of both
Wiktionaries, so I downloaded the English-Wiktionary French file (551 MB, marked deprecated
on the site but current to the 2026-09-02 dump) and the French-Wiktionary extract (719 MB
gzip, 7.5 million lines) into the session scratchpad and filtered each to the app's
infinitives. A substring prefilter before `json.loads` makes the whole pass take seconds.
English Wiktionary covers 5,560 of 6,326 verbs, with English glosses carrying register,
region and transitivity tags, a full conjugation table for 5,527, the auxiliary in the
compound-tense rows, and a translated example for 1,040. French Wiktionary covers 6,321;
the five it lacks are *blistériser*, *casse-croûter*, *enfoncer* (surely an extract quirk),
*enkyster* and *humoter*. So the gloss check can be grounded on data pasted into each
shard, with the model's unaided knowledge needed for almost nothing, and the report can say
exactly where it was needed. The compact per-verb extracts and the probe scripts are under
`corpus/working/wiktionary/`, gitignored and regenerable.

**The conjugation diff.** English Wiktionary's tables come with the extract, so I diffed
them against `corpus/working/forms_all.json`, the July dump of the app's forms. The first
run flagged 1,068 verbs, nearly all noise: the 1990 spellings Wiktionary lists beside the
traditional ones (*cèderai*), hyphenated reflexive imperatives, forms tagged alternative or
obsolete, IPA leaking in as a form. With filters for those, 154 verbs remained. The five
é→è verbs fixed on 2026-08-28 all appeared, because the dump predates the fix; those
canaries are what made the rest of the list worth reading. A throwaway Swift Testing probe
(written, run once through `Conjugator.conjugatedString`, then deleted) confirmed ten:
*pouvoir* gives *ils pouvent* (model `4-6` alters the stem for `r3s` but not `r3p`);
*dire* and *redire* give *vous dîtes* in the présent (model `5-8A` writes `ÎTES` with a
circumflex, and the display lowercases the irregular marker, so the accent shows);
*suivre* and *poursuivre* have participe passé *suivis* (model `5-5` has `ep="IS"`);
*rejeter* gives *rejetle* (on `1-3A`, the *appeler* doubling, instead of `1-3B`);
*mener* (rank 103), *changer* (rank 93), *lécher*, *déféquer*, *empaqueter* and *assortir*
sit on plain `1-1` and give *je mene*, *nous changons*, *je léche*, *je déféque*,
*j'empaquete*, *nous assortons* and *assorté*. `git log -S` puts *mener* and *changer* on
`1-1` since the first commit of the file in February 2021. The generated `VerbModelTests`
pin *pouvent*, *dÎTES* and *suivIS*, which is the whole lesson: a test generated from the
engine checks the engine against itself, and only an external reference can see a data
error. *lécher* and *déféquer* escaped the August stem-alteration audit; its filter is worth
re-reading with those two in hand.

`forms_all.json` turned out to be the wrong instrument for this, and the plan says why: it
is inverted, lowercased (so the uppercase irregular marker collapses and `dÎTES` reads as
*dîtes* whether or not that is a bug), missing the feminine and plural participles, missing
single-character forms, and it includes the bare futur stem (`suivr`, `dir`) as a form.
The pipeline needs a fresh dump shaped verb → tense → form, regenerated after every model
fix.

**Auxiliary and pronominal flags.** The head templates do not state the auxiliary, but the
form rows do (`être + past participle`). Excluding rows tagged reflexive, 22 non-reflexive
verbs that Wiktionary conjugates with être take avoir in the app; the probe confirmed
*j'ai intervenu*, *il a survenu* and *il a retombé*. The venir family accounts for most of
them (*intervenir* at rank 194, *survenir*, *advenir*, *provenir*, *redevenir*, *obvenir*,
*bienvenir*), with *retomber*, *redescendre*, *repartir*, *renaître* and *réapparaître*
beside. Another 34 take either auxiliary by sense (*passer*, *apparaître*, *paraître*,
*disparaître*, *demeurer*, *remonter*), which is a modelling decision rather than a fix,
since the app carries one auxiliary per entry. Wiktionary also has 32 pronominal-only verbs
that carry no `re` (*s'effondrer*, *s'évaporer*, *s'attabler*, *s'arroger*, *se lamenter*,
*se prosterner*). Aspirated h agrees for 41 of the app's 59; Wiktionary adds *hachurer*
and *halogéner*. Defective status disagrees on 42, mostly the app's impersonal weather
verbs, which Wiktionary tags impersonal rather than defective; low value.

**Examples and glosses.** Two of the 1,141 shipped examples do not contain the verb at all.
For *envisager* the Proust sentence at line 7908 holds the verb in the clause before the
one that was recovered; for *représenter* the recovered sentence is the neighbour of the
one at line 192 that has *sans me les représenter*. Both are the mining subagent taking the
wrong sentence, and a three-line check finds them. Ten sentences serve two or three verbs
each, which is fine. On glosses, deterministic lint found one internal duplicate
(*dissimuler*: "conceal, conceal, dissimulate"), a mix of curly and straight apostrophes,
one semicolon, and 245 glosses sharing no content word with any Wiktionary gloss. Most of
those are spelling (*analyse* against *analyze*) or "alternative form of" entries, but
some are real: *apeurer* is glossed "be frightened" where Wiktionary has "to frighten";
*abouler*'s only gloss is Wiktionary's dialectal sense "roll along" while the living slang
sense "hand over" is absent; *baiser* omits "kiss". The subagent's job on glosses is sense
selection and ordering as much as typos. The brief's counts reconcile: the examples file has
1,141 entries because *sortir* is keyed twice, so 1,140 verbs have an example and 5,186 do
not.

**Where the 5,186 examples would come from.** A one-pass token index over all five open
tiers, using the stale forms dump, gives at least one hit for 2,752 of them (1,955 in the
novels, 1,297 classical, 1,081 government, 1,027 Wikipedia, 77 technology) and none for
2,434. French Wiktionary has example sentences for 4,714 of the 5,186, most with an author,
title and year, and 2,731 have a quotation dated 1925 or earlier (Balzac, Sue, Maupassant).
That is a decision for Josh: the selection is CC BY-SA like the Wikipedia tier, and the
quotations are public domain when the author died more than seventy years ago, a rule that
keys on the author rather than on the edition year the reference shows. Authoring stays the
fallback, attributed to the model that wrote it.

**Claude Code mechanics.** `omitClaudeMd` needs an agent definition file and Claude Code
2.1.271 or later; this machine runs 2.1.278. I created a stub at
`.claude/agents/verb-checker.md` (untracked) and spawned it at once to test; the Agent tool
answered "Agent type 'verb-checker' not found", so the registry is read at session start,
and the session that runs the pipeline must begin after the file exists. The Workflow tool's
`agent()` resolves `agentType` from the same registry, and its authoring reference says
workflow subagents otherwise receive the CLAUDE.md files. The project CLAUDE.md is 36 KB,
about 10K tokens per shard, roughly a third of a shard's input; at Sonnet 5 rates that is
about $4 of a run estimated at $50 to $60, so the key is worth setting but is not the big
lever. The big lever is the shape the corpus pipeline already uses: deterministic retrieval,
everything pasted into the prompt, one turn, no tools, schema-validated output.

**What the plan proposes.** Deterministic audits first (conjugation diff, flag comparison,
gloss lint, example integrity, candidate retrieval into shards of about 35 verbs); Sonnet 5
shards that judge glosses, verify examples, pick or author a sentence, and adjudicate the
flagged conflicts; an Opus 5 skeptic pass on every proposed change, since the verb-history
fact-check dismissed 104 of 188 first-pass findings; a report ordered by frequency rank; and
scripts to apply what Josh approves. A pilot of three shards with planted canaries decides
the model and proves the agent definition took effect. Five decisions are listed at the end
of the plan, the first being whether to fix the ten verified engine errors and the
venir-family auxiliaries now, ahead of the pass.

Nothing in the app changed this session. The throwaway probe test was deleted after its
single run; `git status` shows the plan, the brief, and the agent stub as untracked.

## Verb pass: the five decisions, and the plan becomes a working plan (2026-09-20)

Josh answered the five questions at the end of `prompts/verb-pass-plan.md` the same day:
yes to fixing the verified engine errors ahead of the pass, yes to a public-domain
Wiktionary-quotation tier for examples, yes to the gloss house style, "use your judgment"
on verbs that take either auxiliary, and yes to Sonnet 5 for the shards with Opus 5 as the
skeptic. The plan was rewritten around them.

Two of the answers needed working out. For the quotation tier the public-domain rule is the
author's death year, not the year printed in the Wiktionary reference, which is usually an
edition: **author died before 1931** satisfies the French seventy-year term with room for
the wartime extensions and the United States rule of publication before 1931, with no
per-author exceptions to maintain. Wikidata supplies the death years; an author that does
not resolve is treated as protected. For the either-auxiliary verbs the file already had a
precedent: *monter*, *descendre*, *sortir*, *rentrer* and *retourner* carry être despite
their transitive avoir uses, so an entry takes the auxiliary of the sense its gloss leads
with. That gives être to *passer*, *remonter*, *redescendre*, *ressortir*, *repartir*,
*apparaître*, *réapparaître* and *demeurer*, and leaves *paraître*, *disparaître*,
*repasser* (glossed "iron" first) and *ressusciter* on avoir. Together with the venir family
and *retomber*, *renaître* and *bienvenir*, Stage A adds `ay="e"` to seventeen verbs.

Stage A is now a paste-able clean-session prompt with the exact edits: append `3,2,EU,r3p`
to *pouvoir*'s model, the rule *vouloir* already uses for *veulent*; drop the circumflex
from `ÎTES` in *dire*'s model; change *suivre*'s participle ending from `IS` to `I`; move
seven verbs to the models their exemplars use; regenerate the model tests and pin every
corrected form in a new audit file; recompute the regular/irregular split, which moves from
5,223 / 1,103 to 5,218 / 1,108 because five verbs leave `1-1`; and open the 2.3 release
notes with the corrections, as the 2.2 notes did for *considérer*. The gloss lint gained
its concrete rules from the style decision: the file already favours the curly apostrophe
(74 glosses to one) and American spelling (*Americanize*, *analyze*), so the style codifies
what is there rather than changing it.

Josh then asked whether a fresh session could be pointed at the plan and told to execute
Stage 0. It could not as written: Stage A had a paste-able prompt and named deliverables,
Stage 0 was a description. It now has both, with the output shapes spelled out (the two
reference files, a `meta.json` with dump dates, a `conjugations.json` keyed
`verb → tense.person → form` in the app's own notation, the author table with an overrides
file) and acceptance criteria that double as proof Stage A landed: the dump must show
*pEUvent*, *dITES*, *suivI*, *mÈne* and *changEons*. Sizing the author lookup turned up
6,056 distinct names in the quotation references, 1,248 with two or more quotations, so the
plan calls for batched SPARQL rather than one request per name, and excludes translations,
whose rights belong to the translator. The *enfoncer* oddity is a real gap in the kaikki
French extract, not a filter bug; the English extract covers it and *enkyster*, leaving
three verbs with no reference at all.

Josh also asked whether the remaining stages would confuse a fresh session, since they were
descriptions too. They would have. Stage 1, the pilot, Stage 2, Stage 3 and Stage 4 now each
open with a paste-able prompt and name their scripts, outputs and acceptance criteria, in
the order the work runs. Writing them forced two design changes worth recording. First, the
subagents write their own result files and return only a summary through the workflow's
schema: 6,326 verdicts would come to several megabytes, and the workflow's return value
lands in the orchestrator's context. Second, the shard file is now a fixed contract between
Stage 1 and Stage 2, spelled out as JSON in 1.6, so the audit scripts and the subagent
prompt can be written in different sessions against the same shape. The pilot also gains a
`context_check` field in the summary, true only if the agent can see Xcode or SwiftLint
instructions, which is the cheapest proof that `omitClaudeMd` applied. The two agent stubs
under `.claude/agents/` now carry `tools: Write` for that reason, and a `verb-skeptic` stub
joins `verb-checker`, so the registry of a later session will know both.

Josh then explained how the glosses were made: English Wiktionary where an entry existed,
copying some but not all of its senses; the French Wiktionary definition, translated, where
it did not; other online dictionaries after that. A measurement against today's extracts
bears it out. Of the 6,326 glosses, 4,581 copy English-Wiktionary senses verbatim, 463
partly, 516 match no English sense though an entry exists now, 763 have no English entry,
and 3 have nothing. Among the verbatim ones, 4,484 lead with the entry's first sense, and
English Wiktionary orders senses by history rather than by use, which is why *abouler* is
glossed by its dialectal sense alone. That reframes the gloss task: for the verbatim
majority the subagent judges selection and order, not wording; for the translated minority
it judges faithfulness to the French definition. Stage 1 now classifies every gloss's
provenance so each shard says which case it is in, and the per-verb classification from
this run sits beside the extracts under `corpus/working/wiktionary/`. One consequence for
the credits: the glosses derive from Wiktionary, CC BY-SA content, and the app has never
said so. The plan proposes a line in the credits, Josh's to veto.

The rest of the provenance came in two more messages. Beyond English Wiktionary, Josh took
French definitions from French Wiktionary, then from the TLFi and Le Robert through
Lexilogos, and rendered them into glosses with Google Translate, sometimes without the
definition being fully clear to him; Linguee, a bilingual corpus rather than a dictionary,
filled in after that. That gives the checker a signature for the translated minority: a
voice flip, a pronominal sense rendered plain, the wrong sense of a polysemous French word,
and a whole definition carried over where a one-word gloss exists, which is what the 140
glosses containing "to" mostly look like. The TLFi orders senses historically, as English
Wiktionary does, so an archaic first sense is a risk on that path too. The lint gained a
definition-like rule (six or more words, or *someone's*, *something's*, *oneself*), and the
gloss task names the signature.

Two more clarifications from Josh landed the same afternoon. First, a descriptive gloss was
often a choice, not an artifact: where no one-word English gloss existed, or where the only
one was a word he did not know himself despite a large vocabulary, he translated the
definition on purpose, reasoning that users would not be helped by *accouter* or
*anastomose*. So the lint's definition-like rule now tells the subagent to tighten where a
plain word exists and never to replace a phrase with a rare word, and the house style says
plain phrase over obscure single word. Second, he asked whether future sessions could reach
the dictionaries with WebFetch or curl, or whether the plan should point them at the Chrome
MCP. Probing each site with *abouler* answered it and turned up a useful route: the CNRTL
portal is now a JavaScript app that returns an empty shell to curl and WebFetch alike, but
its bundle names `/api/word/<word>`, which returns JSON carrying the TLFi, Wiktionnaire and
Académie 9e entries as HTML with a one-line description and IPA. Le Robert answers curl with
the definition and a conjugation table in the HTML but refuses WebFetch with a 403;
WordReference is the reverse, refusing bare curl and answering WebFetch; Larousse, Linguee,
Lexilogos, the Wiktionary API and Wikidata's SPARQL endpoint answer both; only Reverso
Context blocks everything and needs the Chrome MCP. The plan gained a "Live lookups" section
with that table, the WebFetch caveat that it summarizes through a small model, and the
Chrome MCP's preconditions: invoke the `claude-in-chrome` skill first, Chrome open with the
extension and the site allowed, a few lookups rather than hundreds, and no dialogs.

Last, Josh asked that implementers mark finished stages and steps with ✅ and annotate the
plan where it turns out wrong or incomplete. The plan now opens with a Progress line and a
short convention: append ✅ and the date to a finished heading, leave wrong text in place
with a dated **Correction** note beneath it, keep the narrative in this journal, and read
earlier stages' corrections before starting a later one. Every paste-able prompt ends by
asking for the same. The plan is the status board; the journal stays the story.

## Stage A of the verb pass: fixing the engine before auditing it (2026-09-20)

The verb-pass plan's Stage A was a list of verified engine errors and instructions for
fixing them, written the same day the errors were found. Almost all of it held. This note
records the parts that did not, since the later stages read these corrections before they
start.

The three model edits in `verbModels.xml` were the easy part. Model `4-6` (pouvoir) altered
its stem for the third-person singular and never for the plural, so *ils* fell through to
the bare stem and the app printed *ils pouvent*. `4-8` (vouloir) had carried the matching
rule for *veulent* since the file was written; copying its `3,2,EU,r3p` into pouvoir was a
one-clause change. Model `5-8A` (dire) wrote its second-plural présent as `ÎTES`, which is
the passé simple's circumflex in the wrong tense, and `5-5` (suivre) carried `ep="IS"`,
which is the passé simple's stem in the wrong slot. The plan told me to confirm its gloss of
the `p=` syntax against `VerbModel.swift` before editing. The gloss was right; the parser
actually lives in `StemAlteration.init(xmlString:)`. Worth knowing that
`verbModels.xml` has never passed `xmllint --valid`: its internal DTD declares `id`, `mo`,
`si`, `se`, `pa`, `ep` and `bb`, but not `p`, `dg` or `sb`, so every model carrying an
alteration is reported invalid. Pre-existing, left alone, noted in the plan so that Stage
4's validity check is not read as covering it.

The seven re-modeled verbs turned into eight. The plan asked, as a side task, that
`StemAlterationAuditTests` be widened so an é followed by *two* consonants is examined, since
its original filter matched an é exactly one consonant before the ending and that is how
*lécher* and *déféquer* escaped the August audit. Widening it did more than admit the two
verbs already on the list. It failed, on **déshypothéquer**, which was sitting on `1-1` and
giving *je déshypothéque*, one row in `verbs.xml` away from a correctly modeled `1-5`
*hypothéquer*. That is the whole argument for the audit-as-test shape: the August pass fixed
five verbs and left a sixth of the same kind behind, and the only thing that found it was
making the filter's blind spot smaller. *déféquer* needed a second adjustment beyond counting
two consonants, because its stem ends in *qu*, whose *u* is mute and spells one consonant
sound. The filter now drops a trailing mute *u* after *q* or *g* before counting, which also
brings the *-guer* family (*léguer*, *déléguer*, *alléguer*) into view. Examined count went
from 176 to 224; the `examined > 150` guard that keeps the audit from passing vacuously is
unchanged.

The count consequence is that six verbs leave the regular models rather than the five the
plan predicted, so the split is 5,217 / 1,109 rather than 5,218 / 1,108. Two of the
re-modeled eight do not move the needle: *assortir* goes `1-1` → `2-1`, regular to regular,
and *rejeter* goes `1-3A` → `1-3B`, irregular to irregular.
`IrregularityMetricTests.testShippingSplitMatchesTheInfoText` did exactly its job here,
failing until the two Info texts in both languages and `docs/description.txt` agreed with
the data. While editing the French `Info.valuePropositionText` I noticed it wrote the
thousands separator as a period, *5.223*, where the neighbouring French Info text uses a
space. Normalized to the space.

Regenerating `VerbModelTests.swift` produced a 120-line diff the first time, and only four
lines of it were real. `T.generateVerbModelTests()` sorts the models with
`exemplar.caseInsensitiveCompare`, and *haïr* is the exemplar of both `2-3A` (France) and
`2-3B` (Québec), so the sort is unstable across those two and the `testHaïrFrance` and
`testHaïrQuébec` functions swapped places. Nothing about haïr had changed. The generator now
breaks the tie on model id, which puts `2-3A` before `2-3B` and matches what was committed,
and the regenerated file diffs to exactly *dITES*, *pEUvent* and *suivI*. That is a
generated file, so an unstable order is not a cosmetic problem: it is noise that hides real
changes in the one artifact where a real change most needs to be visible.

The new `EngineAuditTests.swift` exists because `VerbModelTests` cannot catch this class of
error. It is generated from the conjugator's own output, so it happily pinned *pouvent*,
*dÎTES* and *suivIS* for years and never objected. A test that records what the engine says
can only ever check the engine against itself. Every expectation in the new file was read
off Wiktionary's conjugation table first and typed in by hand, including the four verbs that
*keep* avoir under decision 4 (*paraître*, *disparaître*, *repasser*, *ressusciter*), so a
later pass does not helpfully "fix" them back.

One thing I could not verify in the simulator. `pouvoir` and `intervenir` both opened in
`VerbView` and screenshotted cleanly, the first showing *elles peuvent* with the *eu* in red
and the second showing *Auxiliary: être* in the overview. But the passé composé itself sits
behind a **Show Compound Tenses** toggle, and five attempts to flip it all reported a
successful tap while the switch's `AXValue` stayed `"0"`: `tap_label.sh` at the row centre,
`tap_xy.sh` on the switch's own frame, both again after letting the scroll settle. This
smells like the iOS 26 segmented-picker problem the project notes already describe, another
control whose accessibility surface the skill cannot drive. I stopped after five rather than
keep going, and pinned *je suis intervenu* in the unit test instead. Full suite green: 257
tests in 23 suites.

The 2.3 release notes are started, in both languages, and they apologize. If the quiz ever
marked someone down for typing *peuvent*, *dites* or *suivi*, that person was right and the
app was wrong, and the notes say so in one line. The 2.2 notes set that precedent with
*considérer*.

## Stage 0 of the verb pass: the reference data, and two ways an exact-label lookup lies (2026-09-20)

Stage 0 builds the reference material the rest of the pass audits against: two per-verb
Wiktionary extracts, a full conjugation dump from the app's own engine, and a table of
death years for the authors Wiktionary quotes. No model judges anything yet. Three scripts
ran and everything they produced is deterministic and re-runnable.

`corpus/working/build_wiktionary_reference.py` downloads the two kaikki.org extracts,
streams each once with a substring prefilter ahead of `json.loads`, and keeps the verb
entries whose NFC headword is one of the app's 6,326 infinitives. Coverage came out exactly
where the September 20 probe put it: 5,560 verbs from the English edition, 6,321 from the
French, and three verbs — *blistériser*, *casse-croûter*, *humoter* — with no
machine-readable reference at all. *enfoncer* and *enkyster* are missing from the French
extract but present in the English one, and `meta.json` records that the gap is in the
extract itself rather than in the filter, so a later session does not re-investigate it.
Neither dump was actually refetched: the probe session's copies were still on disk, the
script's HEAD request reported the same Content-Length for both (577,617,820 and
718,568,529 bytes), and it skipped the download, which is what that check is for. The
French file grew from the probe's 17.8 MB to 19.9 MB because the script keeps *every*
example rather than the probe's first three; candidate retrieval in Stage 1 wants the
choice.

One small thing I changed from the plan's spec. The first `meta.json` reported
`verbs_with_translated_example: 0` and `verbs_with_conjugation_forms: 0` for the French
edition, which reads as a finding and is really a category error: French entries carry no
`english` key, and the script stores `n_forms` rather than `forms` for them. The counts are
now per-edition, so the French block reports 6,317 verbs with conjugation forms and does
not pretend to a field it never collected.

The conjugation dump is a third `@Test` in the disabled `CorpusFormsDumpTests` suite,
writing `corpus/working/conjugations.json` as verb id → tense key → form. It exists because
`forms_all.json`, which runs the same conjugator, is the wrong shape for auditing in five
separate ways: it is inverted so a form's tense is lost, lowercased so `dÎTES` collapses to
*dîtes* and the irregular-ending markers vanish, flattened across participle agreement,
stripped of single-character forms, and it folds the bare futur stem in as though it were a
form. The new dump is verbatim: NFC, not lowercased, alternates left joined by `/`, and
masculine throughout so the passé composé shows its auxiliary unagreed. 6,330 verb ids ×
48 tense keys → 303,840 forms, in 4.3 seconds.

That dump is also the proof that Stage A landed, and it reads cleanly: `pouvoir` gives
*pEUvent*, `dire` gives *dITES*, `suivre` gives *suivI*, `mener` gives *mÈne*, `changer`
gives *changEons*, and `intervenir`'s first-person passé composé is *SUIs intervenU*. The
eighth verb Stage A found on its own, *déshypothéquer*, gives *déshypothÈque*.

Running a single one of these dumps cost me a wrong turn worth writing down. The recipe
inherited from `prompts/mine-classical-tier.md` spells the filter
`--only-testing ConjuguerTests/CorpusFormsDumpTests/testDumpAllVerbForms`, without
parentheses. Swift Testing needs the method spelling with them. Without them the run
reports `Test run with 0 tests in 1 suite passed`, exits zero, writes nothing, and looks
exactly like success. CLAUDE.md has the parenthesized form; the older prompt does not, and
I followed the prompt. The file header now carries the correct spelling next to the old one.

### Wikidata does not have a French label for Victor Hugo

`build_author_table.py` reads every reference on a French-Wiktionary example for the 5,270
verbs the pass may need an example for (5,186 with no example, plus the 84 whose example is
Claude-authored), parses the author's name out of it, and asks Wikidata for a death year,
because decision 2 makes a quotation usable only when its author died before 1931. 19,339
references yielded 6,151 distinct author names, 1,593 references being dropped as
periodicals, encyclopedias, unattributed text or translations. A translation is dropped
whole: the translator holds rights of their own, about which the original author's death
year says nothing.

The first full run resolved 1,395 names and reported 3,196 as having no match on Wikidata
at all. The no-match list included Jean-Paul Sartre, Simone de Beauvoir, Victor Hugo,
Gérard de Nerval and Léon Daudet. That is not a plausible answer, so I stopped and dug.
My first hypothesis was throttling, since the run had drawn a 429 and two 502s and a
rate-limited endpoint that returns an empty result set rather than an error would produce
exactly this. Wrong. After a cooldown, `wd:Q535 rdfs:label ?l FILTER(lang(?l)="fr")`
returned nothing, and `wd:Q535` had only `schema:version` and `schema:dateModified`
attached. The Wikidata API then gave the real answer: Q535 has 526 claims, has P570 (1885),
and has **95 labels, none of them French**. Its French label was deleted in favour of a
`mul` one.

This is the multilingual-label migration. Wikidata now stores a name that is spelled
identically across languages once, under the `mul` language code, and removes the
per-language duplicates. A name like *Victor Hugo* or *Jean-Paul Sartre* needs no
translation, so it moved; *Honoré de Balzac* kept its French label, which is why Balzac
resolved fine and hid the problem. The plan's instruction to match the French `rdfs:label`
was written from a probe that happened to use Balzac. The query now matches `fr`, `mul` and
`en`, and the failure mode is the nasty kind: it does not error, it reports the most famous
authors in the corpus as unknown people.

Two more fixes came out of the same session. Wikidata writes an apostrophe as U+2019 while
Wiktionary references use either that or a straight U+0027, and the same author appears
both ways in the corpus, so *Jules Barbey d'Aurevilly* (13 quotations, died 1889, plainly
public domain) matched nothing. Each name is now queried under both spellings, and rows are
credited back to every queried name that spelling stands for; 263 names carrying an
apostrophe were affected. And where several humans share a label, the query now also asks
for `wikibase:sitelinks` and takes the leader when it has at least five and at least three
times the runner-up. That alone resolves Victor Hugo against his namesakes. It deliberately
does not resolve *Alexandre Dumas*, where four humans share the label and two of them are
the famous father and son; that is what `authors_overrides.json` is for.

Every batch now carries Honoré de Balzac as a canary. A response that comes back without
him did not really come back, whatever the HTTP status said, and is retried rather than
cached as a row of empty answers. Given that the original bug presented as "these people do
not exist", I wanted the failure to be loud next time.

The final table: 6,151 names, of which 1,514 resolve to a death year, 1,490 are humans with
no death date (which is to say, alive, and correctly not public domain), 2,953 match no
label, and 194 stay ambiguous. 640 authors died before 1931, accounting for 4,731 of the
17,746 quotations, and 2,338 verbs have at least one public-domain quotation available.

That last number is the one worth flagging, because the plan estimated 2,731. The estimate
came from edition years — verbs with a quotation dated 1925 or earlier — and the rule Josh
approved is the author's death year, which is strictly harder: a 1925 printing of an author
who died in 1955 is out, and an unresolved author is out by default. A 15% shortfall against
an estimate built on a different rule is what I would expect, not a sign either number is
wrong. It still leaves the Wiktionnaire tier as by far the largest source of examples for
the 5,186 verbs that have none.

169 authors with five or more quotations remain unresolved. 92 of them are humans with no
death date, which is the correct answer and not a gap: Annie Ernaux, Amélie Nothomb, Michel
Houellebecq, Delphine de Vigan, Amin Maalouf, Patrick Modiano and Sylvain Tesson are alive,
and their quotations were never usable. 75 match no label, and they fall into recognizable
groups: news organizations that the non-person filter does not know by name (*AFP*, *Le
Monde*, *Le Devoir*, *Le Monde avec AFP*, *Radio-Canada*, *Jeune Afrique*, *France Mutuelle
Magazine*), pen names written as the reference pleases (*San-Antonio*, *San Antonio*,
*Frédéric Dard (San-Antonio)*, *San-Antonio (Frédéric Dard)*, *Jo Barnais*,
*Louis-Ferdinand Céline (Louis-Ferdinand Destouches)*), joint attributions Wikidata has no
item for (*Pierre Souvestre et Marcel Allain*, *Benoîte et Flora Groult*), fuller name forms
than any label uses (*Jean Louis Armand de Quatrefages de Bréau*), and a handful of genuinely
obscure people (*R.P. Paul Christoff*, 68 quotations, *D. de Prat*, 27). Four are ambiguous
between namesakes too close to separate by sitelinks. I left all of them unresolved on
purpose: unresolved means not public domain, so the default is the safe one, and hand-fixing
a news agency into an "author" would be worse than leaving it alone.

Five hand corrections went into `authors_overrides.json`, each checked against Wikidata by
hand and each carrying its reasoning in the file. *Alexandre Dumas* is père (Q38337, died
1870) by convention, and both père and fils died well before 1931, so the verdict is robust
either way. *Comtesse de Ségur* is labelled with a lowercase c. *Erckmann-Chatrian* is a
duo whose item has no death date, so it takes the later of Erckmann's 1899 and Chatrian's
1890. *Gustave Flaubert et Maxime Du Camp* likewise takes Du Camp's 1894 over Flaubert's
1880. *Sidonie-Gabrielle Colette* is labelled by her pen name alone, died 1954, and is
therefore **not** public domain, which is worth recording precisely so nobody resolves her
later and assumes otherwise. For a joint attribution the rule has to be the later death:
the quotation leaves copyright only when both authors have.

`authors_overrides.json` is hand-made and nothing regenerates it, but it sits under
`corpus/working/`, which is ignored, and Stage 0's acceptance criterion said the only new
tracked files are the two scripts. I raised it rather than decide it, and Josh said to
whitelist it, which is the right call: it is the one Stage 0 artifact a fresh clone could
not rebuild by re-running something. Re-including it took three lines rather than one,
because git never descends into a directory it has already excluded, so the directory has
to be un-ignored, its contents re-ignored, and then the single file excepted. The raw
dumps, the reference JSON, `authors.json` and the Wikidata cache all stay ignored, and
`git add corpus/working/wiktionary/` picks up only the overrides file.

While adding the two whitelist entries I found a live bug in `.gitignore`:
`!corpus/working/mine_classical.workflow.js` had no newline after it, so the next block's
comment was glued onto the same line and the pattern matched nothing. `git check-ignore
--no-index` confirms the file was matched by `corpus/working/*` instead. It survives only
because it is already tracked, and a fresh clone would have been fine too, but the whitelist
line was dead. Fixed with the missing newline.

Nothing is committed. Full suite green: 258 tests in 23 suites.

## Stage 1 of the verb pass: six deterministic audits, and what they found (2026-09-20)

Stage 1 of `prompts/verb-pass-plan.md` is the half of the pass with no model in it. Six Python
scripts read the Stage 0 reference data, diff it against the app, and write the shard files that
are Stage 2's contract. Nothing here judges anything. It only piles up evidence, so that the
subagents spend their turn on the questions that actually need judgment.

The plan asked for five scripts. There are seven files, because five of the six read the same
five inputs and each would otherwise have re-derived the verb list, the frequency ranks, the
defect groups and the form normalization. `verb_pass_lib.py` holds those once.

`build_verb_pass_shards.py` is the sixth script and the whole point of the other five: 181
shards of 35 verb entries each, ordered by frequency rank, every one of the 6,330 entries in
exactly one, each carrying its gloss, flags, existing example, both Wiktionaries' senses, its
candidate sentences, its audit findings and its gloss provenance, all inline. 14.5 MB across the
set, 80 KB per shard.

### The ranks had to be recomputed, and one number in the plan was stale

Nothing exports the frequency rank; `VerbParser.ranked(_:)` derives it at parse time and the
app displays it. So `verb_pass_lib` reproduces it: group the entries by infinitif, order by the
four raw corpus counts in the order (hi, hn, hl, hs) with a missing count sorting last, break
ties on the infinitif under French collation. Three of the plan's four quoted ranks came back
exactly — *mener* 103, *changer* 93, *intervenir* 194 — which is the check that matters, because
those three fix the ordering through the middle of the list. The fourth did not: the plan calls
*pouvoir* rank 10, and it is rank 4, behind *être*, *avoir* and *faire*. That is the pre-GLÀFF
2021 export's number, left over in a sentence written before the August reranking. The top of
the list is now être, avoir, faire, pouvoir, devoir, aller, voir, dire, mettre, permettre, which
is what a French frequency list looks like.

The earlier temptation was to validate the ranking against `corpus/working/forms.json`, which
holds exactly the rank ≤ 1000 verbs. It disagreed by about twenty verbs in each direction, and
that is right, because `forms.json` is a July file built against the 2021 ranks. A cross-check
is only a cross-check when both sides are the same age.

### 1.1, conjugations: the audit found six engine errors Stage A missed

Diffing the engine's own dump against English Wiktionary's conjugation tables, after dropping
the systematic differences, leaves **579 disagreements over 43 verbs**. The Stage A verbs are
all gone from the list, which is the acceptance criterion. What is left includes real errors
nobody had seen:

- **vivre, survivre, revivre** (ranks 41, 697, 1203) conjugate the passé simple on the present
  stem: *je vivis*, *nous vivîmes*. It is *je vécus*, *nous vécûmes*. Twelve wrong forms each.
- **relever** (rank 152) sits on `1-1` and gives *je releve*, *je releverai*. It is *je relève*,
  *je relèverai* — the *mener* bug exactly, one verb Stage A did not catch.
- **sevrer** gives *je seère*. Not a missing alteration: a broken one.
- **jauger** and **gamberger** give *je jaugais*, *je gambergais*, missing the *manger* e — the
  *changer* bug, twice more.
- **parfumer** is modeled `5-1A` and produces the imperative *parfums*.
- **résoudre** gives the participe passé *résous* for *résolu*; **faillir** gives *faillu* for
  *failli*; **bouillir** gives the imperative *bouille* for *bous*; **luire** and **reluire**
  give *luisit* for *luit*; **éclore**, **enclore**, **forclore** and **déclore** drop the
  circumflex of *éclôt*; **échoir** gives *échoyant* for *échéant*; **amuïr** drops the
  diaeresis throughout.

Two classes of difference are not errors and had to be told apart from them. The first is the
**-eler/-eter split**: the app spells *déchiquetterais*, *ruissellerais*, *cachetterais* the
traditional way and Wiktionary gives the grave-accent spelling the 1990 rectifications made the
recommendation for every verb of the family except *appeler*, *jeter* and their compounds. Both
are current French. That is 252 of the 579 rows, across twelve verbs, and labelling them
`wrong_model` would have buried everything above. They get their own `kind`,
`eler_eter_doubling`, which is a sixth value the plan's vocabulary did not have. Which spelling
the app should ship is a decision for the pass, not for a diff. (*briqueter* is not in that
group: Wiktionary offers *both* spellings and the app's `1-1` matches neither, so it is a real
model error.)

The second is the **defect groups**. Comparing an app form against a Wiktionary form on a tense
the verb's paradigm marks unused is noise, so `verb_pass_lib` decodes `defectGroups.xml` the way
`DefectGroup.init` does — the `uo`/`du` shorthands, `rA`/`iA`/`pp`/`h2p` and the rest — and the
72 rows that land on an unused tense are labelled `defective_gap` rather than counted as engine
bugs.

Getting to 579 took two passes. The first reported 1,455 rows over 74 verbs, and a third of them
were pronominal verbs whose Wiktionary table carries the pronoun: *m'abstiendrais* against the
app's *abstiendrais*. The plan anticipated the reflexive rows, but wiktextract only tags a table
`reflexive` when the verb *also* has a plain conjugation. A verb Wiktionary treats as
pronominal-only conjugates its whole table with the pronoun attached and no tag at all. Stripping
the pronoun from every row rather than from the tagged ones cut 876 phantom disagreements.

### 1.2, flags: 33 pronominal candidates, and an aspirated h the reference could not see

**196 verbs** disagree on a flag: 149 pronominal, 45 defective, 3 aspirated h, 1 auxiliary.

The pronominal count splits cleanly. **33** are verbs Wiktionary treats as pronominal-only that
carry no `re` — *s'effondrer*, *s'évaporer*, *s'attabler*, *s'arroger*, *se lamenter*,
*se prosterner*, *se recroqueviller*, and the plan predicted 32 of them. The other 116 run the
other way: the app marks `re` where at least one Wiktionary sense is not pronominal, which is
the population Stage 2's task 4 has to adjudicate sense by sense.

Only one auxiliary disagreement survives, *débrayer*, and that is the right answer rather than a
thin one: Stage A already applied the seventeen. But the first run reported fifteen, including
*monter*, *descendre*, *partir*, *sortir*, *tomber*, *rentrer* and *retourner* — the canonical
être verbs, reported as avoir. The cause is that a verb taking either auxiliary by sense carries
**both** compound-tense rows in the extract, and the avoir one comes first. Reading the first row
turns decision 4 (one auxiliary per entry, the one the gloss leads with) into fourteen errors.
Reading every row and standing down when both appear leaves the one real finding.

The aspirated-h check could not be done from the Stage 0 reference at all. wiktextract files
"French terms with aspirated h" and "French terms with mute h" as **sense** categories, and
`build_wiktionary_reference.py` keeps only the **entry**-level `categories`, which the English
edition leaves null for essentially every verb: 22 entries out of 5,560 carry any, and those 22
are topical ("Sound", "Clothing"). Rather than rebuild the 20-minute reference for one flag,
`audit_flags.py` makes one pass over the raw English dump for the h-initial verbs and caches the
answer in `h_classes.json`; when the raw dump is gone it reports the check as unavailable rather
than silently finding nothing. Three disagreements, against the plan's estimate of two, and one
of them is an internal inconsistency worth the trip: *haïr (France)* carries `ah="t"` and
*haïr (Québec)* does not, though aspiration is a property of the word and not of which
conjugation model a dialect uses.

### 1.3, glosses: 1,138 flagged, and a provenance split that will not reproduce exactly

**1,138 of 6,330 glosses** carry at least one lint hit: 665 definition-like, 284 duplicated
across verbs, 254 sharing no content word with any English sense, 73 unknown words, 9 British
spellings, and one each of the four singletons — including the two the plan named as the
acceptance check, *dissimuler* ("conceal, conceal, dissimulate") and *emboucher* (a straight
apostrophe).

Two rules had to be rebuilt after seeing their output. The generative British-spelling rules
were nonsense: stripping `-our` to `-or` turns *four* into *for*, and `-re` to `-er` turns
*shore* into *shoer* and *where* into *wheer*. Twelve of the first run's twenty-one hits were
that. British `-our` and `-re` words are a closed set of about fifty, so they are now a table,
and the nine survivors are all real (*mould* five times, *fulfil*, *judgement*, *moulder*,
*practise*). The `-ise` rule keeps its generative form but now requires the `-ize` spelling to
exist *and* the `-ise` spelling not to, so *promise* and *exercise* stop being British.

The unknown-word rule needed a whitelist, as the plan said it would, but for a reason the plan
did not name: `/usr/share/dict/words` on macOS is Webster's 1934. It has no *blog*, no *email*,
no *download*, no *privatize*, and no inflected forms at all, so the first run reported 674
distinct unknown tokens of which the commonest was *one's*. Morphological back-off through the
regular inflections, stripping possessives, and a 296-line whitelist of modern English and
proper nouns brings it to 73, and those 73 are worth reading: *someting*, *stupify*,
*jewelery*, *ornement*, *æquivocate*, and three French words that leaked into English glosses
(*souffrir*, *tuteur*, *vous*).

The provenance classification is the one number in Stage 1 that does not reproduce the plan's.
The plan quotes 4,581 all-verbatim / 463 some / 516 none / 763 no-English-entry / 3 none-at-all,
and points at `gloss_provenance_2026-09-20.json` as the run of record. My reimplementation gives
**4,606 / 445 / 513 / 763 / 3** — the same shape, within 25 in every class, but differing on 296
individual verbs, all of them at the boundary between adjacent classes. The probe that produced
the recorded file was deleted at the end of Stage 0, as Stage 0.1 says to do, so its exact
matcher is not recoverable. What I could recover from its output is the shape of the match it
must have used: the record calls *abdiquer* ("abdicate" against "to abdicate (one's powers)"),
*abouler* ("roll along" against "to roll along a surface") and *acculer* ("corner" against "to
corner someone") verbatim, so a gloss sense counts as copied when an English sense *starts with*
it at a word boundary, not only when it equals it. With that rule the counts land within 25;
without it they land 750 away. I left the computation in the script rather than reading the
class out of the recorded file, because a script that can be re-run is worth more than a number
that matches a deleted probe, and because the only thing the class decides is which of two
adjacent judging instructions a borderline verb gets. 4,492 of the all-verbatim glosses lead
with the English entry's first sense and 114 do not; 26 are built only from senses tagged
dialectal, dated, rare or slang while a plain sense exists. The plan's figures were 4,484 and
47.

### 1.4, examples: the two broken ones, and twelve that only looked broken

**4 of 1,141 examples fail**, and the two the plan named are among them: *envisager* and
*représenter* both carry a sentence with no form of the verb in it, the neighbour of the one
that had the hit. *repérer* fails too, as a consequence: it shares *représenter*'s sentence, so
the shared-sentence check catches the same defect from the other side. The fourth is *faillir*,
whose token *failli* is not a form of the verb **according to the app**, because the app
conjugates the participe passé as *faillu*. That is 1.1's finding arriving through a second
door, and it is the sort of agreement between two independent checks that makes both more
believable.

The first run reported sixteen. Twelve were the check's fault, in three ways. A mined token often
carries the reflexive pronoun (*s'adressait*, *s'affaiblissait*, *s'isolèrent*) — the right thing
to highlight in the sentence, not a form of the verb, so it is stripped before the test. The
corpus files use the typographic apostrophe and the examples file sometimes the straight one, so
both are normalized. And `line` points at where the *sentence* starts, not where the token lands:
*déguerpir*'s Molière line 15751 begins a sentence that hard-wraps, and *déguerpisse* is on
15753. The check now searches a small window from the recorded line and counts the near misses
separately (there are two) rather than calling them failures. Finally, three example keys —
*haïr*, *ouïr*, *saillir* — are bare infinitives where the verb entries carry extra letters.
That is not a bug: `ExampleData.example(for:)` looks up the id and then falls back to the bare
infinitif, so one key serves both *haïr (France)* and *haïr (Québec)*. The check resolves keys
the same way the app does.

### 1.5, candidates: 14,345 sentences for 5,271 verbs, and 1,776 with nothing

**5,271 verb entries** need an example — the 5,186 with none plus the 84 Claude-authored ones,
give or take the entries that share an infinitive. They got **9,855 corpus sentences, 3,771
public-domain Wiktionary quotations and 719 translated English-Wiktionary examples**. 2,834
verbs have at least one corpus hit (the plan estimated 2,752) and 2,102 have at least one usable
quotation. That last number is lower than Stage 0's 2,338, and should be: Stage 0 counted verbs
with *any* public-domain quotation, while a candidate must also be a complete sentence with no
elision, no editorial parenthesis, and under 350 characters.

**1,776 verbs have no candidate at all** and will need an authored sentence. That is the real
size of the writing task, and it is a third of what `prompts/verb_pass.md` originally assumed,
which was the point of building the retrieval half first.

### 1.6, the shards, and a pilot that had to be restratified

The contract validates: 181 shards, all 6,330 entries present, each in exactly one shard, ranks
monotonic across files, every record carrying exactly the fourteen contract keys, every
candidate one of the three kinds. One field the contract names but does not define is
`author_needed`; it is set when the verb has no example and no candidate was found for it, so it
is exactly the 1,776.

The pilot needed rebuilding once. Built as the plan describes — canaries plus filler — it came
out as the top 105 verbs by rank, because every canary the plan names is a common verb. Those
verbs nearly all have examples already, so the pilot would have exercised the gloss task
thoroughly and the example-selection task barely at all. It now draws from three bands (ranks
1–35, 2000–2035, 5000–5035), one shard each, so a checking model meets a common verb with a full
English entry, a middle verb with a thin one, and a tail verb with no English entry at all. The
twelve canaries: five broken glosses (three swapped with another verb's sense, two misspelled),
the two examples with no verb in them, three candidate lists cut down to same-spelled nouns
(*pincer*, *neiger*, *doucher* — chosen by filtering on `build_tail_index.verbalness` scoring the
colliding present-stem form zero), and two quotations by authors who died after 1930
(*enthousiasmer*, *éprendre*). The homograph and post-1930 canaries are attached only to verbs
that actually need an example, since selecting one is the task they test.

Nothing is committed. `scripts/check_docs.py` is clean, and `git status` shows the eight new
tracked files, the `.gitignore` whitelist, `docs/project-structure.md`, this journal and the
plan.

## Stage A2 and decision 6 go into the plan (2026-09-20)

Reviewing the plan after Stage 1 turned up a gap worth more than the fifteen minutes it took to
find. Stage 1.1 produced 579 conjugation disagreements over 43 verbs, among them six real engine
errors, and the plan had nowhere to put them. The Stage 2 result contract is
`{ id, gloss, example, new_example, flags, notes }`. There is no conjugation field.
`build_skeptic_shards.py` gathers "every note", so a finding could ride along as free text, but it
would get no structured verdict, no band in `approvals.json`, and no applier: Stage 4's
`apply_verb_pass.py` edits `verbs.xml` as text and never touches `verbModels.xml`, which is where
several of these fixes have to land.

Threading a sixth task through four stages for 43 verbs would be the expensive way to fix that.
Stage A2 is the cheap way, and it has Stage A's own argument behind it: the pass should verify
against a correct engine. So A2 sits between Stage 1 and Stage 2, does the twenty verbs that need
doing, and re-runs Stage 1 afterwards.

That re-run is the part that decides the ordering. `conjugations.json` is the engine's own output,
and everything else in Stage 1 derives from it: the tier candidates are found by looking corpus
tokens up in it, and `check_examples` tests each shipped token against it. Fix a model and that
dump is stale, so the shards are stale. Thirty seconds of rebuild, but it has to happen before
6,326 verbs get judged and not after. The pilot is a different matter. I checked, and none of the
43 verbs is in a pilot shard, which is not luck so much as arithmetic: the pilot draws ranks 1–35,
2000–2035 and 5000–5028, and the affected verbs fall between. The pilot measures the model, not
the data, so it can run whenever.

Writing A2 meant reading the model definitions rather than trusting the audit's `kind` guesses,
and the reading changed the shape of the stage. `5-6` (vivre) already carries the *véc-* stem
alteration; it just applies it to the participe passé alone, so the passé simple and subjonctif
imparfait are built on *viv-*. `1-4` (peser) replaces the character two from the end, which is
right for *pes-* and wrong for *sevr-*, where the *e* is three from the end behind a consonant
cluster. That is why *sevrer* comes out *seère* rather than merely unaltered. `5-13` (absoudre)
is not broken at all: *absous* verifies correct, and it is *résoudre* that needs its own model for
*résolu*. And `parfumer`, at rank 1151, is modeled `5-1A`, which is *rendre*, so the app currently
conjugates *je parfums*, *parfumu*, *il parfumit*. That one is not a subtlety.

So the 43 split four ways: seven plain `mo` errors in `verbs.xml`, seven verbs behind five
definition errors in `verbModels.xml`, eight that need a judgement rather than a fix (*faillir*'s
*failli* against *faillu*, *luire*'s *luit* against *luisit*, *seoir* and *messeoir* generally),
and the rest either decision 6 or noise the audit predicts by construction. The acceptance
criterion is that every one of the 43 has a verdict, so I checked the section names all 43 rather
than assuming it; three defective verbs (*issir*, *gésir*, *bruire*) were covered only by a
blanket sentence and are now named, because a blanket sentence is not a verdict you can audit.

Decision 6 is the -eler/-eter spelling, and it is Josh's. The app spells twelve verbs the
traditional way (*déchiquette*, *ruissellerai*) and Wiktionary gives the 1990 grave-accent
spelling (*déchiquète*, *ruissèlerai*). Both are current; the Académie endorses both; the
rectifications kept the doubling for *appeler*, *jeter* and their compounds, which is exactly what
models `1-3A` and `1-3B` are named for. 252 of the audit's 579 rows are this one question. I wrote
three options with their costs and recommended adopting the rectified spelling for the twelve,
because it agrees with the reference the whole pass is built on and because the app already ships
the rectified *éclot* where Wiktionary gives *éclôt*. That mirror case matters more than it looks:
answering one and not the other leaves the app inconsistent with itself, which is worse than
either answer.

One correction to yesterday's entry and to the Stage 1 note in the plan. I wrote that the
-eler/-eter class covered nineteen verbs. It covers twelve: 252 rows at 21 rows a verb. Both are
fixed. *déficeler* and *briqueter* look like they belong to the class and do not. The app has
them on `1-1`, so it spells them neither way, and they need a model whichever way decision 6 goes.

Nothing is committed. `scripts/check_docs.py` is clean.

## Decision 6 taken: the rectified spelling (2026-09-20)

Josh took decision 6 the day it was written: adopt the 1990 rectified spelling for the twelve
-eler/-eter verbs. Recording it turned out to be worth more than a checkmark, because the obvious
question is what the twelve move *to*, and the answer is better than the plan guessed.

They move to `1-4`, which is *peser*, which is the model *mener* moved to in Stage A and the model
*relever* is about to move to in A2. Its alterations are `2,1,È` on the present stem and `4,1,È`
on the futur stem: replace one character, two from the end and four from the end. Simulating that
against all twelve plus *déficeler* and *briqueter* reproduces English Wiktionary's forms exactly,
every one of the fourteen. *il déchiquète* / *je déchiquèterai*, *il ruissèle* / *je ruissèlerai*,
*il markète* / *je markèterai*, through to *bêchevète*. So decision 6 costs fourteen one-line `mo`
edits and no new model at all.

I got the simulation wrong the first time in a way worth writing down, because it is the kind of
error that looks like a finding. I took the futur stem to be the infinitive minus its *r* and
counted four characters back from there, which produced *je déchiqèeterai* and twelve other
monsters. For a `1-1` child the futur stem is the whole infinitive: *peser* → *pèser* → *pèserai*.
Counting from the right end of the wrong string gives garbage that is plausible enough to
screenshot. The corrected run matches Wiktionary on all fourteen, and the check is in the plan so
the A2 session can re-run it rather than take my word.

The nice consequence is what it leaves behind. `1-3A` is named *appeler* and `1-3B` is named
*jeter*, and after A2 those two models should hold *appeler*, *jeter* and their compounds and
nothing else, which is exactly the set the rectifications exempted. A model named for a verb
ought to contain that verb's family. The plan now asks the A2 session to verify that and to
report anything left behind, because a verb still sitting on `1-3B` afterwards is either a
thirteenth member of this class the English extract did not cover or a verb the extract got wrong.
Either is worth knowing.

Decision 6 also settles the mirror case by itself. *éclore*, *enclore*, *déclore* and *forclore*
already ship the rectified *éclot* where Wiktionary gives the traditional *éclôt*, so the answer
there is no change, and after A2 the app is on the same side of the 1990 reform in both halves
of it. That was the argument for picking rectified in the first place, and it is now true rather
than aspirational.

Folding the decision through A2 shook out three things I had written carelessly. *amuïr* was in
the model-definition table, which was wrong: it sits on `2-1`, and `2-1` is right for a thousand
other -ir verbs, so losing the diaeresis is a verb error and belongs in the `mo` table. Its likely
target is `2-3B`, the Québec *haïr* model, because that is the variant keeping the diaeresis
throughout, where `2-3A` drops it for *je hais*. That asymmetry is visible in the audit itself:
*haïr (France)* is absent from it and *haïr (Québec)* is in it.

Second, the regular/irregular arithmetic is smaller than it looks. Only three model ids count as
regular — `1-1`, `2-1` and `5-1A` — so decision 6's twelve, moving `1-3A`/`1-3B` → `1-4`, are
irregular to irregular and change nothing. Neither does *parfumer*, which moves `5-1A` → `1-1`,
regular to regular, despite being the most broken verb in the set. The seven that do move the
split are the ones leaving `1-1` or `2-1`.

Third, I had written that A2's real work was "the twenty verbs in A2.1 and A2.2", which was never
true and was not true after the shuffle either. Counted properly: 8 plain `mo` errors, 12
decision-6 edits, 6 verbs behind 4 definition errors, 8 needing a judgement, 9 that are the app
being right or moot by construction. That is 43, and the plan now states the split so the A2
session can check itself against it rather than against a round number I liked the sound of.

Nothing is committed.

## Stage A2: twenty more wrong verbs, and a family that was never twelve verbs wide (2026-09-20)

Stage 1 diffed Conjuguer's whole conjugation table against English Wiktionary and came back with
579 disagreements over 43 verbs. Stage A2 is the session that adjudicated all 43. The plan said
they were not 43 decisions but 8 plain model errors, 12 spelling changes under decision 6, 6 verbs
behind 4 broken model definitions, 8 needing a judgement and 9 that were the app being right. That
arithmetic held exactly, which is the first time in this pass that a count written before the work
survived the work.

What came out: **twenty verbs corrected**, twelve respelled, four recorded as the app being right,
nine recorded as moot, three new models, one engine fix that the audit could not see, and a
paragraph of the plan that turned out to be wrong about the data rather than about a number.

### The twenty

Three of them matter to somebody. **vivre** is the forty-first most used verb in French and it
conjugated the passé simple on the présent stem: *je vivis* for *je vécus*, *nous vivîmes* for
*nous vécûmes*, and the same twelve forms wrong again in *survivre* and *revivre*. **relever**
(152) gave *je releve* and *je releverai*, which is the *mener* bug Stage A fixed, one verb it
missed. **résoudre** (398) had a participe passé of *résous*.

The rest are quieter. *parfumer* was filed with the -re verbs and produced *je parfums* and a
participe passé of *parfumu*. *jauger* and *gamberger* lost the e of *nous jaugeons*. *sevrer*
produced *je seère*, which is not a missing alteration but a broken one. *débriefer*, *déficeler*
and *briqueter* wanted a grave accent. *amuïr* lost its diaeresis in all 32 of its disagreeing
forms. *bouillir* gave the impératif *bouille* for *bous*. *faillir* gave *faillu* for *failli*.
*échoir* gave *échoyant* for *échéant*, the word in *le cas échéant*. And *seoir* and *messeoir*
were conjugated as though they were *asseoir*.

Three of those needed a diagnosis the plan had not written down.

**vivre needed the endings changed, not just the stem.** The plan named the stem correctly —
*véc-* rather than *viv-* — and stopped there. But *vécus, vécut, vécûmes* are the **u** passé
simple endings and model `5-6` carried `se="i"`. Changing only the stem would have produced
*vécis*. The fix is `se="u"` plus widening the existing participe alteration to `2,2,ÉC,xA,pp`,
and `xA` buys the subjonctif imparfait for free, because the conjugator resolves that tense
through the passé simple's person-number.

**bouillir was a deletion.** `3-2C` carried `2,2,ill,h2s`, which the plan read as "builds the
imperative on the infinitive stem". It is worse than that: it runs *after* `3,3,S*,r1s,r2s` has
already produced the right *bous*, and puts the *ill* back. The impératif reaches an `r2s` rule
because `Conjugator` applies an `indicatifPrésent(personNumber)` alteration when conjugating the
impératif for that person, which is a subtlety worth knowing before editing any model's `h2s`.
Removing the alteration is the entire fix.

**sevrer is the only verb of its kind.** Model `1-4` (peser) replaces the character two from the
end of the stem, which is the *e* of *pes-* and the *v* of *sevr-*. The plan asked whether any
other `1-4` verb has that consonant cluster. Checking all 85 verbs that sit on `1-4` after A2 —
the 69 that were there plus the 16 moved in — *sevrer* is the only one, so `1-4` is untouched and
`1-4A` re-indexes its rule to `3,1,È` and `5,1,È`. Same for *résoudre*: `5-13` keeps *absous* for
*absoudre* and *dissoudre*, and the rule is marked uninherited with the `N` flag that `5-8A` uses
for *dites*, so the new `5-13A` can supply *résolu* without running on a string the parent rule
has already chewed.

### The error the audit could not see

While reading *seoir*'s forms I noticed the participe présent of *asseoir*: `asseY/assOYant`. That
is not a stem alteration problem. `Conjugator` appended the *-ant* once to a stem that can carry
two alternates joined by a slash, so instead of offering *asseyant* and *assoyant* the app printed
one run-together word. Four verbs: *asseoir*, *rasseoir*, *seoir*, *messeoir*.

Stage 1.1 could not find this, and the reason is worth keeping. The audit splits an app form on
the alternate separator and accepts a match on **any** alternate, which is right for *pEUX/pUIs*.
Here that rule made *assoyant* match and the row never appeared. A checker that accepts any
alternate cannot notice that the alternates are malformed. Worse, `NousPrésentStemTests` had
pinned `asseY/assOYant` as an expectation, in a test written by hand to catch exactly this class
of bug in the *imparfait*, where the same helper gets it right. The imparfait splits and the
participe présent did not, and the test recorded the difference instead of objecting to it.

### The family that was never twelve verbs wide

Decision 6 said the twelve -eler/-eter verbs move to `1-4`, and that `1-3A` (appeler) and `1-3B`
(jeter) would then "keep only *appeler*, *jeter* and their compounds, which is what those two
models are named for". I wrote that sentence and it is wrong. The two models hold **104** verbs.
After the twelve leave, 92 remain: *atteler*, *ficeler*, *museler*, *épeler*, *étinceler*,
*feuilleter*, *étiqueter*, *épousseter*, and eighty-four more.

So why did the audit flag exactly twelve? Checking all 104 against the English extract's présent
third singular sorts them:

| Wiktionary's table gives | Verbs |
|---|---|
| the grave spelling only | 12 — exactly the twelve |
| both spellings | 48 |
| the doubled spelling only | 6 — *appeler*, *jeter*, *rappeler*, *rejeter*, *projeter*, *interjeter* |
| no conjugation table | 38 |

The instinct behind the sentence was sound: the six verbs the reference spells only one way really
are *appeler*, *jeter* and their compounds. What the sentence got wrong is that the model is not
reserved to them. Forty-eight verbs sit on it where Wiktionary offers both spellings and therefore
agrees with the app today, and thirty-eight more where it says nothing at all. Rectifying the
whole family would have contradicted the reference on forty-eight verbs and changed 1,932 forms on
no evidence, in order to satisfy a claim about what a model is named for.

Decision 6 was therefore applied to the twelve the audit names, plus *déficeler* and *briqueter*
from A2.1, and to nothing else. Whether the rest of the family should follow is a real question,
but it is a second decision with a different justification, and the audit does not force it. The
plan and the decision both carry the correction in place.

### Four verdicts of "the app is right"

The plan's A2.3 listed eight verbs as needing a judgement rather than a fix. Four ended in a fix
(*faillir*, *échoir*, *seoir*, *messeoir*) and four in the app being right, each for a different
reason, and the reasons are more interesting than the fixes.

***luire*** and ***reluire***. Wiktionary gives both passé simple paradigms for every person —
*luis*/*luisis*, *luîmes*/*luisîmes*, *luirent*/*luisirent* — except the third singular, where
only *luit* appears. A table that offers *luisis* and *luisirent* either side of a missing
*luisit* has a gap in it, not a judgement. No change.

***sortir (obtain)***. The `ex="obtain"` entry is the jurisprudence sense, *sortir son plein
effet*, which is a second-group verb used in the third person only. That is precisely what its
`2-1` and `dg="1"` encode. The English table covers the common sense, and seven of its 22 rows
land on the third person, which is exactly where the two senses part.

***clamecer***. The app gives *je clamèce*, Wiktionary *je clamece*. But the same `fr-conj-auto`
template gives *dépèce* for *dépecer*. The difference is a page parameter nobody set, not a
reading of French. *clamecer* rhymes with *dépecer* and takes its grave accent. Checking the
reference against itself is worth doing before believing it about a rare verb.

***éclore*, *enclore*, *déclore*, *forclore***. The app already ships *éclot* and Wiktionary gives
*éclôt*, which is the mirror of the -eler/-eter case with the sides swapped. Decision 6 settles
it: no change, and after A2 the app is on the rectified side of both halves of the reform. The
plan suggested widening 1.1's circumflex tolerance to o so this stops surfacing, and I declined.
The tolerance exists because the 1990 rectifications dropped the circumflex on **i** and **u**;
ô is not in that rule. Accepting ô wherever the app has o would stop being a 1990 rule and start
being a licence to miss a real circumflex error anywhere in the data, to save four lines in a file
that is read once per stage.

### What the re-run says

`audit_conjugations.jsonl` goes from 579 rows over 43 verbs to **87 over 14**, and all fourteen
are A2.3 or A2.4 verbs: 70 of the 87 rows are `defective_gap`, and the seventeen that are not are
the verdicts above. Nothing A2 fixed is still listed.

Two other audits moved, and both moves are confirmations rather than noise. `check_examples` went
from four failures to **three**: *faillir*'s shipped example had been failing because its token
*failli* was not a form of the verb *according to the app*, and the moment `ep` became `i` it was.
That is 1.1's finding and 1.4's finding turning out to be the same finding, found from opposite
directions.

And `build_candidates` lost six sentences — tier candidates 9,855 → 9,849, verbs with a corpus hit
2,834 → 2,832, verbs with no candidate at all 1,776 → **1,777**. The whole difference is
*trompeter* (five) and *niveler* (one), whose only corpus matches were the **nouns** *trompette*
and *nivelle*, which the traditional spelling made look like verb forms. Losing them is the point.
The tier pass finds example sentences by matching corpus tokens against the engine's own forms, so
a wrong form mines wrong sentences, and a verb that gains an honest zero is better off than one
holding five sentences about a musical instrument. This is the mechanical reason A2 had to run
before Stage 2 rather than after it.

### Counts, and one number nobody had listed

Seven verbs leave the regular models, exactly the seven the plan predicted, so the shipping split
moves from 5,217 / 1,109 to **5,210 regular / 1,116 irregular** of the same 6,326. *parfumer*
moving `5-1A` → `1-1` is regular to regular and the twelve decision-6 moves are irregular to
irregular, so neither touches it.

The plan listed the places that number lives: `IrregularityMetricTests`, both Info texts in both
languages, `docs/description.txt`. It missed one. `Info.irregularitiesText` also says the irregular
verbs are conjugated by "one of **ninety-two** irregular-verb models", and A2 adds three models, so
that is ninety-five now, in English and French. While in there I found that the French
`Info.valuePropositionText` still wrote the verb count as *6.326* with a period; Stage A's journal
records fixing that separator for *5 223* and it missed this one. A number in prose is a number
without a test, and it takes two passes to find them all.

The regenerated `VerbModelTests` diff is 180 added lines and six changed ones. The 180 are the
three new models. The six are `5-6` twice, `3-2C`, `4-11B`, `4-12` and `4-9AB`, and *absoudre*'s
test is untouched, which is how I know the `N` on `5-13` did what it was for. `EngineAuditTests`
grew from nine test functions to twenty-two. The whole suite passes at 274 tests in 23 suites.

*vivre*, *résoudre* and *seoir* were opened in the simulator: *je vécus … elles vécurent*,
*résolu*, and *il sied / elles siéent / il siéra / seyant*. The release notes for 2.3 now say
thirty-four verbs rather than fourteen, in both languages, with the twelve respellings in a
paragraph of their own that says plainly that both spellings are correct French.

Nothing is committed.

## The verb-pass pilot: three models, twelve canaries, and the one that told them apart (2026-09-20)

The pilot's job was to choose the model that will judge 6,326 verbs, and to do it before
spending a hundred subagents finding out. The plan's design was a set of canaries: plant
twelve known defects in 105 real verbs, run the same three shards on Sonnet 5, Haiku 4.5 and
Opus 5, and see which model finds them. Five glosses broken two ways (three swapped for
another verb's sense, two misspelled), the two shipped examples that contain no form of their
verb, three candidate lists cut down to sentences where the word is a same-spelled noun, and
two quotations by authors who died after 1930 and are therefore not public domain.

All three models caught all twelve. Every one of them. The canaries measured nothing.

That is worth saying plainly, because it is the pilot's most useful finding and it is not the
one the plan expected. A planted defect is a defect someone designed to be findable, and a
frontier model in 2026 finds them. Haiku 4.5 caught the same twelve Opus 5 did, with the exact
verdict on each — `typo` for *sng*, `wrong_sense` for *écrire* glossed "read", `verb_absent`
for *envisager*, all three homograph lists rejected, both Naudeau and Gide refused by death
year. If the pilot had scored only its answer key it would have concluded that Haiku is as good
as Opus and cost a twentieth as much.

### What actually separated them

Haiku rewrote the sentences it cited. Not many: five, out of the 28 it selected from candidate
lists. But the thing it did to them is the thing the whole corpus pipeline exists to prevent.
Flaubert's line 2337 of *Madame Bovary* reads "Un médecin d’Yvetot, avec qui dernièrement il
s’était trouvé en consultation, l’avait humilié quelque peu, au lit même du malade, devant les
parents assemblés." Haiku emitted "Un médecin d’Yvetot l’avait humilié quelque peu, au lit même
du malade, devant les parents assemblés." — tidier, shorter, better for a learner, and still
carrying `"source": "flaubert-madame-bovary-1857.txt", "line": 2337`. It is a quotation of a
sentence that does not exist. Four more it trimmed at one end, which is defensible editing and
still breaks the rule the agent definition states in as many words: copy the French verbatim,
because `source` and `line` are a citation. Sonnet 5 and Opus 5 each selected from the same
lists and altered nothing, zero of 26 and zero of 22.

The same split showed up in judgment. Three of the pilot's four flag audits are decidable from
the shard: *béer* and *neiger* carry a defective group the Wiktionary extract does not
corroborate, and *doucher* is marked pronominal where no sense is tagged so. In all three the
app is right, for the same reason each time: the app stores one value per verb, and the value
belongs to the sense the gloss leads with. *Neiger* is impersonal; English Wiktionary tags it so
and its only example is *Il neigeait.* Haiku changed all three, reasoning "the audit found no
marking in Wiktionary, so the app is wrong", which is reading the audit rather than the
evidence. Sonnet and Opus both left all three alone and said why. Across 105 verbs Haiku wrote
four notes; Sonnet and Opus wrote thirty-nine each.

So the acceptance criteria gained two items the plan did not have — no attributed sentence
rewritten, no quotation outside the public domain — and both are computed by
`score_pilot.py` from the shards, not from the answer key. They are the criteria a canary
cannot express, because the failure they catch is not a missed defect but an invented fact.

### A criterion that could not be scored

The plan also asked for "at most one false alarm among the correct glosses". Nobody can meet
it, and the reason is that the 100 non-canary glosses are not correct glosses; they are the
app's real data, and `lint_glosses.py` had already flagged seventeen of them before any model
saw a shard. Sonnet proposed fifteen unrequested gloss changes and they read like the point of
the exercise: *rendre* "render" → "give back, make", *équivoquer* "equivocate, æquivocate" →
"equivocate", *banaliser* "banalize" → "make commonplace, trivialize". Counting those as false
alarms would score the data, not the model. The rate stays in the report as a comparable number
— Sonnet 15, Opus 18, Haiku 6 — and it is out of the pass/fail set. Haiku's low number is not a
virtue here; it proposed fewer changes of every kind.

Between the two that passed, Sonnet 5 is the choice, which is where decision 5 already stood.
Opus 5's extra spend bought nothing measurable: the same twelve canaries, the same zero
rewrites, three more gloss proposals of the same character, and a marginally higher tendency to
write its own sentence rather than take one from the list (44 of 63 against 40). Opus stays the
skeptic, where the work is judging someone else's proposal rather than producing one.

### Two things in the harness that had to be worked around

The pilot could not be launched. `agentType: "verb-checker"` came back "Agent type
'verb-checker' not found", listing only the built-ins. The agent files had existed for four
commits. A brand-new minimal agent definition, created mid-session and retried minutes later,
was equally invisible, while `claude --print` in the same directory listed all four. So the
registry is read once at process start and this session predated `.claude/agents/`. Claude Code
2.1.278's documentation says agent-directory changes are picked up within seconds; here nothing
was, and there is no documented reload. The workaround was to run each of the three pilots from
a fresh headless `claude --print` process whose only instruction was to call the Workflow tool
once. That is genuinely a workflow with the real agent definitions, and it kept the pilot on the
plan's rails, but Stage 2 should simply start in a restarted session and check that the agent
resolves before it queues 181 shards. Josh exited and resumed right after the pilot, and both agents appeared in
the list at once, which confirms the diagnosis.

The second was the plan's premise that the workflow would paste each shard into the prompt. A
workflow script has no filesystem access, so "pasting" means the orchestrator reads the shard
first — 14.5 MB over Stage 2, into the one context the design exists to keep small. The agent
reads its own shard instead, exactly as `mine_examples.workflow.js` already does, and `tools:`
is `Read, Write`. That introduced its own hazard: the top-of-file shard is 8,832 lines and a
default `Read` stops at 2,000, so a shard can come back three-quarters missing with nothing to
show for it. The prompt tells the agent to pass a large explicit `limit` and to keep reading
to the closing brace, and all nine shards came back with 35 of 35. The failure is silent
enough that Stage 2 should verify the count per file rather than trust it.

`omitClaudeMd: true` did work, which is the other thing the pilot was meant to confirm.
`context_check` came back false in all nine shards, and grepping a subagent transcript for
"SwiftLint" and "ios-build-verify" finds only the two mentions the `context_check` instruction
itself contributes. The per-agent `model` override also beat the definition's own `model:
sonnet`: the transcripts record `claude-sonnet-5`, `claude-haiku-4-5-20251001` and
`claude-opus-5`.

### Two canaries that were announcing themselves

Building the pilot shards turned up a flaw in the canaries themselves. The three homograph
verbs were being written with `author_needed: true`, and that field means "no candidate was
found". *Pincer* has three candidates, *neiger* five. A model that trusts the field never has
to read the list, which is the only thing the canary tests. It stays false now. And the answer
key recorded no text for the two post-1930 quotations, only the author's name, so nothing could
check deterministically which sentence a model had chosen; it now carries `planted_text`,
`planted_author` and `planted_death_year`.

Rebuilding the shards also printed 1,766 verbs needing an authored example where the Stage 1
note says 1,776. A transposition in the note; nothing moved.

Nothing is committed.

## Stage 2 of the verb pass: the first 1,400 verbs, and a pause (2026-09-20)

Stage 2 is the full run of the verb pass: 181 shards of 35 verbs, each handed to a Sonnet 5
`verb-checker` subagent through `corpus/working/verb_pass.workflow.js`, in batches of 40. The
session first confirmed the two preconditions the pilot's correction notes insisted on. The
shard files are newer than `conjugations.json`, so they carry Stage A2's fixes. And
`verb-checker` resolved as an agent type, because Claude Code had been restarted since
`.claude/agents/` was created. No result files existed yet, so all 181 shards were pending.

The plan says to validate every result file against the contract but names no tool for it, and
`score_pilot.py` is wired to the pilot's three shards. So the first piece of work was
`corpus/working/validate_verb_pass.py`. It checks each result against its own shard rather than
merely parsing it: the right shard number, exactly the shard's ids once each and in order, the six
record keys, and the verdict vocabularies. The count check matters most. The pilot showed that a
short read of an 8,800-line shard produces a well-formed file with verbs missing from it. Anything
failing those checks counts as pending, and `--pending` prints the list the next batch should
take. Provenance problems are reported as warnings instead, since a re-run would not reliably fix
them: a selected sentence that matches no candidate verbatim, a quotation whose author died in
1931 or later, an authored sentence with the wrong source or a line number. Run over the pilot's
Sonnet results, it reported 3 of 3 valid and the same verdict counts `score_pilot.py` gives.

Batch 1, shards 1–40 (ranks 1–1,400), took 21 minutes and 3.8M subagent tokens. All 40 agents
returned, `context_check` was false in all 40, and all 40 files validated with 35 of 35 verbs. No
shard needed a re-run. The verdicts over those 1,400 verbs:

| Task | Counts |
|---|---|
| Gloss | ok 1,185 · style 102 · missing_primary_sense 72 · order 19 · wrong_sense 14 · typo 8 |
| Existing example | ok 960 · none 387 · wrong_sense 40 · mistranslation 6 · not_verbal 3 · verb_absent 2 · register 1 · wrong_form 1 |
| New example | tier 283 · authored 98 · wiktionnaire 23 · wiktionary_en 9 (987 verbs need none) |
| Flags | re: app_correct 14, change 5, unsure 2 · dg: unsure 9, app_correct 3, change 1 · ay: unsure 2, change 2 · ah: unsure 1 |
| Notes | 127 verbs carry at least one |

The agents counted 572 verbs carrying a proposed change. Per shard the figure climbs with rank,
from 3 or 4 near the top to 34 in shard 40. The glosses do not get worse down the list. What
changes is that the common verbs nearly all ship an example and the verbs past rank 1,000 mostly
do not, so each of those gets a `new_example`. The two examples Stage 1 found with no form of their
verb, *envisager* and *représenter*, both came back `verb_absent` with authored replacements. Some
findings are ones the pass exists to produce: *souffrir*'s gloss is the untranslated French
infinitive, *rédiger* is glossed "proofread" though it means draft, and *résoudre* leads with a
chemistry sense, "dissolve".

The warnings were the interesting part. Eleven of the 1,400 selected sentences matched no
candidate verbatim, against none in the pilot. Nine are the checker cleaning up scraper noise that
should never have reached it: a Wikipedia section heading glued to the front of a sentence
(`=== Manifestations culturelles === Le calendrier…`), a footnote number fused to a year
(`début 202014`), a stray leading `)` or `;`, a space before a comma. Two are real edits of a cited
sentence, both small. For *synthétiser* the checker dropped a parenthetical English name from
line 1587 of a public-health report, and for *licencier* it dropped a comma from a Wiktionnaire
quotation. Neither changes the meaning, but both still carry a citation to text they no longer
reproduce exactly. So the provenance rule held in spirit and bent in letter. The fix belongs
upstream: `build_candidates.py` should strip headings and footnote markers so a checker never has
a reason to edit. Meanwhile the warnings go to Stage 3 as provenance items.

Josh then asked for no further batches, so the run is paused at 40 of 181 shards. The plan's
Stage 2 carries a partial-progress note rather than a checkmark. Resuming is one command,
`validate_verb_pass.py --pending`, followed by the next 40 of its list. At batch 1's rate the
remaining 141 shards are about four more batches, roughly 80 minutes and 13M subagent tokens.
Nothing is committed.

## Cleaning the corpus candidates at the source (2026-09-20)

Batch 1 of Stage 2 left eleven warnings where a checker had tidied a candidate sentence while
keeping its citation. Nine of them were tidying junk that `build_candidates.py` should never have
passed along, so the fix went there rather than into the checker's instructions. A survey of
all 9,849 corpus candidates found five kinds of junk. Wikipedia section headings sat inline
(`===== Pakistan ===== Le Pakistan a été…`) in 145. Gutenberg's bracketed footnote calls
(`prétend[333]`) sat in 233, and a few candidates were a footnote's own text. Government reports
contributed footnote numbers fused to a year (`depuis début 202014`) or to a word
(`les Alpes37`). And 168 opened with a stray `)`, `»` or `;` left over from where the sentence
splitter started.

`clean_tier_sentence` removes all five. The word rule was the only delicate one, because the
same shape, letters followed by digits, is also `m3`, `dm3`, `km2` and `CO2`. Requiring four
letters before the digits keeps every unit in the corpus and catches every footnote but one,
`CO2/an6`, which stays. The year rule is limited to 2010–2029 for the same reason: `193281` is a
Dunlop patent number, not 1932 plus footnote 81. The first rebuild still left one candidate
starting `; ;`, because the pattern ate one mark and its space and stopped. It now repeats.

The rebuild changed only candidate lists: 506 verbs, 22 fewer corpus candidates, the same shard
membership and the same 1,766 verbs needing an authored sentence. Twenty of the changed verbs
sit in shards 1–40, which have already run. Their results stay valid, and the warnings there
fall from eleven to five, because the six clean-ups the checker made now match the cleaned
candidate exactly. What remains is two small real edits (*synthétiser*, *licencier*), one
heading written as plain text that no pattern can separate from prose (*baigner*), and two
Wiktionary sentences whose typography the checker corrected (*raser*, *gazer*). Those five go
to Stage 3. The pilot shards were left alone, so the pilot's record still describes what the
three models actually saw.

## Stage 2 resumed: 159 of 181 shards, and two defects found upstream (2026-09-21)

The verb pass resumed where Josh paused it the day before, at shard 41. The preconditions held.
The shards were newer than `conjugations.json`, and `verb-checker` resolved as an agent type. So
the session went straight to `validate_verb_pass.py --pending` and launched batch 2, shards
41–80, on Sonnet 5.

Batch 2 ran all 40 agents to completion. One file failed validation: shard 77 held 32 of its 35
verbs, missing *épandre*, *subjuguer* and *repositionner*. This is the silent short read the pilot
warned about. What's new is that the agent's own count didn't catch it. The prompt tells each
agent to count the verbs before it starts and again at the end, and this one did. It returned
`verbs: 32` and a note saying all 32 had been judged. It counted what it had read, not what the
file held. The validator compares each result against the shard itself, and that was the only
thing that noticed. Shard 77 went back into batch 3 and came out whole.

The batch 2 warnings pointed at a bigger problem. Batch 1 had left five provenance warnings after
yesterday's candidate cleaning. Batch 2 added 22, and they sorted into three groups. The largest
was harmless. A Wiktionnaire quotation often runs two or three sentences, the prompt asks for
"one complete clean sentence", and the checker kept one. Then came typography: an underscore
italic removed, a `--` turned into a dash. Two were real trims, *monder* keeping a subordinate
clause of a Theuriet sentence and *annoter* dropping two parentheticals from a report. The third
group was a single verb, *faner*. The checker had chosen a Flaubert candidate that stopped
mid-clause at "…suppliait le bedeau de lui laisser sonner", and returned the whole sentence, "…sonner
les cloches, pour se pendre de tout son corps à la grande corde et se sentir emporter par elle dans
sa volée." Lines 316 to 321 of the Gutenberg text confirm the completion is verbatim Flaubert, but
none of it was in the shard.

The cause was in `build_candidates.py`. `sentence_around` looked two lines either side of the
token and treated the edge of that window as a sentence boundary. Gutenberg texts are hard-wrapped
at about seventy characters, so any sentence longer than five lines was cut, silently, at one end
or both. A crude check (a candidate that starts lower-case or ends without terminal punctuation)
found 2,645 of the 9,827 tier candidates looking truncated, about one in four. The fix widens the
window to the paragraph, bounded by blank lines, up to eight lines either way. That is enough for
any sentence under the 350-character cap. A sentence whose boundary is still only the window's
edge is dropped rather than cut. Truncated-looking candidates fell to 717. What remains is an
older, different problem: dialogue split at an inner exclamation mark ("…! s’exclama son mari"),
list items, and headings. The checkers already reject those as fragments. Tier candidates fell to
9,348, and 46 more verbs now have no candidate at all, because their only hits had been fragments.
`author_needed` rose from 1,766 to 1,811.

Josh asked for the fix "when appropriate". The appropriate moment was between batches, because
rebuilding the shards rewrites every file and batch 3's agents were reading them. So the code
changed during batch 3, `candidates.json` was regenerated to measure the effect, and the shards
were rebuilt only once batch 3 had finished. Membership did not move: `candidates` changed in
1,693 verbs, and the 119 finished shards still validated. Their picks, though, were made from the
old lists. Forty-one of them now show up as provenance warnings, because they match an old
candidate, usually a truncated one, that no longer exists. They go to Stage 3 with the rest.
Re-running shards 1–119 on the clean lists would cost about three batches to repair 41 verbs,
which is Josh's call, not the pipeline's. Batch 4 (shards 120–159) ran on the rebuilt lists and
produced 14 warnings in 1,400 verbs, against 89 in the 2,765 verbs of batches 2 and 3.

The second upstream defect was a sentence, not a bug. Checker after checker (*infiltrer*,
*originer*, *adonner*, *magner*, *moucher*, *droguer*, *désertifier*, *chicaner*, *dévergonder*,
*autocensurer*) noted that Stage 1's pronominal audit contradicted the evidence in the same
record. The audit said "no sense tagged pronominal in either edition" while a pronominal sense sat
a few lines below. `audit_flags.py` was right about what it tested, which was whether *every*
sense is pronominal, since the app's `re` flag means pronominal-only. Its evidence string said
something stronger. It now says "neither edition tags every sense pronominal (some senses may
be; the app's entry is pronominal-only)". Stage 1.2 and the shards were rebuilt again, touching
only `audits` in 116 verbs. The checkers mostly reached `app_correct` anyway, for the right
reason, which says something good about them and something bad about the sentence.

One engine-bug note came back too. The *gésir* checker flagged garbled passé simple forms (*Jus*,
*Jut*, *gÉÜ*). Those rows are already recorded in A2.4 as `defective_gap`: defect group 17 hides
every tense but the présent, the imparfait and the participe présent, so no learner sees them.

The three batches took 35, 29 and 29 minutes and 4.3M, 3.6M and 2.9M subagent tokens. The cost
falls down the list because tail verbs carry less evidence. Josh reported 44% of a five-hour usage
window used partway through batch 3. After batch 4 he chose to stop, leaving the last 22 shards
(160–181, 770 verbs) for another session. Across the 159 finished shards, 5,565 verbs:

| Task | Counts |
|---|---|
| Gloss | ok 4,653 · style 427 · missing_primary_sense 211 · wrong_sense 132 · order 104 · typo 38 |
| Existing example | none 4,424 · ok 1,077 · wrong_sense 49 · mistranslation 6 · not_verbal 3 · register 3 · verb_absent 2 · wrong_form 1 |
| New example | authored 1,973 · tier 1,560 · wiktionnaire 757 · wiktionary_en 136 (1,139 verbs need none) |
| Flags | re: app_correct 98, change 37, unsure 14 · dg: unsure 22, app_correct 13, change 5 · ay: change 8, unsure 2, app_correct 1 · ah: change 2, unsure 1, app_correct 1 |
| Notes | 1,218 verbs carry at least one |

Past rank 1,400 almost no verb ships an example, so nearly every result proposes one, and
authored sentences overtake corpus picks. Among the gloss findings, *vulgariser* is glossed
"generalize" (confusing it with *généraliser*; it means popularize), *corner* "corner kick"
(every French sense comes from *corne*, horn), *sévir* carries the typo "rave" for "rage", and
*lutiner* "ease" for "tease". Warnings stand at 115, all provenance: 72 on corpus sentences, 38
on Wiktionnaire quotations, 4 on English-Wiktionary quotations, and one `ok` example verdict on a
verb with no example (*alourdir*). Nothing is committed.

## Stage 2 finished: the last 765 verbs, and a citation check the validator lacked (2026-09-21)

The last 22 shards (160–181) ran as one batch on Sonnet 5. Before launching, the session made
the usual checks. The shards were newer than `conjugations.json`, `verb-checker` was listed as
an agent type, and `validate_verb_pass.py --pending` printed exactly 160 through 181. The batch
took 13 minutes and 1.35M subagent tokens, against about 30 minutes and 3–4M for the 40-shard
batches before it. Every file validated on the first pass. No shard came back short, so nothing
was re-queued, and `context_check` was false in all 22. Stage 2 is complete: 181 of 181 result
files, 6,330 entries.

The tail of the frequency list looks different from the head. In these 765 verbs, 62 glosses
came back `wrong_sense`, about 8%, against 2.4% across the first 5,565. Rare verbs got less
scrutiny when the glosses were first written, and some were plainly glossed from a neighbour.
*côcher* (of a bird, to mate) carries "tick, cross", the gloss of the unaccented *cocher*.
*brasiller* was glossed as if it were *braser*. *postériser* was read through English
"posterize". *réassigner* was given the everyday sense of *assigner* when the word is legal
("reissue a summons"). Almost none of these verbs ships an example, so 574 of the 765 got an
authored sentence. Two checkers met historically loaded verbs, *enjuiver* and *ratonner*. Both
wrote a factual sentence and left a note on the word's history rather than skipping it. Stage 3
and Josh should look at those two by name.

The eight new provenance warnings looked like the familiar harmless kind: one sentence kept
from a multi-sentence Wiktionnaire quotation, and a typo in a quotation silently corrected
("près" to "prés" in *passementer*). One was not. *haricoter* had a single candidate, a Balzac
quotation from *Les Paysans* by way of Wiktionnaire. The checker copied it verbatim and labelled
it a tier corpus sentence from `moliere-oeuvres-t1.txt`, line 762. That line is a line of Molière's
dialogue about getting hold of a doctor's gown and ten pistoles. The citation was invented. The
validator only warned because the invented `kind` meant the text matched no tier candidate. It
had never compared a pick's `source` and `line` with those of the candidate it copied.

So the validator now does. A tier pick cited to a file or line other than its candidate's is a
warning, and so is a sentence whose text matches a candidate of a different kind. Run over all
181 shards, it found three more misattributions that had passed silently in earlier batches.
*cogner* cites Flaubert's line 12909 as Zola's. *abîmer* cites line 7548 of *Madame Bovary*,
another *abîmer* sentence, for one at line 717. *baigner* cites a Swiss environment report for a
sentence from a French transport report. *voguer* labels an English-Wiktionary quotation as
Wiktionnaire. That makes four wrong citations in 6,330 verbs, one of them fabricated. The rate is
low, but a wrong author in a dictionary app is a visible error, and the lesson is structural:
Stage 4 should take `source` and `line` from the matched candidate, never from the result
file. The same goes for the free-text `source` on Wiktionnaire picks, which the checkers wrote
five different ways.

A smaller finding: the `changes_proposed` count each agent returns means different things to
different agents. Some counted a filled-in example as a change and reported 35 of 35. Others
counted only their gloss verdicts, and two explained the ambiguity at length in their notes. It
only feeds the workflow's log line, so it was left alone. The counts that matter come from
`validate_verb_pass.py --counts`:

| Task | Counts (6,330 entries) |
|---|---|
| Gloss | ok 5,236 · style 519 · missing_primary_sense 221 · wrong_sense 194 · order 111 · typo 49 |
| Existing example | none 5,185 · ok 1,080 · wrong_sense 50 · mistranslation 6 · not_verbal 3 · register 3 · verb_absent 2 · wrong_form 1 |
| New example | authored 2,547 · tier 1,588 · wiktionnaire 863 · wiktionary_en 139 (1,193 need none) |
| Flags | re: app_correct 126, change 41, unsure 15 · dg: unsure 25, app_correct 13, change 9 · ay: change 10, unsure 3, app_correct 1 · ah: unsure 3, change 2, app_correct 1 |
| Notes | 1,325 entries carry at least one |

There are 125 warnings for Stage 3. Nothing is committed.

## Two loaded verbs get register labels (2026-09-21)

Two batch-5 checkers had written notes on the verbs *enjuiver* and *ratonner*. Both judged the
glosses accurate, and both flagged the words as loaded. Josh read the notes and chose labels
over removal. *enjuiver* was glossed "cause to become more Jewish", which is faithful to both
Wiktionaries but reads as neutral. The word's real use was almost entirely antisemitic,
Vichy-era propaganda among it. It now reads "(antisemitic) cause to become more Jewish".
*ratonner*, from the *ratonnades*, the attacks on North Africans around the Algerian War, now
reads "(historical, racist) engage in racist attacks". Neither Wiktionary entry in the shards
carried a register tag, which is why no checker could have proposed this as a gloss change. No
gloss in `verbs.xml` had carried a register label before. The labels go first, as in the
existing "(of a river) join, flow into…".

The checkers also wrote example sentences for both verbs, and those are still only proposals
for Stage 3. The *ratonner* sentence is the weaker one. Its "cette période sombre" has no
referent, and its "groupes armés" misdescribes who carried out ratonnades, often police or
civilians. The checker also passed over Wiktionnaire's second sense of the verb, cycling slang
for sitting in the slipstream without taking a turn at the front.

Josh then asked for a sweep of every checker note that called a verb offensive, vulgar or
loaded. Nothing else was loaded the way *enjuiver* and *ratonner* are, but two glosses were
misleading, and they were fixed directly the same way. *chiader* was glossed "defecate". No
Wiktionary supports that, and the likely cause is a slip from *chier*. The verb is slang for
working hard at something, and it now reads "work hard on, cram for an exam", as its checker
proposed. So a harmless word had been glossed as a vulgar one. *molester* read "molest, maul",
verbatim from English Wiktionary, and its checker left it as `ok`. But it added a note that in
current English "molest" usually means the sexual abuse of a child, where the French verb means
to manhandle or harass (Wiktionnaire: "Houspiller, maltraiter quelqu'un en paroles ou en
actions"). It now reads "manhandle, harass". That note is the kind of judgement a verbatim
comparison can't make, and it came from a checker that had no instruction to make it.

## Rescoping the skeptic pass before it runs (2026-09-21)

Checking whether Stage 3 could start in a fresh session turned up a mismatch of scale. The plan
budgeted a skeptic pass over "~1,000 changes". But its spec said to gather every proposed change
and every note, and Stage 2 had produced 7,698 of those: 5,137 new examples, 1,094 gloss
verdicts, 65 example verdicts, 62 flag changes and 1,340 notes. At 25 items a shard that is
about 308 shards on Opus 5, well beyond the four sessions Stage 2 needed on Sonnet 5.

Josh chose a narrower scope. The notes are not changes, since most explain a rejected candidate,
so they go into the report beside their verbs. The 2,590 corpus and quotation picks are checked
in code instead. The validator already confirms their text verbatim and now their citation, and
the public-domain rule is a death-year comparison. What a second model does best is judge text
that nothing external backs. So the skeptic gets the 2,547 authored sentences, along with the
1,093 gloss changes, 65 example verdicts and 62 flag changes: 3,767 items in 151 shards. The
accepted gap is that no second model checks whether a quoted sentence fits the glossed sense.

Three smaller holes were fixed in the plan at the same time. Stage 3 had no pending list or
validator, both of which Stage 2 had to invent mid-run, so `validate_verb_pass.py` is to gain a
`--skeptic` mode. The plan had the skeptic check death years "against `authors.json`", which
its own agent definition, limited to reading its shard, forbids. So each item now carries its
evidence, including the candidate list and conjugation rows an authored sentence is judged
against. And the shard builder is to read glosses from the live `verbs.xml`, so the *chiader*
fix made by hand today doesn't come back as a proposal.

## The skeptic pass (2026-09-21)

Stage 3 of the verb pass ran end to end in one session. Opus 5 acted as the skeptic over what the
Sonnet 5 checkers had proposed. `build_skeptic_shards.py` gathered the scope Josh had chosen that
morning: 1,093 gloss changes, 65 verdicts on shipped examples, 62 flag changes and 2,547 authored
sentences. That is 3,767 items in 151 shards of 25, exactly the number the rescoping predicted.
Each item carries its own evidence, because the skeptic may read nothing but its shard: both
Wiktionaries' senses, the checker's argument and notes, and for an authored sentence the whole
candidate list plus the app's conjugation rows for the sentence's token. The four batches took
about 25 minutes and 6.9M subagent tokens, half what the plan had budgeted.

The skeptic refuted 541 items, **14.4%**. It upheld 2,631 and marked 595 `partly`. The plan had
said to expect the shape of the earlier verb-history fact-check, which threw out 104 of 188
findings. That didn't happen, and the reason is the mix of items. Most of the authored sentences
were written for verbs with no candidate at all, so the skeptic could only check the grammar,
sense and translation, and it refuted 102 of 1,769. The sharper findings were elsewhere. Of the
778 sentences a checker wrote despite having candidates, 120 were refuted, usually because a
public-domain quotation or a complete Proust or Flaubert sentence had qualified all along and the
checker had misjudged it as truncated. Glosses fared worst: 277 of 1,093 refuted, led by `style`
rewrites (158 of 519) that swapped one correct gloss for another. Flags were refuted 28 times in
62.

One cheap deterministic signal did well. The shard builder looks up each authored sentence's
token among the app's own forms. For 16 sentences there was no match. Several used the doubled
spelling (*briquettent*, *dépaquette*, *bêchevette*) that decision 6 had just retired from those
verbs. The skeptic refuted 15 of the 16.

Three things went wrong or turned up sideways.

Agents dropped items again, as in Stage 2, but differently. Ten of 151 first attempts wrote a
file one to three items short. Telling each agent the true item count after batch 1 changed
nothing, and the evidence says why: these were not short reads. One agent summarized its verdict
on *décapiter* and then left that verdict out of the file it wrote. Another insisted its
25-item shard held 24. The validator caught every case, and a re-run fixed it.

The skeptics also applied a house rule where it doesn't hold. Decision 3's curly apostrophe is
the gloss style, but 81 `partly` verdicts on example sentences cite straight apostrophes. Every
one of the 1,141 shipped examples uses the straight one. The report tags those items so Josh can
treat an apostrophe-only objection as an upheld.

The most useful finding was about quotations, which weren't skeptic items at all. A skeptic
noticed that one candidate's author "died in 1919" yet wrote a book in 2017, and others found
death years of 1561 and 1763 against editions of the 2010s. The public-domain rule compares a
death year and nothing else, so a Wikidata namesake or a translation passes it. Checking the
picks for the same pattern found 73 Wiktionnaire quotations printed more than twenty years after
the author died. Most are honest reprints. But "Michel Lévy, d. 1875" turns out to be credited
with a Photoshop manual, and the list includes French translations of Wilde, Washington Irving
and Lima Barreto, whose words belong to the translator. Those 73 now carry a `late_edition`
status and stay out of the approvals file until a human has looked. The real fix is in
`authors_overrides.json`.

`build_report.py` wrote `docs/verb-pass-report.md` (3.3 MB, so read it in an editor) and
`approvals.json`, which has 5,690 entries: every upheld or partly item, and every clean pick. The
plan said to include upheld items only. But 294 of the partly items are glosses where the skeptic
agreed something was wrong and named the fix, so they are in the file with a `value` field Josh
can fill. Stage 4 waits on his decisions. Nothing is committed.

Later the same day, the two namesakes went into `authors_overrides.json` as unresolved.
Wikidata's Michel Lévy is the nineteenth-century publisher, and every other reference that names
him is an imprint line ("Michel Lévy frères"). Wikidata's Paul Denis is a historian who died in
1918, while every quotation credited to a Paul Denis dates from 1999 to 2024. A draft triage of
the 73 late editions sorts them into 65 reprints to accept, 5 to reject and 3 to check. The
five rejects are the two namesakes and three modern translations. The Brandes translation
survives: it was published in 1823, so its translator cannot have lived to 1931. The screen
also missed two translations among the picks that carry no edition year, Tolstoy and Plato.
Those are flagged too.

`approvals.json` came out at 32,924 lines, and Josh asked how to edit it. Nobody should read
that file line by line. Most of it can be settled by rule. The 2,467 clean corpus and quotation
picks have already been checked in code, and the 1,954 upheld authored sentences below rank 1,500
are the tail the plan meant to approve by category. So the `defaults` block now accepts both,
and a new `review` decision holds the five doubtful quotations out of that sweep. That leaves
1,347 items for a human: all 816 gloss changes, every `partly` verdict, the flags and existing
examples, and the top-rank authored sentences. `build_review_page.py` puts them in a local page,
one card at a time with both models' reasoning, driven from the keyboard. Its exported
decisions merge back into `approvals.json`. One thing surfaced along the way:
`build_report.py` had been regenerating `approvals.json` from scratch, so a rebuild would have
silently reset every decision to pending. It now carries decisions, values and notes over.

## The false "disk full" banner goes quiet (2026-09-21)

For weeks, Bash calls in this repo kept coming back with "the temp filesystem … is full (0MB
free) … ENOSPC", and compound commands kept losing their tail end. Both were Claude Code
harness bugs on this Intel Mac. Bun's darwin-x64 `statfs` returned a block size of 0, so every
empty-output failure was explained as a full disk (#65166). Separately, the injected
`grep`/`find` shadow functions could kill Apple's bash 3.2 mid-command (#62642). CLAUDE.md
grew a section warning future sessions not to believe the banner.

Revisiting #65166 today showed it auto-closed as stale and locked, with no fix recorded. Yet on
Claude Code 2.1.278 the reproduction, `sh -c 'exit 7'`, now prints a plain `Exit code 7`. The
binary bundles Bun 1.4.3, which presumably carries Bun's upstream `statfs` fix. The shell
snapshot no longer shadows `grep` or `find` at all, and `$SHELL` has since moved to Homebrew
bash 5.3, which the truncation bug never affected. So both symptoms went away without either
issue saying so. The warnings came out of CLAUDE.md, project and global, since every session
loads those files and a fixed bug is dead weight there. This entry is the record. If the
banner ever returns, it is still false: it means an empty-output, non-zero exit, not a full
disk.

The workarounds got the same audit. The PreToolUse hook that prefixed every Bash command with
`unset -f grep find rg` had nothing left to remove, so it is gone. The `--allowedTools
Grep,Glob` flag in the `claude` alias turned out to matter for a different reason than the one
it was added for: without it, the native build drops the built-in Grep and Glob tools and
shadows `grep`/`find` with shell functions instead. Those functions ran five compound loops
under bash 5.3 without truncating anything, so the flag stays for the tools, not as a guard.

## A parenthesis that earns its place (2026-09-27)

Early in the verb-pass review, the *déposer* card proposed trimming "put down (set down), lay
down" to "put down, lay down". Both models agreed. The checker called "(set down)" a gloss of
the gloss, and the skeptic said it marked neither register nor region, which is all decision 3
allowed parentheses for. Josh pointed out what both had missed. A bare "put down" also means
"insult" in English, and "(set down)" is exactly what rules that reading out.

The rule itself was the problem, and it had been applied everywhere. A sweep of the skeptic's
reasons found 148 gloss verdicts leaning on it. Many `partly` verdicts wanted a fix that removed
the very parenthesis that tells the reader which sense is meant: "pick up (the phone)", "shoot
(an arrow)", "clear (a table)", "cancel (a stamp)". The checker used such parentheses all the
time. The skeptic, holding the written rule, objected to them all the time.

Decision 3 now allows a parenthesis that names a short object or field to fix which sense of an
ambiguous English word is meant. A parenthesis that only defines a word with one likely reading,
such as "drain (to remove the liquid from something)", is still out. The checker and skeptic
agent definitions, the plan and the review instructions all say so. Nothing is re-run. Instead
the change copies the fix for the skeptic's apostrophe mistake. `build_report.py` marks the 118
upheld or `partly` gloss items whose reason cites the old rule with `"parenthesis": true`, and
the review page has a **parenthesis rule** filter and chip for them. The detection is a regex
over the reasons, tuned so that sentences approving a register or region parenthesis don't
count. It is a triage aid, and each card still needs a human read.

## Wiktionary's tags are not a verdict on a dead verb (2026-09-27)

The next card that stopped Josh was *issir*. The app glosses it "leave, exit, go out, get out,
escape, produce". The checker proposed "descend from, derive from". Its reasoning looked
careful. Wiktionnaire tags "Sortir" obsolete but leaves "Venir ensuite dans la lignée"
untagged, and the shipped example, Flaubert's "un homme issu de lui", uses that sense. So the
checker filed the gloss as `missing_primary_sense`. The skeptic caught one slip, that "derive
from" rests on a sense also tagged obsolete, and suggested "go out, leave (archaic), descend
from".

Josh's objection went deeper than either model's. *Issir* is no longer in use apart from its
past participle. When it *was* in use, it meant leave and go out. The untagged sense is the
adjective *issu de*, not a use of the verb anyone conjugates. The app conjugates every form of
*issir*, and a learner who meets *il ist* or *issirent* in an old text needs the meaning it had
then. Treating the tags as an oracle got that backwards. Wiktionary's tags describe
present-day usage. For a dead verb they tag every real sense obsolete and leave only the
fossil, so a rule that moves untagged senses first puts the fossil in front.

A sweep of the gloss cards for verbs whose senses are mostly tagged obsolete or archaic, and of
the defective verbs, found one more of the same kind. *Ester* ("appear in court, be, stay,
remain, stand") would have shrunk to "appear in court", the meaning that survives in *ester en
justice*. There the skeptic had already proposed "appear in court, be (archaic)". *Chaloir* is
a near miss: the proposal drops only "heat", which neither source supports. Everything else the
sweep found either only reordered senses or concerned verbs still in use.

The checker and skeptic definitions, the plan's Stage 2 text and the review instructions now
carry an exception. A verb out of use as a whole that survives only in a fossil form keeps the
senses it had in use. The fossil sense may be added, but it never replaces them. Only two cards
turned on this rule, so the review page gets no new filter this time.

## False friends, long glosses, and a fresh start on the review (2026-09-27)

The *fabriquer* card proposed "make, manufacture, fabricate" in place of a bare "fabricate", and
I first misjudged it. I argued that the skeptic was wrong to call "fabricate" misleading, since
Wiktionnaire lists "Inventer" and the verb's own Proust example fabricates a genealogy. Josh set
it straight. In English the main sense of "fabricate" is "make up, invent to deceive". In French
it is "manufacture". A bare "fabricate" confuses an English speaker, whatever secondary senses
the French verb has.

That exposed a gap in the whole pass rather than one bad card. The checker judged a gloss copied
from English Wiktionary on which senses it kept and in what order. It never asked whether an
English word would mislead. So a false friend copied verbatim looked correct, and most never got
a card. A quick hand list found five: *assumer* "assume", *supporter* "support", *sanctionner*
"sanction", *gratifier* "gratify" and *introduire* "introduce". *Sanctionner* shows how the
blind spot works. The checker did propose "sanction, punish", and the skeptic refuted it because
both English senses begin "to sanction".

These became the first **added** cards. The new tracked file `corpus/working/added_glosses.json`
holds gloss changes no checker raised, and `build_report.py` turns each into a
`gloss:added|<verb>` item that no default decides. Then four Opus subagents swept all 6,326
glosses for the same defect, each reading an infinitive and its gloss and nothing else. They
returned 116 hits. Checking each one against the Wiktionary evidence left 56 new cards and 10
suggestions for verbs that already had a card, which show on that card as a note. The other 50
were either fixed already by an existing card or not false friends at all. For example,
*maronner*'s "maroon" is Wiktionnaire's first sense. The good finds range from the everyday
(*fixer* "fix", *nommer* "nominate", *exposer* "expose", *délivrer* "deliver") to the obscure
(*cémenter* "cement", *grossoyer* "engross", *fritter* "fritter"). A few current glosses were
simply wrong words that happened to look alike, such as *remémorer* "memorize", *célébrer* "put
a belt around" and *brouter* "gaze". Existing cards already fixed those.

Josh also dropped the rule that a gloss be short enough to read aloud, two or three senses at
most. *Réaliser* made the case: its eight live senses, including "direct (a movie)", had been cut
to "carry out, achieve, realize (become aware)". Length is no longer a defect in the agents, the
plan or the review instructions. The `definition_like` lint no longer counts words, though it
still flags definition phrasing. As with the parenthesis rule, the review page marks the 189
cards whose reasoning leans on length.

With three rules changed in one day, Josh decided to start the review over. The page now stores
decisions under a new localStorage key, so it opens clean without anything being deleted.

Josh's retrospective verdict was that he should have looked more closely at the subagents' work
before letting them process every verb. The pilot did exist, but it was graded against an answer
key written under the same house style. So it measured whether the models followed the rules,
not whether the rules were right. Every problem found today is of that kind: a rule applied
faithfully and at scale. The parenthesis ban, the read-aloud limit and the tag-driven sense
order all came from instructions, not from model misbehavior. The lesson for the next pass is to
put a sample of the pilot's actual proposals in front of Josh as review cards before the full
run, since a person reading twenty real changes catches a bad rule faster than any grading.

## Stage 4 of the verb pass: applying the review, and a copyright hole one stage upstream (2026-10-01)

Josh finished reviewing `approvals.json` and Stage 4 applied it. `corpus/working/apply_verb_pass.py`
resolves each item's effective decision (its own, or the `defaults` rule for its task and rank
band), applies the accepted ones, and writes target values rather than toggles, so a second run
changes nothing. That property earned its keep within the hour. The first rerun, meant only as an
idempotence check, overwrote the run log with an empty one, and a later fix needed the data
regenerated from HEAD. Both were cheap because rerunning is safe.

The counts. **853 glosses changed**: 504 upheld by the skeptic, 286 `partly`, and 63 added ones
(the 61 hand and false-friend cards, plus two below). **27 verbs changed flags**: 23 move between
pronominal and plain, which carries the auxiliary with it for six, *hachurer* gains its aspirated
h, *cafter* stops being defective, and *pleuvoter* and *pleuvasser* become third-person-only. The
defective count is now 73. **4,818 examples were added or replaced**: 1,545 corpus sentences, 850
Wiktionnaire quotations, 100 from English Wiktionary (92 editors' usage examples and 8 public-domain
quotations), and 2,323 sentences Sonnet 5 wrote, 29 of which replace a flawed shipped example.
Twelve flawed examples were removed and six retranslated. **5,918 of the 6,326 verbs now show an
example**, against 1,141 before. 2,406 of those sentences are Claude's own, so for the first time
the app's examples are more than a third AI-written, and the credits and App Store copy now say so
rather than calling them all "real, properly sourced writing".

### Cards the rules could not apply

The review page's contract was simple: accept applies the proposal, or your value if you typed one.
A handful of accepted cards had nothing to apply. Fourteen existing-example cards agreed an
example was flawed but carried no English fix and no accepted replacement. Asked, Josh chose to
drop twelve of those examples and keep *détacher* and *cingler*, whose newly accepted glosses now
cover the sentence's sense. On *agir* and *développer* he had typed a gloss into the example card,
"act, be about" and "deploy, unfold, develop, code". The fix he meant was to widen the gloss so the
Proust sentence fits, not to replace it. Yet he had also accepted the authored replacements. He chose
the gloss and Proust. Four defect-group cards were accepted without the group id the instructions
asked for. *cafter*'s evidence was unambiguous (clear it). *pleuvoter* and *pleuvasser* follow their
sibling *pleuviner* into group 22. *rassir* stays as it is, because nothing in the evidence says
which of its forms are attested. Each answer went into `approvals.json` as an explicit decision with
a note, so the script never has to guess.

### What the candidate builder threw away

The most important finding was a hole one stage upstream. The plan's public-domain rule (decision 2:
quote only authors who died before 1931) was enforced on Wiktionnaire quotations, which carry an
author. English-Wiktionary candidates carried none. Reading the accepted picks, I noticed a
sentence about Kim Jong Un sacking officials and another about Sinéad O'Connor's social media, which
are not usage examples anyone writes. The kaikki extract has a `ref` for each, here *Le Figaro*
2021 and *La Presse* 2024. `build_candidates.py` kept the text and translation and dropped the
`ref`, so the checkers saw anonymous sentences, the validator saw a verbatim match, and Josh's
`pick: accept` default, which rested on "an author who died before 1931", let them through. 45 of
the 137 accepted English picks were quotations, among them Houellebecq, Virginie Despentes, two
Astérix albums and Édouard Louis.

The apply script now looks every English pick up again. With no `ref` it is an editor's usage
example, CC BY-SA, and ships credited to Wiktionary. With a `ref` it ships only if it is on a
hand-checked list of eight public-domain quotations (Corneille, Hugo, Flaubert, Verne, Rollinat,
Boylesve, Cervantes in Viardot's 1836 translation, and the *Mercure de France* of 1782), credited
like the Wiktionnaire ones. The other 37 are left out, and their verbs wait for a later pass. The
real fix belongs in `build_candidates.py`, which should carry the reference forward and apply the
same rule it already applies to the French edition. The plan records that, and the new
`docs/wiktionary-quotation-sources.md` records the rule, the extracts, the attribution formats and
every quoted author.

### The app and the copy

`ExampleSource` gained three cases instead of the plan's one: `.wiktionnaire` and
`.wiktionaryQuotation`, both parsed from `<prefix>|author|title|year` and shown as "— Honoré de
Balzac, « La Cousine Bette » (1846), via French Wiktionary", and `.wiktionaryExample`. A year later
than the author's death is dropped, since it is a reprint's (five Daudet stories are cited from an
edition of 1974). A new `ExampleSourceTests` suite pins the parsing and checks that every shipped
example resolves to a known source. A tenfold larger example set had one side effect on the widget.
The Verb of the Day pool was "verbs with an example", so it would have gone from mostly common verbs
to nearly all of them, and lock screens would mostly show verbs like *abcéder*. At Josh's choice it
is now the top 1,500 ranks with an example, 1,458 verbs.

Updating "every verb count" found two that had been wrong for a while. `Info.defectivenessText`
opened "Sixty-five French verbs are defective" in both languages, though the app had counted 72
since the 2026-09-04 cleanup, which checked the value proposition but not this article. And the plan
expected an example count in `Info.valuePropositionText` that was never there. It has one now,
matching the App Store description. The plan's suggestion that the credits begin acknowledging
Wiktionary as the source of the glosses turned out to be moot, because the credits' second paragraph
already does.

In the simulator, *ficher* shows its Hector Malot quotation with the new attribution, and *rendre*
reads "give back, return, make" where it said "render". The same screen showed the risk Stage 3
accepted when it left pick translations unreviewed: Malot's "Moi, monsieur le préfet" became "Well
now, inspector". About 2,500 pick translations have had no second reader.

Builds, the full suite (279 tests), `xmllint --valid`, the collation check, `check_docs.py` and
strict SwiftLint all pass. Nothing is committed.

## Stage 5 goes into the plan: the 408 verbs still without an example (2026-10-01)

After Stage 4, Josh asked whether 37 verbs lacked examples. The real number is 408, and Stage 4
caused only 48 of the gaps: the 37 copyrighted English-Wiktionary quotations it skipped and the 11
flawed examples it dropped. The rest were filtered out before the review ever saw them. The skeptic
refuted 219 authored sentences, so they never reached `approvals.json`. 53 picks carried provenance
warnings and were left out by design. And 83 verbs never got a proposal at all, which nothing in
Stages 2 or 3 noticed, because a null `new_example` is valid under the result contract.

Stage 5 in the plan takes those verbs through the same check-then-skeptic flow with what the first
run taught. It fixes `build_candidates.py` so English-Wiktionary quotations keep their authors and
face the public-domain rule. It builds shards from the live glosses, since an example must fit the
gloss that ships. Each shard records the prior failed attempt, the contract no longer accepts an
empty proposal, and the skeptic reads every item, picks included. Following the lesson of 2026-09-27,
the first two shards go to Josh as review cards before the rest run. It has not run yet.

## Stage 5 of the verb pass: 409 verbs, every one with a proposal, 371 standing (2026-10-02)

Stage 5 took the 409 verb entries that still had no example after Stage 4 through the pass a second
time, and it ran through everything short of Josh's review in one session. Josh asked for the newer
models where the plan named older ones, so the checkers ran on Sonnet 5.5 and the skeptic on Opus
5.5. The subagent transcripts confirm both. The workflow passes the aliases `sonnet` and `opus`,
which now resolve to the 5.5 models. Authored sentences are credited "Claude (Sonnet 5.5)".

### Fixing the copyright hole at its source

Stage 4 found that English-Wiktionary quotations reached the checkers without their authors, so
Houellebecq and *Le Monde* passed as anonymous usage examples. The fix went where the plan said: the
candidate builder now keeps each example's `ref`, and an `english_citation` parser in the author
builder reads the kaikki reference into author, title and year. The references are messier than
the French ones. They have dates like "2021 May 2", "1913–1927" and "(Can we date this quote?)",
quoted article titles in the author's slot, and two kinds of translator credit the syntax cannot
tell apart: "in Louis Viardot, transl." is Cervantes in French, and "in Agnes Kinloch Kingston,
transl." is Verne in English. Rather than guess, a translated quotation now needs the translator
dead before 1931 as well as the author, which is how the hand overrides already treat a writing duo.
All 37 quotations Stage 4 had to skip fail the new rule, and 15 public-domain ones survive as
candidates (Corneille, Flaubert, Hugo, Proust, Lamartine, Cervantes in Viardot's French).

Resolving the new names hit a cost the cache was supposed to remove. The Wikidata cache is keyed by
the exact batch of names, so adding 164 names reshuffles every batch and misses the cache for all
6,000. The author builder gained `--extend`, which resolves only the new names and merges them in.
An offline dry run of it promptly wrote the 164 new names into the table as "no match", which would
have hidden them from the real run. I restored the backup and noted the trap in the plan.

### The verb list, and the pilot

`list_missing_examples.py` rebuilt the plan's table of why each verb lacked an example. It matched
exactly: 219 refuted authored sentences, 83 with nothing proposed, 53 picks with provenance
warnings, 37 copyrighted quotations, 12 removed examples and 5 rejected picks. Each verb's shard
entry carries that failed attempt as `prior`, and the prompt tells the checker not to repeat it.
The contract changed too: a null proposal now makes a result file invalid, which is how 83 verbs
slipped through Stage 2 unnoticed.

Two pilot shards went to Josh as cards before the rest ran, the habit from 2026-09-27. The cards
showed one pattern he could have changed: picks run long, a median of 162 characters against 83 for
the shipped examples, because the prompt takes the first qualifying candidate rather than the
shortest. They also showed classical verse with its line breaks run together, three sentences in
the *étoient* spelling, and an explicit Zola line for *baiser*. Josh kept the prompt as it was. The
app already ships 534 examples over 200 characters and about 360 La Fontaine and Molière lines.

### The run

All twelve check shards were valid on the first try, 409 of 409 proposals, with no trimmed or
re-cited sentence: 264 authored, 145 picked. The skeptic read every one, picks included, since Stage
4 had shown an unread pick translation turning Malot's "monsieur le préfet" into "inspector". It
refuted 9.3%, where Stage 3 refuted 14.4%. The skeptics said why in their own notes: many picks
were the very candidates the Stage 3 skeptic had named when it refuted an authored sentence, so the
second attempt had been half-written by the first refutation.

Reading the picks paid off. Eleven of the fourteen `partly` picks are clean citations with a bad
translation. Zola's slang *laver* ("sell off") had become "wash", *les jours de noce* "wedding
days", and Bloy's *le chien populaire* "the popular dog". That is a fair sample of what the 2,495
pick translations Stage 4 shipped unread probably hold, and it strengthens the case for the later
pass the plan already lists. The refutations had a second lesson. At least ten of the 38 say the
sentence is right for the French verb and the *gloss* is wrong: *panneauter* glossed "put in a cold
frame", *empatter* "buttress", *cocotter* "yap". No example can fix those, so they wait for a gloss
pass.

The whole stage cost about 1.8M subagent tokens and under twenty minutes of agent time, against
Stage 2's 15M. The report is `docs/verb-pass-report-stage5.md`. The decisions live in a separate
`verb_pass/stage5/approvals.json` with its own review page, so nothing here can touch Stage 4's
files. 371 verbs have an example standing for review, and 38 stay without one, whatever the review
decides. Nothing is applied and nothing is committed. 5.6 runs after Josh reviews.

### Stage 5b: a second try for fourteen (2026-10-02)

Josh asked why 38 verbs still had no example. The answer was that Stage 5 gives each verb one
attempt, and the refutations sorted into five kinds. Thirteen blame the gloss, so no correct
sentence can fit until the gloss is fixed. Eleven rest on references too thin to confirm any usage.
The fourteen cheapest got a second try before his review: wrong forms, candidates the skeptic had
named that the checker passed over, and defective picks. They ran as a thirteenth Stage 5 shard, with
the refuted proposal and its reason as the new `prior`. The report counts each verb by its latest
attempt. Eleven of the fourteen now stand, including the Zola, Racine and La Fontaine lines the
first skeptic had pointed to. *arriérer*, *insoler* and *déparler* failed again, and two of those
look like gloss or flag problems in disguise: *insoler* is marked pronominal-only in the app while
its only reference sense is transitive. 382 verbs now have an example waiting for review, and 27 do
not.

### Stages 5c–5e: an example for every verb (2026-10-02)

Josh wanted the remaining 27 addressed before he reviewed, so that every verb could have one. They
needed two things the pass had not had: better evidence, and permission to touch the gloss.

The evidence came from CNRTL, whose JSON API returns the TLFi, both recent Académie editions,
Littré and the Wiktionnaire in one call, plus concordance snippets. A small fetcher took 27 verbs at
one request every three seconds and cached every answer. The dictionaries settled questions the
Wiktionary extracts could not. *pacquer* means packing salted fish into barrels, not "pack".
*panneauter* means setting nets for rabbits, not using a cold frame. *jabler* means cutting the
groove that seats a barrel's head. For those verbs the gloss was wrong, so no example could ever
have passed. One shard was allowed to propose a gloss with its example, and the skeptic judged both.
22 gloss fixes stand.

Then the examples failed in a way nothing earlier had shown. Handed dictionary text, the checker
paraphrased it. *rapiner* became the Académie's "Cet intendant rapine sur tout ce qu'il achète"
with the steward renamed, and the skeptic refuted it as a copy twice over. A rule against
paraphrasing a dictionary fixed most of them. The last four needed a nudge written from the evidence
itself. Littré calls *s'insoler* a learned term, so the sentence moved from a gardener to a doctor
advising convalescents. The Académie says *rentrayer* is *rentraire*, which is tapestry repair, not
the torn coat two attempts had mended. After four retry shards, every one of the 409 verbs has an
example standing.

The dead battery mid-run was a useful test. The skeptic agent kept going while the session was
gone, finished 25 minutes later and wrote a valid file. The rerun I launched to replace it was
stopped before it wrote anything, and the transcripts showed which agent's Write landed. The
original's summary had miscounted its own verdicts, which is one more reason the validator, not
the agent, is the count.

### The Stage 5 review, and what "accept" would have shipped (2026-10-02)

Josh reviewed all 432 Stage 5 cards in one sitting and accepted them. Merging his decisions turned
up a gap in the review page's contract. It said that accepting a `partly` card without typing a
value applies the checker's proposal unchanged. For 29 cards that proposal is exactly what the
skeptic had flagged: Zola's slang *laver* translated as "wash", *les jours de noce* as "wedding
days", a sentence dating destalinization to after 1956. Nobody reviewing 432 cards retypes 29
translations, so the default would have shipped the errors. I drafted each fix from the skeptic's
own wording, Josh approved the list, and they went in as values. Two needed a different sentence
altogether, because the verbatim French carried a text edition's artifacts ("-- ", "soeur") or a
missing *se*. The skeptic had already named the replacement candidates. Stage 5.6 now has three
more things to do than the plan first said: apply 23 glosses, honor a pick's corrected
translation, and swap two picks for the candidates named in their values.

## Stage 5.6: an example for every verb (2026-10-02)

Josh's review left 432 accepted items, and applying them took one new mode in the script that
applied Stage 4. `apply_verb_pass.py --pass-dir corpus/working/verb_pass/stage5` reads Stage 5's
approvals, takes each verb's latest attempt across the seventeen shards, and writes the same files
Stage 4 wrote. It refuses anything odd rather than guessing: a task Stage 5 never had, an accepted
item that is not the verb's latest attempt, an item the skeptic refuted. The first dry run applied
everything and skipped nothing. 23 glosses changed and 409 examples went in: 266 written by Claude,
95 from the corpus, 41 Wiktionnaire quotations and 7 from English Wiktionary. With them, every one of
the 6,326 verbs has an example sentence. Before the verb pass, the app had 1,141.

Two details needed care. The approved fixes for *ricaner* and *envenimer* swap in a different
candidate, the one the skeptic had named. The script finds it by the fields Josh's value gives,
the file and line for Zola, the author for Gustave Aimard, and then runs it through the same
provenance check as any other pick. Neither the swapped sentences nor *adjectiver*'s corrected one
had a matching token, so the script now takes the first word built on the verb's stem. The app
never reads the token, but the data should not lie.

The second was a trap in the order of the stages. *liquider* and *bretter* had their glosses
changed in Stage 4 and again in Stage 5. Stage 4's script writes target values, so running it
again, which it was built to allow, would have quietly put the Stage 4 glosses back. It now defers
to Stage 5 for any gloss or example Stage 5 accepted, and says so. Its dry run still changes nothing.

The English-Wiktionary fix from 5.1 showed up in the result. Stage 4 had to skip 37 English
quotations because their authors had been stripped out, among them *limoger*'s *Le Monde* piece.
Stage 5's candidates carry their authors, and *limoger* now ships a Proust line from *Le Temps
retrouvé*, credited on screen as "— Marcel Proust, « Le Temps retrouvé (À la recherche du temps
perdu) », via Wiktionary". The 1927 edition year is dropped because Proust died in 1922.

The counts moved everywhere they appear. The credits, the Info text, the App Store description and
the release notes now say every verb has an example rather than "nearly every". The Wiktionary
quotations rose from 858 to 900, Claude's examples from 2,406 to 2,672, and the glosses changed by
the verb pass from 853 verbs to 874. The provenance manifest's author table was built by hand in
Stage 4. I regenerated it from the shipped examples, after checking that the method reproduced
the old table exactly: 187 authors and 850 quotations then, 193 and 891 now. Racine and Riccoboni are
among the new names. The suite passes, the docs check is clean, and nothing is committed.

## Half a *Chanson* (2026-10-02)

Josh asked for the least-used verb with a *Chanson de Roland* example. It is *embroncher*, rank
6,141, with one example. He called it a hapax, and the raw Oxford text says otherwise: the verb
occurs four times, as *embrunchet*, *enbrunket*, *enbrunchet* and *enbrunchit*, always of a head or
face bowed or a helmet drooping. My first guess was that the scribe's spellings had defeated the
matching. The real reason was bigger. `corpus/grokked/chanson.md`, the hand-built edition the app's
*Chanson* examples are generated from, stops at verse 2033. The full treatment paused at laisse CLI on
2026-06-05, at Oliver's death, and never resumed. Every verb's *Chanson* examples come from the first
half of the poem, and the whole Baligant episode is missing.

I also took back a claim. I had flagged that a third of the examples carry a line number one lower
than the raw file's, and the June ledger explains it: a folio marker takes a numbered row, and the
edition uses Bédier's numbering. The ledger leaves one puzzle open. The raw file and Bédier agree
again by the poem's last line, 4002, so the offset closes somewhere in the second half, and nobody
has found where.

Josh asked for a plan rather than a patch. `prompts/chanson-second-half-plan.md` settles the
numbering first, grokks laisses CLII–CCXCI in workflow batches checked in code, audits the new Old
French heads (the build script currently drops an unknown head without naming it), runs a skeptic
over every line the app will show, and then regenerates. *embroncher* with four examples is its
acceptance case. The June prompt now points to the plan, since its paths had gone stale.

## The other half of the *Chanson* (2026-10-02)

The plan said to settle the numbering before grokking a line, and that turned out to be most of the
interest. The ledger's rule was "Bédier = raw − 1 from laisse CIII", and the plan assumed the offset
closed somewhere in the second half. I fetched two independently numbered texts, Bédier's own
edition on French Wikisource (margin numbers every fifth verse) and Mortier's on Bibliotheca
Augustana, and aligned the raw file against them by content. The offset closes in the *first* half.
Bédier prints "1388-9" against one conflated verse, Mortier numbers a lost line after 1665, and the
raw file numbers a stray verse at 1823, "(Morz est Turpin le guerreier Charlun)", that both editors
leave unnumbered. Net effect: the raw file is exact from 1824 to the end, and `chanson.md` had been
one or two below Bédier from verse 1389 on. So the claim I took back in the last entry was right
after all. *embroncher*'s first example is verse 2019, not 2018, and laisse CLI ends at 2034. The two
references agree at 106 anchors in that stretch, and the TLFi later supplied six more for free: it
cites Roland verses by Bédier number under *appendre*, *ressortir*, *manœuvrer*, *bondir*,
*défouler* and *arraisonner*, and every one matched. I renumbered the first half (numbers only, two
lost lines becoming numbered lacuna lines, the stray verse becoming a comment), and wrote
`corpus/working/chanson_source.py` to hand the agents the second half already in Bédier's numbers.

The grokking ran on Sonnet 5.5, at Josh's choice: fourteen batches of about ten laisses, in three
waves, because a workflow script cannot read files and the checks had to run between waves. Each
wave took about four and a half minutes. The checker compared every verse with the source byte for
byte, and nothing ever failed that test. What it caught were bracket problems. Two rare verbs
(*tressuer*, *ressaillir*) were given as bare lemmas the dictionary lacks. One new verb borrowed the
spelling of a known head: *luer* "smear" < *lutare* would have filed a line under *louer* through
the existing *luer* "pay" < *locare*. Twice, two batches invented different heads for the same new
verb. The spelling-variant screen over-fired on short heads (*orer* ~ *aorer*, *agier* ~ *guier*), so
reviewed heads went on an accept list. No batch needed a rerun; seven tokens were fixed by hand.

The new half brought 63 Old French heads the descendants table had never seen. Previously the build
script would have dropped them without a word, counted as synonym-only. It now has a `--dry-run`
that names them. 27 attach to a modern verb (*estoner* → étonner, *nagier* → nager, *guaitier* →
guetter, *trespasser* → trépasser), and the evidence sits in each row's note.

The skeptics, also Sonnet 5.5, read the 1,793 second-half lines that attach a verb. They upheld
98.4%, partly upheld 1.3% and refuted 0.3%. Every one of the 29 complaints was right. The best
caught a speaker the translation had reversed (Roland addresses Turpin at 2137, not the other way
round), a preposition *ad* read as *avoir*, and two comparatives ("farther than a crossbow can
shoot") flattened into equalities. A rate that high made me suspicious, so I probed in code for bare
lemmas sharing no stem with their verse. That turned up two misses the skeptics had upheld: the
adjective *enclin* filed under *incliner*, and *espandre* under *répandre* rather than its true
descendant *épandre*.

The result: `chanson_examples.json` goes from 3,057 examples on 332 verbs to 5,983 on 432, and 100
verbs get their first *Chanson* example. (The last of those examples comes from fixing a first-half typo,
`reclamer` for `réclamer` at 2014, which Josh asked for along with the release-notes paragraph.) In the simulator *embroncher*'s sword button now cycles
through four verses, 2019, 3505, 3645 and 3816. The credits name both translators: Opus 4.8 for
verses 1–2034, Sonnet 5.5 for 2035–4002. Nothing is committed.

## Planning etymologies for the other 5,325 verbs (2026-10-03)

`Etymologies.json` covers 1,001 of the 6,326 infinitives, so 5,325 verbs have no etymology card.
The plan to fill them is `prompts/etymology-tail-plan.md`. Before writing it, I measured what the
local Wiktionary dumps already hold, and the numbers changed the plan's shape. French Wiktionary
has an étymologie for 5,050 of the missing verbs and English Wiktionary has one for 3,742. Only 132
have neither. But the texts are short: the median French one is 40 characters, and about 2,270 are
transparent derivations like *retraduire*, "De traduire avec le préfixe re-". The original
pipeline's two paragraphs of 120–220 words in each language would mostly be padding for those, and
padding is where invention creeps in.

So Josh chose tiers. Derivations and thin-evidence verbs get one paragraph; verbs with a real
history keep two. He also asked for reuse. The writer of *retraduire* receives *traduire*'s
existing entry and a card for *re-*, and rewrites the chain in its own words. That led to a
build-time affix library, written and skeptic-checked once before any verb, since a card for *dé-*
(389 verbs) or *re-* (252) gets reused hundreds of times. Reuse also forces an order: 412 bases are
themselves among the missing verbs, so a wave pulls a missing base forward and holds its
derivatives back a wave.

The other decisions: offline evidence first, carried in each shard, with web lookups only for
gaps, and claude-in-chrome when a site blocks WebFetch; Sonnet 5.5 for every subagent, from agent
definitions with `omitClaudeMd: true`, so each brief has to carry the em-dash rule itself; skeptics
for the two-paragraph tier only; and a 100-verb pilot to measure the cost before Josh sets the wave
size. Each wave is one session, and Josh decides after each one, based on his five-hour usage,
whether to run another. One risk is flagged for the pilot to measure: the file should grow from
2.5 MB to roughly 8–10 MB, and the app decodes both languages of it on first use.

## The etymology pilot: 91 verbs, and a length rule nobody had measured (2026-10-03)

The first session of the etymology tail ran stages 0 through 3 of `prompts/etymology-tail-plan.md`:
the evidence file, the affix library, the wave tooling, and a 100-verb pilot.

The evidence builder reads the raw Wiktionary dumps and parses each missing verb's étymologie into a
formation. The first parse looked fine until *ficher* turned up as a derivative of *fiche*. French
Wiktionary lists the étymologies of all homographs in order, and *ficher*'s third one, for a
different sense, says "Dénominal de fiche"; *fiche* is also an app verb, the variant infinitive, so
the wave tool would have written *fiche* first. The parser now stops at the first text that names an
older source. English "X + Y" analyses needed the same care: a link deep in a chain ("from Old French
es- + garer") and the glosses beside it had produced bases like *heed*.

The affix library came out at 57 cards for 87 allomorphs. The plan gave the affix skeptic only Read
and Write, which meant it could not open the URLs the writers cited, so the writers recorded a short
quotation from each source and the skeptic judged against those. It upheld 27 cards, fixed 29 (most
often an example that the card's own pitfalls called a fossil, like *médire* or *poursuivre*), and
refuted *-ier*: no source describes a verb-forming *-ier* at all. The agent definitions were also a
lesson. Claude Code reads `.claude/agents/` at session start, so the first launch died in 27 ms with
"agent type not found". The types appeared at the next turn without a restart.

Before the pilot, Josh pointed out that the *ester* worked example, carried over from the original
pipeline, broke the rules it was meant to teach. It called *rester* "*re-* + *ester*" (it is Latin
*restāre*, as the app's own *rester* entry says), it called English *stay* a cognate "through the same
root" (it is a loan from an Anglo-Norman form of *ester*), and its first paragraph was 48 words. That
example now teaches the fossil-prefix trap instead of committing it.

The pilot itself cost 14 Sonnet agents, 2.5M tokens and at most 5 points of Josh's five-hour window.
The first validation rejected a third of the rich entries for paragraphs under 90 words, and the
measurement that settled it took one line: the 1,001 shipped entries have a median first paragraph
of 76 words. The plan's "120–220 words a paragraph" had been copied from the old prompt and never
checked against what that prompt actually produced. The floor is now 50.

The more interesting failure was the skeptics. The writers added PIE roots and word families from
memory, as the original pipeline's writers did with the web. Two skeptics read "no cited source" as
"unsupported" and cut nine entries to stubs, removing facts that are standard and correct (*choir*'s
*chute*, *échéance* and *chance*). The other five kept plausible claims. Shipping the stubs would have
given some of the most-used verbs the thinnest cards in the app, so they were deferred, and the
sourcing policy is now Josh's call: cite or omit, judge by plausibility, or carry more evidence
offline. In the end 91 entries merged, the app shows them correctly, the projected 10 MB file decodes
in 65 ms on the simulator, and the widget check turned up an older bug, where a snippet that ends in
a quoted gloss loses its closing quote. The proposal for wave 1 is 900 verbs.

After reading the report, Josh kept the workflow as it is: the skeptic caught about one real error in
every five rich entries (a miscopied PIE root, a wrong French word, a disputed origin told as fact),
and its verdicts apply themselves, so there is nothing to referee. He asked for two fixes instead. The
shipped *ester* entry now carries the corrected text, and the widget's snippet truncation keeps a
closing quote that follows the cut period and never cuts inside a quotation, which repairs the 65
existing snippets that ended inside an open “ or «.

## Etymology wave 1: 858 verbs in fifteen workflows (2026-10-03)

The first full wave of `prompts/etymology-tail-plan.md` asked for 900 verbs, and the selection came
back richer than the pilot had predicted. The pilot's cost model assumed a third of the remaining
verbs would need two paragraphs; the 900 most used of them were 54% rich by the heuristic, because
the head of the list is where the Latin and Frankish verbs live. The estimate went from 31 points of
Josh's five-hour window to about 40 before anything launched.

The session keeps a workflow under ten agents, so the wave ran as fourteen workflows of four shards
each, writer and then skeptic, back to back. Each took four to five minutes. That speed was the
surprise: the whole wave of 114 Sonnet agents finished in about 75 minutes, and it cost 22.7M tokens
and 36 points, under the revised estimate. Writers demoted 132 heuristic-rich verbs to one paragraph
when the evidence held nothing beyond a bare Latin source, so 356 entries shipped in two paragraphs and
544 in one.

The pilot's nine deferred verbs led the wave, and all nine merged this time. They carried a `history`
note saying a skeptic had cut them for uncited claims, and the writer of their shard read it as advice:
it wrote four of them as one plain paragraph that no skeptic would need to cut. The skeptics' habit
did not change, though. Again some cut every claim beyond the shard, and 34 rich entries ended up below
the 50-word paragraph floor, so they are deferred to lead wave 2. Two skeptics also refuted verbs outright
(*ménager*, *ressusciter*, *celer*, *jeûner*) on the ground that the shard's one line left nothing to
build on once the uncited family and cognates were gone. None of the four was refuted for a wrong fact.

Three writers gave up on verbs that are plain derivations, *réorganiser*, *épauler* and *empiler*, because
neither Wiktionary had an étymologie for them. The plan reserves such lookups for the orchestrator, so I
fetched each verb's TLFi entry through `fetch_cnrtl.py`, one request each, and reran the three in two
tiny shards. That turned up a small bug: `merge` would have let the original shard's "skipped" record
shadow the rerun, so a rerun shard now wins. *Épauler* was a good reminder of why the evidence matters:
its *é-* looks like a prefix and isn't, since the verb is *épaule* + *-er*.

After the merge I read the 88 French sentences the passé composé check flagged. Most were resultative
perfects ("le français a gardé") or false hits, but eleven narrated a single past borrowing ("l'anglais a
pris", "est venu par le français") where the brief asks for the passé simple, and I fixed them by hand.
`Etymologies.json` now covers 1,950 of 6,326 verbs at 4.0 MB, all 282 tests pass, and 4,376 verbs remain.
The next 1,200 are 41% rich, so a 1,200-verb wave should cost about 46 points.

## Choosing the etymology sourcing policy (2026-10-03)

After wave 1, Josh handed me the question the pilot had left open: what may an etymology claim
without a citation? The data from two waves pointed one way. Every skeptic catch that improved an
entry was a wrong fact. *Préface* was listed as a relative of *prédire*, *exaspérer* was put in the
*acerbus* family, English *grin* was called a descendant of a Frankish verb, and a PIE root was
miscopied. A skeptic finds those by knowing better, not by asking for a source. "No source cited," on
the other hand, had produced nothing but losses: 35 deferred and 4 refuted entries whose cut material
was standard and right.

So the rule is now a fence rather than a blanket. The verb's own chain, its dates and attestations
still come from the evidence. Textbook background, meaning the Latin source's parts, the French words
sharing the root and the well-known cognates, may stand uncited if the skeptic judges it correct.
Reconstructions, dates, attributions, sense-development stories and anything contested still need the
evidence or a cited URL, because those are where memory has actually slipped. Invented color is cut as
before. Requiring citations for everything would have put a web lookup behind every rich verb, and
adding the dump's related-terms lists as evidence would have meant builder work for a gain the fence
mostly gives for free.

Two mechanical changes follow from it. A skeptic no longer refutes an entry for being thin; it returns
the supported core as one paragraph, and `merge` now ships that as a short entry by default instead of
deferring it. And the deferred and refuted verbs, which lead wave 2 at Josh's new size of 1,200, carry
history notes that describe the new rules. The old notes would have steered their writers toward
one-paragraph entries.

## Etymology wave 2: 1,200 verbs in forty minutes, and the words "general knowledge" (2026-10-03)

Wave 2 of `prompts/etymology-tail-plan.md` took the next 1,200 verbs, with the 35 deferred and 4 refuted
verbs from wave 1 at the head. The 68 shards ran as seventeen workflows of four, as before, but this time
two were in flight at once. The whole wave, reruns included, took forty minutes of wall clock against
wave 1's seventy-five, and it cost 39 points of Josh's five-hour window (3% to 42%) and 24.3M tokens.
Every one of the 1,200 verbs merged. `Etymologies.json` now covers 3,150 of 6,326 verbs at 5.4 MB, the
282 tests pass, and 3,176 verbs remain.

The first surprise was the API. Seven writers in two workflows died three or four minutes in with "529
Overloaded". Before rerunning anything, I looked at their results files, and six were complete. The
writers had finished the work and failed while reporting it. The workflow script already had a
`skipWrite` switch, so those six shards went straight to their skeptics, and only one writer reran.

The second was length. Wave 1 rejected three entries for falling under the paragraph floors; this wave
rejected sixty, mostly rich first paragraphs of 38 to 49 words. Leaving them for wave 3 would have meant
writing them again from nothing, so `reshard` gained a `--revise` option. It hands the writer its own
failed draft and the reason it failed, with instructions to revise rather than restart and never to pad.
All sixty passed on the second try, in five small shards that also carried the five verbs writers had
skipped for lack of evidence. For those I fetched one TLFi entry each, plus the TLFi entries for the base
nouns *robe* and *dalle*, since *enrober* and *daller* make little sense without them.

The third surprise was the one that mattered for readers. The writer brief told writers to label textbook
background "general knowledge" in their `notes`. About sixty-five of them put the label in the entry
itself: "a point of general knowledge not given in the shard", « relève de la culture générale », « les
sources du dossier ». The skeptics mostly let it pass, because it is not a wrong fact. It is the pipeline
talking to itself in front of an app user. I stripped every instance from the merged texts, partly by
pattern and partly by hand, and the same sweep turned up four wave-1 entries with the same leak (*gâter*,
*mutualiser*, *brouiller*, *insulter*). The validator now flags this vocabulary, and both briefs say the
entry text never mentions the shard, general knowledge or the skeptic.

The writers have taken the sourcing fence to heart, perhaps too far. They demoted 226 heuristic-rich verbs
to one paragraph, the skeptics cut 27 more down to one, and only 264 of the 1,200 shipped in two
paragraphs. No skeptic refuted anything. On the passé composé check, 19 of 114 flagged French sentences
narrated a single past borrowing or influence ("l'anglais a pris", "est entré en français") and went into
the passé simple; the rest were resultative perfects.

The next 1,600 verbs are 30% rich by the heuristic. At this wave's per-tier costs that is about 45 points,
under the 60% cap, and two waves of that size would finish the list. The catch is the 132 verbs with no
Wiktionary evidence at all, which gather at the tail and will need a web lookup each.

After reading the report, Josh said he wants more two-paragraph entries, and confirmed 1,600 for wave 3.
The low share was the writer brief's doing. It told writers to demote a verb "when there is nothing more
to say" and described the second paragraph as the story of a sense, which needs a source, so a writer
holding a one-line étymologie concluded there was nothing to say. Yet the two-paragraph entries that
already ship mostly fill the second paragraph with the root's family: the French words sharing it, the
learned doublets, the cognates, the verb's modern senses. The sourcing rules allow all of that uncited.
The brief now says so outright, keeps a verb of Latin, Greek or Frankish descent in two paragraphs even
on one line of evidence, and asks for a specific reason to demote. The skeptic brief calls that shape
the house style. Wave 3 should cost about 50 points instead of 45 as a result.

## Etymology wave 3: two paragraphs again, and a window that reset (2026-10-03)

Wave 3 of `prompts/etymology-tail-plan.md` took the next 1,600 verbs, from *déménager* at rank 1051 down
to about rank 4,700, plus a few bases pulled forward, and merged 1,599 of them. `Etymologies.json` now covers 4,749 of 6,326 verbs at 7.3
MB, the 282 tests pass, and 1,577 verbs remain. The one verb left out is *chouiner* ("to whine"). Neither
Wiktionary nor the TLFi has an etymology for it, and the rule is that no entry beats an invented one.

The wave was a test of the brief change Josh asked for after wave 2, when only 22% of entries shipped in
two paragraphs. The old brief told writers to demote a verb "when there is nothing more to say", and a
writer holding a one-line étymologie took that literally. The new one keeps a verb of Latin, Greek or
Frankish descent in two paragraphs and fills the second with the root's French family, its doublets
and its cognates. It worked. Writers kept 84% of the heuristic-rich verbs rich, and 394 shipped in two
paragraphs: 86% of the heuristic-rich count, against wave 2's 51%. As a share of all 1,599 it is only
25%, because this stretch of the list is mostly transparent French derivations like *déménager* and
*rétrécir*, which have one paragraph's worth of story. The skeptics still cut 42 entries to one
paragraph, and again refuted nothing.

The run itself was uneventful: seventy-nine shards in twenty workflows, two in flight at a time, and no
529s this time. Josh's five-hour window stood at 44% at launch, which left little margin for a wave the
model priced at 50 points. So I paused at the halfway mark to ask. The reading was 65%, twenty-one points
for the first forty shards, and the wave continued. By the end the window had reset to zero, so the
wave's full cost can only be estimated. The first forty shards used 47% of the workflows' tokens, which
puts the whole wave at about 45 points. That is 0.86M tokens a point against wave 2's 0.62M, partly
because writers read more per verb than before.

Ninety-four entries failed the length check, against sixty in wave 2, and went back to their writers
with their own drafts attached. Re-sharding them turned up a latent bug. `reshard` named its shards `r80`
and up by default, and `merge` takes the later shard's record when a verb appears twice. Sorted by name,
`r80` comes before `s01`, so the rejected first draft would have shadowed its revision. Wave 2 had
dodged this by passing `--prefix s`. I caught it before launch and made `s` the default.

Twenty-two verbs came back skipped or flagged. Most were plain derivations whose Wiktionary pages lack an
étymologie (*pilonner*, *veiner*, *complimenter*), and two were spelling variants that only redirect
(*ariser*, *recéler*). For each one I fetched the TLFi entry with `fetch_cnrtl.py`. For *contre-manifester*,
which the TLFi lacks, I used the Académie's ninth edition. All but *chouiner* merged from the revision
shards. The skeptic for one shard left *égailler* out of its verdict file, so I checked that entry against
the TLFi myself, date by date, and upheld it.

The sweep for pipeline talk found less than in wave 2, but not nothing. Twelve sentences ended with a
parenthetical "(general knowledge)" or « (connaissance générale) », as if the writer were footnoting
itself, and six said "the shard's sources". All are gone. Hedges like "the sources do not say how the
sense developed" stay, since about three hundred shipped entries use them and a reader takes them at
face value. Of 136 French sentences the passé composé check flagged, twenty narrated a single past event
(« l'anglais a pris », « la réforme de 1990 a soudé ») and went into the passé simple.

What is left is 1,246 verbs the heuristic calls short, 233 rich and 98 with no evidence at all. At this
wave's rates that is about 44 points, so the proposal is to finish in one wave, launched early in a
fresh window, with the 98 evidence-less verbs as the main uncertainty.

## Etymology wave 4: the last 1,571 verbs (2026-10-03)

The fourth wave was meant to be the last, and it was. Josh opened it in a fresh window at 1% and chose
to run all 1,577 remaining verbs at once. `select` took 1,553 of them. The other 23 were derivatives
whose bases were in the same wave (*décrépir* waits for *crépir*, *rengainer* for *engainer*), and the
base-first rule pushes such a verb to the next wave. With no next wave planned, that rule needed a
workaround. After the first pass I ran `merge` once, which put the bases into `Etymologies.json`, and
then resharded the derivatives into the rerun shards with their bases' entries attached. Three
derivatives (*débucher*, *désenverguer*, *renvider*) had bases that were themselves being revised, so
they waited for a final one-shard round. `merge` overwrites by verb, so running it several times is
harmless, as long as the hand fixes come after the last run.

The main pass was seventy shards in eighteen workflows, two in flight at a time, then fifteen rerun
shards in five more: 161 Sonnet agents with no failures, in about forty-five minutes. The usage reading
at the end was 47%, so the wave cost 46 points against an estimate of 44, about 0.79M transcript tokens
a point.

The surprise was the skips. Wave 3 had 22. This wave had 87, because writers in perhaps half the shards
met a verb with no evidence and skipped it without searching, writing "evidence none, web not tried"
in their own summaries. The brief tells them to go to the web for exactly these verbs. Rather than
rerun shards and hope, I fetched each verb from CNRTL with `fetch_cnrtl.py` and built the lookups from
the cached answers. One pattern needed handling. The TLFi often has no article of its own for a rare
verb and files it under its noun (« Mot issu de l'entrée LAITON »), so the lookup builder follows that
pointer and adds the noun's étymologie: *laitonner* gets brass's Arabic and Turkish history that way. Fifteen verbs
needed a direct check instead. Most were spelling variants whose real entry is elsewhere in the
app (*kifer* for *kiffer*, *snifer* for *sniffer*, *poutser* for the Swiss *poutzer*), and a few were
transparent *entre-* compounds whose Wiktionary pages say only « Étymologie manquante ». 82 merged.
Five verbs had no etymology in any of those sources: *cafeter*, *chougner*, *dégober*, *déhotter* and
*blistériser*. With wave 3's *chouiner*, that left six verbs of 6,326 without one, and Josh wanted
all of them done. The plan was to use the browser, since Le Robert and the slang dictionary Bob refuse
WebFetch, but the Chrome extension was not connected, and a web search found what was needed anyway.
The Académie's tenth edition added *chouiner* in June 2026, derived from *ouin ouin*, the noise of a
child crying, and lists *chougner* as its variant. The *Dictionnaire des régionalismes de France* has a
full article on *déhotter*: Old French *hot*, “obstacle”, so the verb is getting your cart out of the
mud, attested in Cotgrave in 1611 and still alive in Champagne and the Ardennes before Paris slang made
it “clear off”. *dégober* has no stated etymology anywhere, but Wiktionary's citations from 1849 and
1852 call it the Norman oyster-farmers' word for *dégorger*, and its entry says the *dé-* + *gober*
formation is only apparent. *cafeter* turned out to be two verbs (a spelling of *cafter*, and an Ardennes
word for drinking coffee), and *blistériser* is *blister* + *-iser*. One writer handled all six; I cut one
invented aside from *chouiner* and merged them on their own.

The length check rejected 103 drafts, and all of them merged after revision, five on a second try. The
other checks found less than before. Seven entries leaked pipeline talk ("a detail that is general
knowledge rather than part of the evidence", « la glose du corpus »), and eight sentences named the app
or a « glossaire » ("the meaning given in the app's gloss"). Both kinds are fixed in this wave's
entries. Seven entries from earlier waves still say "the app's gloss", and they are listed for the
finishing pass. Twenty-one French sentences narrated a single borrowing in the passé composé and now
use the passé simple.

One entry deserves Josh's eye: *enjuiver*, which is in the app's verb list. The writer described it
accurately as a pejorative, antisemitic coinage, in both languages. Josh decided it stays: it is not an
obscenity, and the entry marks it as antisemitic.

`Etymologies.json` is 8.4 MB with all 6,326 verbs, under the pilot's projection of 9.9 MB. Stage 4 is
done. What remains is stage 5, the finishing pass: the pipeline docs, `project-structure.md` and a closing
journal entry.

## Every verb has an etymology: the tail project in sum (2026-10-03)

At the start of today, 1,001 of Conjuguer's 6,326 verbs had an etymology card. Tonight all of them do.
The other 5,325 were written in one day, in a pilot and four waves, each wave a session that stopped and
reported so Josh could decide whether his five-hour usage window could take another.

The shape of the work came from measuring before writing. Most of the missing verbs turned out to be
transparent French formations (*retraduire*, *scolariser*), so the plan tiered the entries: one
paragraph for a derivation, two for a verb with a real Latin, Greek or Germanic history. An evidence
file built from both Wiktionaries gave every writer its verb's étymologie, its parsed formation and its
base's existing entry, and an affix library of 57 cards, written once and checked by skeptics, gave the
writers the meaning of *dé-*, *re-* or *-iser* without a lookup each time. Everything ran on Sonnet
agents whose briefs live in `.claude/agents/`: a writer for every shard, and a skeptic for every entry
long enough to need one.

The ledger totals: 5,325 verbs, about 125M subagent tokens, and roughly 170 points of usage across the
five sessions (the pilot's cost is a bound, and wave 3's is an estimate because the window reset
mid-wave). Skeptics refuted four entries in the whole run, all in wave 1, and none after the sourcing
policy changed. Most of what they did was trim: unsupported color, a date with no source, a cognate
nobody had checked.

Several lessons changed the plan along the way, and the correction notes record each one. The house
length for a two-paragraph entry was never the "120 to 220 words a paragraph" the plan assumed; the
shipped entries were shorter, and the validator had to learn that from the pilot. "No source cited"
cost more good material than it saved, so the policy moved to letting standard background stand while
still demanding sources for dates, reconstructions and stories. A writer told to demote a verb "when
there is nothing more to say" demoted almost everything; telling it what a second paragraph could hold
brought the two-paragraph share back. And writers leak their working vocabulary into prose ("general
knowledge", "the shard's gloss", "the app's gloss") however clearly the brief forbids it, so every wave
ended with a sweep for it, and this last pass cleaned up six older entries that named the app.

The hardest verbs came last. Wiktionary has nothing for a few hundred rare verbs, and in the final wave
the writers often skipped them without searching. The TLFi, fetched one verb at a time, covered most of
those. The last six needed other books: the Académie's tenth edition for *chouiner*, added in June 2026,
and Pierre Rézeau's dictionary of regionalisms for *déhotter*, a Champagne word for getting a cart
out of the mud.

`Etymologies.json` is now 8.5 MB, and the cold decode measured during the pilot suggests that size is
fine. The longest entry the tail added is *illuminer*'s, at 260 words in English; *avoir*, from the
original pipeline, is still the longest of all at 383. Version 2.3's release notes now say every verb has
an etymology.

## Shrinking CLAUDE.md: what every session reads versus what some sessions need (2026-10-19)

A `/doctor` pass measured `CLAUDE.md` at 34.7k characters, roughly 8.7k tokens that every session
loaded before doing anything. Most of that was accurate and hard-won, so the question was not whether
to keep it but when it should load. The file now holds 16.7k characters, and nothing was lost.

Two kinds of content left. The first was description a session can recover by reading the code: tours
of `Verb`, `VerbModel`, `Conjugator`, and `Tense`; the three `World` configurations; a SwiftUI and
utilities overview; and sample Swift and JSON copied from `L.swift` and the string catalog. Those were
deleted. The second was guidance that matters only for particular work, and it moved rather than
disappeared. Simulator verification, including the accessibility-identifier table, the iOS 26 control
caveats, and the recipe for sweeping a quiz to completion, became a project skill at
`.claude/skills/verify-in-simulator/SKILL.md`, so only its one-line description stays resident. The
Swift Testing conventions, the string-catalog editing rules, and the WidgetL notes became path-scoped
rule files under `.claude/rules/`, each loading when a session touches `ConjuguerTests/`, an
`.xcstrings` file or `L.swift`, or `ConjuguerWidget/` and `Shared/`.

The obvious home for the testing and catalog guidance was a nested `CLAUDE.md` next to the files it
governs. That would have backfired here. `Conjuguer/` and `ConjuguerTests/` are Xcode synchronized
folders, so a Markdown file dropped inside one is bundled into the target like any other resource.
Rule files under `.claude/` give the same lazy loading without shipping a stray document in the app.

A few lines stayed in the root file on purpose, because they guard against mistakes made outside the
scoped paths. One is that `launch_app.sh` does not compile. Another is the prohibition on reflexively
checking out the catalog after a build. Each moved section also leaves a one-paragraph pointer, so a
session that never triggers a rule still knows the rule exists.

The same pass turned off three Swift helper plugins this project had enabled but never invoked in 33
sessions, along with four unused claude.ai connectors. Both changes live in local, uncommitted settings.

## Doubled infinitives in the widget (2026-10-23)

Josh spotted haïr as the verb of the day on a flight and the widgets were broken. The large
widget showed "pp :" with nothing after it and a dash for every présent form. The quiz widget
offered seras, sera, and serai as answers for haïr's futur simple. Tapping either widget opened
the verb list instead of haïr.

The cause was the four doubled infinitives (haïr, ouïr, saillir, sortir), which carry one
entry per conjugation model. `VerbParser` keys them by infinitive plus their `ex` extra
letters (`"haïr France"`, `"haïr Québec"`), so there is no bare `"haïr"` in `Verb.verbs`.
`WidgetSnapshotWriter` called the conjugator with `verb.infinitif` and `extraLetters: nil`
throughout, so every lookup failed. The paradigm fell back to dashes, the participle to an
empty string, and the quiz's correct answer to a dash. The distractor search then ran out of
haïr forms and borrowed être's, which explains the seras/sera/serai options. The deeplink was
built from the same bare infinitive, `Verb.verbs` returned nil, and the app landed on the
browse tab with no verb selected.

The fix gives `Verb` a `dictionaryKey` property and threads `verb.extraLetters` through every
conjugation call in the writer. The snapshot now displays `infinitifWithPossibleExtraLetters`
("haïr (France)"), matching what `VerbView` and the quiz already show. The France and Québec
conjugations really do differ, so the label is worth having. The snapshot also gains a
`verbKey` field that `WidgetDeeplink` uses to build the URL. That field is optional on
purpose. A snapshot written by the previous build lacks it, and a required field would make
the widget fail to decode until the app next launched, so the widget would show the placeholder.

A smaller fix came along with it. `eligibleVerbs()` broke frequency ties by `infinitif`, and
the two haïr entries tie on both rank and infinitive, so their relative order depended on
dictionary iteration. It now sorts by the dictionary key. A new test sweeps each day that
lands on a doubled infinitive and checks that the snapshot's key resolves and that the verb
conjugates.

## Prompts, plans, and documents, sorted and renamed in one pass (2026-11-16)

Konjugieren sorted its prose by authorship and renamed it to snake_case earlier today, and the
session that did it wrote `plans/location_cleanup.md` so that this repo could do the same in one
sitting. The rule is Josh's: a prompt is what he writes to get Claude to do something, a plan is
what Claude writes to get another session to do something, and a document is Claude's output
that informs. The reason behind it decides the hard cases. He finds files by remembering who
wrote them and roughly what about, so a file goes where he would look first.

Every file in `prompts/` and `docs/` was read before it was placed, since Konjugieren had
learned that filenames mislead in both directions. Of the 49 files in `prompts/`, 18 are Josh's,
and they stayed. Twenty went to `plans/`: the working plans, the clean-session prompts, the
Gemini prompts for the alligator and the app icons, and the image and the affix library that two
of those plans use. Eleven went to `docs/`: the code-review findings and their closing
snapshot, the five reviews of the Fable and Opus eval, the original etymology pipeline with its
work list, a draft feature request for Claude Code, and the proposed minigame mechanics. Six
files left `docs/` for `plans/`, among them `screenshot-plan.md`, which Josh began and Claude has
mostly written since, as its Konjugieren twin had been. In all, 79 files were renamed and 74
others edited.

The plan opened with a warning, and it held. A published post, the one comparing Fable and Opus
as code reviewers, links to six of these files and to the `prompts/` folder that held four of
them. The search for such links was run bare this time and was first seen to find links it
should find, so its result could be trusted. Josh chose to move the files and repair the post.
Its ten links were retargeted in the Blog repository and checked against the files on disk here.
Nothing has been committed or pushed in either repository, so the post's links break only if one
is pushed without the other. Josh also ruled that the two verb-pass reports, which a stage of
that plan generated, sit beside the plan in `plans/`, and that the etymology pipeline is a
description of how something was done and belongs in `docs/`. Asked about the hyphenated names
outside the three folders, he extended the rename to `frequency/`, `Images/`, and
`.claude/rules/`.

Konjugieren's rename tool did most of the work and reported one skip, a mention of a Konjugieren
file in Josh's etymology prompt, which was correct to leave. It could not see three things. The
WWDC transcripts are ignored by a glob, and after the rename the glob matched nothing, which
left three files of Apple's copyrighted text one `git add -A` away from the repository. The
verb-pass report script builds its output path from segments, the folder in one string and the
filename in another, so the tool renamed the file but not the folder. And `check_docs.py` treats
every `.json` name in the structure document as a shipped data file, so the JSON files in
`docs/` and `plans/` are written there with the extension in brackets. A search for every old
name across tracked and ignored files then found nothing it should not have, and it did find
the one mention that was skipped on purpose.

Two of the plan's claims did not hold. It said the six agent definitions tell their agents to
read the plans by path, so that a stale path would leave an agent improvising. They name the
plan only in their one-line description, and every brief is carried inline. The structure
document also called `fable_max.md` a list of verbs. It is the 58 etymologies that Fable wrote
at max effort, and the entry now says so. Ten of Conjugar's files, not counting its journal,
name this repository's old paths. The Conjugar session working at the same time will read this repository's map of moves,
`plans/location_cleanup_moves.json`, and its own plan already says so.

## Two Plans Ported from Konjugieren (2026-11-22)

Konjugieren finished two long plans in mid-November: one that made its Verbs and Families tabs
answer what people ask of them, and one that turned its quiz into a practice tool. Josh asked for
Conjuguer's versions, written in one session because each plan informs the other. They are
[`plans/browse_and_verb_implementation.md`](../plans/browse_and_verb_implementation.md) and
[`plans/pedagogy_implementation.md`](../plans/pedagogy_implementation.md), and they will run in that
order, a phase per session.

Konjugieren's plans grew from research documents carrying Josh's verdicts. Conjuguer has no such
documents, so the ports lean on Konjugieren's in a different way. Each phase names the Konjugieren
phase it ports and tells the session to read that phase's "How it differed" note first, because
those notes hold most of what was learned the hard way: a keyboard toolbar that never appears over
a navigation-bar search field, an iPad search field that ignores programmatic focus, a `ShareLink`
that reports no tap. Josh's German-era decisions are marked as carried over, and the questions
French reopens are gathered for him to answer in review.

Looking at Conjuguer for the port turned up its own facts. Search ignores accents but not the œ
ligature, so manoeuvrer finds nothing; it finds no pronominal verb typed with its "se"; and under
Alphabetical sort, venir comes 19th of the 19 verbs containing it. On aller's page the passé
composé, the commonest past tense in speech, sits about three screens down behind a toggle that
is off by default. The quiz gives full credit for any dropped circumflex, so etes passes for êtes,
and half credit for parle where parlé was asked, with no correction until the end. It asks
falloir in persons that do not exist. And `manœuvrer` and `écœurer` carry corpus counts of zero,
probably because the corpora spell them with "oe", which matters once quizzes draw by frequency
band.

Two Konjugieren phases have no French counterpart (separable verbs, and an article for a tense
the app lacked), and the pedagogy plan keeps Konjugieren's phase numbers so the two can be read
side by side. One difference touches privacy: Conjuguer already sends the quiz score, which
Konjugieren's Decision 5 forbids there, so the plan asks Josh whether to keep it.

Josh answered the eight review questions the same day, and the answers now sit in each plan's
"Decisions Already Made". Search will always cover English glosses, with no setting. A verb's key
conjugations are its il forms of the présent, passé composé, and futur (vient · est venu ·
viendra). The compound-tense toggle stays but starts on, so the passé composé no longer hides
three screens down. Reverse lookup gets built. On the quiz side, the score leaves analytics and
the elapsed time goes into bands; agreement with être stays required, to be taught rather than
waived; reformed 1990 spellings pass in the quiz but stay off the verb page; and the time bonus
moves to the speed round.

## Groundwork for the Browse Port: Four Documents (2026-11-22)

Phase 0 of the browse plan wrote the four documents that Konjugieren already had when its plans
began, so that later phases have somewhere to write. `docs/feature_architecture.md` describes
search, deeplinks, the quiz, and the widgets as they are today, with an Analytics section left for
Phase 3. `docs/voiceover.md` explains how French and English text are marked for VoiceOver and how
the quiz announces its questions. `docs/privacy_policy_pending.md` is where new signals' policy
lines will wait, and `docs/release.md` lists what release day needs. No app code changed.

Writing down what the code does, rather than what the plan said it did, turned up a few things.
The verb list's rows mark the infinitive French and the gloss English, but each row sits inside a
`Button`, and Konjugieren found on a device that a button flattens its children so one language
wins. So VoiceOver probably reads either "aller" or "go" with the wrong voice. That is inferred, not
heard, and the voiceover document asks whichever phase rebuilds the row to listen. Nothing on the
verb page speaks when tapped, which settles a question Phase 8 had left open. Every finished quiz
goes to the Game Center leaderboard, Ridiculous at double points included, so the scoped quizzes
of Phase 11 must be kept out on purpose. And there are two privacy policies, a bilingual
`docs/privacy_policy2.txt` and an older-named `privacyPolicy4.md` at the root, so the release list
asks which one the App Store listing actually serves.

The deeplink grammar was narrower than its description suggested: a link needs exactly one path
segment after the host, and no query item is read. Phase 9 replaces it with a written grammar, and
this document now records the one it replaces.

## Search Finds What People Type (2026-11-22)

Phase 1 of the browse plan replaced the verb list's one-line filter (`localizedStandardContains`
on the infinitive) with a ranked search, `VerbSearch`, ported in design from Konjugieren. It folds
accents and the ligatures, so etre finds être and manoeuvrer finds manœuvrer, which the old filter
could not do because the system's fold leaves œ alone. It drops a leading "se " or "s'", since the
217 pronominal-only verbs are stored without it, and a leading "to " on the English side. It
searches the English gloss, so "eat" finds manger and "to go" finds aller. And it ranks: exact
infinitive first, then the rest by frequency within each kind of match, whatever the list's sort
order, so venir no longer sits 19th of 19 under Alphabetical.

Konjugieren's ranking did not survive the port intact. Before writing Swift, I simulated it in
Python against `verbs.xml`, and it failed on French in two ways. French has many verbs beginning
with "go" (gonfler, goûter, gommer), and a strict "prefix beats English meaning" put a dozen of
them ahead of aller. And because so many French infinitives carry an accent near the start, a
strict "literal beats folded" put relever ahead of élever for "eleve", décrire ahead of écrire for
"ecri", and every bare pre- verb ahead of préparer. German, with fewer marks, may not feel either.
The fix was to let a prefix, a folded prefix, and a whole English meaning share one tier, ranked
by frequency, and to let a literal match beat a folded one only when the learner actually typed an
accent. Typing pêch means pêcher; typing pre says nothing about accents. The exact tiers stay
strict, so a learner who types mater gets mater before mâter.

Josh chose a row of eight accent keys (é è ê â î ô û ç) from four layouts, leaving out ï and œ
because search folds them, and no verb form uses à, ù, or ë. As in Konjugieren, a keyboard toolbar
never appeared for the navigation bar's search field, so the row takes the sort picker's place
while the field is focused, which on an iPhone is just above the keyboard. Josh also asked that
the Models tab find a model by any of its verbs: typing devenir now shows venir's model, with
devenir under it.

## When Search Finds Nothing, and a Keyboard on the iPad (2026-11-22)

Phase 2 of the browse plan gave the verb list two things Konjugieren had already built: a guess
when a search finds nothing, and lookup from a hardware keyboard. The second matters more for
Conjuguer than for Konjugieren. More than half of Conjuguer's lifetime downloads were volume
purchases by one Swiss institution, which installed the app on Macs, where a learner reaches for
Command-F and the arrow keys before the trackpad.

The empty state keeps its sad trombone and the system's "No Results" view, and adds a guess and a
line asking the learner to email a missing verb. The guess measures edit distance, with a swap of
two adjacent letters counted as one slip, between the folded query and every folded infinitive. It
allows one edit per three letters and never more than three, so venier finds venir and assoir
finds asseoir, but xyzzyq finds nothing and the screen says only "no results" and "email us".
Ties go to the more frequent verb, which is how manjer finds manger rather than manier, one edit
away too. The email line is a `mailto:` link with the query filled in; the simulator has no Mail,
so there it copies the address and says so.

The keyboard work was a port of Konjugieren's hard-won findings rather than a rediscovery. A
focused text field swallows ↑ and ↓ before any SwiftUI mechanism sees them, so a `UIKeyCommand` on
the window's root view controller takes them, installed only while the verb field is focused.
Command-F has to be a top-level menu, because beside the text-editing commands the system's own
Find item claims it. And iPadOS 26 shrinks a navigation bar's search field into a button that
ignores programmatic focus, so on iPad the field became a bar under the title that stays put. Here
the port went one step past Konjugieren: Conjuguer's Models tab has a search field too, so it got
the same bar, and the two tabs still match. That layout change is Josh's to judge.

Testing the arrows taught a small lesson about reading results. The first run seemed to say that
three ↓ and one ↑ ended on the first result. The highlight is a thin red bar on a card, and the
pixel sampler I wrote to find it looked one column too far right for the third column, so it
reported nothing whenever the bar was there. With the sampler fixed, every press, single or in
quick pairs, landed where it should. I could not reproduce the first run's reading, and the plan
says so rather than calling it a fluke.

## Counting Lookups Without Learning What Was Looked Up (2026-11-22)

Phase 3 of the browse plan gave Conjuguer the three lookup signals Konjugieren got on 2026-11-12:
how a learner reached a verb page, how far down it they read and for how long, and how each search
ended. The constraint is the privacy policy's promise that the app "does not record … the verbs
you look up, or any text you type". So nothing names a verb, and every value is a word from a fixed
list or a band: a query is "3-5" letters long, a result stood "2-5" in the list, a page was open
"15-60s". A test feeds queries such as "opened", "10+", and "none", words that are themselves
parameter values, and checks that every parameter still comes from the vocabulary rather than from
the text.

The one real decision was where `source` should go. Konjugieren sends a dedicated `viewVerbView`.
Conjuguer has always reported every screen as `viewAppeared` with a `viewName`, and its TelemetryDeck
history of verb pages is that series. A new signal would have cut the series in two on release day,
so the verb page keeps `viewAppeared` and gains `source`. Konjugieren's lesson about visits came
across intact: a page counts one visit per stretch on screen in the foreground, a page that comes
back starts a new visit marked `resume`, and every arrival pairs with exactly one `leaveVerbView`.
Conjuguer adds one wrinkle, because its verb page opens a model page in a sheet: opening that sheet
ends the visit and closing it resumes, since the learner is reading the model, not the verb.

The Random Verb control needed its own intent, as Konjugieren's did. The control and the Shortcuts
app both ran `OpenRandomVerbIntent`, and an intent cannot tell who ran it, so the control now runs a
hidden twin whose link says `source=control`. Widgets, Info articles, and both intents name
themselves with that query item, which the deeplink parser ignored until now and which a test shows
does not upset its count of path components.

With signals logged temporarily from the simulator's spy, every case behaved as designed, with one
exception that is a limit of the page rather than of the code. The compound tenses hide behind a
toggle that is off by default and sits just above the etymology card, so by the time the passé
composé could show, the etymology already has, and a visit almost never ends at "compound". Phase 6
turns the toggle on, and should look again. Like everything since Phase 0, none of this reaches a
learner before the 2027 release; the policy lines wait in `docs/privacy_policy_pending.md`.

## The Conjugation Map as a Build Product (2026-11-22)

Phase 4 of the browse plan gave Conjuguer what Konjugieren got on 2026-11-12: a list, built when
the app is built, of every conjugation of every verb and the verbs it belongs to, so that Phase 5's
search can start from "vais" and land on aller. It is written by `ConjugationMapTool`, a small
macOS command-line target that compiles the app's own Conjugator, so the app's tables and the
map cannot disagree.

Getting the Conjugator to compile for the Mac was a matter of moving code, not rewriting it. The core reached the rest of the app in only two ways: display code (pronouns,
localized names, the model page's verb links) and one read of the pronoun-gender setting inside
the Conjugator. The display code moved, unchanged, into an app-only `ConjugationLabels.swift`. The
setting became a parameter the core requires, with the app's old defaulted signature kept as an
overload beside the labels, so no call site changed and the tool has to choose a gender. Unlike
Konjugieren, the tool needed no stand-in for `Current` at all.

French made the map big. Konjugieren's has 50,056 conjugations in 173 KB; Conjuguer's has
242,923 in about 600 KB, because there are more verbs and more simple tenses, and because every
participe passé carries its agreed forms. Those are for avoir verbs too ("la lettre qu'il a
écrite"), and appending e, s, and es turned out to be wrong for exactly three kinds of participle,
found by listing every participle's last letter: the circumflexed ones (dû gives due and dus), the
48 ending in s (pris stays pris), and the two in -sous (dissous gives dissoute). Beside 8.5 MB of
etymologies and 18 MB of sounds, 600 KB did not need cutting. It does take over a second to load
in the simulator, which Phase 5 will have to hide.

Two surprises came from the build itself. The first two runs of the tool over the same data wrote
different bytes. `sorted()` had left about 155 keys out of order (anathématiserai after
anathématiserait), apparently because Foundation's NFC normalization hands back bridged strings
whose comparisons do not agree with each other. Sorting by UTF-8 bytes fixed it, and a `cmp` of
two runs now proves it. The second was a false alarm worth recording: twice the tool looked newer
than the map it should have regenerated. The build log showed why. Switching between a test run
and a build re-signs the tool, since its entitlements differ between the two, and Xcode, rightly,
does not regenerate the map for a new signature. Konjugieren had already learned to trust file
timestamps over build logs. Here even the tool's own timestamp misleads; only the map's counts.

The tool also retired a harness. The corpus pipelines' three dumps used to come from
`CorpusFormsDumpTests`, a disabled test whose trait had to be removed by hand to run it. The tool
now writes all three, through `scripts/write_forms_json.sh`, and each was byte-identical to a
fresh harness run. The dumps deliberately keep the harness's rules rather than the map's, since
the corpus index was tuned on them. Regenerating them showed that the copies in `corpus/working`
had gone stale since the summer, which is the kind of drift a script that fails loudly should
prevent.

The map finds the verb of 6,320 of the app's 6,328 example sentences. The eight misses are a
small audit of their own: six are spellings the Conjugator does not produce (the 1990 "étiquètes",
an old "emmaillottent"), and two are sentences whose verb's defect group says the form they use
does not exist: Flaubert's "Une blessure béait", for one. Those, and a Conjugator bug the dumps
exposed ("nous nous sommes mépriss" for se méprendre), went to Josh rather than into this phase.

## Three Data Bugs the Map Turned Up (2026-11-22)

Phase 4's map left two loose ends, and Josh asked for both to be fixed. Fixing the second
uncovered a third, which was the worst of the lot.

The first was a pair of defect groups that contradicted the app's own example sentences. béer
("gape") was marked usable only in its participe présent and présent third singular, yet its
example is Tolstoy's "Une blessure béait". douer ("endow") was marked participle-only, yet its
example is Proust's "Elle les douait". The reference works split the difference. The Académie's
ninth edition says béer is "usité surtout à l'indicatif présent et imparfait, au participe présent
et à l'infinitif présent", which happens to be exactly what gésir's existing group 17 allows, so
béer moved there. For douer, the TLFi says it is rare outside the infinitive and the compound
tenses, then adds "sauf chez les écrivains récents" and quotes Gide, Paulhan, and Mounier using
finite forms. An app that teaches today's French should side with the recent writers, so douer
lost its group altogether. A verb-pass pilot in September had judged béer's group right, but only
in the sense that Wiktionary's silence was not evidence against it. A dated dictionary remark is.

The second was agreement. The Conjugator agreed a compound participle by appending e, s, or es,
so "nous nous sommes mépris" came out as "mépriss" for se méprendre, s'éprendre, and s'enquérir.
The map already had the right rule, so the rule moved into the Conjugator, where both now call it.

The third surfaced while I was listing which être verbs end in -s. The dump showed entremettre's
passé composé as "SUIs entremISu", and then every member of the mettre family, mettre itself
included, as "aI mISu". A learner who turned on the compound tenses for one of the most common
verbs in French saw "j'ai misu". The cause was a two-line difference between how the Conjugator
builds a participe passé and how it builds the participle inside a compound tense. For a
participle that a stem alteration supplies whole, marked with a trailing asterisk, the first
drops the marker and stops, and the second dropped the marker and then appended the model's
ending, a "u" inherited from battre. The bug had sat in the September dump unremarked, probably
because the compound tenses were hidden behind an off-by-default toggle. Phase 6 turns that toggle
on, and Phase 6 would have been a bad way to find it.

Each fix is pinned by a test, and the regenerated corpus dumps changed only in the affected verbs'
forms, which is a useful check that a fix to the engine reached no further than intended.

## Reverse Lookup: Typing "suis" Finds Être (2026-11-22)

Phase 5 of [the browse plan](../plans/browse_and_verb_implementation.md) put the conjugation map
from Phase 4 to work. Typing a conjugation now finds its verb, and the row says why: "suis:
Indicatif Présent (je)" under être, and "suis: Indicatif Présent (je, tu) · Impératif (tu)" under
suivre. Opening the row lands on that cell, scrolled to and highlighted.

The first decision was where a conjugation ranks. Konjugieren ranks one above every infinitive
prefix, so that war finds sein ahead of warten. Before copying that, I simulated it on Conjuguer's
map in Python, listing every short conjugation whose verb is rarer than a verb it begins. The
list was damning. réa is the passé simple of réer, rank 2,963, and the first three letters of
réaliser, rank 29. ente is enter's and entendre's. conte is conter's and contenir's. French has
thousands of rare verbs whose forms are the beginnings of common ones, and a learner typing "réa"
is almost always on the way to réaliser. So a conjugation joined the tier that Phase 1 built for
prefixes and English meanings, ranked by frequency. The short forms the plan worried about (a,
ai, as, es, eu, vu, su, lu, dû, bu) all came out right without special rules, because their verbs
are among the commonest there are.

French sentences put more around a conjugation than German ones do, so the query parser grew past
the plan. It drops subject pronouns, elided or not, and also que, y, en, reflexive pronouns, and ne
with its pas. "Je ne me suis pas levé" became the hardest case and the most instructive. Only 217
verbs are stored as pronominal, and lever is not one of them, so its passé composé is "ai levé" and
"suis levé" matched nothing. When the query carried a reflexive pronoun, the search now tries the
être auxiliary as the verb's pronominal use. Without one, "est levé" is a passive, and it rightly
matches nothing.

The guess was the performance story. Konjugieren's guess compares a misspelling with every
conjugation; Konjugieren has 50,000, and Conjuguer has 243,000. The first version took nine
seconds per keystroke in a Debug build for a ten-letter word. Three changes brought it under a
third of a second. A letter-count floor rejects most candidates in one pass, since an edit can
change at most two letters' counts. The folds are packed as bytes, one array per length. And the
search measures lengths nearest the query's own first, tightening its limit with each find, so a
word one edit from a conjugation is never compared at length with everything three edits away.
The index build fell from 3.3 seconds to 1.0 the same way, by folding only the 107,000 keys that
have accents.

One small lesson came from the simulator, not the tests. The match line was meant to be red, and it
came out gray: `smallLabel()` sets its own foreground style, and a modifier closer to the text
wins. No test would have caught that.


## Counting French Tenses to Order the Verb Page (2026-11-22)

Phase 6 of [the browse plan](../plans/browse_and_verb_implementation.md) reordered the verb page
by how often each tense occurs, as Konjugieren's Phase 7 did for German. The page now leads with
the présent and the imparfait, keeps the passé simple third, and shows the compound tenses by
default, passé composé first, with a toggle that remembers a learner who would rather hide them.

The count was the interesting part, because French is harder to count than German. German
capitalizes its nouns, which settles most noun-or-verb questions before they arise. French spells
"porte" the same as a door and as "il porte", "fait" the same as a fact and as "il fait", and its
prepositions include several conjugations: entre, contre, pendant, devant, and puis, which is
pouvoir's "je puis" far less often than it is "then". So `scripts/count_tenses.py` reads context.
A subject pronoun before a word fixes its person. A word without one has a noun subject and so is
third person, which turned out to be the single most useful rule: before it, "les objectifs
définis" and "mis en œuvre" counted as je définis and je mis, and the passé simple came out at 3%
of government prose, which writes no passé simple at all. After it, 0.6%.

Some words stay two tenses whatever the context. "Il finit" is a présent or a passé simple, and
"que je parle" a présent or a subjonctif. Rather than pick one by rule, the script shares such a
word among its tenses in the proportions that the same folder's unambiguous words show. Zola's
narrative, full of "il vint" and "elle prit", gives "il finit" mostly to the passé simple; a CNIL
report gives it to the présent. It is a small expectation-maximization loop, and it lets the
register decide what the register should decide.

Each count got the same treatment Konjugieren's did: read a random sample of the words behind it
and fix what is wrong. The impératif needed the most work. Wikipedia's headings ("Ressource
relative à la santé"), its quoted noun phrases (« concours partiels »), and abbreviations
("L'art. règle") all looked like orders. The fixes were a sentence that must end in a period or an
exclamation mark, a quotation mark that starts a sentence only after one ends, and a test of
whether the folder mostly puts an article before the word. One fix had a side effect worth
recording: modernizing La Fontaine's "étoit" to "était" by swapping oi for ai also turned
"parfois" into parfaire and "trois" into traire, so the swap now applies only when it yields an
imparfait or a conditionnel.

The result was robust. Weighting the five folders equally and pooling them gave the same order in
both blocks, and the order changed less than I expected: the imparfait and the passé simple swap,
and so do the impératif and the subjonctif imparfait. The register differences are large, though.
In the novels the imparfait outnumbers the présent and the plus-que-parfait outnumbers the passé
composé three to one; in government prose the présent is 85% of the simple block.

Josh made four decisions from one round of questions: remember the toggle, put the participles
between the blocks, give each tense a second name in the app's language ("also simple past",
"aussi passé défini"), and keep the color key but show it only where the verb itself is irregular.
That last one needed a definition, because every compound tense has red letters in its auxiliary,
so "a page with red letters" would have been every page.

The article sheet taught a navigation lesson. Konjugieren's sheet closes and opens a linked verb in
the Verbs tab. Conjuguer's verb page is often itself a sheet, from a model page or a deeplink, and
a second presentation from the tab behind it would fail. So a link inside the article sheet pushes
inside the sheet, and a verb page found there opens its own articles by pushing too, through an
environment value, rather than stacking sheets.

One simulator lesson: iOS 26's switch ignores AXe's instant tap. A touch held for 0.15 seconds
flips it. The verify skill now says so.

## Ways Between Verbs: Finding a French Verb's Base (2026-11-22)

Phase 7 of the browse plan gives the verb page a Related Verbs card: the verbs built on the same
base (prendre, apprendre, comprendre, surprendre) and the most frequent verbs of the other bases
that share its model. Konjugieren had it easy here, because its data marks every German prefix.
Conjuguer's data marks none, and French makes a suffix match treacherous: oublier ends in lier,
répondre in pondre, avoir in voir.

The first idea was the plan's: accept a base only when the letters before it are a known verbal
prefix. That alone accepted avoir as a + voir. The second idea was to require the verb's model to
match the base's. That fails twice over in Conjuguer: prévoir and prédire have models of their own,
apart from voir and dire, and model 1-1 holds 4,859 regular verbs, so for most of the language a
shared model proves nothing.

What worked was the etymologies. The etymology pipeline wrote every infinitive's history with
the words it cites in tildes, so démettre's says it "is formed from ~mettre~", and oublier's names
~oblier~ but never ~lier~. A prefix that leaves a verb the etymology names: of the 300 most
frequent verbs, that rule finds 65 bases, and every one is right. It catches each coincidence the
plan feared.

It is not perfect across the whole list, and the misses are funny. Supplier's etymology says "it
is tempting to connect ~supplier~ with ~plier~", in order to say it is wrong. Épisser's explains
that its é- "is not the French prefix", so "there is no base verb ~pisser~ hiding inside". Arriver
names English ~river~. To find these I flagged every pair whose mention sat outside the
etymology's first paragraph, or shared a sentence with a word like "unrelated" or "tempting", and
read all 153. Nine went on a list of false pairs. Six more pairs went the other way: their
etymologies cite only the Latin verb (advenir's ~venīre~), which left advenir looking like a
stranger on venir's own page.

The harder question was what "built on" should mean. Attendre comes from Latin attendere, ad +
tendere, and tendre from tendere. It was never French a + tendre, and the meanings have drifted
far apart. Josh kept such pairs, as Konjugieren kept verstehen with stehen, because they conjugate
alike and that is what this app teaches. By the same reasoning allier is built on lier, though the
plan had named it as a false pair.

The navigation changed more than the card did. Conjuguer shows a verb page pushed in the Verbs
tab, but also in sheets: from a deeplink, a model page, or an article. A chip that presented
another sheet would stack sheets without end. Each stack, the two tabs and every sheet, now holds a
navigation path and hands its pages a push action through the environment. Josh then chose to
route the verb page's model row and the model page's verb links through it too, so a learner can
go verb, model, verb, model and come back with the back button.

The model page also gained a Frequency order. Its verbs stay one run of links, because model 1-1's
4,859 verbs as rows would cost what Konjugieren paid for a thousand. Sorting them in French
collation fixed an old bug along the way: écouter used to sort after the z's.

## Copy and Share on the Verb Page (2026-11-22)

Phase 8 of the browse port gave the verb page a share button and let a learner copy any
conjugation with a long press. Most of the code came from Konjugieren's Phase 10 nearly unchanged,
because Konjugieren had already paid for the lessons. SwiftUI's `ShareLink` in a toolbar reports no
tap, so the share signal could not be sent, and giving it a preview removed Copy from the sheet.
So the button presents `UIActivityViewController` itself, with a header showing the verb and the
learner's chosen app icon. On the iPad that popover needs an anchor, found by searching the visible
navigation bars for a button labeled Share. iOS 26 draws it with no arrow, right over the button,
which looks odd at first, but its position shows the search worked.

The interesting part was French. The shared text carries the verb's key conjugations, the il forms
of the présent, passé composé, and futur: "va · est allé · ira". Josh chose that set when he
reviewed the plan. A pronoun-less form has to agree with il, so the participle is masculine even for
a learner who set the app's pronouns to elle. Reflexive verbs keep their pronoun, elided where
French elides it: "se souvient · s'est souvenu · se souviendra". The text also names the verb, and
here the app's own heading was not good enough. Conjuguer stores 217 verbs that exist only as
pronominals without their "se", so the page says "souvenir" over a note that it is reflexive. A
message that read "souvenir, 'remember'" would look like the noun. The shared text says "se
souvenir".

Defective verbs needed a rule. Konjugieren drops a form its conjugator cannot build. Here the
conjugator builds everything, and the defect groups mark what is not used, so the key conjugations
leave those out instead. Gésir, which lives on mostly in "ci-gît", shares only "gît". Accroire,
used only in the infinitive, shares no conjugation line at all.

One small trap was in the French wording. "Toutes les conjugaisons de aller" is wrong, and fixing it
would mean choosing between "de" and "d'" for every verb. "Toutes les conjugaisons du verbe aller"
needs no choice.

The plan asked whether a tap on a conjugation still speaks it. It never did. Nothing on the verb
page speaks, so there was nothing to keep.

## Lookup from Outside the App (2026-11-22)

Phase 9 of the browse port let a learner reach Conjuguer without opening it first: a Look Up a
Verb shortcut that answers "vais: Indicatif Présent (je) of aller" and opens aller's page with vais
marked, a Find a Verb control and Home Screen quick action that open an empty, focused search, and
Spotlight entries for every verb. Before any of that, the phase wrote down one deeplink grammar,
`conjuguer://<route>[/<target>][?items]`, with text only in query items and `source` on any route
that leads to a page or a search, and replaced every hand-built link in the app with builders.

Konjugieren had done all this in its Phase 11, so most of the design was a port. The interesting
parts were the places where Conjuguer differs. Konjugieren had App Intents and a verb entity before
its phase began; Conjuguer had two intents and nothing else, so the scaffolding was built here, and
kept small. More important, Conjuguer parses its verbs in the window's first task, so an intent
that the system runs in a background launch, before any window exists, would have looked up a word
in an empty dictionary and found nothing. Konjugieren never met this, because its data is ready at
once. A shared, one-time loader now serves the window and the intents alike.

Spotlight cost more here too. Each entry carries the verb's key conjugations, which need the
Conjugator on the main actor, and Conjuguer has 6,330 entries. Konjugieren reindexes at every
launch; Conjuguer now indexes only when the app's version changes, so a learner pays those seconds
once per update rather than every morning.

The `match` item on a verb link was meant to carry a single conjugation. It is read the way search
reads a query instead, so a link can carry whatever a search row matched, including "me suis levé",
which marks "ai levé" on lever's page through the pronominal path that Phase 5 built.

Two things Konjugieren reported came out the same in Conjuguer's simulator. The shortcut's answer
never appeared on screen before the app opened, though the app opened on the right page, and
Spotlight matched only titles: aller found its entry, showing "va · est allé · ira" over "go", but
vais and "to go" found nothing. Both are written into `docs/release.md` for a device check, since
Josh cannot install a release build until 2027. A smaller lesson from testing: the Shortcuts app's
prompt is short, and a tap aimed at its Done button by guesswork landed on the Random Verb tile
beneath it, which ran a different shortcut and briefly looked like a bug in this one. The system
log named the intent that ran, and that settled it.

## Recents and My Verbs (2026-11-22)

Phase 10 of the browse plan gave Conjuguer a memory of the learner's own verbs. Every verb page
that opens, by any route, is now recorded on the device with its first and last dates and a count,
and a star in the page's navigation bar marks a verb as one to keep. Two places read the record.
When the search field is focused and still empty, the list shows the last twenty verbs opened
instead of all 6,326. And the verb list's picker has a third segment, My Verbs, beside Frequency
and Alphabetical, listing the starred verbs and then the recent ones, with Clear for the recents
and a swipe to delete any of them.

This was a port of Konjugieren's Phase 12, and the port's main job was to carry over what
Konjugieren learned the hard way. Konjugieren shipped its recents and then found, on the iPad,
that tapping one did nothing. iPadOS ends an empty search's focus at the moment a finger touches
down elsewhere, so the recents vanished under the finger, and the push that the tap made arrived
while the search was still animating away, which UIKit silently drops. Conjuguer took both fixes
before writing a line of its own: the recents follow a flag that lets go of the focus a moment
later, and a push from a recent waits until no view controller is mid-transition. In the iPad
simulator, a real tap on a recent verb opened its page the first time. The same fix also covers
the accent key row from Phase 2, which had followed the focus directly and so probably lost an
accent tapped into an empty field on the iPad. That case was never tried before; it works now.

One French detail shaped the record. Konjugieren keys verbs by infinitive, but four French
infinitives (haïr, ouïr, saillir, sortir) have two entries each, with different conjugations and
different pages. The record keys by the same dictionary key the verb list uses, so the Québécois
haïr and the French one keep their own opens and stars, and the simulator showed "haïr (Québec)"
under Recent on its own.

The record lives in the App Group's shared defaults, because Phase 12's verb-of-the-day widget
will read it, and it carries a rule written in Konjugieren after it nearly lost data: every field
added later must be optional, since Swift's synthesized decoding would otherwise reject every
record an older build wrote, and the learner's stars would vanish without a sound. A test pins it.

The privacy policy needed a small but real change, staged for the release. It said the app "does
not record the verbs you look up", which a list of recent verbs on the device would make untrue.
The staged text says the app does not *send* them, and a new paragraph says the list stays on the
device.

## A Quiz over Chosen Verbs (2026-11-22)

Phase 11 of the browse plan let the quiz ask about verbs the learner chose. There are two ways in.
The Quiz tab's briefing card now has a picker, All Verbs or My Verbs, above Start; with My Verbs
chosen, a line says how many verbs the quiz will cover, and Start stays disabled until there is at
least one. And every verb page has a clipboard button in its navigation bar, Test Me, which asks
three questions about that verb in a sheet and closes back onto the page.

Konjugieren built this first, and its design carried over: a `QuizScope` that says which verbs, how
many questions, and where the quiz began. What did not carry over was how the questions are built.
Konjugieren draws a random tense for each question. Conjuguer's Regular quiz is a recipe (seven
présents, six passés composés, four subjonctifs, three each of the imparfait, futur, conditionnel,
and impératif, and one participe présent), with each slot drawing from a hand-curated pool. The plan
said a scoped quiz should keep that mix, so the recipe became an enum of tense slots with their
quotas, and a test now checks that the default quiz still asks exactly those quotas. A My Verbs quiz
fills each slot from the learner's verbs in turn, and avoids asking the same cell of the same verb
twice unless it has no other choice, as with one verb and seven présents.

French brought a problem German did not have: defective verbs. Falloir has only the third-person
singular, so it has no impératif at all. Choir has nothing but its participe passé, and six verbs,
such as accroire, are used only in the infinitive. Each question now asks only a cell the verb's
defect group allows. A tense no chosen verb has is simply dropped, so a My Verbs quiz of falloir
alone has 27 questions. Test Me's three questions come from three different tenses, weighted the
way Regular weights them and leaving out the participe présent. A verb with fewer tenses gets more
cells of the ones it has, then its participles, and the six infinitive-only verbs show no Test Me
button at all.

Writing a test for the doubled entries turned up a small existing bug. The quiz graded every answer
without the verb's extra letters, so it would have graded sortir (obtain), which conjugates like
finir (il sortit), as if it were sortir (exit) (il sort). The curated pools hold no doubled entry,
so nobody had met it. A quiz over a learner's own verbs could, and it now grades each entry as
itself.

Josh's rule from Konjugieren held: only the default quiz posts to Game Center, sets the best score,
or shows the leaderboard. A score over three questions, or over a learner's chosen verbs, compares
with nothing. Since Ridiculous is a fixed list of thirty pairs and cannot be scoped, a scoped quiz
always asks Regular's mix and scores as Regular, and the briefing card says so while My Verbs is
chosen. The three quiz signals gained a `source`, so three-question quizzes cannot inflate the full
quiz's completion rate. Konjugieren also added a separate tap signal for Test Me, but here the sheet
starts its quiz the moment it appears, so that tap and the quiz's start are the same event, and the
privacy policy gained one fewer line.

One thing was left behind on purpose. After trying Konjugieren's version, Josh asked for a much
fuller start screen there, with a big yellow symbol, fact tiles, and the chosen verbs as chips.
Conjuguer's start screen was already a briefing card with a symbol and facts, so the picker went
into that card, and the fuller design waits on Josh's judgment.

## A Verb of the Day Worth Opening, and Three Verbs the Corpus Could Not Spell (2026-11-22)

Phase 12 of the browse plan ports Konjugieren's verb-of-the-day draw. Conjuguer's widget already
drew from frequent verbs, stepping through the 1,500 most common in a fixed stride, so the port
was mostly about what to favor and what to keep. The widget and every random verb (the Control
Center button, the `verb/random` link, the shortcut) now draw from the 1,000 most frequent verbs,
where an irregular verb counts double and so does a verb built on no other. Once a learner has
starred or opened verbs, My Verbs takes every third day, in turn. Konjugieren learned the hard way
that chance leaves two-week gaps, so the rotation is a calendar, not a coin. Random verbs, drawn
on demand, keep the one-in-three coin.

"Irregular" needed a decision for French. The app scores each model's irregularity, and anything
above zero includes manger and appeler, whose only quirk is spelling. Josh chose the school
definition instead: the third group, plus aller. That is the French counterpart of Konjugieren's
strong verbs, and it puts faire, prendre, and venir at four times the weight of rappeler.

The phase also asked for a look at the frequency data before trusting it as bands, and the look
paid off twice. First, every verb spelled with œ was ranked as if nobody used it: manœuvrer and
écœurer carried zeros and sat near the bottom of 6,326. The GLÀFF lexicon credits such a verb only
with the tokens where the ligature survived, and most text writes "oe". The second source,
Lexique 4, had all three verbs all along under their "oe" spellings, but the pipeline never looked
them up that way. Now it does, and they land around #1,860. Second, convaincre, a verb the
subtitle corpus ranks #271, sat at #1001. Its web count was already known to be broken, and its
estimate had been capped at rank 1,000's count by a clamp meant to keep guesses out of the top of
the list. It then lost the tie on a Le Monde count that is broken in the same way. The clamp now
spares verbs that other corpora corroborate, and convaincre ranks #490. One more oddity stays for
Josh: lover ranks #835, probably because a French web corpus is full of the English word.

Konjugieren's other lesson was that "the same verb all day" is not a function of the date alone.
The app rewrites the widget's week at every activation, and starring a verb at lunch would change
a My Verbs day's draw. So the writer now reads what it wrote last time and keeps today's verb.
In the simulator that was easy to watch. Unstarring venir reordered My Verbs, and a fresh draw
would have shown être, but the widget kept venir for the rest of the day. The whole week matched
an independent Python reimplementation of the draw, which also became a test that pins ten days.

## The Review Card (2026-11-22)

Phase 13 of the browse plan ports Konjugieren's review card. When the app opens, or returns from
the background, the verb list may show one card above its rows: a verb looked up some days ago,
its gloss, and its three key conjugations hidden under a grey bar. "Recall its conjugations, then
tap to check." One tap shows them, red letters and all; a second opens the verb's page; the ✕ puts
the card away. Under it sits the smallest Leitner system that works: a box and a due date per verb,
on a ladder of 1, 3, 7, 14, and 30 days. Revealing a card moves the verb up a box. Dismissing it
unrevealed is no review, so the verb comes back tomorrow in the same box. Looking a verb up again,
by any route but the card, sends it back to the first box, on the theory that a learner who looks
a verb up has forgotten it. Due dates fall at midnight, so a verb looked up at eleven at night
waits for the morning rather than an hour.

The port followed Konjugieren's first version of the feature, not the one it has now. Konjugieren
has since moved the schedule into a practice record for its quiz work. Conjuguer's pedagogy plan
will do the same, and it starts from a schedule stored as one optional field on each learner verb.
An optional field means no migration: a verb opened before this phase has no schedule, so it
counts as looked up on its last open, and a learner with history sees a card on the first day.

French brought one wrinkle that German lacks. Six verbs (accroire, bayer, courre, ester, quérir,
ravoir) are used only in the infinitive, so they have no key conjugations to hide. A card for one
of them would ask the learner to recall nothing. The store now passes over them and offers the
next verb due. Reflexive verbs work as the share text does: souvenir's card reveals "se souvient ·
s'est souvenu · se souviendra".

Testing meant seeding the learner's record with dates in the past, which taught a small lesson
about the simulator. `simctl spawn defaults write` looked like the way to write the App Group's
preferences, and `defaults read` agreed that it had worked, but the app never saw the change: the
command writes a different file from the one in the group container. Editing the container's plist
directly works, provided the app is not running, and when the simulator's preferences daemon has
already cached the domain, a reboot clears it. With that settled, the card behaved as designed on
the iPhone in both languages and on the iPad, where it stops at 560 points rather than stretching
across the grid. Dark mode went unseen, because the simulator ignored the appearance switch for
the whole session.

## Collections, a Place to Go (2026-11-22)

Phase 14 of the browse plan gave Conjuguer collections: fixed lists of verbs a learner can work
through and a teacher can assign. The ideas document rated this one strongest for Conjuguer, since
more than half of its downloads went to one Swiss institution's classrooms. Each collection shows
how many of its verbs have been looked up ("3 of 100 looked up", with a progress bar), starts a
thirty-question quiz on itself, and shares as a link with the App Store link under it.

The plan said to ask before building, so the session showed Josh ASCII mockups of the Models tab
and a model page and asked four questions. He took every recommendation: four featured collections
at the top of the Models tab (the 100 most frequent verbs, the verbs taking être, the verbs with an
irregular futur stem, and the pronominal verbs), every one of the 99 models as a collection in its
own page, and each collection's verbs as rows with a check on those already looked up. A model
keeps its one link, `conjuguer://model/<id>`, rather than gaining a second.

Two numbers needed a second look. The top 100 first showed "3/101", because sortir has two entries
(exit and obtain) that share a rank, so the band from Phase 12 holds 101. A title promising a
hundred should count a hundred, so the collection keeps only sortir "exit". The irregular futur
count came out at 91 in the app, where a quick Python estimate had said 104. The difference was in
the script, not the app. It had stripped hyphens before comparing, so entre-nuire looked irregular,
and it had ignored the defect groups, so quérir and ravoir, which have no futur in the app, were
counted. The app's own conjugator, which asks for the radical du futur directly, was the better
judge.

Privacy shaped one small decision. A collection's signals name it, but a model's collection sends
only "model", never which one, because some models hold a single verb, and naming model 1-9 would
name aller. The policy promises that the verbs a learner looks up are not sent. Konjugieren sends
the exemplar of each ablaut group, which has the same exposure for its single-verb groups, so the
note went into the plan for its next pass.

The collection quiz runs in a sheet over the collection, like Test Me, and so it starts no Live
Activity: tapping one would open the Quiz tab, away from the sheet. On the iPad the four collection
cards at first shared the models' three-column grid, where they wrapped and ran to uneven heights;
a two-by-two grid fixed that. Dark mode went unseen again, because the simulator still ignored the
appearance switch.


## Closing the Browse Plan (2026-11-22)

With Phase 14 committed, every phase of
[`plans/browse_and_verb_implementation.md`](../plans/browse_and_verb_implementation.md) was done,
and Josh asked for "Phase 15". The plan has none, since its phases stop at 14; what remained was
the Closing, so this session did that. No app code changed. The suite still ran 553 tests in 46
suites, all passing, and `check_docs.py` still found nothing.

The main job was a privacy audit. Fifteen phases had each staged their own lines in
`docs/privacy_policy_pending.md`, and the risk with piecemeal staging is that something slips
between the pieces. So the audit started from the code rather than the staging: a diff of
`Analytics.swift` against the commit before Phase 1, then every call that sends a signal. Nine new
signals and ten new parameter keys, all covered in English and French, all drawn from a fixed
vocabulary or a band. Two details made that hold. A search report keeps the length of the query
rather than the query, and a link's `source` passes through the enum, so a hand-built link cannot
smuggle text into analytics.

The gap it found lay in an old signal rather than a new one. Every screen reports itself through
`viewAppeared` with its type name, and the shipped policy lists the kinds of screen: verbs, verb
models, the quiz, and so on. Phase 7 added a full list of related verbs and Phase 14 a collection's
page, and both quietly joined that signal without anyone touching the policy's list, because no
new signal was involved. A new section now stages the bullet with "lists of related verbs" and
"collections of verbs" added.

The second job was the handoff to the pedagogy plan, whose "What the Browse Plan Leaves" section was
written before any of this existed and said so. Rewriting it against the code turned up a few
places where the expectation and the build differ. The accent key row is `FrenchLetterKeyRow`, and
only the search fields show it, not the quiz. Key conjugations are always masculine, because they
stand without a pronoun, and can be empty for a verb like accroire. And the number thirty gates
less than the old list claimed: ranking follows whether a quiz has chosen verbs, and the time bonus
follows the score.

The last job was a note for the sibling apps. The finding most worth acting on is in Konjugieren:
its collection signals send `ablaut-<exemplar>`, and the exemplar is an infinitive, so a group of
one verb names the verb looked up, which its policy says it does not send. I had suspected this in
Phase 14 and confirmed it in Konjugieren's code here, without editing it. One claim I had drafted
did not survive the same check: Konjugieren's current quiz already keeps a scoped quiz out of its
bests, so that point now speaks only to Conjugar.

## A Second Comment Sweep (2026-11-22)

The first sweep, in July (`bee3bec`), brought every Swift comment into line with the policy in
`CLAUDE.md` and found no paper trail to strip. Conjuguer's engine was original, so unlike Conjugar
it had no audit citations or "ported from" notes. Four months and about 110 commits later, mostly
the verb pass and the fifteen phases of the browse plan, that was no longer true. The commits had
added roughly 1,070 non-header comment lines across 103 files.

Four reviewers each took a quarter of those files. They read the code under every added comment
against the policy and against the July plan's precedents (`plans/sweep_comments.md`), and between
them they checked about 440 comment blocks. They flagged 92. The kinds of problem sorted cleanly:

- **About 37 doc comments that restated the code.** The browse work wrote a `///` line above
  nearly every new property and helper, and many said only what the name said: `/// A verb just
  looked up.` above `lookedUp(at:)`, `/// The identifier the verb page scrolls to.` above
  `scrollID`.
- **About 49 comments carrying the paper trail** that July had found none of. "browse Phase 14's
  collections", "idea C3 of the browse plan", "Decision 6 of the verb-pass plan", "as Josh chose on
  2026-11-22", and a lot of change narration ("the case the metric used to miss", "which gave *j'ai
  misu*"). `EngineAuditTests.swift` alone held 17, because its tests had been written as a log of
  the bugs they fixed. Its comments now state the rule each test pins: "*je vécus*, never *je
  vivis*", rather than how model 5-6 once built the passé simple. Where the test name and expected
  values already said the rule, the comment went.
- **Seven comments that had become false.** That is worse than clutter, because a reader believes
  them. Two in `L.swift` pointed at `VerbBrowse.verbCount(count:)`, an enum that is
  `VerbBrowseView`. `VerbSearch` said Spotlight and Look Up "are to use it" when both already did.
  `ConjugationMatch` promised a quiz caller that does not exist. `Analytics` said "once the quiz
  sends it" about a parameter the quiz already sends.
- **Five em dashes joining two clauses**, against the house prose rule.

One judgment call recurs and is worth writing down. Ten comments cite Konjugieren as the place an
OS bug was reproduced, such as "(Konjugieren, iPadOS 26.3)" on the iPad search-field and
navigation-push hacks. Those stay. A hack is only as good as the evidence that the bug exists, and
the citation tells whoever considers retiring the hack where to look. A sibling-app mention that
was evidence of nothing, such as "English only, as in Konjugieren", went.

The diff touches comment lines only (90 added, 168 removed, across 49 files), plus one blank line
that a deleted doc comment would otherwise have stranded. `ReviewSchedule`'s note that the pedagogy
plan will replace it became a `// TODO:`, which the policy allows and which says the same thing
without pointing at a plan.

The Markdown docs carried the same trail, and the same commit removes it. Conjugar's
`docs/project_structure.md` had prompted the question, but here that file was nearly clean: its
"Stage N" mentions name steps the verb-pass scripts still take. The trail was in
`docs/feature_architecture.md`, which narrated the browse plan phase by phase ("Since Phase 5 of
the browse plan (2026-11-22)…") in 91 places, and in `docs/voiceover.md` and the
`verify-in-simulator` skill, about 30 more. Rewriting those sentences in the present tense meant
checking each claim against the code, and three had gone stale. The conjugation map's section said
"Nothing reads it yet" when reverse lookup and Spotlight both do. `voiceover.md` described the
personless card two contradictory ways. The deeplink table's "Since" column, keyed to phases, now
says only whether a route has shipped. `docs/privacy_policy_pending.md` keeps its phases by design:
its own rules require each staged section to name its phase and date, and its sections say which
to apply after which. Dated records such as `tense_frequency.md` and `code_review_findings.md` keep
theirs too.

So that the pedagogy plan's phases do not rebuild the trail, `plans/pedagogy_implementation.md`
now carries a **Comments and docs** rule in its "How to Work This Plan", and its end-of-phase
checklist asks each session to read every comment its diff adds.

## Live Activities Through a Current Dependency (2026-11-22)

Konjugieren's session suggested this one, from its commit be21f35 of the same evening. There, the
static `LiveActivityManager` had let every quiz a test started request a real Live Activity, and
the simulator's test host granted them until ActivityKit began refusing with
`targetMaximumExceeded`, 191 times in one run. Replacing the static calls with a protocol on
`World` and a spy under unit tests halved Konjugieren's suite, from about 105 seconds to 55.

Conjuguer had the same shape: `Quiz` called `LiveActivityManager.startQuizActivity` directly, and
its `catch` returned nil without a word. Before changing anything, a temporary `print` in the
request path and in the `catch` measured one full run. The suite made 14 requests and ActivityKit
refused 7 of them with `targetMaximumExceeded`, so the problem was real here too, only smaller.
Conjuguer's quiz tests start far fewer thirty-question quizzes than Konjugieren's, and Test Me and
collection quizzes never ask for an activity.

The change copies Konjugieren's design. `LiveActivities` is the protocol, on `Current` as
`liveActivities`. `LiveActivitiesReal` is the old manager renamed, and it keeps everything that is
specifically Conjuguer's: the rolling five-minute `staleDate`, the serial `activityChain` that keeps
updates and the end in order, and the eight-second linger of the finished state. None of that is in
the protocol. Because nothing outside ActivityKit can make an `Activity`, the protocol hands back a
`LiveActivity` handle, an ID plus an optional `Activity`, and `LiveActivitiesSpy` returns handles
with none. Konjugieren's protocol is generic over the attributes type, because it has a game
activity as well as a quiz one. Conjuguer has only `QuizActivityAttributes`, so its protocol names
that type and stays plain. `Quiz` now builds the initial content state itself, as it already built
the update and final states.

`QuizLiveActivityTests` asserts lifecycle facts against the spy that were untestable before: a tab
quiz starts one activity, Quit ends it, every answer but the last updates it, the last answer ends
it, restarting a quiz in progress replaces its activity, and a sheet's quiz (Test Me or a
collection) starts none. `Current` is shared with suites running in parallel, so each test compares
the spy's counts before and after its own steps, which are synchronous on the main actor.

The speedup did not carry over. The full suite took 141 seconds against 142 before, so seven
refused requests were never what made Conjuguer's tests slow. The value here is the tests and an
honest simulator, not the time.

Konjugieren also made a released quiz end its activity in `deinit`. Conjuguer does not need that
today. The only quiz that can hold an activity is `Current.quiz`, which lives as long as the app;
`QuizSheet`'s quizzes are Test Me's or a collection's, and neither starts one. If a released quiz
ever could hold one, the rolling `staleDate` would mark it stale within five minutes, and the
launch's `endAll()` would clear it.

The rename went through `../Konjugieren/scripts/rename_files.py`, excluding
`docs/code_review_findings.md` and `plans/sweep_comments.md`. Both cite line numbers in the old
file, and pointing those citations at the new name would have made them wrong.

## Pedagogy Phase 1: Accepting What Is Right (2026-11-22)

The first phase of the pedagogy port is the one Konjugieren's report put first: stop marking
right answers wrong, and stop asking questions that have no answer. Conjuguer's grading had three
gaps. It compared the raw text, so " parle " and "je parle" failed. It forgave any missing
circumflex, so "etes" for êtes earned full marks. And the default quiz drew verbs and persons
without asking the verb's defect group, so Ridiculous asked falloir's subjonctif imparfait in all
six persons, though only il faut exists.

The answer is now read before it is graded. Case and runs of spaces are ignored, and a subject
pronoun of the asked person is stripped, so "j'ai parlé" and "nous sommes allées" pass. The
simulator's keyboard typed a curly apostrophe for j' every time, which would have failed against
the conjugator's straight one; normalizing the apostrophe was not in the plan, and the first
simulated answer would have found it if the tests had not. Pronominal verbs needed a second
look. The conjugator writes their cells without the reflexive pronoun (souviens), so "je me
souviens", "me souviens", and the impératif's "souviens-toi" are stripped to it.

The variant audit followed Konjugieren's method with French sources. Mining English Wiktionary
found 4,296 forms the conjugator lacks, nearly all of them the 1990 rectifications: the grave
accent in je cèderai, and the -eler and -eter verbs written with è (j'étiquète). The official text
in the *Journal officiel* settled the details the plan had left open. The circumflex leaves i and
u except in the passé simple's and subjonctif imparfait's endings, in dû, and in croître, whose
forms would otherwise read as croire's; the exception explicitly skips derivatives, so accroit
and redu are correct. Larousse settled the doublets: vouloir's formal veuillons, and il éclôt,
which the Académie adopted in its ninth edition. Josh accepted every recommended row. The quiz
accepts each variant and shows the app's spelling beside the checkmark (connaît, with its red î),
and the verb page keeps its own spellings.

One finding came from a failing test rather than the audit. ruisseler's rectified spelling was
not a variant, because the verb page already shows il ruissèle. Fifteen other -eler and -eter
verbs (niveler, ensorceler, cacheter, déchiqueter…) are written the same way, while the rest of
the app is traditional. Larousse lists both spellings for all sixteen, so the rule now runs both
ways: whichever spelling the page shows, the other passes. Josh chose to leave the sixteen pages
as they are.

The defective cells were simpler. A drawn person the verb lacks gives way to the next one it has,
and a verb that lacks the whole tense (faillir has no impératif) gives way to the pool's next
verb. `Quiz` now takes a seed, and a test builds a hundred seeded quizzes at each difficulty and
finds no defective cell.

The accent keys now sit above the quiz's keyboard, as a toolbar the search fields could never
have, and insert at the cursor. AXe cannot see that toolbar, so verifying it meant tapping keys by
coordinate and reading the field back. One small surprise: the iPhone simulator refused to draw
the app dark after `simctl ui appearance dark`, through several relaunches, while the iPad
switched at once.

## The Shape of the Answer (2026-11-22)

Pedagogy Phase 2 put the person beside the answer field instead of in the question. The quiz used
to ask "je (fém.) · passé composé" above an empty box, and nothing told the learner whether the
box wanted "ai parlé" or "j'ai parlé". Now the question names the tense, and the field sits in a
frame: `j' [ ]`, `nous (fém.) [ ]`, `(tu) [ ]-toi !`. Konjugieren built the same frame for German on
2026-11-13. French raised two questions German did not.

The first was elision. Whether the frame shows je or j' depends on the answer's first letter, so
an eliding frame hints at the answer. For je in a compound tense the hint is sharp: j' means avoir
and je means être. I offered Josh three mockups: elide, never elide (and accept a typed j'), or a
neutral j(e). He chose to elide. The frame reads as French, and the quiz is practice, not an exam.
Building it turned up one case I had wrong: I expected `tu te` for tu t'es souvenue, and the test
failed because the frame was right.

The second was gender. Agreement with être stays required, so the frame has to say which gender a
je, tu, nous, or vous answer agrees with. Josh kept the familiar `(fém.)`, now small and gray
after the pronoun, and limited it to compound tenses, where a participle can agree. It shows for
every compound tense, avoir verbs included, so it gives nothing away about the auxiliary. In a
simple tense the mark was only noise.

Konjugieren's notes warned of a focus bug: when a pronoun appeared in front of the field, SwiftUI
rebuilt the field and the keyboard dropped. Conjuguer's frame keeps the field outside the loops
that draw the words around it, so typing fifteen answers in a row on the simulator never lost the
keyboard. VoiceOver reads the frame as one label ("je, feminine, blank"), and il and ils, which
sound alike, get "singular" and "plural".


## A Correction That Stays (2026-11-23)

Pedagogy Phase 3 made the quiz stop on a wrong answer. Before, `Quiz.process` moved to the next
question the moment an answer was graded, so the correction of question 5 appeared on question 6's
screen as "Last Answer / Correct Answer" while the clock ran on. A partly right answer, such as
parle for parlé, got a chirp and no correction until the results sheet. The pedagogy report called
this the change Conjuguer needed most. Learners take in feedback when they have time to read it.

Now a wrong or partly right answer holds its question. The clock stops, and a card under the field
shows Your Answer and Correct Answer with the differing letters marked, two links, and Continue.
Return continues as well, so the keyboard never has to leave. A right answer still advances at
once.

The marking is Konjugieren's alignment, ported. It runs the same edit distance the search's guess
uses, then walks back through the table and marks whatever the cheapest alignment leaves unmatched.
French brought one wrinkle. The conjugator writes irregular letters as capitals, which the app
draws in red, so red cannot mean "wrong" in the right answer. A marked letter there keeps its blue
or red and gets a green tint and underline, while the learner's wrong letters are struck through
in red. An accent counts as a letter, so ecrivias for écrivais marks the é and both swapped
letters. The answer shown is the nearest of the cell's spellings, read the way grading reads it.
A learner who types "je me souvient" sees souvient against souviens, with only the s marked.

The links needed plumbing the quiz never had. The Quiz tab drew its screen without a navigation
stack, so a verb page had nowhere to push. `QuizView` now holds its own stack with the bar hidden
at its root, in the tab and in the Test Me sheet alike. One trap was waiting in the sheet: the
shared page navigation puts a Done button on every pushed page, and Done there would have closed
the sheet mid-quiz without Quit, losing the quit signal. The quiz's pushed pages get Back only. A
new environment value hides Test Me and a collection's Quiz button on those pages, so no quiz
starts inside a quiz.

The clock was simple to stop in the app and impossible to stop on the Lock Screen, whose Live
Activity timer counts from a start date. At each update the start date now moves later by the
time the clock stood still, so the Lock Screen jumps back at Continue. Walking eight fixture
answers on the simulator took about two minutes and the results said 0:38, which is the point of
the change. Josh has still to judge the layout on his phone.

## A Narrow Space Before French Punctuation (2026-11-23)

French typesetting puts a thin space before the colon, the semicolon, the exclamation mark, and the
question mark, and inside guillemets. Conjuguer's French strings did all of this and none of it.
Before one of those marks, the catalog held about 340 ordinary spaces, which can break a line and
leave a lone "?" at the start of the next, about 180 no-break spaces, 12 narrow ones, and about 50
marks with no space at all, mostly the short labels of the quiz ("Score: 12", "Votre réponse:").
Pedagogy Phase 4's new strings first matched those labels. Josh then chose the careful form: a
narrow no-break space, U+202F, before every one of the four marks and inside « », the colon
included, though tradition gives the colon a full-width space.

A script rewrote the French values of both catalogs in place, so that Xcode's formatting survived,
and checked that no English value moved. 78 values changed. In the long Info articles nearly every
change swapped one space for another; the short labels gained the space they lacked. A review of every context turned up
four kinds of colon that are not French punctuation and stayed as they were: times, URLs, the
irregularity notation of the Info article on irregularities (r1s, r2s: 1, 1, UX*), which is the
same in both languages, and the English license notice the music's attribution quotes verbatim.
So did a bracketed semicolon inside the English translation of a Proust sentence. French typeset in
Swift got the same treatment: the literature attributions' guillemets, the widgets' "pp :", and the
tutor's French suggestions. The tutor's system prompt did not, since the model reads it and no one
sees it. The rule now sits in the catalog rules, so new strings follow it.

The data pipelines' French was left alone for now: the etymologies, the literature and *Chanson de
Roland* examples, and the Wiktionnaire titles that come with their own guillemets.

## One More Try (2026-11-23)

Pedagogy Phase 4 replaced the partial match. Since 2021, an answer right but for its accents, such
as etait for était, earned five points of ten, as though the slip were half the work. The
pedagogy report argued that half credit should be earned by fixing the slip, not by making it. So
a slip now gets one more try: the answer stays in the field under an orange "Almost! Try once
more.", and a right second attempt earns five points. A wrong one goes to the correction Phase 3
built. A question gets one extra attempt at most.

A slip is one edit away from a right spelling (a letter added, dropped, changed, or two swapped),
or only its accents differ, however many, in an answer of four letters or more. The rule came from
Konjugieren, where it covers umlauts. French makes the accent half of it do more work, since a
learner on an English keyboard may drop every accent in an answer, and préféré typed as prefere is
still one slip.

The rule that keeps it honest is also Konjugieren's: an answer that spells another cell of the verb
is a grammatical error, however near. parle for the participe passé parlé is the présent, prit for
the subjonctif imparfait prît is the passé simple, and viens for il vient is the wrong person.
Each goes straight to the correction. French added a wrinkle. The lookup that answers "which cell is
this?" matches a compound tense with its participle agreed either way, so suis allé, typed where the
setting asks for suis allée, matched the very cell asked about and would have counted as another
conjugation. A match in the asked cell is now ignored. The agreement error stays a slip until a
later phase can name it.

Removing the partial match removed a small pile with it: a fractional "Correct: 7.5 / 30" and the
formatter that printed it, a "Partly right" verdict, and the fold that graded etes as half right.
The results now count right second tries apart, "Second Try: 2" in orange under "Correct", and a
row shows the first attempt above the second.

On the iPad simulator the build skill's tap-by-identifier and type-by-identifier scripts failed to
parse the accessibility tree, so the first attempt sent empty answers to a quiz that had not
started. Tapping by frame and pasting from the pasteboard worked, and the skill's notes now say so.

## Levels (2026-11-23)

Pedagogy Phase 5 replaced Regular and Ridiculous with four levels: Beginner, Elementary,
Intermediate, and Advanced, or Débutant, Élémentaire, Intermédiaire, and Avancé. Ridiculous had
been thirty fixed pairs of verb and tense, from réaliser to mouvoir, the same on every run, worth
double points. Its name told a learner that part of the app was a joke, and the fixed list meant
that a learner who chose it learned the same thirty cells over and over.

Konjugieren's ladder came from a study of German curricula, so French needed its own. The plan
drafted one from memory, and the session tested it against what French courses publish. The
Université de Genève's Maison des langues was the most useful source: its two grammar outlines, A1
to A2 and B1 to B2, list the tenses each stage teaches. They put the conditionnel présent earlier
than the draft did, at A2 beside the futur simple, which suits Conjuguer, whose quiz already draws
the two from the same futur stems. They put the futur antérieur and subjonctif passé later, at B2.
A Clermont-Ferrand sheet built on the Eaquals inventory placed the subjonctif at B1 and the passé
simple at B1 for recognition only. Josh took the sourced ladder over the draft. The Beacco
référentiels, the obvious first source, could not be fetched, nor could a Lille grid that reproduces
the Eaquals inventory, so the ladder rests on the documents that could be read.

Two of the plan's ideas did not survive Josh's review. The plan suggested asking the literary
tenses only in the persons that writing uses: the passé simple in il and ils, the subjonctif
imparfait in il. Josh chose every person. And the weights came over from Konjugieren unchanged:
three for the présent and passé composé, one for a compound tense whose only new part is its
auxiliary, two for the rest.

The quiz used to fill fixed quotas (seven présents, six passés composés, and so on). Now every
question draws a tense by weight, then one of the tense's curated verb pools, then that pool's next
verb, so the hand-built pools Conjuguer has had since 2021 still decide which verbs come up: an
être verb or an irregular participle in a compound tense, an irregular stem in the futur. Phase 6
will cut them down to frequency bands. Scoped quizzes, which always asked Regular's mix because
Ridiculous was a fixed list, now use the learner's level too, so Test Me on a verb page asks only a
Beginner's two tenses to a beginner, and choir, which has nothing but its participe passé, offers
no Test Me at all until Elementary.

Every level now scores ten a right answer. The doubling went, and so did the time bonus of up to
450 points, which had made speed count for more than accuracy.

A stored Regular becomes Elementary and Ridiculous becomes Advanced. Trying that on a real install
taught something about simulators: editing the app's preferences plist with plutil while the app
was stopped did nothing, because the preferences daemon wrote its cached copy back at launch.
Writing through `defaults` inside the simulator, with the plist's full path, worked.

The level tiles came from Konjugieren, built there because a four-segment picker truncated
"Intermediate". Here the French was the tighter fit: "Intermédiaire" shrank to fit its column and
looked smaller than its neighbors, so all four labels got a smaller font.

Trying a Beginner quiz turned up "pouvoir, impératif, nous". The app had always conjugated pouvoir's
impératif, since its entry carried no defect group, and Regular had asked it too, from the top-thirty
pool. No one uses it: there is no "peux !" for "be able!". Josh agreed, and a new defect group,
"Impératif is not used.", now strikes both impératifs on pouvoir's page, so the quiz no longer asks
them. The existing group that strikes the impératif also says the verb is rare outside the passé
simple and participe passé, which is faillir's case, not pouvoir's, so pouvoir got a group of its own.

## Which Verbs the Quiz Asks (2026-11-23)

Pedagogy Phase 6 decided which verbs the default quiz asks, and in doing so retired the verb lists
the quiz had drawn from since 2021. Those lists were good work for their day: a few hundred regular
-er verbs, the -ir and -re verbs that follow finir and rendre, the être verbs, the verbs with an
irregular participle, the verbs with an irregular futur stem. Each tense drew from the lists that
taught it something. The plan said to keep that structure and intersect each list with the
frequency band of the learner's level: the 100 most frequent verbs at Beginner, 300 at Elementary,
1,000 at Intermediate, every verb at Advanced.

Measured, the intersection would have kept Advanced inside the lists, about 800 verbs, built from
web frequency (consulter, sauvegarder, cliquer). So Josh chose to turn each list into a rule read
from the data and applied to the band. Regular -er became the first group but aller; an être verb,
one whose data names être. The three lists about irregularity became the conjugator's own marks:
Conjuguer's conjugator writes irregular letters in capitals so the verb page can color them red
(the I of je vIens, the U of venU), and a model whose présent, participle, or futur stem carries a capital
is irregular there. The quiz and the verb page now agree on what is irregular because they read the
same thing.

The rest came from Konjugieren's Phase 6. Half of each quiz asks an irregular verb, by the rule Josh
chose for the verb of the day (the third group as schools teach it, plus aller). At least two
questions ask être, avoir, aller, faire, pouvoir, vouloir, devoir, or savoir. A prefixed verb among
the 300 most frequent, such as comprendre or revenir, counts as basic, and once the band reaches
past 300, one to three questions ask a rarer one. The order of the draw is what makes these counts
exact: tenses first, then roles and the irregular half, and only then a pool and a verb that fit.

Trying it found two things the tests had not. The first Beginner quiz asked "elles ___" of sortir,
in the sense "to obtain", answer "sortissent", a legal term conjugated like finir. Sortir has two
entries, and both carry the counts of the common sense, so the rare one ranked #78. Josh had it left
out of the default quiz. The first Advanced quiz asked fiche twice. A question asking a regular verb
in a compound tense could draw the irregular-participle pool, and among regular verbs that pool held
only fiche, maudire, and férir, the regular models with an odd participle (fichu, maudit, féru).
It was drawn as often as any pool, so one verb took 39 of a thousand questions. The pool now admits
only irregular verbs, and a new test, checked against the old code, fails if any verb outside the
core takes more than one question in fifty.

A test helper had passed no extra letters when it conjugated, which had never mattered while the
lists held no verb with two entries. Sortir to exit, now possible at Elementary, broke it.

## Ten Questions, Then Ten More (2026-11-23)

Pedagogy Phase 7 cut the quiz from thirty questions to ten. Thirty had been a compromise of its own:
Conjugar, the Spanish app before Conjuguer, asked fifty, and its analytics showed that most
quizzes went unfinished, so Conjuguer asked thirty, and its old privacy policy still tells that
story. Konjugieren's research went further. A short session is more likely to be started and
finished, and the learner who wants more can ask for it: the results now offer Ten More ("Encore
dix"), which continues the same session, keeps the score and the clock running, and draws a fresh
mix of ten. Josh accepted it reluctantly for Konjugieren, since ten questions say little about a
learner, and the decision carried over here unchanged.

The second change is the more interesting one for learning. A missed question now comes back once,
three questions later, or just before the results if the miss came near the end. The correction
says so ("Cette question reviendra."), the returning question wears an "Asked Again" capsule, and
a right answer to it earns 5 points rather than 10. It comes back only once, whatever the second
answer, so that one stubborn conjugation cannot fill a round. Retrieval a few moments after a
correction is the cheapest form of spacing there is, and it costs the learner nothing but the
question.

The clock went too, by default. Conjuguer had always been timed, with a bonus for speed, and Phase 5
had already retired the bonus. Now a Quiz Clock setting, hidden unless the learner chooses Show,
decides whether the quiz, its results, VoiceOver, and the Live Activity show any time at all.
Speed will get its own place in a later speed round.

Three analytics changes came with it, all toward sending less. The score left the completion
signal, so that no signal carries how well anyone did. Elapsed seconds became bands (under three
seconds, up to fifteen, up to forty, up to two minutes, longer). And a quiz the app was left
during, which used to vanish without a trace, is now reported at the next launch with the question
it had reached. That count skips re-asks on purpose: Konjugieren's closing audit found that a
position counting re-asks would reveal how many answers were wrong.

Conjuguer departed from Konjugieren in one small way. Ten More's draw is told which verbs the
session has already asked, so a second round passes over them while another verb fits. And trying
it on the simulator found a detail no test had: the first question of a new round showed the
previous round's checkmark in its feedback slot, which now starts each round empty.

The shorter quiz also shrank the samples of two statistical tests by two thirds, and one of them,
which guards against a single verb dominating a level, began to fail on définir. The top 300 verbs
hold only a handful of regular -ir verbs, which had sat just under the cap of one question in fifty
all along. The tests now draw as many questions as before, and the cap is one in forty, which still
catches the bug it was written for.

## A Leaderboard for Each Level (2026-11-23)

Conjuguer had one Game Center leaderboard, and since Phase 5 every level had posted to it. A
Beginner's perfect ten and an Advanced learner's perfect ten were the same 100 on the same board,
which says nothing about either. Phase 8 of the pedagogy plan gave each level its own board, as
Konjugieren had done nine days before.

The code was the small part. The protocol's `reportScore` and `showLeaderboard` now take a level,
each level names its board's permanent ID (`conjuguer.level.advanced`), and the app stopped asking
Game Center for its default board, which it had done at every sign-in. The test double that
pretended to report scores now records them, so it became `GameCenterSpy`, and seven new tests pin
which sessions rank: the first ten questions of a default quiz, at the level it began at, with a
second attempt's half points and without a re-ask's. Ten More, My Verbs, collections, and Test Me
post nothing.

The best score on the briefing card had the same problem as the board, and Josh chose to split it
the same way. Each level keeps its own best, and the card shows the current level's. The old single
best could not be split, since nobody knows what level earned it, and on a long-time install it
came from the thirty-question quiz with a time bonus, so it could be in the hundreds. It is simply
removed at launch. On the simulator, that took away a best of 30 that had sat on the card since
Phase 7. Nothing breaks the ties at 100 that ten questions make likely; with the clock hidden by
default, there is nothing fair to break them with.

The other part of the phase happened in App Store Connect. Rather than write a walkthrough for Josh
to follow, the session drove Chrome and created the four boards itself: Beginner to Advanced in
English, Débutant to Avancé in French, each scored 0 to 100, best score kept, high to low. The
form defaults to low to high, the one setting that would quietly turn a leaderboard upside down,
and Konjugieren's notes had warned of it. The boards wait in "Prepare for Submission" for the 2027
version. Konjugieren's attempt to test its boards from a development build found them invisible
until they belong to a version, so the test here waits for that version too, and
`docs/game_center_setup.md` and `docs/release.md` say what release day must do: submit the boards
with the version, then archive the board every earlier version posted to.

## Choosing What to Practice (2026-11-23)

Until now a Conjuguer learner could choose a level, or a list of verbs, but not a tense. A learner
who wanted an evening of nothing but the subjonctif présent, or a teacher whose class had just met
the passé simple, had to take the level's whole mix and wait for the tense to come up. Phase 9 of
the pedagogy plan added a third segment to the Quiz tab's picker, Custom (Sur mesure in French),
beside All Verbs and My Verbs.

Its design came from Konjugieren, which built the same thing nine days earlier. The briefing card
shows a short summary of the choice and a Choose button, which pushes an editor onto the tab: the
nineteen tenses the quiz can ask, then the verb sets. Any tense may be chosen at any level, since
the choice is the learner's. A part left unchosen falls back to the level, so a choice of tenses
alone asks them of the level's band of verbs, and a choice of verbs alone asks the level's tenses.
The tab still opens on All Verbs at every launch, so a beginner who never looks at the picker meets
the same quiz as before.

French offered one set Konjugieren lacked. Konjugieren's verb sets included its ablaut groups; here
the natural counterpart is the conjugation model. The editor's Models row pushes a list of all of
them, parler (1-1) with its 4,859 verbs down to models of a single verb, so a learner can drill
appeler's doubled consonant or venir's stem in whichever tenses they choose. The first quiz tried in
the simulator, the imparfait and futur simple over appeler's model, opened with "vous ___" of
ficeler.

Two sorts of verb set behave differently, as in Konjugieren. The frequency bands and the whole
corpus are chosen for their size, so the draw mixes them as the default quiz does, with half the
questions irregular and two on the core verbs. A collection, a model, or My Verbs is a list, so the
quiz takes its verbs in turn. The draw needed only one change to serve both the default quiz and a
custom one: it now takes a list of tenses and a band rather than a level.

Konjugieren needed a fallback for a restricted tense that no chosen verb could take. Conjuguer has
no restricted tenses, but it has defective verbs, and a choice can still ask nothing: the impératif
of falloir's model, say, or a kept choice of My Verbs after the list was cleared. Rather than start
a quiz with no questions, Start is disabled and a line says why.

Trying it in the simulator found one bug the tests had not. A chosen model disappeared after a
relaunch while the chosen tenses stayed. The setting is read at launch, before the verb data is
parsed, and the code that read it back checked that the model existed, which at that moment no
model did. A model key is now accepted as it comes, and one that names nothing simply has no verbs
to ask.

A custom quiz never posts to Game Center, since a score over chosen tenses compares with nothing. Its
signals say only that a custom quiz was begun and whether tenses, verbs, or both were chosen, never
which. The choice is kept in the app's settings in a form built to be shared
(`tenses=imparfait,futur_simple&verbs=model-1-3A`), because the next phase turns it into a link and
a QR code that a teacher can hand to a class.

## Practice Sets to Share (2026-11-23)

Phase 10 of the pedagogy plan makes a custom quiz shareable, as a link or as a QR code, so that a
teacher can hand a class one practice set without accounts or a server. Conjuguer's largest source of
downloads was a single Swiss school, so this is the plan's most direct bet on that channel. The
Custom segment of the Quiz tab gains Share beside Change. Share Link sends a short summary, a
`conjuguer://quiz/set?…` link, and the App Store link; Show QR Code fills the screen with a code made
on the device, black on white in either appearance, and keeps the screen awake while a class scans
it. Opening either shows the set in a sheet over whatever tab is open, with Start and an optional
Keep as My Custom Quiz. Nothing starts a quiz unasked, and the old `quiz/start` link still starts
one, so no existing link changed meaning.

Konjugieren built the same feature nine days earlier, and Josh's three answers there carried over
without a new question: a sheet with Start and Keep, My Verbs shared as its verbs, and no length in
the link. The link is the custom quiz's stored form from Phase 9 with two additions. The sharer's
level travels only while some part of the choice is left to the level, so a class all gets the
same tenses and verbs whatever level each student has set; a new `level` on the quiz's scope makes
the set's level win without touching anyone's setting. And a shared My Verbs becomes a list of
dictionary keys, so that `haïr France` and `haïr Québec` stay distinct.

French pushed back in one place. Konjugieren capped a shared list at a hundred verbs, and a test
there proved that a hundred long infinitives still fit a QR code. The same test here failed: a
hundred of the longest French infinitives, réimperméabiliser and déresponsabiliser among them,
made a link of about three thousand bytes, past a code's capacity, because every é becomes nine
bytes once percent-encoded. German's umlauts are too rare to matter. The cap is now fifty, which
fits with room to spare even for the longest verbs and every tense, and covers any week's list.

The same failing run caught a second, quieter bug. The scope's tenses and band were computed from
whatever level the caller passed, so a set at Beginner would still have asked an Advanced
learner's tenses wherever a caller passed the learner's level. The set's level now wins inside the
scope itself, not only in the quiz that reads it.

Phase 9's trap waited here too. Settings load before the verbs are parsed, so a kept list cannot
check that its verbs exist without losing them all at launch. A stored list keeps its keys
unchecked; a link, which the app reads only after the verbs load, drops the ones it does not know.
A link that names nothing at all opens a "Practice Set Not Found" sheet rather than doing nothing.

Looking at the screens found two small things. Share sat a few points taller than Change, a
SwiftUI menu's label being taller than a navigation link's, as Konjugieren had also found. And in
French, Keep's label wrapped to two lines, so "Garder comme mon quiz sur mesure" became "En faire
mon quiz sur mesure". Screenshots of the QR view, on the iPhone in both languages and on the iPad
in dark mode, decode to the exact link.

Two questions remain for devices this Mac cannot be. Whether the iPhone's Camera app offers to
open a `conjuguer://` code needs Josh's phone. Whether a `conjuguer://` link clicked on a Mac
reaches the iPad app running there, which matters because the Swiss school's students used Macs,
is not covered by Apple's documentation and needs a Mac with Apple silicon. On a Mac the link, not
the code, would be the way in.

## The Practice Record (2026-11-23)

Phase 11 of the pedagogy plan gave the quiz a memory. Every final answer, in every kind of quiz,
now moves an item of a practice record kept on the device, as the answer is given, so a learner who
quits after six questions has still practiced six. Each item has a box and a due date on the
ladder of 1, 3, 7, 14, and 30 days that the review card already used: a wrong answer sends it back
to the start, and a right one moves it up, but only when it is due, so that a pattern asked three
times in one afternoon does not climb three boxes. A default round of ten mixes in up to three
items that have come due, so a learner who never opens a review still relearns.

The interesting question was what an "item" is in French. Konjugieren's answer was simple: a
strong German verb is learned through its own key conjugations (fährt, fuhr, ist gefahren), and
every weak verb shares one set of patterns, since a learner who can write machte can write sagte.
French has no such tidy split. Josh chose families, cell by cell. Parler's -er, finir's -ir, and
rendre's -re are the three bases. A spelling-change model such as manger or appeler has patterns of
its own only where its change shows: nous mangeons and j'appellerai are their own items, while je
mange and j'appelais count as parler's. The app already marks irregular letters with capitals for
the red highlighting, so the mapping reads those marks rather than keeping a second list of which
cells are irregular. A compound tense is judged by its participle alone, because the auxiliary's
own capitals (sUIS) say nothing about the verb, and an être compound is a pattern apart from an
avoir one, since it asks for the agreement.

Everything else, aller and the third group, is learned verb by verb through the key conjugations
the verb page shows: vient · est venu · viendra. French needed a fourth that German did not. The
passé simple (vint) is built on a stem none of the three shows, so Josh chose a fourth item for it,
which quizzes move but the review card does not display.

The data held one surprise. Prendre's, battre's, and mettre's models are built on rendre's in the
model file, as a way of sharing endings, so the first version of the mapping walked up the parent
chain and filed prendre among the regular -re verbs. A test listing irregular verbs caught it, and
rendre's family is now named outright: rendre, rompre, and foutre.

The review card moved onto the record. A regular verb has nothing of its own to schedule, since
its answers move patterns that thousands of verbs share, so, as in Konjugieren, the card now
offers only irregular verbs, captioned "Looked up 3 days ago" or, when a quiz answer came later,
"Practiced 3 days ago". The old per-verb schedules migrate once. Here Conjuguer differed from
Konjugieren for a reason Phase 9 had already met: the app's world loads before the verbs, and only
the verbs can say which ones are irregular. So the store reads the old record at launch, before
anything can save over it, and migrates it once the verbs arrive. The migrated record is saved
even when nothing moved, because the next save of the learner's verbs drops the old field, and a
second migration would then mistake every recent lookup for a fresh schedule.

Settings gained Reset Practice behind a confirmation, and the privacy policy's "does not record
your quiz answers" is staged to become "does not send", with a sentence saying the record stays on
the device.

## Review and My Mistakes (2026-11-23)

Phase 12 of the pedagogy plan let the learner ask the practice record for a session. Phase 11 had
given the quiz a memory, but the memory only surfaced three items at a time, mixed into a default
round, and only those the learner's level asked. Now the Quiz tab has a "From Your Practice" card
with two rows. Review asks up to ten items that have come due, the most overdue first. Practice My
Mistakes asks up to ten items whose last answer was wrong, the most recently missed first, and an
item leaves the list only when it is answered right; looking the verb up does not count.

Most of the design came straight from Konjugieren, where the same phase was built nine days
earlier. An irregular verb's item asks its il form, and a verb's due key conjugations come
together in the order the verb page shows them, so a review of venir reads vient, est venu,
viendra. A pattern, such as parler's nous form of the imparfait, is asked of some verb of the
learner's band that shares it. Neither session is held to the level's tenses, so Review finally
reaches the passé simple a Beginner looked up, which the default round leaves waiting.

French forced one departure. In German every weak verb shares the same patterns, so any band holds
a verb for any weak pattern. In French a pattern can belong to one spelling-change model, and a
Beginner's hundred most frequent verbs may hold none of that model's verbs. The row would then
count a question that Start could not ask. So a pattern looks beyond the band when the band has
nothing, which costs a little rarity and keeps the count honest.

The analytics needed the same care Konjugieren took. A Review of two due items is two questions
long, so sending its length, or how far the learner got before quitting, would tell how many
answers had been wrong, which the plan forbids any signal to carry. These sessions send only that
they began, ended, or were quit, and from which row.

Trying the screens turned up an older problem that this phase did not cause. At Advanced the quiz
will ask a pronominal verb in the passé surcomposé, and the app's answer for se biler was "elles se
ont été bilées", which no French speaker would write. It is noted for Josh to decide whether the
quiz should stop asking that tense of pronominal verbs or the Conjugator should learn a form.

## The Quiz Tab Becomes a Practice Hub (2026-11-23)

Phase 13 of the pedagogy plan asked the Quiz tab to say, before anything starts, what a session is,
how long it takes, the level, what is due, and how the last quiz went. Konjugieren built the same
hub nine days earlier, so most of the shape came across: three tiles under the scope picker, the
level's tile a menu, a Last Quiz row under Review and My Mistakes, and the leaderboard demoted to a
small button at the foot.

The tiles say "10 Questions", "2–3 Minutes", and the level. The minutes are a fixed estimate. The
app keeps no timings to derive one from, and showing the learner's own times would undo Phase 7's
hidden clock, so a promise of two or three minutes says what a session costs without measuring
anyone. The level's tile opens a menu of the four levels and writes the same setting as Settings.
A hub that shows the level and then sends the learner to another tab to change it would be half a
hub.

The leaderboard used to open by itself whenever a default quiz's results closed. That made every
quiz end in a comparison with strangers, which is the opposite of what the plan means by practice
over examination. Now nothing opens it but its own button, shown only to a player signed in to Game
Center, and that button sends a new signal saying only that it was tapped from the tab. The best
score went down to the foot beside it, so the briefing card holds only what the next session will
do.

The last result is kept on the device beside the practice record and never sent. It stores what
kind of quiz it was and a verb's or collection's key rather than a title, so the row reads in
whichever language the app is in today. That mattered more in Conjuguer than in Konjugieren,
because a verb page's key must tell sortir "exit" from sortir "obtain". Collections needed a small
addition, `VerbCollection(key:)`, since a model's collection had no way back from its key.

One slip was caught by looking. The onboarding page's new title, "Entraînez-vous à conjuguer",
appeared in the French simulator still under the old trophy, because the symbol change had been
forgotten. A clipboard replaced it.

Josh has not yet seen the hub, which the plan asks for before any polishing. The French wording of
"Start Practicing" ("S’entraîner") and the briefing's new line are guesses for him to weigh, and an
older wrinkle surfaced along the way: the French results say "Correcte : 0 / 3", which does not
agree with anything.

### Two older faults, fixed the same day

Josh asked for both wrinkles to be fixed. The French results now say "Bonnes réponses : 0 / 3"
rather than "Correcte", and each row's correct answer is a "Bonne réponse" rather than a bare
feminine adjective. A Review or My Mistakes session no longer names a level on its results, since it
asks whatever the record holds regardless of level. One property, `QuizScope.asksByLevel`, now
decides that for the results, the last quiz's row, and the Live Activity, which shows the session's
name instead.

## Naming the Error (2026-11-23)

Pedagogy Phase 14 teaches the quiz to say why a wrong answer is wrong, in one line, when the
Conjugator can say so for certain. "Avec être, le participe s’accorde avec le sujet, ici au
féminin." "Venir a un radical de futur irrégulier, que partage le conditionnel." "C’est
l’imparfait." No language model is involved. The research the plan rests on found explanations
reliable only when a deterministic step establishes the facts first, and a template needs nothing
more than the facts.

The rule that shaped everything is that a wrong diagnosis is worse than none. So no check guesses
at what the learner meant. Each one builds the exact wrong answers a particular error would produce
and asks whether the learner typed one of them. The agreement check builds the asked cell with the
participle agreed every other way. The auxiliary check builds it with the other auxiliary. The
spelling-change check conjugates manger as parler would and reads the change from where the two
spellings differ: an e after a g, a c that should be ç, a doubled l or t, an è, or a y that becomes
i. The futur check builds the futur on the whole infinitive (venirai, voirai, envoyerai). The
regular-form check conjugates prendre with rendre's model, which gives prendu and ils prendent,
and a new entry point in the Conjugator, `conjugate(verb:model:…)`, lets any verb be conjugated
by any model for that purpose. An answer that matches none of these gets no line. Nonsense gets
none, and so does "il prena", the plan's own example, because no exact construction produces it.

French made the auxiliary harder than German did. Konjugieren could say "gehen takes sein"
without qualification. Here, monter, sortir, passer, and eight other être verbs take avoir when
they have a direct object, so "j'ai passé" is good French in "j'ai passé un examen". I asked Josh
how to word that, and he chose a line that stays true: "Sans complément d’objet direct, monter se
conjugue avec être." A few verbs take either auxiliary in some sense (demeurer, accourir,
apparaître), and they get no auxiliary line at all. The passive needed care in the other
direction. "Elle est mangée" is good French as a passive, so the line says that manger takes avoir
in its compound tenses, which is true whatever the learner meant.

Josh decided, as he had for Konjugieren, that every diagnosed error earns the one more try Phase 4
gave slips, at half points. The diagnosis is checked before the slip, which settles the question
Phase 4 left open: "suis allé" for "suis allée" is one letter off, but the line about agreement
says more than "Almost!". The same ordering changed two of the older debug fixtures. Most of the
"slips" fixture's straight-to-the-correction answers (parle for parlé, prit for prît, viens for
vient) now earn a second try with a line naming the cell they are.

One approved line was reworded while building. "Those are the endings of verbs like parler" was
meant for "ils finent", but -ent is finir's ending too; what the learner missed is the -iss- of
the stem. The line now says "That is how verbs like parler are conjugated, and finir is not one",
which is true of every answer the check can match.

A smaller French wrinkle was elision. "C’est le passé simple" but "C’est l’imparfait" needed two
catalog keys, chosen by the tense name's first letter, since no single template can carry both
articles.

Every one of the fifteen kinds was tried in the simulator, in French on the iPhone and in English
on the iPhone and on a dark iPad. The 41 diagnosed cases and 10 undiagnosed ones are pinned by
`AnswerDiagnosisTests`, and the full suite rose from 736 to 746 tests.

After reading the summary, Josh chose to accept avoir for passer. The quiz had always expected
"je suis passé(e)", but passer's commonest use is transitive ("j'ai passé un examen"), and a quiz
that gives no context cannot rule that out. Passer's compound tenses now take avoir as a standard
variant, the same mechanism as the 1990 spellings, so "j'ai passé" passes and "suis passée" appears
quietly beside the checkmark. Only passer changed. Monter, sortir, and the rest keep the line about
the direct object.

## L'essentiel du verbe (2026-11-23)

Pedagogy Phase 15 ports Konjugieren's Verb Essentials. Given an irregular verb, the learner types
its three key conjugations, the third-person présent, passé composé, and futur: vient, est venu,
viendra. The verb page has shown those three forms, without a label, since the browse plan. Now
they can be practiced. Josh named it "L’essentiel du verbe" in French, over "Les incontournables"
and "Verbe en bref".

### What carried over

Almost everything. Konjugieren had found that the exercise is cheapest as three ordinary quiz
questions that share a screen, joined by a step ID, and that held here too. Phase 4's one more
try, Phase 14's diagnosis, the held correction, and the practice record all work per blank with no
change, and the record already mapped the il présent, passé composé, and futur to the three stems
it schedules. Typing "a venu" for venir's passé composé produced Phase 14's auxiliary line at
once. The trick that keeps the keyboard up also carried over: the rows above the field and the
rows below it are two separate lists around the one field, so the field never moves in SwiftUI's
hierarchy even as it moves down the screen.

### What French changed

The plan wrote the frame as `il ___`, but the quiz follows the pronoun-gender setting, feminine by
default, and Josh kept agreement required. So the exercise asks `elle [ ]` and expects "est
venue". The verb page's key conjugations stay masculine, since they stand without a pronoun.
Forcing il would have meant threading a gender through grading, frames, diagnoses, and
corrections for this exercise alone, and it would have taught less. A pronominal verb's frame
carries its pronoun, so se souvenir reads `elle se`, `elle s'`, `elle se`, and the learner types
only the verb.

"Irregular" needed a sharper definition than the plan's. `VerbDraw.isIrregular` counts rendre's
verbs, as French schools do, but the practice record keeps them as patterns, so a rendre blank
would have moved a pattern item instead of the verb's own. The exercise asks only verbs the record
learns one by one and that have all three forms, which leaves out gésir, with only "gît".

### What the simulator caught

The first pass showed every answer's mark twice: a check on the row, and the same check again in
the feedback slot above the next field. The slot exists so that a single-question quiz can show
the last answer's mark on the next question. Here the row already does that, so the slot now
appears only to ask for one more try. The second catch was smaller. "prend · a pris · prendra" in
the hub's description broke between "a" and "pris" on the iPhone, so the forms are now held
together with no-break spaces.

The suite went from 747 to 764 tests, and the session ended with Josh still to try it.

## Models, One Then Mixed (2026-11-23)

Pedagogy Phase 16 lets a learner practice one conjugation model alone, then mixed with the models
they already know. The idea comes from Pan et al. (2019), where practicing a pattern alone before
mixing it helped over two weekly sessions. Nobody has studied conjugation models as such, so it is
a bet, as it was in Konjugieren, whose ablaut groups are the counterpart of Conjuguer's models.

### The question Konjugieren never had

Every ablaut group in Konjugieren is a set of strong verbs, so its practice was simply Verb
Essentials over the group's verbs. Conjuguer's 98 models are not all alike. The third group and
aller are learned verb by verb, so Verb Essentials fits them. But Phase 11 had decided that the
first and second groups are learned as patterns: nous mangeons is one item shared by every verb
like manger, and je mange is parler's. Practicing manger's model through "mange · a mangé ·
mangera" would ask three forms that never show manger's change.

Josh chose to have a spelling-change model ask its marked cells: the cells that the practice
record keeps as the model's own patterns, which are also the letters the verb page prints in red.
Manger has seven of them, céder nine, appeler twenty-one. The three bases, parler, finir, and
rendre, get no practice of their own, since every quiz asks them, and neither do the handful of
models whose change touches fewer than five cells (rompre's il rompt is the only one of its kind).
Each of those pages now says why it has no practice, rather than leaving a learner to wonder why
manger has one and parler does not.

I added one rule of my own, that the passé simple and the subjonctif imparfait are left out. Verb
Essentials never asks a literary tense, and a Beginner practicing manger should not meet "que nous
mangeassions". A test checks, for all fifteen spelling-change models, that every marked cell maps
to the model's own pattern for each of its ten most frequent verbs. It passed the first time, which
says the marks belong to a model rather than to a verb.

### Two kinds that do not mix

A Verb Essentials round is a step of three rows on one screen, and a spelling-change round is ten
single questions. Rather than build a round that alternates between the two, a model mixes only
with known models of its own kind. A mixed venir round draws from prendre and aller, and a mixed
manger round from appeler and céder. Josh kept Konjugieren's proportions once he had seen it work:
three of five verbs, or six of ten questions, from the chosen model.

### The ladder, seen from the outside

The first venir round on the simulator answered all fifteen blanks right, and venir still was not
"known". The record explained it. Phase 15's fixture had asked venir's passé composé and futur
earlier that day, and an item climbs the ladder only when it is due, so those two stayed in the
first box, leaving 13 of 30 items past it. A second round made venir known. Konjugieren met the
same surprise and left the ladder alone, and so did this session.

### Driving it

The simulator rounds were typed by a small script that reads each question's verb, tense, and
person from the accessibility tree and looks up the answer in the Conjugator's own dump. It needed
three fixes along the way: compound tenses (the dump keeps only the first person), pronominal
verbs ("elle se"), and the single-question layout, where the tense is its own element. The run
also turned up a data error: écoconcevoir is filed under voir's model, so it would conjugate as
"écoconcevoit". That is now Josh's to decide.

The suite went from 764 to 784 tests, and the session ended with Josh still to try it.

## Il faut, Whatever the Setting (2026-11-23)

Two faults that Phase 16's simulator run turned up, fixed the same day at Josh's request.

The first was data. écoconcevoir, a recent coinage for designing a product with its environmental
impact in mind, was filed under voir's model in `verbs.xml`, so the app conjugated it as
"écoconcevoit". It is built on concevoir, and now it is filed under concevoir's model and gives
écoconçoit and écoconçu. Model practice made the mistake visible, because it asks a model's ten
most frequent verbs, and voir's model has only five.

The second had been there since the pronoun-gender setting existed. The setting is feminine by
default, so every third-person singular reads elle, and that included verbs with no subject to
agree with: the quiz asked "elle faut", and falloir's own page showed it. The fix gives each verb a
pronoun gender of its own, which is the setting, except masculine for an impersonal verb. Deciding
which verbs are impersonal came mostly from the data. The defect groups that keep only the
third-person singular already gather the weather verbs, falloir, apparoir, and chaloir. Pleuvoir is
the exception. It shares a group with poindre, which takes a real subject (l'aube point), so
pleuvoir and repleuvoir are named in the code rather than taken from their group. Other verbs used
only in the third person, such as advenir, incomber, and échoir, are not impersonal (la tâche lui
incombe), so they still follow the setting.

The harder part was finding every place that chose a pronoun. Grading, the answer frame, the
diagnosis, the spoken question, the results rows, the verb page, the on-device tutor's tables, the
widget, and the search and Siri lines each read the setting on their own. They now ask the verb.
The one helper that read the setting without a verb in hand had no callers left, so it is gone, and
a future caller cannot skip the rule by accident. A quiz result keeps the gender its question was
asked in, since the results list is drawn after the verb is out of reach.

The suite went from 784 to 789 tests.

## Reading Backward: Name the Conjugation (2026-11-23)

Phase 17 of the pedagogy plan ports Konjugieren's recognition exercise. Every other exercise in
Conjuguer runs one way: here is a verb and a cell, produce the conjugation. A reader goes the other
way. They meet fûmes on a page and need to know it is être, passé simple, nous. Practice tends to
transfer in the direction it was practiced, so the exercise shows a conjugation and asks for the
infinitive, typed, and the tense and person, chosen from chips so that nobody is tested on spelling
"subjonctif plus-que-parfait". Josh named it "Identifier la forme verbale", the wording of a French
worksheet. In English it keeps Konjugieren's "Name the Conjugation".

### The hard part is that French forms repeat

A bare conjugation is often several things. Suis is être's je présent and also suivre's je and tu
présent and its tu impératif. Vis is vivre or voir. Parle fills five cells of parler. Fait is a
participle and also il fait. Konjugieren faced the same question and decided to accept every
right reading and to avoid no prompt, since telling apart what a form can be is the skill itself.
Conjuguer follows. The bundled conjugation map, built for reverse search, names the verbs to try
for each word of the prompt. Each verb's cells in the level's tenses are then conjugated and
compared, in both genders, so that est allée and est allé both count as aller's passé composé.

Pronominal verbs needed a decision of their own. The conjugator writes souviens for se souvenir's
je présent and leaves the frame to add "je me". A bare souviens is something no French text
prints, so Josh chose to show the reflexive pronoun as French writes it: me souviens, s'est
souvenue, souviens-toi. That gives away part of the person, as it would for any reader. The
impératif passé of a pronominal verb has no written form at all, so the draw asks its passé composé
instead.

### Grading in parts

An answer has three parts, and Konjugieren's rule carries over intact: a part is wrong only if
changing it could make the answer right. So être · indicatif présent · tu for suis is told "Check
the person", and suivre · passé simple · je is told "Check the tense". A suivre answer is graded
against suivre's own cells, because the learner typed suivre. If any part is right, the learner
gets one more try at half points, with that line. If nothing is right, the correction appears at
once and lists every reading, one line per verb and tense, persons together.

Recognition answers are not recorded in the practice record. The Conjuguer plan had said they
would be, but it was written before Josh's Konjugieren answer. Asked again, he kept that answer:
recognizing fûmes does not show that you could produce it.

### What the simulator showed

The first look at Advanced was nineteen fat chips that filled the iPhone, with the field pushed
under the floating accent row. Smaller type and tighter padding gave back about a third of the
height. At Intermediate's eleven chips, everything now fits above the key row. At Advanced, Check
still sits under that row when a hardware keyboard is attached, which Konjugieren also saw, and
Return checks the answer. A clumsy tap on the field landed on the î key and typed "îetre". The
grade answered "Vérifiez l'infinitif." That was the right response, and it was a better test than
the one planned.

Building a round's prompts first took about a quarter second on this Intel Mac, because every
candidate verb's compound tenses were conjugated twice, once per gender. A cheap filter fixed most
of it: a compound cell ends in the verb's participle, so a verb whose participle is not the
prompt's last word skips its compound tenses altogether.

The suite went from 789 to 807 tests. The session ended with Josh still to try the exercise.

## Seven Hundred Fifty Sentences with a Hole in Them (2026-11-23)

Phase 18 of the pedagogy plan ports Konjugieren's Sentences exercise. The quiz shows a short French
sentence with its verb missing, "Hier soir, nous [ ] au cinéma.", and the learner types the
conjugation. Both sides of the drill debate agree that practice tied to meaning is the strong
kind, and a pronoun alone means nothing. In French the exercise is "Phrases à trous", the name a
French classroom gives it.

### Four answers, one of them bold

Josh answered four questions before any code was written. Sentences are an exercise of their own,
a row in the Quiz tab's Exercises card, not something mixed into the default quiz. The French name
is Phrases à trous. Every quiz's results offer a verb's example sentence as a reward on its first
right answer, including the dozen examples Claude wrote for verbs that literature never quoted,
labeled as such. The fourth answer was the bold one. In Konjugieren, Josh reviewed a first batch of
117 sentences before handing the other 619 to Claude's reread. Here he chose to do all 300 verbs in
one session, with Claude's full reread from the start. Rereading every sentence is a different
promise from sampling a few, and the session kept it.

### Drafting in parallel

The content is 750 sentences. Each of the 25 most frequent verbs gets five, one per group of
tenses plus a passé simple in a short narrative ("Napoléon {prit} le pouvoir en 1799."). Verbs 26 to
100 get three, and verbs 101 to 300 get two. Ten Sonnet subagents each drafted a range of verbs at
the same time. Each worked from one brief, which is now `plans/gap_sentences.md`, and one sheet
listing its verbs: gloss, auxiliary, defects, and every simple-tense form as the app's own
Conjugator writes it, taken from the dump the corpus pipelines use. With the forms in front of
them, the drafters had little left to get wrong. They finished in about a minute each.

### The check that caught a rule, not a typo

The machine check conjugates each sentence's cell and compares it with the braces. On its first
run it passed 745 of 750 sentences. All five failures were être verbs in compound tenses. The brief
had told drafters to mark a sentence's gender only when the subject was feminine. That is not
enough: "nous {sommes restés}" with no gender would follow the learner's setting, which is feminine
by default, and expect restées. So the check requires a gender wherever the answer would change
with the setting, and the brief now asks for "m" as well as "f". The failures were the brief's
fault, not the drafters'.

### What the reread found

Twenty-three sentences changed. One was a real error that the machine could not see:
"Je {annoncerai}", where French elides to J'annoncerai. Another was a grammar fault French teachers
mark in red: "Pars tôt pour que tu évites", where the clause has the same subject and wants "pour
éviter". The rest were matters of taste and idiom. "On" was mixed with "nous". "Mes parents coupaient
mes cheveux" became "me coupaient les cheveux". One sentence said "chez vous" and "à la maison"
together. One claimed that architects once designed houses without windows. On the English side,
"You will maybe win the race" became "Maybe you will win the race".

### One blank, not two

Konjugieren's sentences can have two blanks, because German separates its prefixes: "{Fängt} der
Film bald {an}?" French separates nothing, so a second blank would only be needed when a negation,
an adverb, or an inversion splits a compound tense. The brief forbids that, and "Ce matin, j'{ai
fini}" replaces "Je n'ai pas fini". The payoff is one field. It keeps the keyboard from one sentence
to the next, and the layout stays simple: words wrap around a field of fixed width, so the width
gives away nothing about the answer's length.

### What the simulator showed

The first sentence on screen exposed a hole in the design: "[ ] dîner chez nous samedi !" The
answer could be viens or venez, and the English, "Come have dinner", does not say which. The
one-line quiz has always shown "(tu)" before an impératif. Sentences now do the same. The rest
worked as hoped. "Sommes allés" for "Marie et moi, nous" drew the agreement diagnosis, in French,
inside the sentence. "Fait" for the king's "fit" was named as the présent. The held correction
showed the completed sentence. The results offered venir's example from Zola, with its Markdown
underscores showing, a fault in the example pipeline rather than in this phase.

The suite went from 807 to 826 tests. The session ended with Josh still to try the exercise.

## Two Older Faults: a Gender and Some Underscores (2026-11-23)

The Phase 18 check turned up two faults older than the phase, and Josh asked for both fixed.

The first was the results sheet. Every row for je, tu, nous, or vous named a gender, so an
impératif read "Impératif - tu (fém.)", as if a command could agree with someone. The answer frame
has always known better: it shows the gender only for a compound tense, the only kind whose
participle can agree, and shows it there for avoir verbs too so as not to give the auxiliary
away. The results label now follows the same rule.

The second was in the data. Nine literature examples still carried Project Gutenberg's
underscores, its plain-text way of marking italics: "L'_Assommoir_ est venu à son heure", Molière's
_Tartuffe_, Flaubert's schoolboy copying _ridiculus sum_. Rendering them as italics was the obvious
fix, and it would have done nothing visible, because Work Sans, the app's font, ships without an
italic face. (That also means the sentence lines I set `.italic()` in Phase 18 read upright.)
French has its own answer for a title set without italics: guillemets. So each span became
« … », the narrow spaces the app uses everywhere, with an elided article moved inside
the marks: « L'Assommoir » est venu. The conversion lives in the verb-pass library, and the
script that writes new examples calls it. A test now fails on any underscore that slips back in.

The aside about upright italics did not stay an aside. Asked to choose between deleting the dead
`.italic()` calls, styling the lines another way, or giving the font an italic, Josh chose the
italic. The Work Sans repository publishes static italic faces under the same Open Font License the
Info tab already credits. Its `WorkSans-Italic.ttf` has the same family name and the same metrics as
the bundled regular face, three minor versions newer, so registering it in `Info.plist` was enough:
SwiftUI's `.italic()` on the custom body font found the family's italic face, and the completed
sentence in a correction now slants. With an italic face in hand, Josh then asked for the
Gutenberg titles in italics too, so the guillemets came out of the data again. The examples keep
Gutenberg's underscores, which are the source's own record of what was italic, and the app reads
them: each span renders as emphasis on the verb page and in the results, and the widget, whose
example line is italic throughout, gets the text with the markup removed. Venir's page now reads
L'*Assommoir* est venu, as Zola's printer set it. A test fails on an odd number of underscores,
which would tip the rest of a sentence into italics.


## Which Tense Would a Speaker Use? (2026-11-24)

Pedagogy Phase 19 ports Konjugieren's choice questions. The typed quiz asks a learner to produce a
cell that someone else has named, *imparfait, je*, and never asks the harder question of which cell
a sentence calls for. A choice question does: it shows a setting, "Dans une conversation", and the
same sentence twice, "Si j'avais plus de temps, je voyagerais" and "Si j'aurais plus de temps, je
voyagerais", and the learner taps the one a speaker would say. Right or wrong, the card then holds
on a one-line reason ("Après si, une hypothèse se met à l'imparfait, jamais au conditionnel"),
because a choice of two can be a lucky guess and the reason is the lesson.

French gave this more to work with than German did. Josh took all five contrasts on offer: the
passé composé against the imparfait, the si clauses, the conditionnel of politeness, the subjonctif
against the indicatif, and the passé simple against the passé composé by register. He also chose
about sixty items with my full reread standing in for his review, as he had for the Phrases à
trous sentences. Everything else came over from Konjugieren as Josh decided it there: one choice
in every default round from Elementary up, the held card, ten points or nothing, no second try and
no re-ask (either would ask a question whose answer is now known), and nothing written to the
practice record, since recognizing the right tense is not evidence of producing it.

I drafted the 66 items myself rather than handing ranges to Sonnet subagents, as Phase 18 had
done. A Phrases à trous sentence is a vehicle for a conjugation. A choice item is a claim about
French grammar, and each one needed a judgment rather than variety. The machine check, which reads
each of the two sentences as a Phrases à trous sentence and conjugates it with the app's own
Conjugator, passed every conjugation on its first run. It caught a different kind of mistake:
dormir is not among the 300 most frequent verbs and pleuvoir not among the 1,000, so their items
would never have been asked at their levels. Travailler and faire took their places. The reread
then changed five items. One wrong sentence was wrong twice over: "vous avez lu toujours" breaks
word order as well as the tense rule. *Devine quoi* is an English calque. And two polite requests
did not contrast enough, because "Avez-vous un moment" is already polite. *Je veux* against *je
voudrais* makes the point that *avez-vous* against *auriez-vous* only gestures at.

The surprise of the session was a test about rester. `QuizDrawTests` checks across 120 seeded
quizzes that no verb outside the core dominates a level, and with choices in the round, rester
took 20 of the Elementary questions where the cap allows 19. Two causes turned up, one real and
one an artifact. The real one: a round now draws nine typed questions, and the rule that half ask
an irregular verb rounded nine down to four. Two of those four are always core verbs, so only two
of the other seven were irregular, and regular verbs like rester gained share. Rounding the half
up restored the balance and leaves a round of ten unchanged. The artifact: I had drawn the choice
before the typed questions, so every seed's typed draw came from a different stretch of the
random stream. A probe showed that nine questions drawn from the original stream gave rester 10,
much as ten had given 11. Drawing the choice afterward means the typed questions are exactly what
a nine-question round would draw. The test was right to flag this. It just took a probe to see
which half of the jump was the mix and which half the seed.

The suite went from 829 to 846 tests, all passing. On the iPhone, a real Elementary round asked
its choice second, after a typed miss. The keyboard got out of the way for the two sentences and
came back for the next field after Continue. The iPad showed the card in dark mode with each
sentence on one line. Josh has yet to try it.

## SwiftLint 0.65.1 (2026-11-24)

Setting up SwiftLint in Konjugieren meant upgrading Homebrew's copy from 0.52.3 (May 2023) to
0.65.1, because the old one could not parse Swift 6 syntax and misread switch expressions. The
upgrade cost Conjuguer fourteen new warnings, all fixed here. Nine were `opening_brace`, which now
wants the `{` of a multi-line `if let …` condition on the condition's last line, not alone below
it. Autocorrect moved those. Two were `legacy_swiftui_aspect_ratio`: `.aspectRatio(contentMode:
.fit)` became `.scaledToFit()`, and autocorrect put it on the same line as `.resizable()`, which
`multiline_function_chains` then flagged, so each went back on its own line. Two were
`optional_data_string_conversion`, which prefers failable `String(bytes:encoding:)` to
`String(decoding:as:)` because the latter silently substitutes U+FFFD for invalid bytes.
`ConjugationIndex.nearestFolds` now skips an undecodable candidate, and the decompressed
`ConjugationMap` falls back to an empty map, as a missing file does.

The last was a `superfluous_disable_command` on the bracketed `redundant_type_annotation`
exception around `ScrollToBottomTip.isUnlocked`. TipKit's `@Parameter` macro needs that `: Bool`,
and 0.52.3 flagged it. 0.65.1 does not, so the bracket and its comment are gone. The macro still
needs the type, so do not let a future autocorrect strip it. All 846 tests pass.

## Mastery (2026-11-24)

Pedagogy Phase 20 gives the Quiz tab a Mastery page that shows what the practice record has made
secure at the learner's level. Konjugieren built the same page with two kinds of item: weak-verb
patterns, a mark per person in each conjugationgroup, and the key conjugations of its 50 most
frequent strong verbs. I expected a port. A throwaway probe test showed why it would not be one.
It asked every band verb every cell of each level and counted the patterns the record could hold.
The counts were 46 at Beginner, 223 at Elementary, 368 at Intermediate, and 901 at Advanced.
About half came from the spelling-change models (manger, appeler, payer, and fifteen others),
whose changed cells Phase 11 had made patterns of their own. The probe also found only 36
irregular verbs in Beginner's top 100, so Konjugieren's fixed 50, which fit inside its own
Beginner band, would here have listed 14 verbs a Beginner quiz never asks.

So the mockups I showed Josh had three sections instead of two: the regular families (-er, -ir,
-re) by tense with a mark under each person, then a card per spelling-change model showing only
its changed cells, then the irregular verbs with their key conjugations. He chose that split over
a grid, a row under My Mistakes in From Your Practice, and the band's irregular verbs up to 50,
each the recommended option. The grid lost on a detail particular to how the record counts. An
irregular verb's présent, impératif, and imparfait are one item, so in a verb-by-tense grid those
three cells would always look alike.

The patterns a level shows are the ones a band verb can be asked, so the page agrees with the
quiz. Computing that the obvious way takes seconds at Advanced. Which patterns exist depends only
on a verb's model and on whether its compound tenses take être, though, so the page measures one
verb of each kind per cell and caches the result per level. A test checks the shortcut against
the slow way at three levels. I ran it once at Advanced as well, where it passed, then left
Advanced out, because ten seconds is a lot to add to every run.

The page found two things in the record's mapping that a learner will see. Lancer's imparfait
marks nous and vous (lancions) as changed cells, because the Conjugator capitalizes the c that
returns there. At Advanced, fiche and maudire fill whole cards with compound tenses, since their
participles are marked. Both are Phase 11's decisions, faithfully displayed, and Josh may want
one of them changed.

For the simulator check I seeded mastered items straight into the App Group plist, with the app
terminated, and restored it afterward byte for byte. The page writes nothing, so that was safe.
One trap: a swipe that starts on the tab bar taps Quiz and pops back to the hub. The suite went
from 846 to 860 tests, all passing. Josh has yet to judge the page on his phone, which the phase
requires before it is done.

## Speed Round (2026-11-24)

Pedagogy Phase 21 gives the Quiz tab a Speed Round: sixty seconds of questions on what the
practice record says is mastered, counting right answers. It is the fluency strand of Paul
Nation's four, speed for material already accurate, and it is where Conjuguer's old identity as
a timed quiz now lives. The default quiz retired its time bonus in Phase 5 and hid its clock in
Phase 7. The French name is "Contre-la-montre", the cycling time trial, which Josh chose over
"Partie éclair". A time trial is a race against the clock with no rival, and the round ranks
against nothing but the learner's own best.

The phase's one open question was what the round offers when too few items qualify. An item is
mastered in the third box of the review ladder, so nothing gets there sooner than three days
after its first right answer. Josh kept Konjugieren's answer: the round opens at five mastered
items and repeats them as the minute needs. Below five, the hub's row says how many there are so
far.

Most of the port was mechanical, and Konjugieren's design carried over whole. A miss never holds
the round. Its right answer rides on the next question, and the round records nothing either way.
The interesting difference was in what a mastered key conjugation may ask. Konjugieren asks any
cell of the same stem that the level asks. Conjuguer's level slots carry verb pools rather than
verb restrictions, and a straight port would have let mastered vient ask qu'il vienne. The
default quiz never asks that, because its subjonctif présent pools hold only regular verbs and
être, avoir, and aller. So the round asks a cell only where the tense's pools admit the verb. A
test pins venir against être at Intermediate.

The miss line needed one small piece of new machinery. Conjuguer's right answers carry no
pronoun, so "venir · viens" says too little. `AnswerFrame.writtenOut` fills the question's frame
with the answer, which gives "(tu) viens !", "j'aide", and "je me souviens", with the narrow
no-break space before the "!". Its first test expected "il vient" and got "elle vient". The test
world's pronoun setting defaults to feminine, so the case moved to nous, which no setting
changes.

Looking at the screens caught one thing the tests could not. In French the status row, "Bonnes
réponses : 0" beside "Temps restant : 0:51", wrapped to two lines on the iPhone. It now shows a
check with the count and a timer with the time, and VoiceOver still reads the words. The suite
went from 860 to 880 tests, all passing. Josh has yet to try the round on his phone.

## A Daily Session and a Streak (2026-11-24)

Pedagogy Phase 22 gives the Quiz tab a daily session, a streak, and an optional reminder. The
session is ten questions at the learner's level, filled first with whatever the practice record
has due and then with the default quiz's draw. Finishing one extends the streak. The French name
is "Séance du jour", and a streak is a "série", proposed in the session for Josh to judge.

The phase is a port of Konjugieren's, and its rules came across whole: one missed day is repaired
by two sessions the day after, the bridged day does not count toward the length, the widgets do
not show the streak, and the streak is sent only in bands. Konjugieren's `DailyStreak` stores
finished sessions per calendar day and computes the streak from them, keeping only the last two
runs, since a run can join only the one just before it. It ported almost verbatim, and so did
its tests. The 25-hour day moved from Berlin to Paris, which turned its clocks back the same
night.

The draw was where Conjuguer was simpler. Konjugieren wrote a `dailyQuestions` of its own.
Conjuguer's default quiz already mixed due items into its draw, held to the level's tenses and
band, up to three a round. A daily session is the same draw with a limit of ten and no choice
question, so it became a scope flag. `QuizScope.dueItemLimit` is ten for it and three otherwise,
and `dueQuestions` takes the limit as a parameter.

The reminder schedules one notification a day for two weeks rather than one that repeats. Each
can then say what that day will have due, or that the streak needs repair, and a day whose
session is done gets none. One trap was Conjuguer's own. The app rescheduled at every
activation, and the first activation comes before the verbs finish loading, when nothing counts
as askable. That would have scheduled two weeks of reminders that each said nothing was due. So
`rescheduleReminders` leaves the reminders alone until the verbs are loaded, and the launch task
reschedules once they are.

A tapped reminder opens `conjuguer://quiz/daily?source=reminder`. The other `quiz/` targets start
a quiz from `World` directly. This one instead leaves a request that the Quiz tab picks up, as
Konjugieren's does, so the tab's own `start` runs and the answer field gets the keyboard. On the
simulator the link opened from the Verbs tab straight into a focused "Séance du jour". The
reminder fired at the minute set, and the seeded repair ran to "Série : 3 jours". The suite went
from 880 to 905 tests, all passing. Josh has yet to try it on his phone.

## Personal Bests and Achievements (2026-11-24)

Pedagogy Phase 23 gives Conjuguer nine Game Center achievements and puts the personal best on the
results. Josh approved the list before anything was built. Four achievements build a Gothic arch,
one for every pattern of each level: Premières pierres, Les murs, La voûte, and La clé de voûte.
Four count irregular verbs: Les piliers (être, avoir, aller, faire, and the four modals), then 10,
25, and all 50 of the Mastery page's irregular verbs. The ninth, La maison d'être, is the plan's
own suggestion: the passé composé of the seventeen verbs French schools draw in a house. Every
one counts what the Mastery page counts, an item in the third box of the review ladder, so
nothing rewards volume of play.

The maison d'être showed how the practice record thinks. Its seventeen verbs are not seventeen
items. Eight are irregular, so each brings its own passé composé key conjugation. The other nine
are regular -er verbs and descendre, which the record keeps as shared patterns, so arriver,
entrer, rester, and the rest are all the six persons of "-er with être". That makes twenty items,
built by asking the record's own mapping (`PracticeItem.exercised`) what each verb's passé composé
exercises, rather than by listing them.

The personal best turned out to be half built. Phase 8 had already split the single best score
into one per level and shown it at the hub's foot. What remained was the line on the results,
"New personal best!" or "Your best: n", which the Speed Round already had. So the Speed Round's
two properties became general ones that a ranked round fills too. Josh also chose to have Reset
Practice forget the bests, which live in `Settings` rather than beside the record.

One departure from Konjugieren was about cost. Konjugieren reported achievements at every launch.
Here, the first measurement builds every level's pattern layout, about a tenth of a second, and
Conjuguer signs in to Game Center only when the Quiz tab appears. So reporting became a protocol
extension on `GameCenter` that measures nothing while signed out, and signing in reports. The
real conformer still holds reports until Game Center says what it has, and sends only what has
risen, since a wrong answer can push an item back down the ladder but an achievement once earned
stays earned.

The artwork came from `gpt-image`, two drafts per achievement, every prompt naming Conjuguer's
own colors by hex: a slate-blue rim, charcoal, mint white, and the rose red the app uses for an
irregular letter, here the keystone and the shields' numerals. Konjugieren's medals were gold on
black, the German flag's colors; these are deliberately not. Josh liked all eighteen and left the
pick to me, so the first draft of each went to App Store Connect.

Creating the nine there by driving Chrome taught two things the walkthrough had not known. App
Store Connect allows 120 characters for an achievement's description, and several French
descriptions, written without a limit in mind, ran to 140. They were cut before entry, the
French saying "dans 7 jours" where the English says "a week away". And the form defaults an
achievement to hidden, the opposite of what a learner aiming at a milestone needs, so each was
switched before saving. All nine were read back afterward and wait, unsubmitted, for the 2027
version.

The simulator check had one mishap. On the iPad, a swipe written in screenshot pixels rather
than points started at the home indicator and shrank the app into a window. The window's green
button restored it, and the verify skill's notes now warn about it. The suite went from 905 to
930 tests, all passing.

## The Daily Challenge (2026-11-24)

Phase 24 of the [pedagogy plan](../plans/pedagogy_implementation.md) added the last of the
report's motivation suggestions: a daily challenge, five questions a day at each level, the same
on every device on the same date, taken once and shared as a few lines of text. Konjugieren built
it nine days earlier, and Josh approved its shared text there, so the one question asked here was
whether Conjuguer's should match. He took Konjugieren's shape with one change of color. Konjugieren's
dots are yellow, orange, and red because its quiz shows progress dots in those colors. Conjuguer
has no progress dots, so the shared text uses the colors of its results' marks: 🟢 for right, 🟠
for right on the second try, 🔴 for wrong. "Défi du jour" sits beside the "Séance du jour" of
Phase 22.

"The same for everyone" is the whole feature, and it rests on a seed. The challenge's key is the
learner's own calendar day and the level, so two learners in Paris and Montréal share the 24th's
challenge even though their 24ths begin six hours apart, as Wordle's players do. The text
`challenge-2026-11-24-elementary` is hashed with FNV-1a, which gives the same number in every
process, unlike Swift's `Hasher`, and that number seeds the default quiz's balanced draw. Nothing
from the device goes in: no due items, no My Verbs, no choice question. A test pins the seed's
text and its number. It cannot pin the questions themselves, since the standard library's
`randomElement` and `shuffled` could use the generator differently under a new toolchain, and an
import of verbs moves the frequency bands. So the promise is the same challenge within a build,
which is the promise that matters while everyone runs the same release.

Conjuguer's draw needed one thing Konjugieren's did not. Konjugieren's draw returns a finished
cell. Conjuguer's returns a verb and a tense and lets the quiz's own shuffled decks choose the
person, and those decks belong to one quiz on one device. So the challenge draws each person
itself, from the same seeded generator, among the persons the verb's defect group has.

The quiz widget used to ask a question about the verb of the day. Now its question is the first
of the day's challenge at the learner's level, and tapping it opens the challenge. That changed
what the widget's three wrong answers can be. The old question came from six tenses that all have
persons; the challenge can ask an impératif or a participle. The new wrong answers follow
Konjugieren's recipe, one of the same tense, one of the same person in another tense, one more of
either, with one rule added for French: a finite question is offered no impératif or participle,
since "souviens-toi" among four plain forms gives itself away. Changing the level now rewrites the
widget's bundle, and the simulator showed it: Intermediate asked contracter in the futur, Beginner
retrouver in the impératif.

The challenge asks no re-ask, so that the results are exactly the five questions the shared text
reports. A wrong answer still holds its correction, and a slip still earns its second try at half
points, which is what the orange dot means. In the simulator a slip, "implantes" for "implantez",
was diagnosed as the présent for tu and corrected on the second try, and Copy from the share sheet
gave the approved French text, narrow spaces before its colons included.

One small fix came from listening to the accessibility tree rather than looking at the screen.
The taken row first read "Relevé aujourd’hui : Du premier coup : 3 sur 5…", two colons in a row.
It now reads the result's sentence alone, the hint already saying it shares today's result. The
suite went from 930 to 951 tests, all passing. Both simulators' defaults were exported before
the check and compared key by key afterward; `defaults import` merges rather than replaces, so
the challenge's new key had to be deleted by hand.

## Closing the Pedagogy Port (2026-11-24)

The last session of the pedagogy port was an audit, not a feature. Twenty-four phases had each
kept their own privacy lines, docs, and tests, and the Closing's job was to read the whole against
the code at once, the way no single phase could.

The suite came back clean: 951 tests in 90 suites, the count Phase 24 left. The privacy audit was
the interesting part. Diffing `Analytics.swift` against the commit before Phase 1 gave nine new
signals, seven new parameter keys, three retired ones (the score among them), and sixteen new
`source` values, and every one had its staged lines in English and French. Konjugieren's Closing
had found a real leak at this step: the question reached on a quit counted re-asks, which are
inserted only after a wrong answer, so a quit at question 13 of a round of ten told the developer
that at least three answers were wrong. Conjuguer never had that bug. Its Phase 7 was written after
Konjugieren's Closing and counted the round's questions alone from the start, a small case of a
port inheriting a lesson rather than a defect.

What the audit did find was quieter. Two new screens, the custom quiz's editor and the list of
models to practice, report themselves by type name, and no section had named them. The policy's
"quiz" already covers both, so no sentence changes, but the release-day check needs to know the
values exist. The other was a link. A `conjuguer://quiz/daily` or `quiz/challenge` link with no
`source` reports `deeplink`, and the long bullet listing where a quiz can begin never mentioned a
link. The new section rewrites the bullet in both languages. Looking for who writes bare quiz
links turned up one more. `conjuguer://quiz/start`, the default quiz's link, reported `tab`, as
if the quiz had begun on the Quiz tab, and the Quick Quiz control in Control Center and the Start
Quiz shortcut both send exactly that link. Josh chose `deeplink` for it, like the other quiz
routes, so those two now say they came from outside the app, and the bullet names Control Center
and a shortcut too. Splitting the intent, as Random Verb's already is, would let them say which.

The architecture doc's Quiz section is 1,200 lines, too long to verify comfortably in one sitting.
Two Sonnet subagents took half each, with instructions to report only claims the code contradicts
and to cite file and line. Everything they found was checked in the code before it was changed,
and eight were real. The doc said Reset Practice erases three things, the record, the last result,
and the Speed Round's best, but by Phase 23 it erased five and rescheduled the reminder too. It
said every answer moves the practice record, but Name the Conjugation, the choice questions, and
the Speed Round were each deliberately kept out of it. It counted five spelling changes where the
code has six. None of these was a phase being careless. Each phase updated the paragraph about its
own feature, and an older paragraph's summary went stale as later features joined it.

The last task was a note for the sibling apps, and checking it in their code, read-only, made it
shorter and more useful. A Phase 10 suspicion about Konjugieren losing a kept verb list at launch
turned out to be impossible there, since Konjugieren parses its verbs before anything reads its
settings. Konjugieren does send `deeplink` from a bare challenge link without staging it, the same
gap found here. And Conjugar keeps the quiz score on its ranked round, by Josh's own decision for
that app, which contradicts this plan's claim that dropping the score makes the three apps agree.
That one goes to Josh.

## The README Catches Up with the Browse and Pedagogy Ports (2026-11-24)

With both ports closed, the README still described the app of August: ten screenshots, a quiz of
"four levels" and "one more try", and a feature list with no reverse lookup, no practice hub, and
no etymologies. Josh asked for new screenshots in English and dark mode, the minigame's excepted,
and for whatever wording the README needed. Konjugieren's README, rewritten on 2026-11-16 after the
same two plans, was the model: an opening that calls the app two apps in one, a section for each
half, and screenshots grouped by what the learner is doing.

### Twenty-six screenshots

The App Store driver, `scripts/take_screenshots.sh`, shoots nine fixed screens in alternating
appearances, so it did not fit. The shots were driven by hand on the project's own simulator, the
Conjuguer iPhone 17, which took dark mode at once despite the skill's warning that it once would
not. The status bar was pinned to 9:41 and a full battery with `simctl status_bar`, and cleared
afterward. The simulator already held a practice record from the pedagogy phases, which made the
review card, the hub's "12 questions due", and the Mastery page's half-filled circles appear
without seeding anything.

The quiz fixtures did the rest. `diagnoses` asks aller's passé composé first, and with the
feminine pronoun setting, typing *ai allée* produced "Aller takes être, not avoir, in its compound
tenses. Try once more.", and typing it again produced the held correction with its lightbulb.
`essentials`, `recognition`, `sentences`, and `choices` opened their exercises on known questions.
The results came from the `screenshot` fixture, whose exported answers a loop pasted in, with one
slip and one junk answer for a realistic mix. The loop read each question's verb from the
accessibility tree by its position, and a re-ask broke that, because the "Asked Again" capsule
takes the verb's place. The Daily Challenge has no fixture, so its five questions were answered by
hand, one of them in the wrong person to earn an orange dot.

Partway through, Josh asked for the software keyboard in the quiz shots. The simulator had a
hardware keyboard attached, which floats the accent row over the tab bar and shows no keys. Pasting
needs the hardware keyboard, since Cmd+V arrives as hardware key events, so each quiz shot pasted
its answer first and then clicked Simulator's I/O > Keyboard > Connect Hardware Keyboard to detach
it, the same order `take_screenshots.sh` uses. With the keyboard up, the held correction and Name
the Conjugation do not fit on one screen. The correction was scrolled to show both answers and the
diagnosis, and Name the Conjugation to show *fûmes* and the chosen tense, leaving the person chips
below the keyboard.

The Info tab's tense list was dropped for the top of the Info list, which shows the articles, the
new history of the French verb system, and the tutor in one screen, where the scrolled tense list
had ghosted text under the status bar. The images were resized to 800 points wide and quantized to
256 colours, keeping the smaller of the dithered and undithered versions of each, as in August:
2.7 MB for all twenty-six. Five old files went, since their screens now have new names.

The run left marks in the simulator's App Group: today's Intermediate challenge is taken, the
practice record holds the quiz answers typed for the shots, and the hardware keyboard is attached
again.

### What the text says now

The opening calls the app two apps in one. The reference section covers search by conjugation and
the conjugation map as a build product, the verb page's order and its last three cards, My Verbs,
the review card, and collections. The quiz section covers grading, the answer frame,
`AnswerDiagnosis`, the held correction, levels and bands, the practice record, the five exercises,
the choice questions, the daily session and challenge, and what analytics never send. A short
section on the data-driven conjugator, `World`, and the test suite replaces nothing, since the old
README had none. A note says the App Store's 2.2 predates all of it.

One claim did not survive a check. The first draft said every verb has an example sentence "from
French literature". `literature_examples.json` has an entry for every verb, but about 2,700 of its
6,328 were written by Claude when no quotation could be found, and about two hundred more come from
Wikipedia. The README now says that thousands of verbs have a quotation from Flaubert, Zola,
Proust, Molière, or another writer, and calls the rest what they are, example sentences. The
etymology claim held: `Etymologies.json` has a non-empty entry for all 6,326 verbs in both
languages.

## Reviewing the Browse Port (2026-11-25)

Josh asked for a review of everything the browse plan built for the Verbs and Models tabs: about
11,500 added lines in 128 files, which the pedagogy plan has since edited. The findings are in
[`docs/verb_browse_review.md`](verb_browse_review.md). Nothing was fixed. The open questions and a
plan, `plans/verb_browse_fixes.md`, wait for Josh to read it.

### How it was done

I read every browse-era file myself, and five Opus reviewers each read one slice without seeing my
notes: the search core, the verb list, the verb page, the Models tab with collections, and
deeplinks with intents. Their reports were proposals. I read each against the code, and ran the
app on Conjuguer's own simulators for the ones a trace could not settle. Josh's prompt asked that
Konjugieren's review of the German original not anchor this one, so I wrote all of my own findings
to disk before opening it, and only then checked each of its findings here.

That order paid for itself in both directions. Konjugieren's review found five things in Conjuguer
that six readers had missed, the best of them that Look Up a Verb cannot open the page of an
infinitive with a twin (pêcher and pécher, coûter and couter: 26 pairs here). And the independent
read found what the German review had no reason to look for, since the defects sat in what the
port added or in what Conjuguer already had.

### What the simulator settled

The plan's Phase 12 had left a note: a link that arrives while a verb sheet is up is sometimes
dropped or late. Reading suggested why. `VerbBrowseView` and `InfoBrowseView` both attach a sheet
to `world.verb`, so once the Info tab has been visited, two tabs try to present the same page. One
link after one visit to the Info tab logged UIKit's "Presenting view controller … from detached
view controller … Will become a hard exception in a future release", built the page's headings
fifteen times where a fresh launch built them six times, and stored an `openCount` of 2. So every
deeplinked verb was counted twice in the learner's record and in the visit signals. The duplicate
sheet is older than the plan; the plan hung the record and four new entry points on it.

Three more were reproduced. A verb link inside an article opened by an `info/` link closed the
article and opened nothing, with SwiftUI's "only presenting a single sheet is supported" in the
log. An unknown `list/` link closed the verb page that was showing, because `handleURL` clears
before it resolves. And on the iPad, ê tapped in the empty Models search field was lost, while the
same tap after one typed letter worked: Phase 10 fixed that for the Verbs tab and never moved the
Models tab's copy over, though the two functions carry the same comment word for word.

One suspicion died. Related verbs are found by reading the etymology for `~base~`, and I expected
a race in which the base cache filled before the etymologies loaded. They load synchronously on
first use, so there is none. What remains of that worry is a maintenance trap: the base rule reads
prose in the interface's language, a reviewer's Python port found the same 1,412 bases in each
language today, and nothing tests it.

### What was not done

Three findings stayed suspected. Confirming that the review card's push is dropped on iPad meant
clearing the simulator's recents, which is Josh's test data, so I left it. The control's deferred
link needs a device, and the index loading on the main actor needs a Release timing. The runs did
leave marks: the iPhone simulator's record gained opens of rire, boire, and lire, and the iPad's
review card for venir was revealed. `scripts/count_tenses.py` was not read.

A line-count note for the next review of this size: my own read took most of the session, and the
five reviewers finished in ten to nineteen minutes each. Their value was less in speed than in
the findings that come from tracing one input by hand, such as "nous nous sommes levés" losing a
pronoun on its way through a link, which a read for structure passes over.

## A Plan for the Browse Review's Fixes (2026-11-25)

Josh read the review and answered thirteen questions in three rounds, taking the recommended
option each time. [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) turns the answers
and the review into thirteen phases and a closing. Its shape is Konjugieren's plan of the same
day: the review is the specification, the plan adds order and decisions, each phase records how it
differed, and a phase that changes what Josh can see waits for him before git.

Four of his Konjugieren decisions were asked again for Conjuguer and all four held: collection
progress counts a verb once it has ever been opened, so that Clear and the swipe forget only the
recent history; `VerbBrowseView` is split in full; the two-day-old migration goes; and the git
rule is the same. Reading Konjugieren's plan before asking saved a round, because it had already
found the question that the progress decision raises, where a full forget should live. Here the
answer is Reset Practice.

Two answers make this plan larger than its model. Routing becomes one routed sheet behind a
parsed link type, which is the root of four of the bugs the simulator reproduced, and each window
gets its own router, where Konjugieren's plan only looks at two windows in its closing. So the
first six phases are a chain: the parser, the sheet, the router, the dead fallbacks, the search
model, the view's split. The rest stand alone.

The plan had to name five findings that Konjugieren's review made and mine did not. They carry
that review's labels with a K in front (K-F1, K-S8, and so on), so that a session reading "S8"
cannot take the idle sort picker for this review's S8, the two identities of a verb. A script
checked that all 64 of the review's labels appear in the plan.

## Browse Fixes, Phase 1: A Link Is Parsed Once (2026-11-25)

The first phase of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) replaced the
deeplink grammar's eight `URL` builders and three hand-written parsers with one enum, `Deeplink`,
whose `init?(url:)` is the only parser and whose `url` is the only builder. A single test now sends
an example of every route through both and expects it back, and a switch over the cases means a
new route cannot be added without that test naming it.

The bug it fixes, B4 of the review, was simple once the link was a value: `World.handleURL`
cleared every routed sheet and pending request before it knew whether the link named anything, so
`conjuguer://list/nonsense` closed whatever verb page was up. Now `World.handle(_:)` resolves the
link to a `Destination` first and clears and assigns only on success. The old tests could not see
the bug because each began from a cleared state; the new one begins with a verb page, a model, a
pending search, and a pending daily session, and with the old order put back it fails 25 ways.

One design question had a less obvious answer. The parser must not resolve anything, because a
link that arrives during a cold launch is parsed before the verbs load and is held until they do.
But `PracticeSet(url:)` was both parser and resolver: it dropped list verbs this install lacks,
which needs `Verb.verbs`. So the enum holds the custom quiz as the link spells it, and a new
`PracticeSet(linked:level:)` does the dropping when `World` resolves. The same split moved the
daily challenge's key out of the parser, since its fallback level is the learner's setting.

The phase went a step past its brief in one place. With the builders gone, `InfoView` would have
had to build a URL from an article or verb it already held, only for the next function to parse it
back, which is exactly the smell the review named. So `InfoView` hands over a `Deeplink` value now,
and Phase 2 can turn that into an article or a verb.

The T3 repair found what the review said: "s'entre-déchirer" was never a key, since pronominal
verbs are stored without the pronoun, so that test row had returned early since it was written.
It now uses entre-déchirer, requires the verb, and checks the single cell its match marks.

## Browse Fixes, Phase 2: One Routed Sheet (2026-11-25)

Phase 2 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) took the review's worst
bug, B1, and the shape behind it. A link to a verb set `World.verb`, and two tabs presented it: the
Verbs tab, always loaded, and the Info tab, which stays loaded once visited. So after one look at
the Info tab, every widget tap opened the verb page twice, once off screen. UIKit warned about a
presentation from a detached view controller, and the learner's record counted two opens. Seven
optionals on `World` and six `.sheet` modifiers on four views became one value, `RoutedSheet`,
presented by one modifier on `MainTabView`. No tab presents anything a link opens now.

The value carries a `UUID`, which fixed B8 for free. A second link to the verb already showing used
to change the marks on the page and nothing else, since the sheet's item kept its identity. Now each
link is a new sheet, so SwiftUI replaces the page, and the new one scrolls to its mark and begins
its own visit.

B2, a verb link inside a linked article that closed the article and opened nothing, came from the
article having no stack of its own: its links went back to `World`, which tried to present while the
article's sheet was up. The verb page's private `TenseArticleSheet` already did the right thing, so
it became the only way an article is presented, renamed `ArticleSheet`, and reduced to `InfoView`
inside the same `sheetDismissable` every other sheet uses. The Info tab's articles now push in the
tab's own stack, which retired `World.handleInApp` altogether.

The environment value that let a verb page in an article sheet push its tense articles was B28: it
leaked into any sheet presented from inside, where pushes went to a stack hidden underneath. It is a
Boolean now, set by every stack's `verbPageNavigation`, so a new stack always starts from its own
answer.

The test I most wanted was one that counts what the learner's record counts, so it hosts
`MainTabView` in a real window inside the unit-test app, with a `World` of its own so that the
suites that change `Current` cannot touch it. It visits the Info tab, sends a link, and reads the
`AnalyticsSpy` and the open count. To check it could fail, I put a second presenter back in the Info
tab for one run, and it recorded two appearances and an open count of 2. One surprise: replacing a
presented sheet takes about two seconds on the simulator, a dismissal and then a presentation, so
the test polls rather than sleeping a fixed second.

The full suite had grown to eight minutes, and two tests in `VerbDrawTests` took 160 seconds of it.
They checked the widget draw's proportions by drawing 20,000 and 9,000 times from the whole
1,000-verb band. Each draw weighs every verb on offer, and a verb's weight asks whether its
etymology names a base, so the tests read etymology prose some 30 million times. The proportions
can be checked just as well on ten verbs of known weight, since `draw` takes its list as a
parameter, and the suite now runs in under two seconds. A single draw in the app weighs the band
once, about 5 milliseconds, which needed no change.

## Browse Fixes, Phase 3: A Router for Each Window (2026-11-25)

Phase 3 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) began by looking, as the
plan asked, since the review had traced the shared state across windows without running it. The
first obstacle was opening a second window at all. The iPad simulator ignored Command-N sent through
AXe, and AXe's swipes do not reach the system's gestures. So the app gained a DEBUG launch argument,
`-CONJUGUER_SECOND_WINDOW YES`, that calls `requestSceneSessionActivation` once the verbs load. On
the iPad Pro 11 the windows open full screen, one at a time, and I moved between them through
Simulator's App Switcher with computer use.

What I saw was worse than the review's trace. A tab switch in one window showed in the other. A
boire link presented the verb page in both windows, and the learner's record counted two opens 1.3
seconds apart: B1 again, across windows this time, after Phase 2 had just fixed it inside one. And a
search link sent while one window was in front filled the other window's field and left the front
one empty, because both verb lists watched the one `searchRequest` and the wrong one answered first.

The fix moved the routing out of `World` into `SceneRouter`: the tab, the routed sheet, the search,
daily-session, and challenge requests, and the link held through a cold launch. A new `SceneRoot`
view owns one per window as `@State` and puts it in the environment, beside `Current`, which keeps
the services, settings, and stores every window shares. `.onOpenURL`, Spotlight's continuation, and
the control's stashed link moved into `SceneRoot` with it, so each reaches its own window's router.
The stashed link is still taken by whichever window becomes active first, which removes it at once.

The harder part was what arrives with no window. A quick action names its `UIScene`, often before
that scene's SwiftUI content exists. A reminder's response names a target scene. An App Intent names
nothing. SwiftUI tells a view neither its window nor its scene, so `SceneRoot` puts a small UIKit
view in its background whose `didMoveToWindow` tells the router its window. With that,
`SceneRouter.deliver(_:to:)` can find the router for a scene, hold a link until that router
attaches, or send a link with no scene to the active window, holding it until a window becomes
active if none is. Command-F needed none of this: SwiftUI's focused scene value is exactly "the
window in front", so the menu command reads the router through `@FocusedValue`.

The arrow keys had been one static closure and one host. The second window's field never got the
keys, since the first window still held them, and either window's uninstall took them from both.
Each window now keeps its own installation, and a key finds its window through the responder that
received it. The router knows its window, so `VerbBrowseView` installs there.

One small thing came out of the look-first step for future sessions: `simctl spawn defaults write
group.…` does not write the App Group's plist. It writes a stray file under the device's
preferences that the app never reads. A `plutil` edit of the container's plist, with the app
terminated, is what the control's mailbox needed. That is now in the `verify-in-simulator` skill,
with the two-window procedure.

## Browse Fixes, Phase 4: Pages Push, and the Dead Sheets Go (2026-11-25)

Phase 4 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) took the review's S2, a
cleanup more than a fix. When the related-verbs card arrived on 2026-11-22, every page that could
lead to another was written to push if it found a push action in its environment, and to present
a sheet if it did not. Then `.sheetDismissable()` began giving every sheet its own stack, and by
the time of the review all fourteen places that build a verb page, a model page, a related list,
or a collection's page put it inside a stack. The sheet fallbacks in four views had become
unreachable, apart from previews. Worse, the push took `any Hashable`, so a value of a type that
no stack had registered would have vanished without a sound.

The replacement is one enum, `VerbPageRoute`, with a case for each page: a verb, a model with its
order, the verbs built on a root, a collection, and an article. The review counted four. Phase 2
had made articles push in the Info tab and in article sheets, which added a fifth. Each stack
registers one `navigationDestination` for the enum, and its switch has to cover every case to
compile. So the promise the review asked for, that nothing can be pushed where it has no page, is
kept by the compiler rather than by a test. That also meant this phase had no test of its own to
write. It deletes code nobody could reach and changes no behavior, so no test could fail before it
and pass after.

The push action is no longer optional. Its environment default is an assertion that names the
route, so a page shown outside a stack fails loudly in a debug build instead of quietly dropping
the tap. The previews that once relied on the fallback now sit in a small `PreviewStack`.

Checking the pushes by hand on the simulator held one trap. The Models tab's sort picker floats
over the bottom of the list, and a tap meant for the row beneath it chose Alphabetical instead.
And parler's model page, which lists 4,859 verbs as links, takes several seconds to appear, long
enough that a screenshot two seconds after the tap shows the page you started from. That slowness
is Phase 10's S13. It is not a dropped push.

## Browse Fixes, Phase 5: A Search Model the Two Tabs Share (2026-11-26)

Phase 5 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) pulled the verb list's
search out of a 718-line view into `VerbSearchModel`, an observable type a test can drive, and put
the iPad's timed workarounds into one piece, `SearchEngagement`, that the Verbs and Models tabs
both use. Konjugieren had done the same extraction a day earlier, and its model was the template:
the text with a `didSet`, the tracker inside, an open that returns where to go and leaves the
pushing to the view.

The guess moved off the main thread the way Konjugieren's did. The project's approachable
concurrency runs a plain `nonisolated async` function on its caller's actor, so the work runs in a
`@concurrent` function, over plain `Sendable` values describing each verb, and the model looks the
verb up again on the main actor once an answer arrives. A failed search now shows its empty state
at once. On the Intel simulator, finnissons used to hold the main thread for a quarter of a
second; now it holds it for the ordinary search, under a tenth, and the guess turns up about when
the old empty state would have.

The bug that defined the phase was the Models tab's accent row. On an iPad, a tap outside an empty
search field ends the search at the touch, so a row of accent keys that follows the focus vanishes
under the finger. The Verbs tab had a cure, a focus that lingers 0.7 seconds and a letter that
waits for the dismissal before it goes in, and the Models tab had never been given it. I ran the
old build first to watch ê disappear, then the new one to watch it land. Gathering the cure into
one type made its flaws visible too: the linger was never cancelled, so focus lost twice in quick
succession let go early; two search requests could focus the field mid-pop; and a letter that took
longer than the linger began the tab's search instead of the control's. Each became a task that
the next one cancels, with a test.

Two smaller decisions. The keyboard highlight is now a verb rather than a row number, so when
opening a recent verb moves it to the top, the highlight goes with it. And a search the learner
clears by backspacing now reports the query they had typed rather than its last letter, which the
browse plan had recorded as a quirk. That needed the model to keep the longer query's results
aside while the deletions go on.

One thing the review expected did not hold: Return in an empty field never reaches the app on the
iPad, so the recents can be reached by the arrow keys but opened only by a tap. That was true of
the old code too. 998 tests now, from 961.

## The Verb List Comes Apart, and Two Taps That Went Nowhere (2026-11-26)

Phase 6 of the browse fixes plan finished taking `VerbBrowseView` apart. After Phase 5 moved the
search into a model, the view still held four ideas at once: the search, the recent verbs, My
Verbs, and the review card, each with its own Boolean, and five computed properties that each
re-derived what the list was showing. Now one value, `VerbListContent`, says it (all verbs,
results, no results, recents, or My Verbs), and the list, the rows, the heading, and the keyboard
all switch on that one answer. My Verbs moved into a view of its own with its alert, and the
review card into a host view and a model whose rules a test can drive.

The plan asked me to confirm a suspicion before fixing it. The review had guessed that on an iPad
two kinds of tap skipped the workaround the other rows use: a My Verbs row and the review card,
each tapped while an empty search field is focused. On the iPad simulator, both taps did nothing,
and UIKit logged its usual complaint about a navigation push made mid-transition. The My Verbs tap
was worse than nothing. It recorded an open of the verb, so the learner's history gained a page
they never saw. The fix was one line each: route both through the same push that waits out the
search's dismissal. After the fix both pages opened. One try of four took ten seconds rather than
two, and I could not make it happen again, so it is written down rather than explained.

The review card had a quieter bug. It chose its verb when the list first appeared and kept that
choice all session, so if the learner then looked the verb up from search, which reschedules it,
the card still offered it, and revealing it moved its schedule a second time. The model now asks
the practice store whether the offer still holds, every time the record changes, and drops the
card if not. Watching it on the simulator was satisfying: search aller, open it, come back, and the
aller card is simply gone.

Ten tests pin the card's rules: chosen once per opening, a dismissal before the reveal snoozes the
verb and one after does nothing, a reveal counts once, a signal goes once per offer, and a stale
offer disappears. With the stale check removed, the tests that cover it failed, which is the
proof that they test something. 1,010 tests now.

## Teaching Search the Sentences Learners Type (2026-11-26)

Phase 7 of the [browse fixes plan](../plans/verb_browse_fixes.md) was about what the verb search
understands. The review had listed a dozen small failures, and most came down to one thing: search
had two pronoun strippers, and they had drifted. The conjugation side knew that "je ne sais pas"
means sais and "je me suis levé" means "suis levé". The infinitive side knew only "se " and "s'".
So "y aller", "s'en aller", "me lever", and "ne pas manger" sounded the sad trombone, and then the
guess, which used the other stripper, offered the exact infinitive at distance zero, as if the
learner had misspelled it. Now the infinitive side reads the same `ConjugationQuery` the
conjugation side does, and those four find their verbs as exact matches.

The rest was teaching that one stripper more French. "c'est", "ce sont", "ça va", and "cela
suffit" found nothing, because ce and ça were not subjects. "est-ce" found nothing, because ce
could not follow a hyphen. "vas-tu" worked but "as-tu mangé" did not, because the auxiliary of a
compound was looked up as typed. Each was a line or two. I added "ca" for ça without its cedilla,
since a learner on an English keyboard types it.

Two fixes were about the text a row shows, and they had the same cause: a row's text is not only
something to read. Look Up a Verb sends it as a link's `match`, and the verb page parses it again
to know which cells to mark. "nous nous sommes levés" lost its first nous on the way to the row,
and "nous sommes levés" reads as a passive, which the search deliberately refuses, so the page
opened unmarked. The new test runs every sentence the suite knows back through that parser and
expects the same cells it was shown with. It failed for nous and vous before the fix.

Typing hyphenated forms sounded the trombone at the hyphen: "dis-" and "dis-m" found nothing on
the way to "dis-moi". A query is now "still being typed" when its last word ends in a hyphen or in
the start of a pronoun after one, and such a query gets neither the trombone nor a guess. I tried
letting "dis-" search as dis, which would show dire while the learner types. I dropped it once I
saw that "entre-t", on its way to entre-tuer, would then rank entrer first.

Look Up a Verb had a quieter bug. It counted an infinitive found after folding away accents as a
literal answer, so "pêcher", typed with its accent, answered with both pêcher and pécher and opened
the search instead of the page. That happened for all 26 pairs in the data that differ only by an
accent, among them coûter and couter, the 1990 spelling. And "haïssons" gave two identical lines,
one for each entry of haïr. They now name their extra letters, as the rest of the app does.

Two pieces of housekeeping went with it. The search line now reads "vais : Indicatif Présent
(je)", with a narrow no-break space before the colon, because the line is French in either
interface language. And each verb's folded keys are now computed when the verb is made, which
removed a cache that checked every entry against the verb's text on every keystroke so that a
test's invented verb could not read a real one's keys. That moved the fold into the conjugation
core, which the build-time tool compiles too. So the phase ended by running the tool from the old
code and from the new and checking that its three dumps came out byte-identical. They did.

The tests came first and ran against the old code, recording 114 issues. 1,019 tests now.

## Progress That Survives Tidying, and a Verb of the Day That Takes Turns (2026-11-26)

Phase 8 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) was about the learner's
own record of verbs and the widget's draw from it, and it followed Konjugieren's Phase 3 closely,
because the two apps had the same bugs.

The main one was a collision of two jobs. One date said both "this verb is in Recent" and "this
verb counts toward a collection". So Clear in My Verbs, a button for tidying a list of at most
twenty verbs, took "37 of 100 looked up" back to nothing without asking, and so did a swipe on one
row. The record already stored a second date, `firstOpened`, written on every open and read
nowhere. Progress now reads it. Clear and the swipe forget only the last open, and Reset Practice
in Settings, whose alert now says so in both languages, is the one thing that forgets the first.

The plan asked that an entry with a last open and no first open count as opened, as a guard for
old records. That turned out to be exactly the shape Reset Practice leaves behind for a recent
verb, since the reset keeps Recent, so honoring the guard would have undone the reset. The git
history settled it: every build that wrote the record set both dates together. So the guard went.

The widget's bug was quieter. Every third day belongs to My Verbs, and the code took
`myVerbs[turn % count]`. Recents are newest first, and opening the widget's verb moves it to the
front, so the next My Verbs day could show it again while another verb waited. The plan suggested
a stable order instead. Konjugieren had already found why that fails: when the list grows from
three verbs to four, `turn % count` jumps, and the verb just shown can come back. Taking turns
needs memory of whose turn it was. So the snapshot file the app writes for the widget now carries
the last day each My Verbs verb was shown, and a My Verbs day picks the verb shown longest ago. The
widget never reads that part. One small trap came with it: a dictionary in the file encodes in
hash order, which changes per launch, and the writer skips the write and the widget reload when
the bytes have not changed. Sorted keys keep the bytes stable.

The writer also became testable through the disk. It now takes its file and My Verbs rather than
reaching for the App Group and `Current`, so tests write to a temporary file: missing, corrupt,
another day's, an older build's bare list, an identical rewrite that must be skipped, and a
relaunch after starring a verb that must keep today's verb.

The rest was deletion and small honesty. A migration for a field no released build wrote is gone,
with its helper and tests. The store sorts its lists once per change instead of on every read. My
Verbs shows twenty unstarred recents rather than twenty recents minus the starred ones. Three
comments that said the widget reads a record now say it does not. Thirteen of the new tests failed
against the old logic. 1,035 tests now.


## The Verb Page Stops Rebuilding Itself, and j'œuvre (2026-11-26)

Phase 9 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) took the verb page's
findings from the browse review, and the most interesting result was a suspicion that turned out
false.

The review had suspected that a verb page left open across a change of the pronoun-gender setting
could show "il" in its simple tenses and "elle est allée" in its compound ones. The simple cards
were computed once, when the page was made, and the compound cards on every pass, so the two blocks
aged differently. I tried it before touching the code: faire's page in the Verbs tab, then
avoir's in the Models tab, a change of the setting, a return, a tap on the star. Both blocks
followed the setting every time, because SwiftUI built each tab's pages afresh. The cost behind
the suspicion was real, though. A temporary log line in the page's `body` counted three passes for
a push from the list and five for a page in a link's sheet, with fifty-odd compound cells
conjugated on each, and the act of recording an open rebuilt every verb page still alive
beneath. Now both blocks come from one cache keyed by verb and gender, read in `body`, and the star,
which reads the record, is a small view of its own. The counts fell to two and four, the compound
cells are conjugated once per page, and the pages beneath stay put.

The visit, which decides when `viewAppeared` and `leaveVerbView` are sent, moved out of four
`@State` flags and five callbacks into `VerbVisitTracker`, whose event methods return what to
signal and whether to record an open. That made it testable. One test sends every order of five
of seven events, 16,807 of them, and checks that a view always comes before its leave and that
only the first view records an open. Konjugieren's tracker, which I read first, performs its
effects; this one returns them, as the plan asked, so a test needs no spy.

The visit also stopped reporting bounces that were not. Only the first card of each block said
"the learner reached here", so searching "sois", which lands on the subjonctif présent card below
the présent, and leaving at once read as a visit that never got past the header. Every card
reports its block now, the participles' card included, and the Related Verbs card has a section
of its own, which waits in the privacy file for release.

The smallest fix was the oldest bug. The elision test stripped accents and asked whether the first
letter was a, e, i, o, or u. œ is a ligature with no accent to strip, so œuvrer's page read
"je œuvre". It reads "j'œuvre" now.

The rest was tidying the review asked for. The tense cards and the example card have files of
their own, a card's scroll target is its `TenseTable` rather than one of three spellings of a
string, the page and the practice schedule ask one function which key conjugations a verb has,
and both article buttons are one view. A new test runs the related-verbs base rule over the
English and the French etymologies for every verb, since the rule reads prose that a pipeline
rewrites in bulk. They agree today. 1,049 tests now.

## Two haïrs, One Sort, and a Page Written Once (2026-11-27)

Phase 10 of [`plans/verb_browse_fixes.md`](../plans/verb_browse_fixes.md) took the review's
findings about lists: how they sort, how their rows are named, and two pages that were one page
written twice.

The bug at the center was small and a little sly. Four French infinitives have two entries in the
data, haïr among them: haïr (France), which drops the tréma in the singular present (je hais),
and haïr (Québec), which keeps it (je haïs). The alphabetical verb list compared infinitives alone,
and `Verb.verbs.values`, the dictionary it sorted, comes out in an order that changes with every
launch's hash seed. Swift's sort keeps equal elements in the order it receives them, so the two
haïrs kept whatever order the hash gave, and swapped between launches. The Models tab had the same
gap for haïr's two models. The frequency order already broke its tie, by id in two places and by
dictionary key in two others, which happens to order these four pairs the same way.

The fix is one frequency comparator and one French alphabetical comparator on `Verb`, and two on
`VerbModel`, each breaking a tie by id, used by every list. The test that proves it is plain: sort
the two entries in each input order and expect one answer. With the old comparison, the reversed
input stayed reversed.

The same pair exposed a naming problem. The model page listed its verbs by dictionary key, "haïr
France", where every other screen says "haïr (France)". The verb list's rows and the Models tab's
rows used the infinitive and the exemplar as accessibility identifiers, so the two haïr rows had
one identifier and a script could reach only the first. Identifiers now use the dictionary key and
the model's id. That moved the screenshot script's anchor from `model_row_être` to
`model_row_5-26`, which is less pretty and finally unambiguous.

The model page's run of links, which Josh chose to keep as one `Text` of links because parler's
model has 4,859 of them, was rebuilt on every pass of `body`: a French-collated sort and a
Markdown parse of every link. It is now built once per model and order and kept. Four places
built "a model's verbs by frequency" four ways, one of them by filtering all 6,330 entries for a
list the model already holds; they share one cached list now.

A featured collection's page and the related-verbs list had drifted apart in the way duplicated
code does: only the collection had the iPad grid, and the two sorted alphabetically by different
keys. They are one `VerbListPage` now, generic over a header, with the collection's title and bar
as its header. The related list keeps its own small type only because its name is the
`viewName` its analytics signal sends.

Smaller things rode along. The model page's "Parent:" label and its participe passé label moved
into the string catalog, so French gets its narrow space before the colon. I followed the plan's
"Parent:" in English for both labels, though the participe passé label is French in both
interfaces, which by the search row's logic would take the narrow space in English too; that is
noted for Josh. A share button now hands its own frame to its action, so the iPad's popover points
at it without each call site keeping a frame and checking it for zero. `FlowLayout` got its own
file and now offers each child the row's width, so a chip wider than a row wraps rather than
overflowing. 1,057 tests.

## A Quiz That Knows When It Has Run Out (2026-11-27)

Phase 11 of [`verb_browse_fixes.md`](../plans/verb_browse_fixes.md) fixed the quiz over chosen
verbs: My Verbs, a collection's page, a model's page, and a custom list. The review had found
that falloir's model page, at Beginner, the default level, asked "il faut" ten times in a row,
and that Ten More asked it ten more. The cause was two lines of intent that each looked
reasonable. The Quiz button asked only whether some cell existed. The draw, when it found no
fresh cell, fell back to a repeated one with no limit. A model with one verb and one cell met
both.

The fix makes a cell something a session asks once. A round is as long as the unasked cells
allow, up to ten, and Ten More passes the session's questions so far, so it never repeats one and
is offered only while a cell remains. Three verbs at Beginner have 27 cells, and the quiz now asks
10, 10, and 7 and stops. Before, the second round repeated about four of the first round's ten.
Below three cells, Test Me's length, the collection hides its Quiz button and My Verbs disables
Start, with a line saying why. Test Me keeps its own rule, since three questions on one verb are
a check, not a session.

The same draw had a quieter problem. A collection's quiz shuffled all its verbs, so a quiz from
parler's model page, which holds most of French's verbs, asked mostly verbs a learner will never
meet: about 87% from outside the thousand most frequent. Now the deck puts the collection's verbs
inside the learner's band first, and the rare ones only after those have been asked. My Verbs
does not do this, because the learner chose those verbs, and a rare one there is rare on
purpose. "After the band runs out" could mean after every band verb has been asked once, or
after every cell of every band verb has. The first won. The second would ask aimer's seventh
présent before a single rare verb.

The structural half was S7. `QuizScope` had grown a flag for each kind of quiz, and `isRanked`
was a ten-term conjunction that each new kind had to remember to extend. A model's practice
started no Live Activity only because it set `collection` for analytics. Now there is one `Kind`
enum, and ranking, Ten More, the Live Activity, the verb link, and the draw are exhaustive
switches over it, so the compiler asks the next kind to answer each. A test builds every scope
the app can start and pins the answers. The refactor surfaced one test that had built a scope the
types now forbid, the ranked default quiz pinned to a practice set's level, and it became a real
practice set.

One question went to Josh rather than into code: whether a custom quiz over a list should need
three cells too, since falloir's model with only the présent chosen asked a round of one. He said
yes, so the custom quiz and a shared practice set follow the same floor, with a line under Start
that tells "too few" from "none".

## Six Links in One Place, and an Index Off the Main Thread (2026-11-27)

Phase 12 of [`verb_browse_fixes.md`](../plans/verb_browse_fixes.md) gathered the review's findings
about the app's edges: the intents, Spotlight, and the build-time tool.

The intents in `Shared/` had a duplication with a twist. Four of them had the same `perform()`,
differing only in the string they left in the App Group, and those strings, with the widget's two
links, were the link grammar written out a second time where the app's `Deeplink` builder could
not reach. The doc claimed `DeeplinkTests` pinned each literal; it pinned three of six.
Konjugieren had fixed the same thing the day before, so its shape came over: a
`PendingDeeplinkIntent` protocol with one `perform()`, and a `WidgetDeeplink` enum, now in
`Shared/`, that spells all six links. The test now compares each to the URL `Deeplink` builds for
the same place, and the verb link for all 6,330 keys, which a literal could never have covered.
Konjugieren's notes saved a round trip: the protocol has to be `nonisolated`, or the app's default
main-actor isolation leaks into every intent that adopts it and breaks `AppIntent`'s `title`.

B11 said to measure before fixing, so I put timing into a Release build and launched it cold in
the simulator. A cold `conjuguer://search?q=vais` held the main thread for 0.85 s while the
conjugation index folded its 243,000 spellings; a cold Look Up a Verb, with nothing warming the
index first, took 0.8 to 1.8 s. Far more than a frame. Now every path that can arrive first awaits
a `@concurrent` warm-up before touching the index. One path is still synchronous: a
`verb/…?match=` link from outside, resolved in `SceneRouter.handle`, would build the index on the
main thread on a cold launch. Look Up's own such link comes after its intent has warmed it, so
the case left is a hand-typed link, and I left it.

Spotlight (B20) had never deleted anything, so a verb that left `verbs.xml` would leave a result
that opened nothing. Each reindex now clears the named index first. The index went behind a small
protocol so a spy could pin the order, and a failed delete still indexes but is not recorded as
done, so the next launch retries.

B10, whether the controls' links wait a whole activation when `perform()` runs late, stays a
device question. Both fixes (`OpenURLIntent`, or a timestamp and a Darwin notification) went into
`docs/release.md` beside a warm-and-cold check. Neither could be shown to work in the simulator.

The tool now refuses a flag it does not know, so `--form-json` fails loudly instead of writing
nothing. The map refuses bytes that are not UTF-8 instead of reading them as an empty map. And
`write_forms_json.sh` builds into `ConjuguerConjugationMapTool-build`, matching Konjugieren's and
Conjugar's prefixes, so the three apps no longer share a build directory. The one cleanup the plan
listed, a test-only `URL.modelDeeplink` overload, turned out to have gone in Phase 1. Two later
phases had copied "remains" from the review's prose, not from the code.

## Tests That Could Not Fail, and Midnight in Paris (2026-11-27)

Phase 13 of [`verb_browse_fixes.md`](../plans/verb_browse_fixes.md) took what the other twelve
phases left: two tests the review said could not fail, assertions that a growing verb list could
break, a schedule never tried on a short day, and prose that had drifted.

`aDayGivesTheSameVerbEveryTime` called a pure function twice and compared the answers, which
proves nothing. The claim behind it is real, though: the widget's verb belongs to the day, not to
the moment. So the new test draws at the day's first second, its last, and three moments between,
and expects one verb, then expects a week to give more than one. Seeding the draw by the moment
instead of the day fails it, which the old test would not have noticed.

The privacy test was the opposite case. The review said it held by its types, and Konjugieren had
already found that only half true: a report stores only enums and counts, so it cannot echo a
query, but its parameters are strings, and an unbanded length would send "14" for Constantinople.
The test caught that, so it stayed under a name saying what it checks, and a second test now pins
the types themselves by reflecting over the report and failing on any stored text.

The review schedule is counted in calendar days, which a test in UTC never questions. Paris
changes its clocks on 29 March and 25 October, so a start, a snooze, and a review across each must
land at midnight. Counted in seconds, they land at 01:00 and 23:00. While there, the practice
store's calendar became `Calendar.autoupdatingCurrent`. A stored `Calendar.current` keeps the time
zone of the moment it was read, so a learner who flew from Paris to Montréal would have had cards
fall due at Paris's midnight until the app relaunched.

Every new test was run once against a deliberate break of the code it guards, and each failed.
That habit came from Konjugieren's version of this phase, and it is the only way to know that a
test is not the kind this phase existed to remove.

The doc pass was smaller than the review's list suggested, since most of T5's claims had been made
true by the phases that touched them. The guess's limit was still misdescribed. A slower read
against each phase's notes found four sentences that still had verb pages presented as sheets from
places that have pushed since Phase 4, and `World` doing what each window's router has done since
Phase 3. Those are the sentences a future session would have believed.

## The Widget's Calendar Follows the Learner (2026-11-27)

Phase 13 had noticed that the widget's calendar was made once and kept the time zone of the
app's launch, and left it as out of scope. Josh asked for the fix.

The obvious repair failed. A Gregorian calendar whose time zone is set to
`TimeZone.autoupdatingCurrent` sounds as if it should follow the zone, but a small script showed
otherwise: the calendar fixes the zone when it is assigned. `TimeZone.current` also stayed put
when the default zone changed. Only `Calendar.autoupdatingCurrent` followed. So
`WidgetDateHelper.calendar` became a computed property that builds a Gregorian calendar with that
calendar's zone each time it is read. The same script timed it at 0.6 µs, which is nothing beside
what the callers do with it.

A second copy of the launch's zone was hiding in `VerbDraw`. The day number counted from a stored
instant, midnight of 1 January 2025 in whatever zone the app launched in. East of that zone, the
day's midnight falls less than a whole day after the reference, so the count came out one short,
and a Paris learner whose app had launched in Montréal would get yesterday's verb of the day. The
number now counts between dates rather than instants. The new test asks for 10 March 2026 as day
433 at three hours of the day in four zones, from Kiritimati to Pago Pago. Put the stored instant
back and every zone east of this Mac fails with 432.

## Closing the Browse Fixes (2026-11-27)

The last session of the browse fixes plan wrote no code. It ran the suite (1,077 tests in 100
suites, all green), linted all 345 Swift files, and then read the review finding by finding to
check that each had a line saying what happened to it.

Almost every finding did. The gaps were the kind a long plan leaves. Phase 5 fixed two of B18's
three uncancelled tasks and wrote that the third, the "Address copied" note's timer, was "left for
a later phase". No later phase ever named it, so it fell through. It is now left on purpose: the
note shows only on a device with no email app, and a second tap within four seconds clears it a
little early. The table of Konjugieren's findings had a subtler gap. Its "carried over" rows each
pointed at one of this review's labels, and those labels had been marked fixed, but a reader of
the table could not tell. Each row now says which label and which phase. One row named
`recent(limit:)`'s unused parameter, which turned out to have disappeared in Phase 8 when the
recents became a property. The review's own opening still said "Nothing here has been fixed".

The plan asked for one list of the app's timed workarounds, and a search for `Task.sleep` found
more than the browse code. Three waits belong to the iPad search field and came from Konjugieren.
A fourth pushes the tutor half a second after onboarding closes, with no recorded reason. Four
more refocus the quiz's answer field. The last delays VoiceOver's announcements by a second and
dates from 2022. `docs/timed_workarounds.md` gives each one a test: set the wait to zero, try the
named steps, and see whether the old failure returns. A wait whose reason was never written down
gets a likely reason, labeled as a guess.

The release checklist had a stale quotation. It still asked a tester to hear Siri say "vais:
Indicatif Présent (je)" with an English colon, which Phase 7 had replaced. It also lacked the
VoiceOver pass that the browse screens have been waiting for since the browse plan began. Both
are now in `docs/release.md`.

The note for the other apps came out shorter than planned. Konjugieren and Conjugar had both
finished their own fixes plans the same week, so the list names only what their reviews may have
missed. The most useful item is the time-zone bug that Phase 13 found late. Both siblings' practice
stores keep the calendar they launched with, and Konjugieren's widget has the same stored
reference instant that gave a learner here yesterday's verb.

## Why the suite took two minutes (2026-11-27)

Josh asked which unit tests were slowest. The full run took 134 s, and one test took 44 s of
that by itself: `theDefaultQuizDrawsEachTenseAtItsWeight`, which starts 600 seeded Advanced
quizzes to check the tense weights statistically. Every other quiz test that loops over seeds
was slow in proportion, and always at Advanced. A Beginner quiz started in about 1 ms, and an
Advanced one took about 40 ms.

Timing each phase of a quiz settled where the cost was. `Quiz.init`, `quit()`, and the practice
record cost nothing. `QuizDraw.questions` cost 20 to 40 ms at Advanced. Its `Candidates` cache was
doing its job, but `verbs(role:isIrregular:)` joined the cached buckets into a fresh array on
every call, and `admits` called it only to ask `isEmpty`. At Advanced the buckets hold thousands
of verbs, and `Verb` is a large struct with a dozen reference-counted fields, so each of a quiz's
hundred-odd reads copied thousands of them. The prototype returns a view over the buckets that
draws with the same single `Int.random(in: 0 ..< count)` that `Array.randomElement(using:)`
makes, so a seed still draws the same quiz.

That made the draw 23 times faster, but `start()` at Advanced still took 20 ms. A `sample` of
the test host found the rest. Eighty percent of it was `QuizDraw.dueQuestions`, which filtered
all 6,326 verbs and hashed their dictionary keys into a set before looking at whether anything
was due. In the tests nothing ever is. The prototype returns early when no item is due and keeps
the filtered verbs and keys per band, since a real learner usually has due items. Re-filtering
the 66 choice questions on every quiz was most of what remained, and those are now kept per level.

With the three changes the suite took 71 s, all 1,077 tests green, and the 44 s test took under
a second. The changes are uncommitted for Josh's review. Two smaller leads were left as
proposals: `aLinkedVerbIsPresentedOnce` spends four fixed seconds in `settle()`, and the search
suites cost about 57 ms a query. The sample hinted at a cause of that last one. The strings
`XMLParser` hands `VerbParser` are bridged `NSString`s, so hashing a dictionary key went through
Swift's slow foreign-string path, and search may be paying the same price.

Josh then asked for the sheet test and the two search tests. The search tests searched twice per
case, once for the verb and once for the line, and now search once, which halves them. The sheet
test spent four fixed seconds in `settle()`. The two after its tab switches now wait for the tab's
own `viewAppeared` signal, and they fail the test if it never comes, since the test pins B1 only
when the Info tab has loaded. The other two settles check that no second page appears. Timing them
needed a broken app, so I put B1 back for one run by giving `InfoBrowseView` a second sheet bound
to the routed sheet. The duplicate page appeared in the same 100 ms poll as the first, so `settle()`
now waits 300 ms, and the mutated app still failed three expectations under it. The test went from
8.1 s to 5.5 s. The rest is the simulator presenting the two pages, which takes 3.6 s. The suite now
runs in 64 s.

## Reviewing the Pedagogy Port, and Planning Its Fixes (2026-11-27)

Josh asked for a review of everything the pedagogy plan built, written as a plan of fixes with
the findings inside it, since there would be no separate review document. The result is
`plans/pedagogy_fixes.md`: 81 findings, his 23 decisions, and seventeen phases and a closing.
Nothing in the app changed.

The method was the browse review's, scaled up. I read the session class, the grader, the practice
record, the draw, and the daily challenge myself, and eight Opus reviewers each read one slice
with no view of my notes: grading, the quiz's core, shared sets and the hub, the record and
mastery, the new kinds of question, the daily features, privacy and localization, and the tests.
A shared brief told them to read each phase's "How it differed" note before calling anything a
gap, to give a concrete input that goes wrong, and not to build, since eight builds in one
directory would have collided. Findings that needed a run came back marked Suspected with the
test that would settle them, and I ran those in a temporary probe suite of twenty tests, since
deleted. Nineteen held.

The findings fall into two kinds. Some came over from Konjugieren with the design: a right
re-ask three questions after the correction empties My Mistakes, a diagnosed error that the
learner repairs counts as known, two taps on the review card master a verb never typed, and
opening a verb's page from the correction's own link erases its mastery. The others are French.
The default quiz never asks the subjonctif of faire, pouvoir, savoir, vouloir, devoir, venir, or
prendre, because that tense's pools are regular verbs and the big three, a structure the old
curated quiz had and nobody revisited. "Que je parle" is graded wrong. "Vous êtes allée", said
to one person, is graded wrong. "J'absout" is graded right. The quiz asks "il a sis". And the
key conjugations, which in German really are a strong verb's principal parts, are in French the
il forms, which do not give boivent or faites: after a miss on "vous faites", My Mistakes asks
"il fait".

I found the subjonctif gap myself and no reviewer did, which is a caution about slicing. Each
reviewer checked that the draw honored its pools, and none asked whether the pools were the
right ones, because that question sits between the draw's slice and the pedagogy's.

Konjugieren's own review existed, and the prompt said not to read it until mine was done. That
order mattered both ways. Reading it afterward added ten findings I had missed, the largest
being that "a prit" for "a pris" and "j'ai finit" are treated as typing slips. And mine had
things theirs could not have: everything French, and also a hub that does not notice midnight,
links that close a sheet's quiz in silence, and a test that leaves overdue items in a shared
record for the strongest seeded suites to read. Of Konjugieren's 62 findings, 30 carried over,
19 in part, and 13 not at all.

One thing I had wrong along the way. The pedagogy plan's Closing warned that the suite must run
with the simulator in English, and I confirmed the simulator's language before trusting the
baseline. The third comparison reviewer then noticed that the scheme's test action already sets
the language to English, so the warning may be moot. The plan asks a session to try it and
record what it finds.

Josh answered the 23 decisions in six batches. Where he had ruled on the same question for
Konjugieren earlier the same day he ruled the same way here, and on the French questions he
took the recommendation each time: the record remembers the cell last missed, Verb Essentials
gains a fourth blank for a verb with a second présent stem, the subjonctif's frame shows que,
and the four kinds of correct French the quiz rejected are accepted. The plan and this entry
are uncommitted, at his request, until he has read the plan.


## Three Screenshots From a Small Phone (2026-11-28)

Josh sent three screenshots from his 375-point iPhone with the text at XXXL, the largest size
below the accessibility sizes. The Konjugieren session that had fixed the same search bug there
wrote `plans/search_prompt_truncation.md` to port the fix, and Josh added two of the screenshots
to it.

The first was the Verbs tab's search prompt, "Verb, conjugation, or Engli…". Konjugieren's
journal entry, "The Search Prompt That Lost Three Points", holds the measurements and the dead
ends (the prompt is a UIKit placeholder, and UIKit shrinks it only at the accessibility sizes),
so they are not repeated here. Conjuguer took its `SearchPrompt.longestFitting` with two
differences. Its prompt is longer: "Verb, conjugation, or English meaning" is 287 points at the
default size against Konjugieren's 228, so it truncates from XL on Josh's phone and from XXL on
the 402-point simulator. The ladder runs "Verb, conjugation, or meaning", then "Verb or
meaning", and needs no "Search" rung, since the last rung fits any width an iPhone has. The
other difference is a rule the three apps should share. Konjugieren returns its full prompt at
every accessibility size because UIKit shrinks it there, but UIKit shrinks it no further than
14 points, and Conjugar's Spanish prompt does not fit even then. So at an accessibility size
each rung is measured in a 14-point font, and that needed the accessibility rows of the inset
table that Konjugieren had folded into a default. The fix lives in `browseSearchable`, now a
`ViewModifier` because it holds the measured width, so the Models tab has it too, though its
prompt never truncates. On the simulator both languages read as the plan predicted at all six
sizes tried, and French at XXL took the shorter rung, which the plan had said was within the
measurement's error.

The second screenshot showed the Quiz tab's Level tile reading "Eleme…". The tile's value
already shrinks to 60 percent, and even that does not fit a third of the row at XXXL on 375
points. `ViewThatFits` could not decide when to change the layout, because it judges by
unscaled widths and would have changed the default size too. So `QuizFactRow` measures the
longest level name in a hidden copy and compares 60 percent of it, plus the chevron, against a
third of its own width. When the name would not fit, the Level tile drops to a full-width row
under the other two. The row's width is the same in either layout, so the choice cannot
oscillate. It measures the longest of the four names rather than the one chosen, so changing
the level never rearranges the card. On the simulator the row holds three tiles at L and
moves Level down from XL. At AX5 a check of the new layout turned up something nobody had
asked about: "Questions" broke mid-word over two lines, since its label allowed two lines and
shrank only to 80 percent. Every label is one word in both languages, so the labels now keep
one line and shrink like the values.

The third screenshot circled "also present" under Indicatif Présent, and Josh asked for that
line to go from every tense. The second names had been added on 2026-11-22 so that a learner
could match the French names to a textbook's. They are gone from the verb page's headings, and
the `VerbView.secondName` string with them. `Tense.secondName` stays, because the custom quiz's
tense picker still shows it beside each French name.

## A Test World That Cleans Up After Itself (2026-11-28)

Phase 1 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) repaired the tests before any
later phase adds to them. The review had found that one test, the quit test in
`QuizSessionTests`, misses a question on a clock set to 1970. That miss went into the practice
record that every suite shares, so it was overdue from 1970-01-02, and every default quiz started
afterward mixed it in. The strongest seeded suites build their rounds once and cache them. Had
they built them after the quit test, every one of 120 rounds would have carried the same due
question. Running the two in that order showed it: Beginner rounds drew six irregular questions
where the test expects five. The suite had been green only because the scheduler happened to
build those rounds first.

The fix is a Swift Testing scoping trait, `.testWorld`. Each test of a suite that starts a quiz
gets an empty record, its own analytics spy, and the default level and pronoun gender, and the
world gets back what it held when the test ends. The first version of the trait did only that,
and writing its test turned up a second problem. A scoping trait awaits its test, and the await
lets another suite's trait run in between. Two suites in parallel could each install a store and
then run on the other's, and the restore would hand one test's dirty store back to the world.
The trait therefore holds a turnstile that admits one scoped test at a time. A test that starts
four scopes at once records four issues without it. The turnstile should cost little, since
these synchronous tests already ran one at a time on the main actor, and the full run took about
two minutes.

Two smaller things came along. Fifteen suites had each written their own `correctAnswer(for:)`.
Most conjugated in the learner's setting rather than the question's own gender, which is what
grading expects for a sentence or an impersonal verb. They are now one `QuizQuestion.rightAnswer`
and a handful of `Quiz` helpers in `TestUtils.swift`. And the quiz's DEBUG fixtures were read
straight from `UserDefaults.standard`, which the test host shares with the simulator. A
`defaults write` left behind by a check would have swapped a fixture into the suite's draws, as
Konjugieren's journal records once happening there. The read now goes through
`Current.getterSetter`, which is the same standard defaults in the app and a fake under tests.

One false alarm is worth recording. A probe meant to show the order no longer matters failed on
définir, which appears in 70 of 845 non-core Beginner questions. It was not the leak, since it
failed with the quit test removed too. The dominance test excludes Beginner on purpose, for the
reason the review's F18 gives: the band holds only a few regular -ir verbs. That is Phase 6's to
weigh. The suite now runs 1,082 tests in 102 suites, all passing.

## A Slip Is a Typing Slip (2026-11-28)

Phase 2 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) gave the quiz's "Almost! Try
once more." back to the errors it was built for. The slip rule had been written as "one edit from
a right answer, or only accents wrong", and a diagnosis was tried first. So a slip had become
whatever no diagnosis named, and that included the errors the questions exist to catch. "a prit"
for a pris, "prenent" for prennent, and "veus" for veux were each one letter off, and each earned
a second try at half points as if the finger had slipped.

The conjugator already knew which letters those were. It writes the irregular letters of a cell
in capitals, so that the verb page can draw them in red: prIS, prenNent, vEUX. Konjugieren had
met the same problem with ablaut ("sung" for sang) and settled it by refusing any edit that
touches a capital. The same rule works here, with three French adjustments. A compound tense's
auxiliary carries être's and avoir's own capitals (SUis, aI), which say nothing about the verb
asked, so only the participle's count. Dropping a letter from a doubled pair is ambiguous, since
dropping either n of prenNent leaves prenent, so a deletion counts as touching the mark if any
reading of it does. And a dropped accent on a capital counts too, which moved "achete" for achète
out of the slips. The learner sees no difference there, because the spelling-change diagnosis
already named that error and gave the same second try.

Two errors had no capital to protect. Faire's passé simple is written Fîmes, its mark on the F, so
"fûmes" was a slip. The passé simple's vowel (a, i, or u) is the tense's lesson, so a change of
that vowel in the passé simple or the subjonctif imparfait is no longer one. Finir is regular, so
"j'ai finit" had no capital either. It is one of the commonest written errors in French, and it
got a diagnosis of its own: a participle written as the verb's singular passé simple, differing
only in a final s or t. I drafted two lines. Josh chose the one that names the error without
giving the answer, "Finit is the passé simple, not the participe passé.", so that the repair is
still recall and not a copy.

The other half of the phase was making the quiz agree with itself about what is right. Grading
had accepted the 1990 spellings since November 22, but the slip check's "is this another cell?"
compared with the conjugator's spellings only. So "connaît" for tu connais was named as il's
form, and the same error typed "connait", the spelling the quiz invites, was called a slip. The
correction had the same blind spot and marked accepted letters as wrong. Now one function lists
a cell's accepted spellings, and grading, the slip check, the correction, and the diagnosis all
read it. Turning it on found a case nobody had listed: "connaitrons" for ils connaîtront had been
a slip, and is now nous's form.

The rest was small. "que je parle" is right in the subjonctif, as every conjugation table prints
it, and search drops que from the same list. "va !", typed with the frame's own mark, is right.
Absout and dissout are accepted only as participles, where "dissout" had been accepted for je
dissous. The 1990 futur of léguer's kind (je lèguerai) is accepted, since a scan for "é,
consonants, er" now reads the u of gu and qu as a consonant. An empty Return, which a hardware
keyboard sends when a second press follows a correction, no longer records a miss. And a test
now checks that every infinitive the variant rules name is a verb, since a misspelled name would
not lose a variant but gain one, "il achette".

The suite runs 1,085 tests in 102 suites, all passing. On the iPhone, in both languages, and on
the iPad, the new line fits, and the corrections mark only what was wrong.

## What Grading Accepts: Pronouns, Agreement, and Six Verbs with Avoir (2026-11-28)

Phase 3 of [the pedagogy fixes](../plans/pedagogy_fixes.md) had two halves that pull in opposite
directions. One half accepts correct French the quiz had marked wrong. The other refuses wrong
French the quiz had quietly accepted.

The accepted French came from Josh's answers of the day before. "vous êtes allée" is what you say
to one woman, and the quiz wanted "allées" because it treated vous as always plural. A participe
passé question now takes "allée" as well as "allé". "manoeuvre", the usual way to type œ without
the key, is right, and the quiz's accent row gained ï and œ, which search had left out because
search folds them and grading does not. And monter, descendre, sortir, rentrer, retourner, and
demeurer now pass with avoir, as passer already did: "j'ai monté" had been graded wrong and the
learner told that monter takes être, which is false as soon as there is a suitcase to carry up.
I checked each of the six in Wiktionnaire before adding it. Every one of these answers shows the
app's own spelling beside the checkmark, so the learner who typed the less common form sees the
other.

Three verbs were wrong in the conjugator itself. Se complaire and s'entre-nuire have an indirect
object for a pronoun, so their participle never agrees: "elles se sont complu". The conjugator
agreed every pronominal verb, so the verb page, the quiz's expected answer, and the diagnosis all
taught "complues". S'arroger joined them because tables print it invariable. The set lives in the
conjugation core, where the macOS tool that builds the conjugation map can compile it.

The refused French is the pronouns. Grading had stripped "je " and "j'" from an answer whatever
followed them, so "je ai parlé" and "j'parle" were right, and it dropped a reflexive pronoun when
present and never required it, so "je souviens" was right too. Josh chose to give these one more
try with a line, and of my two drafts for each he chose the one that names the rule: "Before a
vowel or a mute h, je becomes j’." The interesting part was the shape of the fix. Simply refusing
to strip a wrong pronoun would make the answer wrong but leave nothing to say about it. So the
stripping now returns readings, each a possible conjugation with a note of what its pronouns got
wrong. Grading takes the clean readings. The diagnosis looks for a reading whose conjugation is
right behind a wrong pronoun, and names the pronoun; failing that, it reads past the pronoun, so
"je ai allé" is still told about its auxiliary. Que follows the same rule, and the subjonctif's
frame now shows it, `que je ______` and `qu'il ______`, as conjugation tables print it.

One rule, written in two places, now lives in one. The Mastery page had its own idea of when je
elides, and it counted y as a vowel: "j'yodle". It now asks the same function as the frame and
the grading.

Two things I brought back to Josh, and he said yes to both. Accepting an agreed participle for
every verb had accepted "étée" for être, since nothing in the data marks a participle that never
agrees, so a list now does: été, pu, nui, plu, ri, souri, suffi, lui, menti, ressemblé, succédé,
and every impersonal verb's. And remonter, redescendre, and ressortir take avoir as monter does,
so they joined the six.

To see the new tests fail, I put the old sources back with stubs for the new names: 1,134 issues
in 51 tests. With the change, the suite runs 1,092 tests in 102 suites, all passing. On the
iPhone in English and French, and on the iPad, the lines fit and the frame reads `qu'elle`.

## What an Answer Does to the Practice Record (2026-11-28)

Phase 4 of `plans/pedagogy_fixes.md` fixed three ways the practice record believed things the
learner had not shown.

The first was My Mistakes, which was nearly always empty. A miss is asked again three questions
later, and the record treated that re-ask as just another answer. So a learner who missed voir's
présent, saw the correction, and typed "voit" a minute later had cleared the mistake. Recall three
questions after seeing the answer is the weakest evidence there is, and it was the evidence that
emptied the list. The second was the one more try. Every diagnosed error, such as "ai allé" for
aller, gets a line ("Aller takes être, not avoir...") and a second attempt, and a right second
attempt counted as right. The line often all but states the answer, so "ai allé" followed by "suis
allée" could take aller's passé composé up a box, and with the item due, to mastered.

Josh had ruled on both on 2026-11-27, the same way Konjugieren did, so I borrowed Konjugieren's
shape. The record is now told how an answer was reached: right at the first try, right after a
typing slip, right after a diagnosed error, right as a re-ask, or wrong. A repaired diagnosis
counts as a miss, though the learner keeps the half points. A repaired slip may raise the item
but cannot clear a miss. A right re-ask moves nothing.

The third problem is the French one. An irregular verb's présent is one item, shown as its il
form, but "fait" does not tell you "faites" or "font", and "vient" does not tell you "viennent".
Every présent cell of faire is filed under that one item. A miss on "vous faites" was asked back
in My Mistakes as "il fait", answered right, and forgotten. The record now remembers the cell
that was missed, in a new optional field, so that a record written before the field still decodes
(a test pins one such record as literal JSON). Review and My Mistakes ask that cell. A right
answer raises the item only on a cell that shows its stem. For the présent that means a person of
the présent or the impératif, so "j'allais" and "allant" no longer master "il va". For the passé
composé it means a cell with its auxiliary, so a bare "venu" no longer masters "est venu".

One case was left open by the rulings, and I asked rather than guessed: after a missed "vous
faites", does a right "je fais" clear the mistake? Josh said no. Only the missed cell, answered
right at the first try, clears it.

The smallest bug was the most mechanical. A defective verb such as issir has only its participe
passé, "issu". Its answers were filed under an item whose question was "il est issu", a cell the
verb does not have, so no session could ever ask it. An item now asks the il form, or failing that
the first cell of its stem the verb has. Such a cell must also be allowed to raise the item, or
issu could never take it out of the first box. A sweep over every verb learned verb by verb now
checks that each cell a quiz can ask maps to an item that asks a cell back. On the old code it
found the reviewer's thirteen verbs, including éclore and paître, whose passé simple exists only
in the subjonctif imparfait. It replaced a test that had compared two counts computed the same
way. The first version of the sweep took 31 seconds, because it also conjugated thousands of
regular verbs that could not fail it. Cut to the irregular verbs, it takes under half a second.

The suite runs 1,106 tests, all passing. With the old behavior put back behind the new names, each
of the fourteen new tests failed. On the iPhone, a fixed quiz showed the counts move as predicted:
a miss with a right re-ask stayed on the list, a repaired agreement joined it, and an old miss
answered right at the first try left it.

## Lookups, the Review Card, and What Mastered Means (2026-11-28)

Phase 5 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) took up three findings about
how the practice record decides that a learner knows a form, and one about who gets to decide it.

The first was that looking at a verb unlearned it. Opening a verb's page put its key conjugations
back in the first box, on the theory that a lookup means "I forgot this". That theory fits a
search. It does not fit tapping the verb in a quiz's correction, in the Verb of the Day widget, in
a model's list, or in a related verb's chip, and the review found that a learner who missed "il
viendra" and tapped through to venir lost vient and est venu too. It was also why the Mastery page
could not link its verbs: looking at a mastered verb would have unmastered it. Josh ruled on
2026-11-27 that only a search restarts a verb, and that every other way to the page only enters
what is new.

The second finding was about who made that decision. The code asked the analytics vocabulary:
every `source` but `reviewCard` rescheduled. Konjugieren, which fixed the same thing the day
before, kept the test but made it an exhaustive switch over the sources, so a new one would not
compile until someone placed it. Here the plan asked for more: a value of the app's own, chosen
where the page is opened. So each of the fourteen places that open a verb page now says `lookup`
or `visit`, and the analytics source rides beside it, deciding nothing. The one awkward case was
Look Up a Verb, the Siri and Shortcuts action, which reaches the app only through a URL. Its link
now carries `opening=lookup`. Any other link, a widget's or a pasted one, opens as a visit.

The third was that the review card could master a verb nobody had typed. Revealing a card moved
each of its items up a box, and two reveals some days apart reached the third box, which the app
calls mastered. Venir could be "mastered" on the Mastery page, count toward the achievements, and
be asked in the Speed Round, all without one typed answer. A reveal now raises an item no further
than the second box, so it can stand in for one right answer, not two. Dismissing the card had the
opposite fault: it pushed the card's items to tomorrow, so they vanished from today's Review. Now
a dismissal changes no item and only hides the card for the day, remembered as a date beside the
record. On the simulator, Review read 76 due before the dismissal and 76 after a relaunch, where
the old code would have taken the dismissed verb's items out.

Last, the words. The Mastery page said a form is mastered "once its next review is a week or more
away". That was never what the code did: an item in the third box stays mastered until a wrong
answer, however long it goes unreviewed. Josh chose to keep the code and change the words. The
page and the Speed Round's locked row now say that a form is mastered after two right answers at
least three days apart, and that a wrong answer or a search starts it over. The same wrong wording
sits in four Game Center achievement descriptions already in App Store Connect, which cannot change
until release, so their replacements wait in `docs/release.md`.

A smaller inconsistency came along. The Speed Round's lock counted mastered items of every level
while the Mastery row beside it counted the level's, so "3 of 5 mastered" could sit next to a
Mastery row of zero. The lock now counts the forms the Mastery page shows, and a test checks that
each of them is in the round's pool, so a round that opens always has them to ask.

The suite runs 1,116 tests, all passing. With the old rules put back behind the new names, every
new test failed, 47 issues in all. One device lesson: the Mastery row's identifier, placed on the
row inside its new link, came out of the accessibility tree eight times joined by hyphens, the trap
the simulator skill warns about. It belongs on the link.

## The Draw: What a Round of Ten Asks (2026-11-28)

Phase 6 of the pedagogy fixes was about the draw, the code that decides which verbs and tenses a
default quiz asks. Its biggest finding was an absence. In 1,200 seeded rounds at Intermediate and
Advanced, the quiz had never once asked fasse, puisse, sache, veuille, doive, or vienne. The
subjonctif présent's pools held the regular verbs, rendre's model, and être, avoir, and aller, and
nothing else. The forms a learner of the subjonctif most needs were outside every pool.

The fix was a new pool, read as the others are from the capitals the conjugator writes where a
verb departs from its pattern. Read naively, any capital in a subjonctif cell, it took in partir,
dormir, and ouvrir, whose parte, dorme, and ouvre are marked only in the ending the conjugator
writes against finir's. Their stem is the infinitive's, and nothing about them is hard. So the
trait looks for a capital before the ending: vienne's I and N, fasse's SS, croyions's Y. Fifty-two
models qualify. The pool is listed twice among six, and it now takes about a third of the tense's
questions. The two core questions of a round can at last be a subjonctif of faire or pouvoir.
Venir itself still never came up in 600 rounds at Intermediate, as one of seventy-odd verbs in the
pool, but its model did, through convenir, retenir, and détenir.

The passé simple got a check rather than a pool. Its pools use the participle as a stand-in for
an irregular passé simple, and the question was what that misses. Of the 45 irregular verbs it
leaves out, 43 have a passé simple that the conjugator does not mark: partir's partis and
battre's battis look like finir's and rendre's. Only vaincre and convaincre, with vainquis, are
truly left out, too few to justify a trait.

Two findings were the quiz asking French that does not exist. "Il a sis", the passé composé of
seoir, came from a defect group that marked the participe passé unused and left every compound
tense built on it. Now a verb without its participle has no compound tense, on the verb page too.
"Elles s'ont été bilées", the passé surcomposé of a pronominal verb, came from the conjugator. Josh
chose to stop asking it rather than teach the conjugator a form almost nobody uses. That needed one
question every draw could ask, so `Verb.canBeQuizzed(_:)` replaced the bare "does the verb have
this cell" in a dozen places. A level-aware version, `QuizLevel.asks(_:of:)`, replaced five copies
of "the level asks the tense, the band holds the verb, the cell exists". A side effect showed up in
the Mastery page's count: Advanced now has 895 patterns, not 901. The six that left were se
ficher's passé surcomposé, the only patterns whose verbs are all pronominal.

The weights changed at Advanced. French has eight compound tenses whose only new part is the
auxiliary, and at a weight of one each they had made up 27% of an Advanced round, more than the
présent and the imparfait together. Josh chose to weigh them as a class. They now share a weight of
three when more than three are asked, which brings them to 12%. Josh still has to approve the
number. A smaller weighting fix was at Beginner. Its band of 100 verbs holds just three regular
-ir verbs, agir, choisir, and définir, and because the présent listed the -ir pool twice, they took
41% of its regular présent questions. A pool listed twice now counts once while the band holds
fewer than ten of its verbs, and the three fell to 25%.

The last change was about fairness in the ranked round. A default round used to mix in up to three
of the learner's own due items, so no two learners' ranked rounds asked the same mix, and the
draw's promises (half irregular, two core verbs, one to three rare derivatives) held only for the
questions drawn beside them. Josh ruled that the first round, the ranked one, holds none. Ten
More's rounds still do, and they now draw a full round and put each due item in the place of a
drawn question of the same standing: core or not, derivative or not, irregular or not. The
promises then hold by construction. The test for the first round is the strongest I could think
of: for thirty seeds, a round drawn over a record full of due items must equal the round drawn
over an empty one, question for question.

An old test got a better statement, too. "No verb outside the core dominates a level" had a cap
of one question in forty, fitted to its sample so that any change in how the generator was
consumed would fail it about one time in five. It now says what the draw promises: no other verb
is asked as often as the core verbs are on average, measured over 600 rounds at every level,
Beginner included. That version failed on the old Beginner pools, which is the point.

The suite runs 1,125 tests, all passing. With the old behavior put back behind the new names,
the new tests recorded 125 issues.

## Verb Essentials Learns the Second Stem (2026-11-28)

Phase 7 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) took up a problem that the
German original never had. Verb Essentials asks an irregular verb's three key conjugations, the il
forms of the présent, passé composé, and futur: vient · est venu · viendra. In Konjugieren the
equivalent forms are a strong verb's principal parts, and they carry the verb. In French they often
do not. Plaint does not give plaignent, boit does not give boivent, and fait does not give font. So
practicing plaindre's model asked fifteen blanks shaped like plaint, and the model became "Known"
without the gn stem that defines it.

Josh had chosen the fix the day before: a fourth blank, the ils présent, for a verb whose présent
has a stem the il form does not show. The question was which verbs those are, and the plan said to
read that from the data and bring him the list before building on it. The rule I settled on is
about spelling, since the quiz is a writing quiz. Take the ils form less -ent. If adding nothing, a
t, a d, or an e gives the il form, the il form shows the stem: partent from part, rendent from
rend, ouvrent from ouvre. Otherwise it does not: plaignent, prennent (prend gives pren), mettent
(met is not mett), and font, vont, and sont, which do not end in -ent at all. That gave 240 of the
307 verbs Verb Essentials asks, in 49 of its 68 models.

The list had two corners worth showing Josh. Croire, voir, fuir, and mourir hide a stem, but it is
the nous one (croyons, voyons), and their ils form shows nothing new, so an ils blank would teach
nothing. And partir's model splits: dormir and servir get the blank (dorment, servent), while
partir, sortir, sentir, and mentir do not, although all of them add a consonant you can hear in the
plural. The spelling is what decides it. Josh approved the list as read and put the new row right
after the il présent, so the two stems stand side by side.

"Known" was the subtler part. A model is known once half of its parts have climbed out of the first
box. Josh had already ruled out splitting the présent into separate items, so plaignent could not
become an item of its own. Instead the record gained one optional field on an entry: whether the
ils form has been answered right since the item last started over. A model's practice counts that
as a part. A round of plaindre's model is now fifteen il forms out of forty parts, not known, and
with the five ils forms it reaches twenty, which is half. A miss on any cell of the présent clears
the field, and so does a lookup from search.

The same phase fixed a small grading leak in Name the Conjugation. A right person used to earn a
second try even beside a wrong tense, though it is one chip of six and as likely guessed as known.
Now a person counts only together with the tense. It also rewrote the closed Mixed button's line,
which promised that answering half a model's practice made it known. That was not always true,
since an answer counts only when its conjugation is due, so the line now says it can take a second
day.

Most of the work in the tests was undoing an assumption. About twenty tests took a step to be three
questions long, and they now read each verb's own blanks. The suite runs 1,132 tests, all passing.
With the old behavior put back behind the new names, the new and changed tests recorded 100 issues.

## A Daily Challenge Taken Once, and a Choice Whose Answer the English Gave Away (2026-11-28)

Phase 8 of the pedagogy fixes took up two features that looked finished and were not quite honest.

The daily challenge promised five questions, the same for everyone, taken once. In practice a
learner could start it, read the first answer in the correction, quit, and start again, since a quit
kept nothing. Five rounds of that gave a perfect score, ready to share. Josh had chosen the cure the
day before: a challenge is taken from its first answer. The simplest form of that turned out to be
the sturdiest. Every answer now writes the result so far, with the unanswered questions counted
wrong, so a quit has nothing left to do, and a crash leaves the challenge taken as surely as a quit
does. Leaving the app quits it too, so that looking an answer up elsewhere costs the question.

That write-as-you-go version had one trap, and the full test run found it before I did. To keep a
second quiz from overwriting a challenge already taken, the first draft compared the result it
wrote with the one the store returned. When the second quiz's first answer happened to be right, as
the first quiz's had been, the two results were equal, and the quiz took the old result for its own.
Ownership is now decided by whether anything was kept before the first answer.

Links got the same scrutiny. A shared link could open any date, including tomorrow's challenge, which
with the old quit made rehearsal easy. Now a link opens only yesterday's, today's, or tomorrow's,
which covers the time zones a friend can be in. Rather than doing nothing for an older link, the app
says why. A link to a challenge already taken shows its result. The link also carries a version, so
that the app can say when a friend's questions may have come from another build. I made the version
a hash of what the draw reads, the level's tenses and its band of verbs, plus a revision number for
the draw's code, so that a change to the verb list moves it without anyone remembering to. Golden
tests now pin each level's five questions for one day, which is what makes a change to the draw a
decision rather than an accident.

The quiz widget asked the challenge's first question and showed its answer after a miss. It now asks
another conjugation of the same verb and keeps every challenge answer out of its options.

The choice question had a quieter problem. Below the two French sentences sat the English of the
right one, and English marks many of the contrasts the items teach: "I was working" is the
imparfait, "I'd like" the conditionnel. The English now appears after the choice, beside the reason.
Eight items changed with it. Three history-book items called "Victor Hugo est né en 1802" wrong,
which is how French reference writing says it, so they went. The passé simple items now open in the
passé simple ("Le berger épousa la princesse et devint roi"), which makes the passé composé a break
in the story's own tense rather than a rule about all writing. Two polite requests marked
"Pouvez-vous" and "Savez-vous" wrong, which are polite French, and two whose indicatif really is a
demand replace them. Josh reviews all eight before they ship. The suite runs 1,142 tests, all
passing.

## A Subjonctif You Can Answer Without Knowing It (2026-11-29)

Phase 9 of [`pedagogy_fixes.md`](../plans/pedagogy_fixes.md) went back to the Phrases à trous
sentences. The review had found that 35 of the 71 subjonctif sentences could be answered by a
learner who knows only the présent: "Il faut que tu {passes} par la banque" takes "passes", which is
also what "tu passes" is. The trigger, il faut que, was decoration. The drafting brief had asked for
a trigger and never for a form that needs it.

The fix turned on a fact of French that the brief, which Claude wrote, had not reckoned with.
For a first-group verb, no singular person and not the third plural has a subjonctif présent that
differs from its présent. Only nous and vous do (passions, passiez). Most of the 35 were
first-group verbs, so 31 of them now ask nous or vous, which also answers the review's note that the
sentences lean too hard on the third person. rendre and mourir kept a singular, since "que je rende"
and "que tu meures" are their own forms. Two verbs, concerner and fonctionner, naturally take a thing
for their subject, and "que nous fonctionnions" sounded like a management memo, so their sentences
moved to a conditionnel instead. The triggers vary now too: il faut que went from about half of the
35 to 6 of 33. "Le roi {dit}", a passé simple that is also the présent, became "Les deux frères
{dirent} adieu". Five unidiomatic sentences, two choice items that needed a bounding cue, and two
whose English contained the answer were redrafted alongside. All 45 wait for Josh in
[`sentence_redrafts.md`](../plans/sentence_redrafts.md), each beside what it replaced.

The checker changed more than the content. `scripts/gap_sentences.py check` now warns when a
subjonctif or passé simple blank is also the présent, checks the elision before the blank, compares a
gender key with the nearest word before the blank that shows one, and catches an English that holds
the blank. Running it first showed something nobody had noticed: it had been reporting five
problems since the sentences were written, all false. "Ce magasin vous {garantirait}" read as a
vous subject. A nous or vous now counts as the subject only at the head of its clause. With that
fixed, the old file's report was exactly the review's findings and nothing else, which is the best
evidence a check is measuring what it claims.

The two content scripts, for these sentences and for the choice questions, had grown from one copy
and drifted only in their data, so what they share moved to `scripts/authored_content.py`. Their
review sheets came out byte for byte as before. Two new tests in `GapSentenceTests` hold the elision
and the présent rule against the app's own Conjugator. On the device the difference is easy to see:
typing "fermez" into "j'aimerais que vous ___ la fenêtre" now draws "That is the indicatif présent",
where the old sentence's "fermes" was simply right. The suite runs 1,144 tests, all passing.

## A Minute Is a Minute: Clocks, Calendars, and the Reminder (2026-11-29)

Phase 10 of [the pedagogy fix plan](../plans/pedagogy_fixes.md) gathered every finding about time,
and nearly all of them came down to the same mistake: counting something that stands in for time
rather than time itself.

The Speed Round's minute was sixty firings of a one-second `Timer`. A suspended app fires no timers,
so a learner could leave mid-round, look a form up in a dictionary, and come back to the same
seconds. Josh ruled on 2026-11-27 that the minute is a minute. Fixing it raised a second question.
The Lock Screen's Live Activity timer is animated by the system from a start date and cannot pause,
so it had always run through held corrections and time in the background, then jumped back at the
next answer, when the app recomputed its start from the ticks it had counted. There were two ways
to make the two clocks agree: let the in-app clock count time away, or freeze the Lock Screen
whenever the app left. Josh chose the first on 2026-11-29. Now every quiz clock is a start date
moved later by each pause, and the timer only reads it. A held correction and a round's results
pause it; leaving the app does not. The Speed Round's deadline and the Live Activity's timer fell
out of the same few lines. One detail mattered: the timer fires within a second of a return, but a
learner could type in that second, so an answer in a Speed Round reads the clock before it counts.

The calendars were the subtler bug. The daily streak keyed its days by year, month, and day in
whatever calendar the device used, and read them back the same way. A reviewer's script found that
the Chinese calendar loses `isLeapMonth` in that round trip, so every day of 2028's leap month read
back a month early and the streak broke for a month. The widgets had already learned this lesson
and kept a Gregorian calendar for exactly this reason. The streak's keys, the reminders' triggers,
and the counting of days between two dates now all go through that one helper, which reads only
the learner's time zone. The new test records a session on each day of 2028 in the Chinese
calendar and expects the streak to grow by one every day. Against the old code it failed for the
month of the leap.

A daily session counted for the day it ended, so a learner who began at 23:56 and finished at 00:02
lost the day they practiced. It counts for the day it began now. The reminder said "23 conjugations
due" when its session asks ten; it caps at ten. On a repair day the notification led with "You
missed yesterday", the hub's line, which reads differently when the learner did not ask for it. It
now opens with the offer: "Two sessions today keep your 3-day streak going." The French version
arrived as a real notification in the simulator during the check.

Two smaller rulings landed too. A miss on question 9 or 10 is no longer asked again within the
round. Its re-ask would come straight after the correction, or one question later, which is
repetition rather than retrieval, and the practice record already makes it due. And reminder
rescheduling, which could start twice within moments (a daily session ending, then the app going to
the background), now runs one reschedule after another, adds new reminders before removing old
ones, and asks for background time to finish.

Each fix was checked the same way: put the old behavior back, watch the new test fail, restore.
Two tests had been reading the wall clock and could pass with their guarantee deleted, or fail
across midnight. Both take a fixed time now. The suite runs 1,157 tests, all passing.

## A Hub That Notices Midnight (2026-11-29)

Phase 11 of the [pedagogy fixes](../plans/pedagogy_fixes.md) took the Quiz tab's hub out of
`QuizView.swift`, which had grown to 1,615 lines holding the question, the hub, and nine types of
row. The reason was a bug rather than tidiness. Every row that says something about today (the
daily streak, the daily challenge, Review's count, the last quiz's "today") read the clock while
the view's body ran, and nothing redrew the hub when the day changed. A learner who finished the
session and the challenge in the evening and left the app on the Quiz tab would find, next
morning, "Done for today" and yesterday's challenge score. A tap on the challenge row would share
yesterday's result instead of starting today's challenge, because the button had captured
yesterday's key when the row was drawn.

Two reviewers found this by reading; nobody had seen it, since the simulator takes its clock from
the Mac and a session rarely spans midnight. The fix is the shape the review suggested. A new
`QuizHub` value computes every row from one date it is given, and `QuizHubView` keeps that date
in its state, moving it when the hub appears, when the app comes back to the front, and when the
system posts `NSCalendarDayChanged`. One detail made a date moved only at those moments enough:
review items fall due at midnight, never in the middle of the day, so the hub's date can lag the
clock by hours without any row being wrong. The challenge row's tap does not trust even that. It
asks a hub built at the moment of the tap which challenge is today's.

The model made the rows testable for the first time. The new tests build a practice store in the
Paris calendar and ask the hub about two days in turn: a session finished on the first day reads
"Done for today" then and "keeps it going" the next, a miss in the evening leaves Review empty
until the following midnight, and a challenge taken on the first day is shared then and replaced
by a fresh one the next. Pointing each row back at the clock failed eight of them. The real
midnight check waits in `docs/release.md`, since this session ran in the morning.

Smaller fixes rode along. The My Verbs tile said "10 Questions" when the list could ask fewer, as
aller alone at Beginner asks nine. The "why is Start disabled" line was worked out twice, in the
Quiz tab and on a shared practice set's page, in different orders; `CustomQuiz` now returns the
reason and one property words it. A Last Quiz row whose collection had vanished was titled
"Practice Set", which it never was, and is now titled "Collection". The Verbs tab's tip to try a
quiz was retired at nine call sites but not when a teacher's practice set started a quiz, so a
student who only used shared sets kept seeing it; it now retires in the one function every quiz
passes through. And VoiceOver now hears the score before the best, the streak, or the challenge's
line at the end of a round, and each mark in the results list says whether it was right, right on
the second try, or wrong, where before a hollow check and a filled one sounded the same.

The refactor was meant to change nothing a learner sees, and the check was mechanical. Before
touching the code, I saved screenshots and the accessibility tree of the hub on both simulators.
Afterward every label and identifier matched, and the pixels matched except for the Start button,
which pulses, and one swipe that stopped at a different offset.

## Links That Wait, and What a Teacher's Set Carries (2026-11-29)

Phase 12 of the pedagogy fixes was about the school channel: a teacher shares a practice set as a
link or a QR code, and a class opens it. The review had found that the channel lost things at its
edges, and most of the phase was deciding what should wait for what.

The first loss was a quiz. A student on question six of a teacher's set who tapped the daily
reminder, a widget, or a second set's link saw the set and its quiz vanish without a word. The
router opened every link by clearing whatever page was showing, and a quiz in a sheet had no way to
say it was busy. Worse, the vanished quiz never sent `quizQuit`, its abandonment entry stayed, and
its one-second timer kept firing for the life of the process. Josh chose, back on 2026-11-27, that
the link should wait, as a `quiz/start` link already waited for the Quiz tab's own quiz. So each
quiz sheet now tells its window's router when it appears and disappears, and while any of them has
a question waiting or its results showing, every link goes into the slot the router already had for
a link that arrives before the verbs load. When the sheet goes, the slot drains. If a sheet goes
some other way with a question still waiting, its quiz quits on the way out, without the trombone,
since the learner did not press Quit.

The second loss was suspected, and trying it gave a mixed answer. The review guessed that a set's
link arriving on a first launch, under the onboarding's full-screen cover, might never show, which
matters because a student's first contact is often "scan the code, install the app, scan again". I
made a scratch simulator for it, so as not to erase the practice record the other checks had
built on Conjuguer's own. The old build did not lose the set. It showed the set over the
onboarding, and the onboarding came back after Done. The fix holds the link under the cover and
opens it when the onboarding closes, which is the more sensible order. The phase also asked me to
decide "by trying it" what the Quiz tab's results sheet needed, and that was the real loss: a set's
link showed the set and quietly closed the results, Ten More with them. A link that opens a page now
waits there too, while a request for the daily session or the challenge does not, because the tab
already drops those and returns the learner to the results.

The rest was what a set carries. A set over a collection, such as "verbs taking être", used to
carry no level, and a collection's quiz asks the level's band first, so a Beginner student was
asked the hundred most frequent and an Advanced one the whole collection. Josh chose that the
sharer's level should travel, and a test now draws five seeded rounds for both openers and finds
them identical. Sharing My Verbs used to send the first fifty of the starred verbs and the recent
lookups together, so a teacher who had looked up mourir for herself sent it to the class. Now it
sends the starred verbs alone. A link carries up to a hundred, and so does a received list, which
had no cap at all. A QR code carries thirty. I measured that instead of trusting the old comments,
which had an é at nine bytes (it is six) and a hundred verbs fitting "well inside" a code (a
hundred of the longest fit no code). The thirty longest infinitives with every tense make a
version-27 code, dense but whole. When a list is longer, the QR screen now says the code carries
the first thirty and that the link carries them all. And a set whose verbs or model this version
lacks used to open as an ordinary-looking set over the opener's own band. It now says above Start
that part of it was left out.

The new tests fail where they should. With each fix reverted at once, every link test, the level
tests, the cap test, and the capacity test failed, and the older tests still passed.

## Privacy by construction, and what a count can name (2026-11-29)

Phase 13 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) was the privacy phase, and its
most interesting finding was arithmetic rather than code. Conjuguer never sends a verb. A model's
collection goes out as the single word `model`, precisely because some models hold one verb and
naming the model would name it. But the quiz sent how many questions a session asked, and a quiz
over one verb asks as many questions as that verb has cells at the level. The review's probe found
that a round of five at Beginner belongs to clore's model and no other, and that three, six, eleven,
twelve, and twenty-four each named a verb at some level. The count undid the anonymity the model
value had bought. A band would have moved the problem rather than solved it, so a quiz whose verbs
are a list (a model's practice, a collection, My Verbs, Test Me, a custom quiz over chosen verbs)
now sends no count at all. The counts only ever showed how far Ten More carried a session, which
is a question about the default quiz.

Review and My Mistakes had the same leak one level up. Their counts were already withheld,
because a short session is exactly as long as the learner's missed items. But Ten More is offered
only while missed items remain, and each round sent its own completion, so two completions meant
more than ten mistakes. Josh had ruled that such a session sends one completion and no time. I
went a little further than the ruling's words and dropped every later-round signal, quits and
abandonments included, and the time from the first round's quit as well, since each says the same
thing more loosely.

The structural change is the one I like best. The analytics protocol took `[String: String]`, so
nothing but a reviewer stood between a careless line and `parameters["verb"] = verb`. It now takes
a dictionary keyed by `ParameterKey`, so an unknown key does not compile, and each key names its
closed set of values: an enum's cases, a band's outputs, digits for the two counts. The test spy
records any value outside its set, and the test trait every quiz suite already wears fails the
test when it sees one. Decision 5 used to be checked once, by an audit. Now every quiz test
checks it. A few loose strings became types on the way, and a screen's `viewName` is now a type
passed to the modifier rather than a string that could hold anything.

Two smaller things. A link's `source` used to be whatever the link said, so a hand-made
`quiz/start?source=review` started a ranked quiz that reported itself as Review, with exactly the
count the phase was hiding. Each route now accepts only the sources of the surfaces that build its
links. And Reset Practice now resets the Game Center achievements, which were computed from the
record it erases and had outlived it. Its description also stopped claiming that the record "is
never sent", since the achievements' percentages and the leaderboard scores do go to Game Center.

A testing lesson: `--only-testing` with a suite's name skipped that suite's nested suites, so my
first revert check looked as though two tests passed against the old code. They had not run. The
full suite showed them failing, as they should.

## The Staged Policy, Read Whole (2026-11-29)

Phase 14 of the pedagogy fixes was the documents phase: the privacy text waiting for the 2027
release, and the doc lines and comments the review had found untrue.

The staged policy had grown by patches. Each phase that added a signal wrote a section saying
"the bullet on quiz lifecycle events now reads", and by now that bullet existed in thirteen
versions across thirty-two sections, each to be applied after the right earlier one. Release day
would have meant replaying that history in order, in two languages, without a mistake. I read it
all, applied it in my head, and wrote the result down as one last section: the whole of section
2's list and the paragraphs after it, and the passages of sections 4, 6, and 7 that change, in
their final form. Release day now applies that section alone. The earlier sections stay, because
they say why each line reads as it does, which the final text cannot.

Writing the final text was also the audit. Setting each signal in `Analytics.swift` beside its
line turned up one gap the review had not: a practice set opened from a link with no source
reports `deeplink`, and the bullet named only shared links and QR codes. The review's own finding
was that the lifecycle bullet said a custom quiz names "tenses, verbs, or both, but not which",
while a set over the verbs taking être sends exactly which. The bullet now says which three
collections are named.

Josh had chosen to name TelemetryDeck's default parameters in the policy rather than turn them
off. So I read the SDK's source at the pinned version instead of its documentation. It adds a
long list of device facts to every signal, and exact retention counts, such as the number of
sessions and of distinct days used, which sits oddly beside the care the staged text takes to
send a streak only in bands. None of it is an answer or a verb, so the rule that matters holds,
but the policy should say it, and now it does. The source held a surprise too. The shipped policy
says identifiers are "salted and hashed" on the device, but the app never sets a salt, and the SDK
appends an empty string. The staged text now says "hashed". Setting a salt would make the old
words true, but every install would get a new identifier and count as new once. I put the choice
to Josh, who left it to my judgment, and I kept the code: the servers salt and hash again, so
"hashed" is true and enough, and a one-time flood of new installs would spoil the history the
analytics exist to keep. On the same word I closed two older gaps the table showed: the screens
bullet now names the app's tabs as they open, which have reported themselves since 2021, and the
level bullet now covers a quiz the app was left during.

The French had two typographies: fewer than a third of the marks used the narrow no-break space Josh
chose on 2026-11-23, and the rest plain spaces. A script fixed them in the French sections only,
and counted none of either kind outside them. The release-day step now says how to check.

The rest was small and mostly a matter of checking before fixing. Several of the review's G1
lines were already true, corrected by the phases that fixed their findings, so the useful work
was confirming which. Of what was left, the funniest was a claim that `CyclingDeck` "reshuffles
when it runs out". It wraps around in the same order, and the quiz shuffles it once a session.

## One Voice per Element (2026-11-29)

Phase 15 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) was about how the quiz sounds
and what its French says. The finding that mattered most was I1. When a learner misses a question,
the correction card was one VoiceOver element: "Incorrect. Your Answer: parle. Correct Answer:
parlé." VoiceOver reads an element in one language, so with an English interface the right answer,
the one word the learner most needs to hear, came out in an English voice.

The first idea was to keep one element and mark the French spans inside its label. That turned out
not to exist. SwiftUI's accessibility attribute scope has pitch, punctuation, spell-out, and IPA
keys, but no speech language (read in the iOS 26.2 SDK), and Konjugieren had already learned that
UIKit's key does not survive the trip into an `AttributedString`. A UIKit view with an attributed
label would probably work, but neither app has ever tried it, and focus and Magic Tap would need
rewiring. Josh chose the plainer way: split the card into elements, each in one language. Focus
lands on "Incorrect. Your Answer:", and each swipe gives one piece in its own voice. It takes more
swipes, and each word comes in the right voice.

The choice question taught the same lesson twice. Its sentences were `Button`s, and a button
flattens its children into one element, so the sentence and its "Your choice" mark had to share a
voice. The card is now a tappable stack whose sentence is a French element with the button trait,
and whose mark is a separate element in English. The verdict used to read the right sentence aloud
in the interface's voice. It now says "Incorrect." and the reason, and the right sentence is one
swipe back, read in French. Diagnoses stay whole English sentences with French words in them,
read as the Info articles read their terms. Speaking each word in its own voice would have made
them choppy, and Josh preferred the whole sentence.

None of this could be heard. AXe reports labels and order but not language, so the simulator
confirms the split and nothing about the voices. A device check now waits in `docs/release.md`.

The French lines were the other half. "Série" had named three things on one tab: the streak, a
practice set, and a round. The streak keeps it, a set is now a "fiche d'exercices", and a round is
a "manche", as the Speed Round's already was. Two diagnoses read as if the infinitive itself were
spelled with ç or è. The review's suggested repair, "le c de %@", would have needed "d'" before
avancer and acheter, so the lines now say "commencer change c en ç", on the pattern of "céder
change é en è". The line about verbs like parler now names its tense. Ouvrir is conjugated like
parler in the présent, so a learner who had just typed "j'ouvre" could read the old line as
false.

A new test now reads both catalogs from the source tree and holds them to the rules file. Run
against the old catalog, it recorded 56 issues, and most were not translation errors. Twenty-three
keys were SwiftUI's own extractions (emoji, a bare `%@`, the app's name) that had never needed
French. They now say so with `shouldTranslate: false`. Six were tense second names whose French is
blank on purpose. The real catches were "et 1 autres" and "1 secondes". The English said "1
seconds" too, which nobody had noticed. Both now use plural variations, because French puts zero
in the singular and a separate singular key chosen by `count == 1` would have missed that.

## One Shape for a Quiz's Modes (2026-11-29)

Phase 16 of [`plans/pedagogy_fixes.md`](../plans/pedagogy_fixes.md) was the one phase meant to
change nothing a learner sees. `Quiz.swift` had grown to some 1,500 lines, and the review had
named why it was hard to change safely. Every mode of the quiz ran through one typed path, which
had to remember the Speed Round at seven places. A question carried three optional payloads, at
most one of them set, and only some code checked which. And "is this a list of verbs?" was asked
three different ways that happened to agree.

The file is now about 990 lines, and they are the session. The DEBUG fixtures, about 300 lines of
fixed questions for screenshots and simulator checks, went to `QuizFixture`. It is an enum of the
fixture names and says which kind of quiz each one replaces the draw of, so the launch argument's
key is written once and the draw checks for a fixture in one place. The VoiceOver announcements
went to an extension in their own file. A question now has one `payload`: a typed conjugation, a
recognition prompt, a sentence, or a choice. The three old optionals remain as read-only
accessors, so no view had to change. The typed path accepts only a question whose payload is
typed. That closed the review's hypothetical in which a recognition question sent there would
have graded an infinitive as a conjugation and written the practice record. A new test sends one
there and checks that nothing happens. Against the old guard, the same test recorded a result
and an entry in the record.

The Speed Round now leaves the typed path at its first line and takes a path of its own. That path
shares the grading with the typed one but has no diagnosis, no second attempt, no correction, and
its own way of advancing. The typed path no longer mentions the Speed Round at all, and that was
the point. Three of this plan's earlier fixes (L1, L2, L15) each had to remember the Speed Round's
exits.

`SeededRandomNumberGenerator` moved to `Shared/`, and the widget's private copy of SplitMix64 is
gone. Phase 24 of the pedagogy plan had already moved the FNV-1a seed there for the same reason,
so that the app and the widget cannot come to draw differently.

Two small data-safety fixes came along. A practice record that a build cannot decode used to be
replaced by an empty one, and the next answer saved over it, so the learner's whole history would
vanish without a word. The raw string is now copied to a second key before anything saves. A
pattern that no verb fits any more, as a renumbered model would leave behind, no longer counts as
askable. Without that, a row would show a count and a play button that started nothing.

The review had suspected that writing the whole record after every answer would stutter. A probe
measured it before anything changed. Encoding is nearly all of the cost, at about 8 µs an entry
in a Debug build on a 2018 i9. Today's records of about 200 entries cost 2 ms, and a 2,000-entry
record, near the ceiling of what can be stored, costs 17 ms. Coalescing the save to the end of the
run loop would not have taken the work off the main thread, and saving only when the app leaves
the foreground would lose answers to a crash. So nothing changed. The real fix, encoding off the
main actor, waits until a device measurement asks for it, and `docs/release.md` now asks for that
measurement.

The review had said that no caller sends a recognition question to the typed path. One did: the
shared test helper that answers any question rightly. For a Name the Conjugation question it typed
the conjugation into `process`, which graded it as a typed answer and wrote the record. So the
analytics test that runs "a session of every kind" had never answered its recognition session as
a learner would. Once the guard held, the helper's answers did nothing, and its loop until the
round ended ran forever. The first full run hung in that one test at 100% CPU for ten minutes
before I looked. The helpers now route each kind of question to its own submit path.

Besides the renamed fixture names and four new tests, that helper is the suite's only change,
which keeps "changes no behavior" checkable.

## Tests That Prove What They Claim: Phase 17 of the Pedagogy Fixes (2026-11-29)

The pedagogy review had listed tests that would pass with their guarantee deleted. Some asserted on
one seed something that is true by chance most of the time. Others checked a predicate against
itself, looked for dictionary keys that no code writes, or wrapped their body in a `guard … else {
continue }` that a bad bundle would slip through without one assertion. This phase rebuilt them so
that each can fail, and it proved that by failing each one. For every rebuilt or new test I put
the old behavior back for a single run, watched the test go red, and restored the file from a
copy.

The seeded tests were rebuilt in one of two ways. Where a pool can be made small enough, the rule
is forced: twelve sentences with ten asked must give a next round that opens with the other two.
Where it can't, the test runs many seeds and compares against what chance alone gives. The
clearest case is Ten More at Beginner, whose band is a hundred verbs. A probe measured 200 paired
rounds. With the session's earlier verbs passed over, the second round shared 8 verbs outside the
core with the first. Drawn without regard to the first, it shared 97. The old test ran one seed at
Advanced, where the band is every verb and chance alone keeps two rounds apart.

Two of the new tests found real defects. The first is bruire. The old check that no quiz asks a
defective cell used `hasCell`, the predicate the draw itself uses, so it could never see a cell
that `hasCell` wrongly granted. The new check takes every defective verb's askable cells and tests
them against what the cell is built from: a compound tense needs the participe passé. Bruire's
group says "Only participe présent, 3s, and 3p are used", and F5's rule (no participe passé, no
compound tenses) had been written only for groups that list what they don't use. So "il a bruit"
was askable at Advanced. The rule now runs after every code is read, for both kinds of group, and
the verb page strikes the cells through. That is a content call, so Josh reviews it.

The second is the Speed Round across batches. The feature doc said each mastered item is asked
once before any is asked again, "across batches too". The draw kept its cycle and each pattern's
last verb within one batch of ten, so with seven items a batch ended mid-cycle and the next began
a fresh one. The doc described the design, so the code was changed to meet it rather than the
doc being cut back. A batch is now drawn after the session's questions so far.

A third test found a limit rather than a bug. A challenge link opens yesterday's, today's, or
tomorrow's challenge, and the comment said that spans every time zone a friend can be in. It
doesn't quite: Kiritimati is fourteen hours ahead of UTC and Pago Pago eleven behind, and for an
hour each day their dates are two apart. That seemed too small to change the window for, so the
comment, the doc, and a test now say it.

The French-simulator question got a direct answer. With the Conjuguer iPhone set to French, the
whole suite passed, both through the skill's script and through a raw `xcodebuild` with the
scheme. The scheme's test action pins English. Only `-testLanguage fr` made the eight
English-text tests fail, which confirms they do look at the language. `CLAUDE.md` now says so, so
a later session need not keep the simulator in English out of caution.

Two smaller lessons. Swift Testing's `--only-testing` does not reach a suite nested under a display
name, so one mutation seemed to pass until a full run showed the test had never run. And one of my
own expectations was wrong: a mixed venir round that knows only aller's model can't take two
partner verbs from a model of one verb, which an existing test already said.

The suite went from 1,202 tests to 1,217.

## Closing the Pedagogy Fixes (2026-11-29)

Seventeen phases fixed what the pedagogy review found, and the Closing's job was to check that
nothing fell through. The suite was green at the count Phase 17 left, 1,217 tests in 110 suites,
and the lint and doc checks were clean, so the audit was mostly reading.

The plan asks every fixed finding to carry a line under it saying so. A scan of all 81 found three
without one, and all three were Phase 11's: the hub across midnight, the hub's own file, and the
results under VoiceOver. That phase had written a careful note under its own heading and never gone
back to the findings. The work was done; the trail was broken. A later reader who arrives at C1
from a link would have seen only the bug. The lesson is small and procedural. A per-finding line
is what makes a plan of this size navigable, and a phase that fixes three findings at once is the
one most likely to skip it.

The search for deferrals found one that no document held. Phase 13 made Reset Practice also reset
the Game Center achievements, and tried it only against the spy, since the simulator has no real
player. That is now item 22 of the release checklist. Four other choices the phases made on their
own are listed for Josh, among them bruire's compound tenses, which Phase 17's tests struck out.

Phase 14 had built a table setting every signal, key, and value beside its staged line in both
languages. `Analytics.swift` hasn't changed since, and every case still has its row. One French cell
had gone stale, because Phase 15 renamed a practice set from « série » to « fiche d’exercices » in
the staged text after the table quoted it.

The carry-over list was the most useful part. Both siblings are midway through their own fix
plans, so the question was not only whether a defect exists there but whether their plan already
has it. Two read-only subagents took one sibling each, and I confirmed their weightiest claims by
search. Three things apply to both apps and appear in neither plan. Both policies promise
identifiers "salted and hashed" on the device while the SDK is configured with no salt. Both
corrections are one accessibility element, so the German or Spanish answer comes in an English
voice. And neither Reset Practice touches the achievements. Konjugieren also still closes a
practice set's quiz in silence when a link arrives and grades an empty Return. Conjugar fixed both
of those in its first phases, which says something about how differently two ports of one design
can drift.

## The comment policy, harmonized with Konjugieren's (2026-11-30)

Josh asked for Conjuguer's `CLAUDE.md` Comments section to match Konjugieren's, ahead of copying in a
recurring comment-sweep plan (`plans/comment_sweep.md`) that Konjugieren wrote the same day. The
policy now has two tiers. Shipping code keeps the old four purposes, with the old "durable,
non-obvious rationale" carve-out restated as a fourth bullet: a *why* the code cannot state, such
as a linguistic rule, an Apple-framework constraint, or a decision whose alternatives look equally
reasonable from the call site. Scripts, corpus and frequency tooling, `ConjugationMapTool`, and
test-target harnesses are now held to a permissive standard and commented generously, because
their correctness rests on facts outside the code, such as the shape of a dataset, that a later
session cannot recover by reading it.

The examples are Conjuguer's own rather than Konjugieren's, each a comment already in the tree that
does what the policy asks.

The sweep plan itself is not copied here after all. Josh judged three copies of a plan that will
keep changing a DRY violation, so the one copy lives in Konjugieren
(`~/Desktop/workspace/Konjugieren/plans/comment_sweep.md`), and this repo's `CLAUDE.md` points at
it. A sweep marks its commit with a `Comment-Sweep: since <hash>` trailer, so the next run finds
its baseline in this repo's git history rather than in a ledger inside the shared file.
`plans/sweep_comments.md` now points there too.

## The first full comment sweep under the shared plan (2026-11-30)

Conjuguer was the third app to run `~/Desktop/workspace/Konjugieren/plans/comment_sweep.md`
today, after Konjugieren and Conjugar. No commit here carried a `Comment-Sweep:` trailer yet, so
it was a full sweep: about 4,460 comment lines below the file headers, in 317 files, split into
twelve code batches and one batch of reference docs. Thirteen Sonnet agents ran in three waves of
two, six, and five. Each was briefed through a file in the scratchpad, as the Conjugar run had
done. The diff came to 620 lines out and 333 in, with most of the additions rewrapped text. That
is small beside Conjugar's 2,766 lines out, because Conjuguer was decluttered once already and the
game files carry a standing ruling.

The agents leaned toward deletion, as the plan asks. Reading every deletion in the diff turned up
six comments worth putting back. One was a `Bool` return contract trimmed out of
`Conjugator.appendAdditiveAlternateStem`. Three were magic-number notes in the game, which
Conjuguer's game ruling keeps: the tap forgiveness around the arrow controls, the
`minimumDistance: 0` press-and-hold, and the arithmetic behind the robot's 3.7-second dive. One was
a stored-form pin's reason in `QuizHubTests`. The sixth was an isolation note in `L.swift`. It sat
above `enum TenseSecondName` but described the `nonisolated` accessors of `enum Tips`, so the agent
deleted it; it is a real Apple-framework constraint, and it now sits on `enum Tips`.

The corrections held up when I checked them. The game-center doc claimed achievements were also
reported when a review card was revealed (there are three callers, none of them a reveal).
`AnswerDiagnosis` counted five spelling changes where its enum has six. The impératif card has
three cells, not four. The onboarding kill switch is read in `SceneRoot`, not `ConjuguerApp`.
The model that sevrer escaped serves 84 verbs, not 68. The screenshot plan's tense list named a
conditionnel and an impératif it does not ask. One deletion turned out better than the agent knew:
`VerbBase.minimumBaseLength`'s note said three letters is the shortest verb, but the shortest
infinitive in `verbs.xml` has four (ôter, axer, lire).

Josh ruled on four questions. Provenance inside a file header is stripped like provenance anywhere
else, so the game tests lost "finding #37" and their "CURRENT ... planned helper" narration (the
`diveArc`, `advanceAndCull`, and `homingVelocityTowardPlayer` helpers they anticipated exist now).
When a doc sits above the wrong declaration, the orchestrator moves it in review. Conjugar's rule
for a view's type doc now covers all three apps: a doc that only lists what the body draws goes,
which removed fourteen of them here. And `docs/review_instructions.md` is a record of the verb
pass, not a live guide, so a sweep leaves it alone.

The run cost twelve points of the five-hour window, from 43% to 55%. The
batches themselves were cheap, under a point each; most of the cost was the orchestrator reading
the diff.

## The sweep's rename candidates, renamed (2026-11-30)

The comment sweep listed four names whose doc comments were doing a name's job, and Josh asked
for the renames. `Quiz.questionCount` became `Quiz.questionsPerRound`, which also sets it apart
from the several other `questionCount`s: `QuizScope`'s, `DailyChallenge`'s, and the persisted
`LastQuizResult` key, none of which changed. `Mastery.pronoun(_:before:hasAspiratedH:)` became
`masculineSubjectPronoun`. The analytics enums `PracticeSetOutcome` and `PracticeSetShareMethod`
became `ViewPracticeSetOutcome` and `TapSharePracticeSetMethod`, after the signals they serve;
their raw values, which are what TelemetryDeck receives, are untouched. Two docs did not go
entirely. A round's count still says that re-asks are not counted, and the pronoun helper still
says that je elides before a vowel or a mute h, since neither name can carry that.

## Three Layout Bugs at Large Text, and One That Wasn't (2026-12-03)

Josh sent four screenshots from his iPhone 16 Pro Max on iOS 26.6 ([`prompts/layout_fixes.md`](../prompts/layout_fixes.md)).
He expected large Dynamic Type to be behind all three bugs, and it was behind two.

The quiz's accent row showed ten empty capsules above the keyboard, at large text and at small.
The cause was the row's growth on 2026-11-28, when ï and œ joined search's eight letters. Each key
was a `.bordered` button, whose style pads its label by about twelve points on each side, and iOS 26
sizes a keyboard toolbar item from its content's ideal width. Ten bordered keys in that width left
each letter no room at all, so the capsules drew and the letters did not. Conjugar had learned the
same lesson with seven keys, and its `SpanishLetterKeyRow` uses a style of its own with no padding.
Conjuguer's row now does too, a tinted rounded rectangle in the app's blue, and each key has an
ideal width of 30 points, so the ten keys and their gaps come to 336 points and fit a 375-point SE.
The simulator showed the squeeze plainly once a hardware keyboard was attached: the floating
toolbar shrank to a single blob over the Quiz tab, because keys that only said "as wide as you
like" had no ideal width to offer. The row caps Dynamic Type at xxxLarge, since the system
keyboard beneath it does not grow at all. Search's row, which uses the same view in the sort
picker's place, took the new style too.

Mastery's regular-verb tables truncated nous and vous to "n…" and "v…" at Josh's text size.
Every row's ending sat in a fixed 92-point column, wide enough for "-er (être)" but mostly empty
beside "-er", and the six persons split what was left. The rows are now a `Grid`, so the ending
column is as wide as the widest ending in that table and no wider, which gives the persons back
most of the gap Josh pointed at. Each person's cell has a minimum width that scales with the
pronouns' text style, and the pronoun no longer truncates. When the table cannot fit, a
`ViewThatFits` puts it in a horizontal scroll view, as Josh suggested. At the default size
everything fits on an iPhone 17, and at accessibility-large four persons show and the rest
scroll into view. The endings scroll with the marks rather than staying pinned; pinning them
would mean aligning two separately laid-out columns row by row, and with three to five rows the
loss is small. A first cell width of 48 points left the columns far apart at large sizes, and 40
fits "vous" with a little air.

The Quiz Level tiles in Settings truncated Elementary and Intermediate four across. They now sit
two by two, as the app icons below them do. In French at the largest accessibility size, two
across still truncated Élémentaire and Intermédiaire, so at accessibility sizes the tiles stack in
one column.

The suite passed, 1,217 tests, with its one standing known issue.

## The 2.3 Release Notes, Finished (2026-12-04)

Josh expects nothing more before 2.3, so the release notes are finished. They had stopped on
2026-10-23 with the verb corrections, the examples, the etymologies, the Chanson, and the widget
fix. Since then, 165 commits had brought the browse port, the pedagogy port, and both rounds of
fixes, and the notes said nothing about any of it.

The model was Konjugieren's 1.5 notes, which describe the same two ports for German in four
paragraphs and a list of corrections. Conjuguer's notes now open with one sentence naming the
three changes (the quiz rebuilt as a practice hub, a verb list that finds what you type, and the
corrections), then give three paragraphs to the quiz, one to search, My Verbs, and collections,
and one to the verb page, before the corrections they used to lead with. The facts came from the
README, which was rewritten for the ports on 2026-11-24, from the two plans' notes, and from the
data files where a count could have moved since: 750 gap sentences over 300 verbs and 66 choice
pairs still hold. The old quiz's thirty timed questions, its time bonus, and its correction on the
next question's card come from the pedagogy plan's survey of the quiz as it shipped in 2.2.

The corrections needed a recount. The ports had turned up twenty-six more verbs that 2.2
conjugated wrongly: the sixteen mettre verbs and "j'ai misu", the doubled s of "mépriss", the
three pronominal verbs whose participle never agrees, écoconcevoir filed under voir, béer's and
douer's defect groups, and bruire's compound tenses. Before counting "j'ai misu" I checked that the
bug was in the 2.2 tag's Conjugator and not only in later work, and that 2.2's quiz had mettre in
its passé composé pool, which is why "mis" joined the apology's list of answers the old quiz marked
wrong. None of the twenty-six overlaps the thirty-four, so the opening now says sixty. Pouvoir's
lost impératif gets a sentence but not a count, since pouvoir was already among the thirty-four.
The defective-verb count of seventy-three still holds by coincidence: douer left and pouvoir
joined.

Fixes to things that 2.2 never had, such as the large-text layout of the level tiles and the
accent row, stay out of the notes, as does anything shown to work only in the simulator, such as
VoiceOver's language per element. The French section now puts a narrow no-break space before its
colons, which the convention of 2026-11-23 asks of all French text and which the older paragraphs
predated.

One problem is left for release day. App Store Connect's "What's New" field holds 4,000
characters, and the notes now run to about 13,200 in English and 14,700 in French. They were
already at 7,800 before today. Step 2 of `docs/release.md` now says to paste a condensed version.

The same day, Josh asked where the 4,000 came from. I had stated it from memory. Apple's App Store
Connect reference for platform version information confirms it: "What's New in This Version" is
limited to 4,000 characters, per localization. He asked for the notes shortened to fit, so the
file now holds only the short version, 3,356 characters in English and 3,796 in French, measured
with the narrow no-break spaces. French, always the longer, set the budget. The cut kept the
headline changes and the examples that make them concrete (suis finding être and suivre, ils
pouvent, j'ai misu, the apology) and dropped the lists: the per-pattern corrections, the auxiliary
verbs beyond intervenir, the pronominal and defective changes, the counts behind the examples and
etymologies, and the Chanson's verse numbers. The long version was never committed. The part
written before 2026-12-04 is in git at `cbd0bc3`.

Josh then asked for `docs/description.txt`, the App Store description, to match the app. It had
last changed with the achievements on 2026-11-24 and still said that only a thousand verbs had an
etymology, and it described the quiz as "a quiz mode for gamifying study". It gained a paragraph on
search, the verb page, My Verbs, and collections; its quiz paragraph now describes the practice
hub; its etymology line says every verb; and its paragraph on reaching beyond the app adds the Find
a Verb control, Siri, Shortcuts, and Spotlight. The figures it already stated were checked against
the data and still hold: 5,210 regular and 1,116 irregular verbs (which
`IrregularityMetricTests` pins), seventy-three defective verbs, and the tutor's saved history. The
French section took the narrow no-break spaces, inside its guillemets too. The description field
also holds 4,000 characters, and the new text runs to 3,283 in English and 3,858 in French.

## Je Vais, Je Viens De (2026-12-10)

Josh asked for an Info article on verbal periphrases like the one Conjugar gained on 2026-11-22,
seeded with four patterns: aller + infinitive, venir de, être sur le point de, and être en train de.
He asked for proposals before any writing, and for examples from the corpus. Counting candidates
across the three tiers settled the list. Devoir + infinitive turned out to be the most common of all
(1,261 hits), faillir and se mettre à and finir par were frequent in the novels, and avoir beau,
which Josh did not know, had 51 hits, half of them in La Fontaine and Molière. Être sur le point de,
on Josh's list, was rare (17 hits), so it shares a section with faillir. The imparfait forms, allait
and venait de, got sections of their own, because they carry nineteenth-century narration.

The answer to his question about the name: French says périphrase verbale, plural périphrases
verbales, and schoolbooks call the helpers semi-auxiliaires and name the futur proche and the passé
récent. Spanish perífrasis is the same in the singular and the plural, like crisis, so Conjugar's
title is plural.

The corpus gave better examples than invented ones would have. Madame Bovary ends on a passé récent
("Il vient de recevoir la croix d'honneur"). One scene holds three periphrases: Emma pushes Berthe,
"allait commencer à se maudire, lorsque Charles parut", tells him the child "vient de se blesser", and
Charles "alla chercher du diachylum", where aller in the passé simple is plain motion. La Fontaine's
"Nous l'allons montrer tout à l'heure" shows the pronoun before the helper, the order that modern
French gave up and Spanish kept, and Flaubert still writes "ils s'allaient quitter". The classical
tier showed something the article now says: Molière and La Fontaine use en train only to mean "in
full swing" or "in the mood", and Zola still once writes "elle n'était pas en train de rire" in that
sense. A rough count put the futur simple ahead of the futur proche by about 25 to one in the
government reports and about four to one in the novels.

Every quotation was checked against the corpus text, and the scene around each was read. That
caught three wrong glosses before Josh saw them. "Nous allons nous marier ensemble" is Coupeau
proposing, not announcing. The man who would not have "failli à la moindre de ses habitudes" is the
surgeon Canivet, not Charles. Pierrot in Dom Juan is slapped on purpose; Sganarelle is the one
slapped by mistake. A Gervaise line ("Je sors, je vais louer ma boutique") looked like a neat
ambiguity between motion and future, but in context it is a rueful joke, and it was cut. The two
regional claims were checked on the web before they went in: the Office québécois de la langue
française describes être pour and aller pour + infinitive (imminent, usually interrupted, attested
since the sixteenth century), and a 1990 paper in the Revue québécoise de linguistique derives
Quebec's first-person future m'as from je m'en vas.

The article goes last in Info.infos, though the browser shows it among the tenses, because an older
build's `info/<n>` links name articles by position. A new test, InfoLinkTests, reads both languages
from the catalog and checks that every ‡…‡ link opens an article or a verb. On its first run it
found a broken link that had shipped: the Defectiveness article linked ‡ouïr‡, which names no verb,
since the app has ouïr (modern) and ouïr (trad.). It now links the traditional one, whose
Old-French-style forms are the speculative ones that paragraph describes.

Josh read the English first and approved it unchanged, and then the French was written. It follows
the house practice of the other French articles, and of Conjugar's Spanish one: the French quotations
stay as written, their English glosses stay English, and both sides take guillemets. A script set the
narrow no-break spaces by rule and skipped the text inside links, so it missed the colon in
"‡parler‡:", where the link ends right before the mark. The punctuation test caught it. A comparison
confirmed that all 47 quotation pairs and every heading, link, attribution, and marked form match
the English. The Futur Simple article now ends its uses with a pointer to the new article in both
languages, as Conjugar's Futuro de Indicativo does.

Writing that pointer turned up an older slip in the same article. Its conjugation list labeled
avoir's futur simple as être's (‡être‡: aurai, auras…). It now gives serai through seront, marked as
the engine marks them, in both languages.

## The Edit Rule Expires (2026-12-10)

For years, `.claude/rules/localization_catalog.md` told sessions to edit any ASCII `"` in the
catalog with Python, because the Edit tool showed JSON's `\"` as a bare `"` and wrote it back
unescaped. A Konjugieren session (Phase 0 of `plans/unhobbling.md` there) probed that on copies of
all five of the three apps' catalogs. In Conjuguer's it changed a word beside `\n` and a word in a
value holding a narrow no-break space. Every copy parsed with only the intended value changed, so
the rule is gone, replaced by a dated note. The U+202F hazard turned up live in the same probe:
copying a line from Read, the session typed a plain space where the file has U+202F, and Edit found
no match. That fails safe, and the rules file now says so, with the workaround of leaving U+202F out
of `old_string`. No model release retired the quote rule; a fix to the harness did.

## Je Pantelte: a Verb on the Wrong Model Since 2021 (2026-12-21)

Josh asked Opus 5.6 for ideas, and looking for them turned up a verb conjugated wrongly. To see
whether the conjugator needed another review, the session compared its simple tenses with GLÀFF, the
lexicon already in `frequency/` for its corpus counts, which also lists every inflected form with a
grammatical tag. Of 294,281 cells that both have, 2,862 disagreed. Nearly all of those are the
accented futur of verbs like céder (céderai, cèderai), where the app keeps the traditional
spelling. With differences of accent alone set aside, nine verbs were left. Most are archaic or
defective, and several had been ruled on in the verb pass. Panteler had not.

It sat on jeter's model, which doubles a t, so the app gave je pantelte and je pantetterai. It had
done so since the verb was added in April 2021. The verb pass had missed it because its reference
was English Wiktionary, which has no entry for panteler. It now takes appeler's model: je pantelle,
je pantellerai. GLÀFF also lists the 1990 spelling, pantèle, but the ruling of 2026-09-20 keeps the
doubled consonant where both are current.

Rejeter had the mirror image of this mistake until September, with appeler's model and je rejetle.
A new test in `EngineAuditTests` therefore checks the class and not only the verb: every verb on
appeler's model must end in -eler, and every verb on jeter's in -eter. Panteler was the only stray.
The release notes now say sixty-one verbs.

One of the nine is still open. The app conjugates chauvir like partir (nous chauvons), and GLÀFF
conjugates it like finir (nous chauvissons).

## The Dictionary Says Otherwise: Fact-Checking 200 Etymologies (2026-12-21)

Every verb has an etymology, and until now nobody had checked a sample of them against a source the
writers did not use. They had worked mostly from Wiktionary, so an error there passed every check. This
audit drew 200 verbs at random, fetched one CNRTL page for each, and gave seven Opus 5.6 agents the
entries beside the TLFi's own etymologies. Ten extra entries carried a planted falsehood, such as a
swapped source language or a date moved by a century, and the agents caught all ten. A second set of
agents then tried to refute every finding. They threw out 4 of 57 and softened 7.

What survived: 20 of the 100 entries drawn from the first 1,001 verbs state something false, against 2
of 72 short ones. The first 1,001 are the common verbs, with the longest entries, and they never had a
second reader. The errors are mostly in the storytelling: which sense came first, what a prefix adds,
which century. The écarter entry credits the TLFi with resisting the very account the TLFi gives.

The other lesson is about a phrase. Seven sampled entries say that the sources are silent, limited, or
split, and four of them are wrong, because the TLFi does answer the question. "The sources do not say"
only ever meant the sources that the writer had been handed. A search finds similar wording in 369
entries.

Two things about the method. `fetch_cnrtl.py` used to send Josh's email address with each request, and
now gives a generic client name. And a verb's own page cannot check an aside about another word, so the
agents listed 58 such doubts separately, and the true error rate is probably higher than the one
measured. The findings are in `plans/etymology_fact_check_findings.md`.

Josh asked for the errors to be fixed the same day, and 51 entries were corrected in both languages.
The corrections then went to two fresh agents who were not told that anything had been edited, which
was worth doing. They found a mistake that a correction had put into affronter, and second paragraphs
that still leaned on a claim just removed from the first. They also found faults in four entries that
the first audit had read and passed over, so one reading is not enough. The other 901 of the first
1,001 are left to a later session, with a plan in `plans/etymology_fact_check_first_1001.md`.

## A Circumflex That Isn't There: Fact-Checking the Other 901 (2026-12-22)

Yesterday's sample found something false in 20 of the 100 entries it drew from the first 1,001 verbs. Today
the other 901 had the same check: a page for each from CNRTL, thirty Opus 5.6 auditors, and twelve
second readers who tried to refute every finding. 115 entries are wrong about something, or 13% of the
893 that could be checked, and another 110 only overstate. The sample had said 20%, with a margin of 13%
to 29%, so it ran high.

Many of the errors have one shape. The entry tells how French took a concrete Latin word and gave it a new
sense, and the TLFi shows that Latin had the sense already, or that French had the second sense first.
Apprendre did not grow from "to take hold of" to "to learn" in French, because Late Latin had made that
step by the fifth century. A few are plain slips that a glance at the word would have caught: établir and
écouter are said to have a circumflex, and souffrir a single f.

The planted claims taught something about planting. Twenty of the thirty were new, made in copies of
long entries so that they would look like their neighbors, and the auditors flagged every one. But a
second reader refuted the one in justifier, and was right. The TLFi's date of 1521 is for filing type
matrices, not for justifying a line, so the page did not contradict the false date. A planted claim has
to be checked against the evidence as strictly as a finding is.

Two smaller things. Asking CNRTL for `<word>/verbe` returns the verb even when a noun shares its
spelling, so one request per verb was enough. And Josh asked for the usage window to be read before each
wave of agents, which is now a rule in `docs/subagent_usage.md`; the whole run took 14 points of it.

Nothing in the app has changed yet. The findings are in
`plans/etymology_fact_check_first_1001_findings.md`, and the corrections wait for Josh.

## The Season Is Not a Participle: Correcting 246 Etymologies (2026-12-22)

Josh asked for all 225 entries to be corrected the same day. Ten Opus agents wrote the changes from the
dictionary pages, in both languages at once, and a script put them in place. The script refuses the whole
batch if one passage cannot be found exactly once, which is what makes it safe to let ten agents edit one
file.

The agents were told to change only the faulty passage and to report anything else. That turned out well.
They named four false family ties that no finding covered, and the best was in être, one of the most-read
entries in the app: it said that été, the summer, comes from Latin stāre, like été the participle. The
season is Latin aestas. They also noticed verbs left in the infinitive where the sentence needed a
conjugated form, such as "one consommer a meal", and a search found the slip in 13 entries. In a conjugation
app that is an embarrassing thing to ship.

The corrected entries then went to ten fresh auditors who did not know that anything had changed. This time
60 entries that the audit had passed were mixed in, to measure what one careful reading misses. Ten of the
239 corrected entries still had a fault, and none came from the corrections. The first audit had missed
six. It had flagged the other four, and its second readers had dismissed them as quibbles. A new second
reader, given the same evidence, upheld all four, so on small points the verdict depends on who is reading.
Of the 60 passed ones, seven had a fault, or 12%. So the audit's 25% was itself too low, and about 75 of the 645 entries it
called clean probably are not. Catching every planted claim had suggested that the auditors miss nothing.
What it showed is that they miss nothing as plain as a planted claim.

The test suite then failed in three places, which was a surprise for a change to prose. The app decides that
one verb is built on another by looking for the second in bold in the first one's etymology, and the daily
draws give a verb with no base more weight. Two corrections had removed such a word: avouer is not built on
vouer, and the TLFi builds enfoncer on fond, not foncer. Both links were false, so losing them improves the
verb pages, but every later draw shifted. A Python version of the draw gave the old list from the old texts
and the new list from the new ones, which showed that those two links explained the whole change, and the
three pinned draws were updated. The daily challenge first ships in 2.3, so no learner's challenge moved.
The correcting script now names any link that an edit moves.

One gap is left open. A challenge link carries a version so that a friend's app can say when it would ask
other questions, and that version is a hash of the verbs in the band. It does not see a verb's base, so this
change moved the Advanced challenge and left its version alone.

What remains gathers in one place, the list of relatives that closes many entries. A verb's dictionary page
says nothing about its cousins, so an auditor can doubt a tie but not disprove it. The local Wiktionary index
covers most of those words, and a pass over the relatives alone is the obvious next step. It is described
under *Left for later* in `plans/etymology_fact_check_first_1001.md`.

## Clavier Is Not a Survival of Claudere: Checking the Family Lists (2026-12-22)

Many of the long etymologies end with a list of relatives: French words said to share the verb's root, some
inherited and some borrowed later. The fact-check could not judge these lists, because a verb's own
dictionary page says nothing about its cousins. So this pass gave each auditor the Wiktionary etymology, in
French and in English, of every French word that an entry names in bold. Everything came from the index on
this Mac, with no web requests. It covered all 2,114 long entries, in two batches.

In the first 1,001 verbs, 116 entries were wrong about a relative, or 12%, and another 114 claimed a little
too much. In the 1,113 later ones, 13 were wrong, or 1%, and 57 claimed too much. The two groups had the same
auditors and the same rules, so the difference is in the entries.

The commonest fault was a label on a whole list. An entry would say that French inherited eight words from a
Latin verb when three of them were borrowed centuries later, or call two words doublets when they come from
two different Latin verbs. Outright false cousins were rarer and more fun. The entry for blanchir gave albâtre
as a remnant of Latin albus, "white", but alabaster is a Greek word. Attraper claimed chausse-trape for the
family of trappe, when it was built from two Old French verbs for treading. And évader said that Latin vādere
did not survive in French on its own, in an app whose entry for aller explains that je vais comes from it.

Each batch carried 30 planted false relatives. The auditors flagged 59 of the 60, and the last, facétie under
profiter, was the fault of the plant: the auditor suspected it and filed a doubt, because the evidence it had
been given could not prove the point. A confirmer refuted another plant for the same reason. That is the
lesson of justifier again. A planted error has to be provable from what the reader is shown.

When the French and English Wiktionaries disagreed, the entry stood. That rule accounts for most of the
refuted findings, and it saved collègue, which French Wiktionary traces to a verb for choosing. Both auditors
who flagged it added that the long vowel of Latin collēga speaks for the entry.

Fresh auditors re-read all 289 corrected entries, mixed with 120 that had passed. One corrected entry was
still wrong and nine still claimed too much. Of the passed ones, none was wrong and three claimed too much.
That is far better than the fact-check's recheck, where 7 of 60 passed entries had a fault, probably because
"is this word a cousin?" is a narrower question than "is this entry true?" Those faults were fixed, and one more
reader found nothing wrong in the entries corrected last.

The auditors also reported five slips that had nothing to do with cousins, and Josh had those fixed too. The
French entry for manquer called the manchot a pingouin, which is what an English speaker would write, but the
pingouin is the auk. Diplômer had Roman officials folding paper, which they did not have.

One link between verbs changed. Embrasser no longer counts as built on brasser, which was false, since it
comes from bras, the arm. As before, that shifted the pinned verb draws. The Python version of the draw, which
had lived in a temporary folder, is now `corpus/working/daily_draw.py`, and it predicted both new lists before
the tests ran. The plan, its results and what is left are in `plans/etymology_relatives.md`.

## The Usage Check Becomes a Skill (2026-12-22)

This morning's rule about reading the usage window before each wave of agents lasted half a day in this repo.
It was the third copy of the same trick, after Konjugieren's `docs/usage.md` and the plans there that repeat
it, and the copies had already disagreed once about what a reading costs. Josh asked for one home. It is now a
personal skill, `~/.claude/skills/check-usage/SKILL.md`, one file with no script, and every project on this Mac
can use it. The section in `CLAUDE.md` and `docs/subagent_usage.md` are gone. A prompt now needs one line:
launch subagents in waves until the job is done or `check-usage` says to stop.

The skill was tested before anything was removed. With room left, it said to launch. Given a limit of 1% when
2% was used, a fresh session launched nothing, listed the six files still to do, and ended by asking to be
continued after 4:50 PM. The best test was in Conjugar, which has never mentioned the check. A fresh session
there, asked how it would run ten agents, put `check-usage` in its first step. The description alone did that.

Two things were not in the plan. Outside bypass mode, Claude has to be allowed to use the skill at all, not only
the command inside it, so the first two tests were refused and proved nothing until they were run again. And the
comment sweep, which stops its waves at 60% to save room for its review, would have read "stop" as the end of
the session and skipped the review. Its plan now says that only the sweeping stops.

The example meant for the blog post was checked against the session transcripts, since no document recorded it.
It was right: 27 agents in waves of 10, 10 and 7 took the window from 53% to 59%. The plan and its corrections
are in `plans/usage_skill.md`, and the outline of the post is `check_usage.md` in the ideation repo.
