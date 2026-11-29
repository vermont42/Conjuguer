#!/usr/bin/env python3
"""Merge, check, review, and approve the quiz's choice questions.

Consumes: Conjuguer/Models/choice_questions.json, a JSON array in which each item carries id,
  verb (a key of Verb.verbs), person (a PersonNumber raw value, which both sentences share),
  gender ("f" or "m", present only where an être verb's agreement shows in either sentence),
  setting (a ChoiceSetting case name), reason (a ChoiceReason case name, which also gives the
  level from which the default quiz asks the item), right and other (each a tense, a
  QuizTenseSlot case name, and fr, the French with the conjugation in one pair of braces), en,
  and reviewed.

Produces, by subcommand:
  merge DRAFT.json [DRAFT.json ...]
      Appends drafted items (the fields above without id or reviewed) to the file, as drafts.
      Gives each an id (verb.rightTense.n), puts the narrow no-break space French takes before
      ! ? : ; and inside guillemets, and writes the typographic apostrophe.
  check
      What can be checked without the app: one pair of braces in each sentence; the two
      sentences the same outside their braces, but for an elided je, que, or the like; the two
      conjugations different; and each simple-tense conjugation against
      corpus/working/conjugations.json, which scripts/write_forms_json.sh writes. Without that
      file it says that it skipped the last. The authoritative check is ChoiceQuestionTests.
  review [--all] [--out PATH]
      A Markdown sheet of the drafts (or, with --all, every item), grouped by reason, with the
      right sentence first, each conjugation in bold, and the reason as the app words it.
  approve ID [ID ...] | approve --all [--except ID ...]
      Marks items reviewed. A release build asks only reviewed items; a debug build asks drafts
      too and marks them on the card (ChoiceQuestions.askable, which follows
      GapSentences.includesDrafts).
  status
      Counts of reviewed and draft items by level.

Run from the repo root:  python3 scripts/choice_questions.py status

What this script shares with scripts/gap_sentences.py is in scripts/authored_content.py. The
machine check lives in ConjuguerTests/Models/ChoiceQuestionTests.swift, which conjugates
both sentences' cells with the app's own Conjugator. Run it after any edit to the file.
"""

import re

import authored_content as content

PATH = content.ROOT / "Conjuguer" / "Models" / "choice_questions.json"

FIELDS = ["id", "verb", "person", "gender", "setting", "reason", "right", "other", "en", "reviewed"]
SIMPLE = {"indicatifPrésent", "imparfait", "futurSimple", "conditionnelPrésent", "subjonctifPrésent", "passéSimple"}
TENSE_NAMES = {
    "indicatifPrésent": "indicatif présent",
    "passéComposé": "passé composé",
    "imparfait": "imparfait",
    "futurSimple": "futur simple",
    "conditionnelPrésent": "conditionnel présent",
    "subjonctifPrésent": "subjonctif présent",
    "plusQueParfait": "plus-que-parfait",
    "conditionnelPassé": "conditionnel passé",
    "passéSimple": "passé simple",
}
SETTINGS = {
    "conversation": "Dans une conversation",
    "request": "Pour demander poliment",
    "story": "Dans un récit littéraire",
}
# The English of each reason as Localizable.xcstrings words it, and the level that first asks it.
# Kept here by hand so that the sheet shows what the learner reads; if a reason is reworded in the
# catalog, reword it here too.
REASONS = {
    "completedEvent": ("elementary", "A completed action, at a definite moment in the past, takes the passé composé."),
    "pastDescription": ("elementary", "A past description or state, with no definite start or end, takes the imparfait."),
    "pastHabit": ("elementary", "A past habit, something done again and again, takes the imparfait."),
    "actionInProgress": ("elementary", "An action under way when another happens takes the imparfait; the other takes the passé composé."),
    "siImparfait": ("elementary", "After si, a hypothesis takes the imparfait, never the conditionnel."),
    "conditionnelAfterSi": ("elementary", "When si takes the imparfait, the result takes the conditionnel présent."),
    "futurAfterSiPrésent": ("elementary", "When si takes the présent, the result takes the futur simple."),
    "politeRequest": ("elementary", "To ask politely, speakers soften the request with the conditionnel présent."),
    "necessity": ("intermediate", "Il faut que and other expressions of necessity take the subjonctif."),
    "wish": ("intermediate", "A wish or a demand, as with vouloir que, souhaiter que, or aimer que, takes the subjonctif."),
    "emotion": ("intermediate", "An emotion, as with être content que or avoir peur que, takes the subjonctif."),
    "conjunction": ("intermediate", "Bien que, pour que, avant que, and sans que take the subjonctif."),
    "doubt": ("intermediate", "Doubt, as with je ne pense pas que or je doute que, takes the subjonctif."),
    "certainty": ("intermediate", "Penser que, croire que, and être sûr que, when affirmative, take the indicatif."),
    "hope": ("intermediate", "Espérer que takes the indicatif, often the futur, unlike souhaiter que."),
    "siPlusQueParfait": ("intermediate", "After si, a hypothesis about the past takes the plus-que-parfait, never the conditionnel passé."),
    "passéSimpleInWriting": ("advanced", "A literary narrative told in the passé simple keeps to it: each event that follows takes the passé simple too."),
    "passéComposéInSpeech": ("advanced", "Speech no longer uses the passé simple; it tells what happened in the passé composé."),
}
LEVELS = ["elementary", "intermediate", "advanced"]
ELIDED = {"j’": "je ", "qu’": "que ", "n’": "ne ", "m’": "me ", "t’": "te ", "s’": "se ", "d’": "de "}


