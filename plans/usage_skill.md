# Make a check-usage skill

**Status:** written 2026-12-22 for [`prompts/usage_skill.md`](../prompts/usage_skill.md). Josh answered its questions the same day. Done 2026-12-22.

**What the plan got wrong or missed:**
- **Outside bypass mode, the skill itself needs approval.** `allowed-tools` pre-approves the command, but Claude's call to a skill that declares it is a permission request of its own. A headless session, which cannot ask, refuses it. The rule `Skill(check-usage)` allows it, and typing `/check-usage` needs no approval. Josh runs in bypass mode, so nothing changes for him, but the post must say it.
- **The comment sweep must not end when the skill says to stop.** Its 60% limit covers only the sweeping waves, and Phase 2 still has to run. `plans/comment_sweep.md` now says so.
- **The table missed `plans/example_review_followups.md`** in Konjugieren, whose gloss audit has not been run and had its own copy of the rule. It now names the skill.
- **A published post has the disproved explanation** of what a reading costs, in a footnote of "Sixty-One Percent More Thought, Five Percent More Prose". Josh had it corrected the same day.

**Goal:** one home for how a session checks the five-hour usage window between waves of subagents. Then remove the copies from the three app repos, and outline a blog post about the skill.

## Decided by Josh
- **It lives in `~/.claude/skills/check-usage/`**, inside the private `claude-skills` repo.
- **It is not shared as a versioned skill:** no public repo, no plugin, no version number. Editing the file is the whole update, and a running session picks the edit up.
- **The post quotes the skill verbatim**, so readers copy it from the post.
- **The line for prompts** is the one below.
- **Past 90% of a weekly limit, the session asks** before launching.
- **When the skill says to stop, the session ends there.** It doesn't wait for the reset. Its last line asks Josh to have it continue, and names the time. That was his idea.

## The line for future prompts
> Launch subagents in waves until the job is done or `check-usage` says to stop.

This is Josh's wording with "in waves" added, because the check only works between waves. The skill supplies the rest, so the line needs no command and no threshold. To change the limit: "… says to stop, with a limit of 60%."

## Proposed: the skill
One file, `SKILL.md`, with no script, so that the post can quote all of it.

````markdown
---
name: check-usage
description: Decide whether to launch the next wave of subagents, by reading how much of the subscription's five-hour usage window is gone. Use before every wave (two or more subagents at once, or a workflow), and whenever a prompt or plan says to launch until check-usage says to stop. Not needed for a single subagent.
allowed-tools: Bash(claude -p "/usage" *)
---

# Check usage before a wave of subagents

A wave of subagents can use up the five-hour window. The work is then cut off partway, or it continues
at extra cost if usage credits are on. Check before each wave, so that the work stops at a point where it
can be resumed.

## Read

```bash
claude -p "/usage" 2>/dev/null | grep -Ei 'current (session|week)|last-known|rate limited'
```

`Current session` is the five-hour window: the share used, the time elapsed, and the time of the reset.

- **Take a new reading before each wave.** Never decide from a figure that is already in the conversation.
- **Take only one.** The command uses no tokens, but every reading is a turn, and a turn re-reads the
  whole conversation.
- **If a note says that the usage is last-known**, the figure can be an hour old. Allow for what has run since.
- **If no percentage appears**, run the command without the redirect and the filter to see why. If there
  is still none, tell the user, and launch nothing.

## Decide

The limit is 75% of the five-hour window, unless the user or the plan gives another.

1. **At or past the limit, stop.**
2. **Otherwise, estimate the next wave.** The last wave cost this reading minus the one before it. Scale
   that to the number of agents in the next wave. If there is no earlier wave to go by, make the first one
   two or three agents, and learn the cost from it.
3. **If the next wave fits under the limit, launch it.** If it does not, launch a smaller one that does, or stop.
4. **If a weekly line that applies is past 90%, ask the user before launching.**

A workflow cannot be checked partway, so count all of its agents as one wave.

## Stop

Launch nothing more, and let the running agents finish. Save their results, and write down what is done and
what is left, so that this session or a new one can continue. Then tell the user the reading and what
remains, and end with a line like this one, using the time from the reading:

> Please ask me to continue after 4:50 PM, when the window resets.

If the reset is not today, give the day too. If a weekly limit is the reason for stopping, give its reset
instead. Do not wait for the reset, or go past the limit, unless the user has said to.
````

### Why it is built this way
- **The command isn't run by the skill's own loading.** Skills can embed a command's output with the `!` syntax, as `commit-and-push` does. But Claude Code re-attaches a skill after it summarizes a long conversation, and the old percentage would come back with it. Today `commit-and-push` came back into this session with a `git status` from before the last commit.
- **Calling it before every wave is cheap.** When the text is unchanged, Claude Code adds a short "already loaded" note, not a second copy. An embedded percentage would change each time and defeat that.
- **The closing line says "after", not "at".** A reading taken in the same minute as the reset could still show the old window. On resuming, the session takes a new reading first, as it does before any wave.
- **The description does the work that `CLAUDE.md` does now.** It is always in context, in every project. That covers Conjugar, which launches waves and has never mentioned the check.

### New in the skill, not in the current notes
- **Weekly limits.** The current command drops the weekly lines, though a weekly cap stops work the same way.
- **Old readings.** The docs say that when the usage service is busy, `/usage` can show figures saved up to an hour earlier, with a note. The current filter would hide that note.

