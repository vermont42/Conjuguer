#!/usr/bin/env python3
"""Merge, check, review, and approve the Phrases à trous sentences.

Consumes: Conjuguer/Models/gap_sentences.json, a JSON array in which each sentence carries id,
  verb (a key of Verb.verbs), tense (a QuizTenseSlot case name), person (a PersonNumber raw value,
  absent for a participle), gender ("f" or "m", present only where the sentence fixes the
  agreement), fr (the French with the conjugation in braces), en, and reviewed.

Produces, by subcommand:
  merge DRAFT.json [DRAFT.json ...]
      Appends drafted sentences (the fields above without id or reviewed) to the file, as drafts.
      Gives each an id (verb.tense.n), puts the narrow no-break space French takes before ! ? : ;
      and inside guillemets, and writes the typographic apostrophe.
  check
      What can be checked without the app: one pair of braces; a subject pronoun before the braces
      against the person (a noun subject is not seen); a gender key against the nearest word before
      the braces that shows a gender, where one does; the elision before the braces (j’{ai},
      je {suis}); an English that holds the blank itself; and, from
      corpus/working/conjugations.json, which scripts/write_forms_json.sh writes, a simple tense's
      braces against the Conjugator, a subjonctif présent that is also the indicatif présent of
      its person, and a passé simple that is also the présent. Without that file it says that it
      skipped the last three. The authoritative check is GapSentenceTests.
  review [--all] [--out PATH]
      A Markdown sheet of the drafts (or, with --all, every sentence), grouped by verb, with the
      conjugation in bold.
  approve ID [ID ...] | approve --all [--except ID ...]
      Marks sentences reviewed. A release build asks only reviewed sentences; a debug build asks
      drafts too and marks them on the card (GapSentences.includesDrafts).
  status
      Counts of reviewed and draft sentences, and of verbs.

Run from the repo root:  python3 scripts/gap_sentences.py status

What this script shares with scripts/choice_questions.py is in scripts/authored_content.py. The
machine check lives in ConjuguerTests/Models/GapSentenceTests.swift, which conjugates each
sentence's cell with the app's own Conjugator. Run it after any edit to the file.
"""

import re
import unicodedata

import authored_content as content

PATH = content.ROOT / "Conjuguer" / "Models" / "gap_sentences.json"

