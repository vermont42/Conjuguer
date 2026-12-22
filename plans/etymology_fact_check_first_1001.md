# Fact-check the other 901 common-verb etymologies

**Status:** steps 1 to 6 are done, 2026-12-22. The errors are listed in
[`etymology_fact_check_first_1001_findings.md`](etymology_fact_check_first_1001_findings.md). Nothing in
the app has been corrected yet: steps 7 to 9 wait for Josh's word. See *Result* below.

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

**Seen in passing**, to fix with the rest:

- **contrôler** (English): a stray word, "a roadside check, false."
- **analyser** (French): a stray English word, "c'est ~loosen~ un enchevêtrement".
- **assister** (both): pipeline wording, "the worked example ~ester~".
- **caler** (both; it was in the sample): pipeline wording, "the senses asked about".
- **demeurer** (both): traces the *-mais* of *désormais* to *mora*. A confirmer says from memory that it is
  Latin *magis*, so check it first.

**How to run the rest.** Every command of `etymology_audit.py` needs `--run first`. Corrections go in
`audit/first/corrections/`, which starts empty. Before each wave of agents, check usage as
[`docs/subagent_usage.md`](../docs/subagent_usage.md) describes.

## Rules for the corrections
- Change English and French together, and only the faulty passage. Then read the whole entry, since a later sentence often rests on the old claim.
- Say who holds a disputed view ("according to the TLFi"). Do not write that "the sources" are silent: four of the seven sampled entries that said so were wrong.
- Keep the file's typography: curly quotes in English, « » with plain spaces in French, bold between tildes, and no em dash joining two clauses.

## Cost
About 2.5 million agent tokens for the audit and 1.5 million for the confirmation, judging by the sample (83,000 per auditor, 74,000 per confirmer). Corrections and the recheck come on top.

## Left for later
- **The doubts.** The sample raised 58, mostly about related words that the verb's own page cannot settle, and this run may raise 400. Once the pages are cached, many can be settled without a request. Report the rest.
- **About 350 later entries that call their sources silent, limited, or split.** They come next, and need about 345 more requests.
- **The 4,104 short entries**, at 3% wrong, are for Josh to decide.
- **57 English entries use French guillemets** around their glosses. A script can change them to curly quotes.
