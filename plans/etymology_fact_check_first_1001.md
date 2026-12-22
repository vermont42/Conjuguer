# Fact-check the other 901 common-verb etymologies

**Status:** done, 2026-12-22. The errors are listed in
[`etymology_fact_check_first_1001_findings.md`](etymology_fact_check_first_1001_findings.md), and all of
them are corrected in the app, in both languages. See *Result* and *Corrections* below, and *Left for
later* for what remains.

**For a fresh session.** The sample check of 2026-12-21 found something false in 20 of 100 entries drawn from the first 1,001 verbs. This plan checks the 901 that were not drawn.

**Read first:** [`etymology_fact_check.md`](etymology_fact_check.md) (method and result), [`etymology_fact_check_findings.md`](etymology_fact_check_findings.md) (what an error looks like), and the docstring of `corpus/working/etymology_audit.py`.

## Decisions for Josh
- **894 requests to CNRTL**, three seconds apart, about 45 minutes. Do not fetch until his message in that session says yes. The site accepted 198 without complaint.
- **Report before fixing?** I recommend it. Expect about 300 entries with a fault, so he may prefer to read only the "wrong" ones.

## Steps
1. **Extend the script.** Take the 901 from `groups()["first"]`, less the sample. Write to `audit/first/`, because `score` and `report` still read the sample's files in `audit/`. Raise the request cap to 900 for this run only.
2. **Fetch** in the background. It stops if the site refuses. If it does, do not retry or work around it: check what was fetched and tell Josh.
3. **Plant 30 false claims**, one to a shard. Reuse the ten in `PLANTS`, and make 20 in copies of the sample's long entries, which look like the ones being checked. Keep the key out of the shards.
4. **Audit.** Thirty shards of about 31 go to `etymology-auditor` agents on Opus, ten at a time. After the first ten, check every quotation by script and read the findings. Stop if more than one planted claim was missed.
5. **Confirm.** Give the findings, about 25 to a file, to `etymology-confirmer` agents. In the sample they refuted 4 of 57 and softened 7.
6. **Report and stop.** Give the rate, the planted claims caught, and a findings file like the last one.
7. **Correct, once Josh agrees.** There are too many for one context, so write an `etymology-corrector` brief. Each agent writes a file for `audit/corrections/` in the form that `apply` documents: for each language, the first and last words of the passage to replace, and its new text. `apply` refuses the whole batch if a passage is missing or not unique. Clear the last run's file from that folder first.
8. **Recheck.** `recheck` builds shards of every changed entry. Give them to fresh auditors who are not told that the entries were edited, and fix what they find. In the sample this caught a mistake that the corrections had introduced, and faults in four entries that the first audit had missed. To learn how many errors the audit misses, include 60 entries in which it found nothing.
9. **Finish.** Run the full suite and `scripts/check_docs.py`, journal, and ask before committing.

## Result (2026-12-22)

| | Entries | Share of the 893 checkable |
|---|---|---|
| Wrong | 115 | 13% (95% range 11% to 15%) |
| Overstated | 126 | 14% |
| Either | 225 | 25% |

- **The second readers** took 276 findings on real entries. They confirmed 221, softened 35 from wrong to
  overstated, and refuted 20. So 256 stand.
- **Planted claims:** the auditors flagged all 30. The confirmers upheld 29 and refuted the one for
  *justifier*, rightly, because the verb's page did not contradict it.
- **Eight entries could not be checked**, because the page fetched gives no origin: *bloguer*,
  *cartographier*, *efforcer*, *impacter*, *redimensionner*, *rediriger*, *typer*, *télécharger*.
- **303 doubts** are listed in the findings file, unverified.
- **Cost:** 895 requests, and 42 agents that used about 4.3 million tokens and 14 points of a five-hour
  window.

**Seen in passing**, and fixed with the rest:

- **contrôler** (English): a stray word, "a roadside check, false."
- **analyser** (French): a stray English word, "c'est ~loosen~ un enchevêtrement".
- **assister** (both): pipeline wording, "the worked example ~ester~".
- **caler** (both; it was in the sample): pipeline wording, "the senses asked about".
- **demeurer** (both): traced the *-mais* of *désormais* to *mora*. Both Wiktionaries make it the adverb
  *mais*.

## Corrections (2026-12-22)

246 entries changed, 483 texts in all.

- **Ten `etymology-corrector` agents** answered all 256 findings and skipped none.
- **They also reported faults that no finding covered.** Four were false relatives, settled by Wiktionary:
  *été* the season under *stāre* (être), *demeurer* and *rester* under *manere* (aménager), *divorce* under
  *vidua* (diviser), and *rivière* under *rīvus* (dériver). A fifth, *quedar* (rester), was already among the
  doubts. In 13 entries a verb stood in the infinitive where the sentence needed it conjugated ("one
  ~consommer~ a meal"). All are fixed.
- **The recheck** gave ten fresh auditors the 239 entries changed by then, mixed with 60 in which the audit
  had found nothing. A confirmer upheld 17 of their 19 findings, and those are fixed too.

| Recheck | Entries | Still at fault | Share |
|---|---|---|---|
| Corrected entries | 239 | 10 | 4% |
| Entries the audit had passed | 60 | 7 | 12% (95% range 6% to 22%) |

All ten faults in the first row were in the entries before the corrections, so the corrections added none that
the recheck could see. The first audit had missed six of them. It had flagged the other four (*aboutir*,
*avancer*, *faciliter*, *symboliser*), but the first confirmers refuted them as quibbles, and the second
confirmer upheld them on the same evidence. So a verdict on a small point depends on the reader, and the
counts of overstatements are softer than those of errors.

The second row is what one round of audit misses. It implies that about 75 of the 645 entries it passed still hold an error or an overstatement, with a range
of 37 to 143.

**An edit can move the daily draws.** The app takes a verb's base from the bold words of its etymology
(`VerbBase`), and verbs with no base weigh more in the draws. Two false links went, avouer to vouer and
enfoncer to foncer, so three pinned draws in `VerbDrawTests` and `DailyChallengeTests` were updated. `apply`
now prints any link that a correction moves.

The corrections, the recheck and its confirmation took 22 agents and 11 points of a five-hour window.

## Rules for the corrections
- Change English and French together, and only the faulty passage. Then read the whole entry, since a later sentence often rests on the old claim.
- Say who holds a disputed view ("according to the TLFi"). Do not write that "the sources" are silent: four of the seven sampled entries that said so were wrong.
- Keep the file's typography: curly quotes in English, « » with plain spaces in French, bold between tildes, and no em dash joining two clauses.

## Cost
About 2.5 million agent tokens for the audit and 1.5 million for the confirmation, judging by the sample (83,000 per auditor, 74,000 per confirmer). Corrections and the recheck come on top.

## Left for later
- **The lists of relatives** (done the same day: [`etymology_relatives.md`](etymology_relatives.md)). This is where the remaining errors gather. The audit raised 303 doubts and the recheck 99, mostly about a related word that the verb's own page cannot settle: *clavier* listed as a survival of *claudere*, *trembler* as a learned borrowing. The local Wiktionary index has an etymology for most of these words, so a pass over the relatives needs no requests. The findings file lists every doubt. Such a pass will move more base links, so expect to update the pinned draws.
- **The challenge's version ignores base links.** `DailyChallenge.contentVersion(for:)` hashes the band's verbs but not their bases, so an edited etymology can change a challenge without changing the version that a shared link carries. Adding the base to the hash would close this, and it matters only once 2.3 has shipped.
- **A second reading of the 585 passed entries that the recheck did not draw**, which would find most of the 70 or so faults still in them. The pages are already fetched.
- **About 350 later entries that call their sources silent, limited, or split.** They come next, and need about 345 more requests.
- **The 4,104 short entries**, at 3% wrong, are for Josh to decide.
- **57 English entries use French guillemets** around their glosses. A script can change them to curly quotes.