FIELDS = ["id", "verb", "tense", "person", "gender", "fr", "en", "reviewed"]
TENSE_NAMES = {
    "indicatifPrésent": "indicatif présent",
    "impératif": "impératif",
    "passéComposé": "passé composé",
    "imparfait": "imparfait",
    "futurSimple": "futur simple",
    "conditionnelPrésent": "conditionnel présent",
    "subjonctifPrésent": "subjonctif présent",
    "plusQueParfait": "plus-que-parfait",
    "conditionnelPassé": "conditionnel passé",
    "participePrésent": "participe présent",
    "participePassé": "participe passé",
    "passéSimple": "passé simple",
}
SIMPLE = {"indicatifPrésent", "imparfait", "futurSimple", "conditionnelPrésent", "subjonctifPrésent", "passéSimple", "impératif"}
# A tense whose form a learner who knows only the indicatif présent could type from that alone.
TOLD_APART_FROM_THE_PRÉSENT = {"subjonctifPrésent": "subjonctif présent", "passéSimple": "passé simple"}
PERSONS = {"fs": "je", "ss": "tu", "ts": "il/elle", "fp": "nous", "sp": "vous", "tp": "ils/elles"}
SUBJECTS = {"je": "fs", "j": "fs", "tu": "ss", "il": "ts", "elle": "ts", "on": "ts", "nous": "fp", "vous": "sp", "ils": "tp", "elles": "tp"}
# Words that may come between a subject pronoun and its verb: ne and the object pronouns.
CLITICS = {"ne", "n", "me", "m", "te", "t", "se", "s", "le", "la", "l", "les", "lui", "leur", "y", "en", "nous", "vous"}
# Words after which a nous or vous that opens a run of clitics is the subject, not an object:
# "Il faut que nous {partions}", "Quand vous {étiez} petits", but "Ce billet vous {permet}".
OPENERS = {"que", "qu", "quand", "lorsque", "lorsqu", "si", "et", "mais", "ou", "où", "comme", "puisque", "puisqu"}
# Words that elide before a vowel or a mute h, as they are written whole.
ELIDING = {"je", "me", "te", "se", "le", "la", "ne", "que", "de"}
# Words that show a gender, for comparing with a sentence's gender key. Determiners and pronouns
# count only in the clause that holds the blank, since "Le soir, nous {sommes allées}" is feminine;
# names and nouns count anywhere before it, which finds a vocative ("Mesdames, vous {êtes venues}")
# and a subject the pronoun takes up ("Marie et moi, nous {sommes allées}"). Add to these lists
# when a new sentence's subject is a word they lack.
GENDERED_CLAUSE_WORDS = {
    "f": {"elle", "elles", "ma", "ta", "sa", "une", "la", "cette"},
    "m": {"il", "ils", "le", "un", "ce", "cet"},
}
GENDERED_WORDS = {
    "f": {"marie", "léa", "lucie", "sophie", "madame", "mesdames", "mère", "grand-mère", "tante", "sœur", "fille", "filles", "femme", "femmes", "cousine", "cousines", "amie", "amies", "voisine", "voisines", "étoile"},
    "m": {"paul", "marc", "monsieur", "messieurs", "père", "grand-père", "oncle", "frère", "fils", "garçon", "garçons", "homme", "hommes", "cousin", "cousins", "ami", "amis", "voisin", "voisins", "pompiers"},
}


def merge(sentences, drafts):
    ids = content.IDs(sentences, lambda s: s["tense"])
    added = 0
    for draft in content.drafts(drafts):
        sentence = {
            "id": ids.next(draft["verb"], draft["tense"]),
            "verb": draft["verb"],
            "tense": draft["tense"],
            "fr": content.typeset(draft["fr"]),
            "en": draft["en"].strip(),
            "reviewed": False,
        }
        if draft.get("person"):
            sentence["person"] = draft["person"]
        if draft.get("gender"):
            sentence["gender"] = draft["gender"]
        sentences.append(sentence)
        added += 1
    print(f"merged {added}; {len(sentences)} sentences")


def words(text):
    return [w for w in re.split(r"[\s’',«»]+", text.lower()) if w]


def last_clause(before):
    return re.split(r"[,:;«]", before)[-1]


def subject_person(before):
    clause = words(last_clause(before))
    index = len(clause) - 1
    while index >= 0 and clause[index] in CLITICS:
        index -= 1
    if index >= 0 and clause[index] in SUBJECTS:
        return SUBJECTS[clause[index]]
    run = clause[index + 1:]
    if run and run[0] in ("nous", "vous") and (index < 0 or clause[index] in OPENERS):
        return SUBJECTS[run[0]]
    return None


def visible_gender(before):
    for word in reversed(words(last_clause(before))):
        for gender in ("f", "m"):
            if word in GENDERED_CLAUSE_WORDS[gender] or word in GENDERED_WORDS[gender]:
                return gender, word
    for word in reversed(words(before)):
        for gender in ("f", "m"):
            if word in GENDERED_WORDS[gender]:
                return gender, word
    return None


def elides(word, has_aspirated_h):
    first = unicodedata.normalize("NFD", word[:1].lower())[:1]
    return first in "aeiouœæ" or (first == "h" and not has_aspirated_h)


def elision_problem(before, answer, has_aspirated_h):
    if before.endswith("’"):
        if not elides(answer, has_aspirated_h):
            return f"{before.split()[-1]}{{{answer}}} elides before a word that takes no elision"
    elif before.endswith(" ") or before == "":
        last = before.split()[-1].lower() if before.split() else ""
        if last in ELIDING and elides(answer, has_aspirated_h):
            return f"{last} {{{answer}}} should elide"
    return None