### Correct this while moving it
Both repos say the percentage covers only this Mac and misses other devices. The docs say that only of the breakdown of what used the tokens. The plan limits themselves are fetched from a service, so they probably cover the whole account. The skill leaves the claim out, and the post must not repeat it unless it is confirmed. A test: use claude.ai for a while with Claude Code idle, and see whether the percentage moves.

## Where the current knowledge goes

| File | What to do |
|---|---|
| **Conjuguer** `CLAUDE.md` § Waves of Subagents | Delete the section |
| `docs/subagent_usage.md`, and its line in `docs/project_structure.md` | Delete |
| `plans/etymology_tail.md` § One wave, step 1 ("Ask Josh for his five-hour usage %") | "Run `check-usage`", since that section is still used to add a verb |
| **Konjugieren** `CLAUDE.md` § Checking the Five-Hour Usage Window | Delete the section |
| `docs/usage.md` | Rename to `docs/headless_children.md` and keep only its last section, on what a headless child costs. That isn't about checking usage. Link it from `CLAUDE.md` § Starting Headless `claude -p` Children, and update `docs/project_structure.md` |
| `plans/comment_sweep.md` § Budget, step 9, Phase 1 | Replace the command and general advice with `check-usage`. Keep what belongs to the sweep: the 60% limit, the 30% starting rule, parts, and Calibration |
| `plans/uses_etymologies.md`, "Checking the window" and the Budget paragraph | Replace the technique with `check-usage`. Keep the cost per shard |
| `plans/example_generation.md` and `plans/example_review_run.md`, the wave loops | Replace the command with `check-usage`. Keep the measured costs |
| `plans/unhobbling.md`, the "usage window" row | Point it at `check-usage`, but only once Josh's uncommitted edit to that file is committed |
| **Conjugar** | Nothing to remove. It mentions the window only in its journal and in history |

**Leave alone:** all three journals, which record what happened; costs noted in finished plans; the `Five-hour usage` line that `etymology_wave.py` prints in its reports; and the LinkedIn drafts in `../ideation`. No published post links to either usage document, so removing them breaks nothing.

## Steps
1. **Create the skill** from the text above, with Josh's changes.
2. **Test it**, before removing anything:
   - Invoke it: it should give a reading and say to launch.
   - Invoke it with a limit below the current reading: it should stop, report what the *Stop* section asks for, and end with the line that names the reset time.
   - Invoke it twice: the second call should add only the "already loaded" note.
   - Check that `allowed-tools` pre-approves the command in a session that doesn't bypass permissions.
   - In Conjugar, ask a fresh session to describe how it would run ten subagents, without launching any. See whether it reaches for the skill unprompted. If it doesn't, sharpen the description. If that fails, propose one line in `~/.claude/CLAUDE.md`.
3. **Remove the old copies**, by the table. Then search all three repos for `/usage`, `usage window`, `five-hour`, `subagent_usage` and `usage.md`. Only the exceptions above should be left. Run `scripts/check_docs.py` in Conjuguer and Konjugieren; Conjugar has none.
4. **Write `../ideation/check_usage.md`**, the outline described below.
5. **Record it:** a journal entry in Conjuguer and in Konjugieren, and this plan's Status.
6. **Show Josh the diffs, and ask before committing.** Stage by path, because other work is uncommitted:
   - `~/.claude/skills` has edits to `README.md` and `gemini-image/`, and several untracked folders. Commit only `check-usage/`. Add its line to the README's Layout section, and leave that uncommitted with Josh's other README edits.
   - Konjugieren has the edit to `plans/unhobbling.md`.
   - `../ideation` has an untracked `terminology/` folder.

## The blog outline
`check_usage.md` is an outline for a later session, which writes the post itself. Read `../ideation/writing_style.md` first. Suggested shape:

1. **The problem.** Subagents are fast and use a lot of tokens. When the window runs out, either the work is lost partway or, with usage credits on, you pay extra.
2. **The surprise.** A session can read its own usage with `claude -p "/usage"`. Josh had assumed it couldn't. Source: his August LinkedIn post, quoted in the prompt.
3. **What a reading costs.** Josh suspected the child session's reading of `CLAUDE.md`. Measured, the child used no tokens at all, and the cost was the calling session's own turn. Source: Konjugieren's `docs/blog_notes.md`, 2026-07-26.
4. **Why a skill.** The trick had been copied into several files, and two of them contradicted each other about its cost. One of the copies also seems to have been wrong about other devices.
5. **The skill, verbatim.** Paste `SKILL.md` as it stands on the day of writing. The outline gives the path and not a copy, so the two can't drift.
6. **How it is built**, from the section above: no embedded reading, one file, a description that triggers it.
7. **How to use it.** Save the file at `~/.claude/skills/check-usage/SKILL.md`, and put the one line in a prompt.
8. **An example.** On 2026-12-22, 27 Opus agents in three waves took the window from 53% to 59%. The session read it before each wave and was never cut off.
9. **Who it is for.** Anyone who runs subagents on a subscription plan. It doesn't help with API-key billing, which has no five-hour window.

The outline must also say:
- **Do not link to a repo for the skill.** There isn't a public one.
- **Measure again before publishing.** The zero-token figure is from July, on version 2.1.220, and this Mac now runs 2.1.355. Use `claude -p "/usage" --output-format json`.
- **The docs don't say that `/usage` works with `claude -p`.** It does today, so the post should say that it was tested, and when.
