# Fact-check a sample of 200 etymologies

**Status:** done, 2026-12-21. The errors are listed in
[`etymology_fact_check_findings.md`](etymology_fact_check_findings.md) and corrected in the app. The
other 901 common verbs have their own plan,
[`etymology_fact_check_first_1001.md`](etymology_fact_check_first_1001.md).

**Goal:** learn how often a shipped etymology is wrong, fix what turns up, and decide from the rate
whether to check more.

## Why a sample is worth it

- 5,105 of the 6,326 entries never had a second reader: the first 1,001, and 4,104 short ones that only
  code checked ([`etymology_tail.md`](etymology_tail.md)).
- Skeptics did read the other 1,221, and edited 511 of them (42%). They had no web access.
- The writers worked mostly from Wiktionary, so an error there would have passed every check. The TLFi
  is a separate source.

## Decisions (Josh, 2026-12-21)

- **200 requests to CNRTL are acceptable**, three seconds apart. The tail plan ruled out bulk fetching,
  and a check of the whole file would need another approach.
- **His email address comes out of `fetch_cnrtl.py`**, which used to send it with every request. The
  script now gives a generic client name.

## Steps

All in `corpus/working/etymology_audit.py`, writing to the ignored `corpus/working/etymology/audit/`.

1. **`sample`.** Draw at random, with a fixed seed: 100 of the first 1,001, 80 short, 20 skeptic-read as
   a comparison.
2. **`fetch`.** One CNRTL request per verb, 200 at most, stopping if the site refuses. The pages are
   evidence and never ship.
3. **`shards`.** Seven files of 30 entries: the sample, and ten copies of other entries with one false
   claim planted in each, so that a clean result means something.
4. **Audit.** Seven Opus 5.6 agents, one per shard, from
   [`etymology-auditor.md`](../.claude/agents/etymology-auditor.md). Every finding quotes the source. The
   first shard is a pilot: its findings and cost are checked before the other six run.
5. **Confirm.** A fresh Opus agent tries to refute each finding. Only the survivors count.
6. **`score`, report, and stop.** The error rate for each group with its margin, the planted claims
   caught, and each error beside its source.
7. **Fix** the confirmed errors in both languages after Josh has read them. Then validate, run the suite,
   and journal.

## Result (2026-12-21)

| Group | Checkable | Wrong | 95% range | Overstated |
|---|---|---|---|---|
| First 1,001 | 100 of 100 | 20 | 13% to 29% | 14 |
| Short | 72 of 80 | 2 (3%) | 1% to 10% | 8 |
| Skeptic-read | 20 of 20 | 3 (15%) | 5% to 36% | 1 |

These count entries, not claims, and `signaler` is in both columns. All ten planted claims were
caught. The auditors reported 57 claims in real entries; the second readers confirmed 46, downgraded
7 to overstated, and refuted 4. The 58 doubts are extra: they concern mostly the related words an entry
mentions, which the verb's own page cannot settle, so the true rate is probably higher.

- **The first 1,001 are over the 5% line**, and would be if only half of their 20 stood (6% to 17%).
- **"The sources do not say" is a bad sign.** Seven sampled entries say that their sources are silent,
  limited, or split, and four of them are wrong, because the writer had not seen the TLFi. A search finds
  such wording in 369 entries.

**Corrections (step 7).** The 47 entries with a confirmed finding were corrected in both languages, along
with the four below. Two fresh auditors then read all 51 without being told that they had been edited.
They found one mistake that the corrections had introduced (in `affronter`), several second paragraphs
that still rested on a claim removed from the first, and faults that the first audit had missed in
`affronter`, `confondre`, `nourrir`, and `projeter`. So one reading does not catch everything.

## What counts as an error

- **Wrong:** origin, source language, root, date, or a disagreement between the English and the French.
- **Overstated:** a disputed origin told as fact. Reported separately.
- **Not an error:** a claim the TLFi doesn't cover, or one on which good sources differ.

## What happens next, by error rate in a group

- Under 2%: fix what was found and stop.
- 2% to 5%: Josh decides.
- Over 5%: plan a check of that whole group, starting with the first 1,001, the most-read verbs.

## Found outside the sample

Seen while choosing entries for the planted claims, and corrected with the rest:

- **amurer.** The entry says it was formed from *amure*. The TLFi says it was borrowed from Spanish
  *amurar* and rejects the *amure* account outright.
- **contre-tirer.** The entry says the hyphenated spelling follows the 1990 reform. The reform joined
  such compounds, so the hyphen is the older spelling. The Office québécois de la langue
  française confirms the rule for *contre-* and *entre-*.
- **arriérer.** The English says "The evidence gives only this derivation", which is pipeline wording.
- **résider** is in the sample, but its fault is not one of fact: the French text has a stray English
  word, "ce qui ~settles~ et demeure".
