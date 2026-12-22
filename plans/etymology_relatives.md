# Check the related-word lists in the etymologies

**Status:** done 2026-12-22, after [`etymology_fact_check_first_1001.md`](etymology_fact_check_first_1001.md). Josh made the decisions below and approved the plan. Corrections went into 298 entries.

| | First 1,001 | Later 1,113 |
|---|---|---|
| Wrong | 116 of 1,001 (12%, range 10% to 14%) | 13 of 1,090 (1%, range 1% to 2%) |
| Overstated | 114 | 57 |
| Planted relatives caught | 30 of 30 | 29 of 30, and the last was filed as a doubt |
| Corrected entries still wrong at the recheck | 1 of 219 | 0 of 70 |
| Passed entries found wrong at the recheck | 0 of 60 | 0 of 60 |

The confirmed errors, the doubts and the refuted findings are in [`etymology_relatives_first_1001_findings.md`](etymology_relatives_first_1001_findings.md) and [`etymology_relatives_later_findings.md`](etymology_relatives_later_findings.md). One "built on" link changed: *embrasser* no longer counts as built on *brasser*, which was false. That moved the pinned verb draws.

Five slips that the auditors reported outside this pass's question were corrected too, at Josh's word: *accepter* (the drawee, not the creditor, accepts a bill), *manquer* (a *manchot* is not a *pingouin*, and *manquement* is a noun), *agrandir* (an *agrandisseur* is not a camera), *diplômer* (the Romans had no paper) and *noter* (*notorious* is not from *nota*).

**Left for later:**
- The doubts in those two sheets, 314 in all. Most are about English cognates, meanings or dates, which this pass had no evidence for.

**Goal:** find and fix false relatives, such as *clavier* listed as a survival of *claudere*. The fact-check couldn't settle these, because a verb's own dictionary page says nothing about its cousins.

**Scope:** all 2,114 long entries: the first 1,001 verbs and 1,113 later ones. They name 8,214 different French words in bold, about seven per entry, that the Wiktionary index on this Mac can look up. No web requests.

## Decided
- **Fix without stopping.** I correct what a second reader confirms, and show you the result before committing.
- **Include the other 1,113 long entries.**

## Order
Two batches, the first 1,001 and then the 1,113, each taken through steps 3 to 8 before the next begins. If the usage window runs short, the first batch is complete and I pause there.

## Steps
1. **Build the files.** Add a `relatives` command to `etymology_audit.py`. Each entry goes in with the French and English Wiktionary etymologies of every French word it names.
2. **Write the auditor's brief.** Check only claims about other words: shared origin, "doublet", and "inherited" or "borrowed".
3. **Plant 30 false relatives in each batch**, each checked against the index first, since one of the last batch turned out to be a poor test.
4. **Audit.** About 34 Opus agents for the first batch and 37 for the second, ten at a time, reading the usage window before each wave. If the first ten miss more than one planted claim, I fix the brief before going on.
5. **Compare with the doubts we have.** 266 of them name a word in the index. The auditors won't be told, so how many they find on their own shows how much they miss.
6. **Confirm.** Second readers try to refute every finding.
7. **Correct** in English and French with the `etymology-corrector` agent, usually by dropping the word from the list.
8. **Recheck** the changed entries with fresh auditors, and fix what they find.
9. **Finish**, once both batches are done. Full test suite, `check_docs.py`, journal, and the error rate for each batch. Ask before committing.

## Rules
- A finding needs Wiktionary's words against the claim. If the French and English editions disagree, soften the claim or leave it.
- A distant shared root is not an error if the entry says so. *Stade* does not come from *stare*, but it may share its root.
- English, Italian and Spanish cognates (*heave*, *quedar*) aren't in the index. List them as doubts and don't guess.

## Risks
- **Related verbs and daily draws.** Removing a bold verb can break a "built on" link in the app. `apply` now reports each one, and I'll review them singly and list them for you.
- **Pinned tests.** Expect to update the draws again. I'll save today's Python version of the draw in `corpus/working/`, because it exists only in a temporary folder.

## Cost
Roughly 50 points of a five-hour window, twice the first estimate, and about two hours, mostly agents running. At 10:51 the window stood at 27% and resets at 11:50, so the first batch fits before the reset and the second after it. I launch nothing past 75%.

## Noticed
`build_wiktionary_reference.py` may send your email address with its requests, as `fetch_cnrtl.py` used to. The privacy plugin blocked a command that named it; I haven't confirmed why. This plan doesn't run that script.
