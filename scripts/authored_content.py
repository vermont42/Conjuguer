"""What scripts/gap_sentences.py and scripts/choice_questions.py share.

Both files are JSON arrays of authored French, each element with an id of the form verb.tense.n
and a reviewed flag, and both scripts offer the same five subcommands (merge, check, review,
approve, status). This module holds the file round trip, the typesetting a merge applies, the id
a merged draft takes, approval, the conjugation dump that check reads, and the command line.
Each script keeps what is its own: its fields, what a draft becomes, what check asks, and how the
review sheet reads.

Why the files are rewritten whole: they are written by json.dumps(indent=2, ensure_ascii=False) and
nothing else, so a load-and-dump round trip reproduces them byte for byte apart from what changed.
That is NOT true of Localizable.xcstrings, which Xcode formats with " : " separators; never point
this pattern at that file (see .claude/rules/localization_catalog.md).
"""

import argparse
import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent
CONJUGATIONS = ROOT / "corpus" / "working" / "conjugations.json"
VERBS = ROOT / "Conjuguer" / "Models" / "verbs.xml"

NARROW = "\u202f"
PERSON_NAMES = {"fs": "firstSingular", "ss": "secondSingular", "ts": "thirdSingular", "fp": "firstPlural", "sp": "secondPlural", "tp": "thirdPlural"}


def load(path):
    return json.loads(path.read_text()) if path.exists() else []


def save(path, items, fields):
    ordered = [{key: item[key] for key in fields if key in item} for item in items]
    path.write_text(json.dumps(ordered, ensure_ascii=False, indent=2) + "\n")


def typeset(french):
    french = french.replace("'", "’").strip()
    french = re.sub("[ \u00a0\u202f]*([!?:;])", NARROW + r"\1", french)
    french = re.sub("«[ \u00a0\u202f]*", "«" + NARROW, french)
    french = re.sub("[ \u00a0\u202f]*»", NARROW + "»", french)
    return french


class IDs:
    """Hands out verb.tense.n ids, n one past the highest the file already holds for that pair."""

    def __init__(self, items, tense_of):
        self.counts = {}
        for item in items:
            key = (item["verb"], tense_of(item))
            self.counts[key] = max(self.counts.get(key, 0), int(item["id"].rsplit(".", 1)[1]))

    def next(self, verb, tense):
        self.counts[(verb, tense)] = self.counts.get((verb, tense), 0) + 1
        return f"{verb.replace(' ', '_')}.{tense}.{self.counts[(verb, tense)]}"


def drafts(paths):
    for path in paths:
        yield from json.loads(pathlib.Path(path).read_text())


def approve(items, ids, approve_all, excepted):
    known = {item["id"] for item in items}
    unknown = [i for i in ids + excepted if i not in known]
    if unknown:
        sys.exit(f"unknown ids: {', '.join(unknown)}")
    chosen = known - set(excepted) if approve_all else set(ids)
    changed = 0
    for item in items:
        if item["id"] in chosen and not item["reviewed"]:
            item["reviewed"] = True
            changed += 1
    print(f"approved {changed}; {sum(not item['reviewed'] for item in items)} drafts remain")


class Conjugations:
    """The forms scripts/write_forms_json.sh dumps from the app's own Conjugator, if it has run."""

    def __init__(self):
        self.dump = json.loads(CONJUGATIONS.read_text()) if CONJUGATIONS.exists() else None

    @property
    def available(self):
        return self.dump is not None

    def forms(self, verb, tense, person):
        """The cell's forms, lowercased, or None when the verb has no such cell."""
        dump_key = re.sub(r" (\w+)$", r" (\1)", verb)
        forms = self.dump.get(dump_key, {}).get(f"{tense}.{PERSON_NAMES[person]}")
        return forms.lower().split("/") if forms is not None else None


def aspirated_infinitives():
    """The infinitives verbs.xml marks with an aspirated h (ah="t"), before which nothing elides."""
    return set(re.findall(r'<verb in="([^"]+)"[^>]* ah="t"', VERBS.read_text()))


def report(problems, noun, count, conjugations):
    for identifier, problem in problems:
        print(f"{identifier}: {problem}")
    print(f"{len(problems)} problems in {count} {noun}")
    if not conjugations.available:
        print(f"skipped the form checks: {CONJUGATIONS.relative_to(ROOT)} is absent (scripts/write_forms_json.sh writes it)")


def run(doc, path, fields, merge, check, review, status):
    parser = argparse.ArgumentParser(description=doc, formatter_class=argparse.RawDescriptionHelpFormatter)
    sub = parser.add_subparsers(dest="command", required=True)
    m = sub.add_parser("merge")
    m.add_argument("drafts", nargs="+")
    sub.add_parser("check")
    r = sub.add_parser("review")
    r.add_argument("--all", action="store_true")
    r.add_argument("--out")
    a = sub.add_parser("approve")
    a.add_argument("ids", nargs="*")
    a.add_argument("--all", action="store_true")
    a.add_argument("--except", dest="excepted", nargs="*", default=[])
    sub.add_parser("status")
    args = parser.parse_args()
    items = load(path)
    if args.command == "merge":
        merge(items, args.drafts)
        save(path, items, fields)
    elif args.command == "check":
        check(items)
    elif args.command == "review":
        text, shown = review(items, args.all)
        if args.out:
            pathlib.Path(args.out).write_text(text)
            print(f"wrote {shown} to {args.out}")
        else:
            sys.stdout.write(text)
    elif args.command == "approve":
        if not args.all and not args.ids:
            sys.exit("name ids to approve, or pass --all")
        approve(items, args.ids, args.all, args.excepted)
        save(path, items, fields)
    else:
        status(items)