def check(sentences):
    conjugations = content.Conjugations()
    aspirated = content.aspirated_infinitives()
    problems = []
    for s in sentences:
        braces = re.findall(r"\{([^}]*)\}", s["fr"])
        if len(braces) != 1 or s["fr"].count("{") != 1 or s["fr"].count("}") != 1:
            problems.append((s["id"], "needs exactly one pair of braces"))
            continue
        answer = braces[0]
        before = s["fr"].split("{", 1)[0]
        person = s.get("person")
        found = subject_person(before)
        if found and person and found != person and s["tense"] != "impératif":
            problems.append((s["id"], f"subject before the braces is {PERSONS[found]}, person is {PERSONS[person]}"))
        if s["tense"] == "impératif" and person not in ("ss", "fp", "sp"):
            problems.append((s["id"], "an impératif is ss, fp, or sp"))
        if s.get("gender"):
            shown = visible_gender(before)
            if shown and shown[0] != s["gender"]:
                problems.append((s["id"], f"gender is {s['gender']}, but {shown[1]!r} before the braces is {shown[0]}"))
        elision = elision_problem(before, answer, s["verb"].split()[0] in aspirated)
        if elision:
            problems.append((s["id"], elision))
        if re.search(rf"(?<!\w){re.escape(answer.lower())}(?!\w)", s["en"].lower()):
            problems.append((s["id"], f"the English holds the blank {answer!r}"))
        if not conjugations.available or s["tense"] not in SIMPLE or not person:
            continue
        forms = conjugations.forms(s["verb"], s["tense"], person)
        if forms is None:
            problems.append((s["id"], "no such cell"))
        elif answer.lower() not in forms:
            problems.append((s["id"], f"braces {answer!r}, conjugator {'/'.join(forms)!r}"))
        if s["tense"] in TOLD_APART_FROM_THE_PRÉSENT:
            présent = conjugations.forms(s["verb"], "indicatifPrésent", person) or []
            if answer.lower() in présent:
                problems.append((s["id"], f"the {TOLD_APART_FROM_THE_PRÉSENT[s['tense']]} {answer!r} is also the indicatif présent of {PERSONS[person]}"))
    content.report(problems, "sentences", len(sentences), conjugations)


def review(sentences, include_all):
    shown = [s for s in sentences if include_all or not s["reviewed"]]
    title = "Phrases à trous" if include_all else "Phrases à trous to review"
    lines = [f"# {title} ({len(shown)})", ""]
    lines.append("Each conjugation in bold has passed the machine check, which confirms it against the")
    lines.append("Conjugator. What it cannot judge is the rest: whether the sentence is natural, whether its")
    lines.append("subject fits the person and the agreement, whether the context earns the tense, and whether")
    lines.append("the English says the same thing.")
    verb = None
    for s in shown:
        if s["verb"] != verb:
            verb = s["verb"]
            lines += ["", f"## {verb}", ""]
        cell = TENSE_NAMES.get(s["tense"], s["tense"])
        if "person" in s:
            cell += f", {PERSONS.get(s['person'], s['person'])}"
        if s.get("gender") == "f":
            cell += ", fém."
        french = re.sub(r"\{([^}]*)\}", r"**\1**", s["fr"])
        mark = "" if s["reviewed"] else " (draft)"
        lines.append(f"- `{s['id']}`{mark}, {cell}: {french}  ")
        lines.append(f"  {s['en']}")
    return "\n".join(lines) + "\n", f"{len(shown)} sentences"


def status(sentences):
    reviewed = sum(s["reviewed"] for s in sentences)
    verbs = {s["verb"] for s in sentences}
    print(f"{len(sentences)} sentences: {reviewed} reviewed, {len(sentences) - reviewed} drafts; {len(verbs)} verbs")


if __name__ == "__main__":
    content.run(__doc__, PATH, FIELDS, merge, check, review, status)