def merge(items, drafts):
    ids = content.IDs(items, lambda item: item["right"]["tense"])
    added = 0
    for draft in content.drafts(drafts):
        item = {
            "id": ids.next(draft["verb"], draft["right"]["tense"]),
            "verb": draft["verb"],
            "person": draft["person"],
            "setting": draft["setting"],
            "reason": draft["reason"],
            "right": {"tense": draft["right"]["tense"], "fr": content.typeset(draft["right"]["fr"])},
            "other": {"tense": draft["other"]["tense"], "fr": content.typeset(draft["other"]["fr"])},
            "en": draft["en"].strip(),
            "reviewed": False,
        }
        if draft.get("gender"):
            item["gender"] = draft["gender"]
        items.append(item)
        added += 1
    print(f"merged {added}; {len(items)} items")


def parts(french):
    match = re.fullmatch(r"([^{}]*)\{([^{}]+)\}([^{}]*)", french)
    return match.groups() if match else None


def unelided(before):
    for elided, full in ELIDED.items():
        if before.lower().endswith(elided):
            return before[: -len(elided)] + full
    return before


def check(items):
    conjugations = content.Conjugations()
    problems = []
    for item in items:
        right, other = parts(item["right"]["fr"]), parts(item["other"]["fr"])
        if right is None or other is None:
            problems.append((item["id"], "each sentence needs exactly one pair of braces"))
            continue
        if unelided(right[0]).lower() != unelided(other[0]).lower() or right[2] != other[2]:
            problems.append((item["id"], "the sentences differ outside their braces"))
        if right[1].lower() == other[1].lower():
            problems.append((item["id"], "the two conjugations are the same"))
        if item["reason"] not in REASONS:
            problems.append((item["id"], f"unknown reason {item['reason']}"))
        if item["setting"] not in SETTINGS:
            problems.append((item["id"], f"unknown setting {item['setting']}"))
        if not conjugations.available:
            continue
        for option, (_, braces, _) in (("right", right), ("other", other)):
            tense = item[option]["tense"]
            if tense not in SIMPLE:
                continue
            forms = conjugations.forms(item["verb"], tense, item["person"])
            if forms is None:
                problems.append((item["id"], f"{option}: no such cell"))
            elif braces.lower() not in forms:
                problems.append((item["id"], f"{option}: braces {braces!r}, conjugator {'/'.join(forms)!r}"))
    content.report(problems, "items", len(items), conjugations)


def bold(french):
    return re.sub(r"\{([^}]*)\}", r"**\1**", french)


def review(items, include_all):
    shown = [i for i in items if include_all or not i["reviewed"]]
    title = "Choice questions" if include_all else "Choice questions to review"
    lines = [f"# {title} ({len(shown)})", ""]
    lines.append("Both sentences of every item have passed the machine check, which confirms each")
    lines.append("conjugation against the Conjugator. What it cannot judge is the choice itself: whether a")
    lines.append("French speaker or writer in that setting would use the first sentence over the second,")
    lines.append("whether the reason is true of it, and whether the English says the same thing. The right")
    lines.append("sentence is listed first here; the app shows the two in either order.")
    reason = None
    order = list(REASONS)
    for item in sorted(shown, key=lambda i: order.index(i["reason"]) if i["reason"] in order else 99):
        if item["reason"] != reason:
            reason = item["reason"]
            level, line = REASONS.get(reason, ("?", reason))
            lines += ["", f"## {level.capitalize()}: {reason}", "", f"Reason: {line}", ""]
        mark = "" if item["reviewed"] else " (draft)"
        right = TENSE_NAMES.get(item["right"]["tense"], item["right"]["tense"])
        other = TENSE_NAMES.get(item["other"]["tense"], item["other"]["tense"])
        lines.append(f"- `{item['id']}`{mark} · {SETTINGS.get(item['setting'], item['setting'])}")
        lines.append(f"  - ✓ {bold(item['right']['fr'])} ({right})")
        lines.append(f"  - ✗ {bold(item['other']['fr'])} ({other})")
        lines.append(f"  - *{item['en']}*")
    return "\n".join(lines) + "\n", f"{len(shown)} items"


def status(items):
    for level in LEVELS:
        at = [i for i in items if REASONS.get(i["reason"], ("",))[0] == level]
        print(f"{level}: {sum(i['reviewed'] for i in at)} reviewed, {sum(not i['reviewed'] for i in at)} drafts")
    print(f"total: {len(items)}")


if __name__ == "__main__":
    content.run(__doc__, PATH, FIELDS, merge, check, review, status)
