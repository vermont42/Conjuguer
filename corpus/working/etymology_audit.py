#!/usr/bin/env python3
"""Fact-check a random sample of the shipped etymologies against CNRTL. See
plans/etymology_fact_check.md.

Consumes Conjuguer/Models/Etymologies.json, the tail run's status.json (which says how each entry
was checked when it was written), and one CNRTL page per sampled verb. Everything it writes goes to
the ignored corpus/working/etymology/audit/, because the pages are copyrighted evidence and never
ship.

    python3 corpus/working/etymology_audit.py sample   # draw the 200 verbs (fixed seed)
    python3 corpus/working/etymology_audit.py fetch    # one slow request per verb, at most 200
    python3 corpus/working/etymology_audit.py shards   # seven shards, planted claims included
    python3 corpus/working/etymology_audit.py findings # gather the findings for the confirmer
    python3 corpus/working/etymology_audit.py report   # write the review sheet in plans/
    python3 corpus/working/etymology_audit.py apply    # make the corrections in audit/corrections/
    python3 corpus/working/etymology_audit.py recheck  # shards of the corrected, uncommitted entries
    python3 corpus/working/etymology_audit.py score    # rates per group, planted claims caught
"""
import argparse
import collections
import json
import math
import pickle
import random
import subprocess
import sys
import urllib.error
import urllib.request

import etymology_wave
import fetch_cnrtl
import verb_pass_lib as lib

ETYM = lib.WORKING / "etymology"
REPORT = lib.REPO / "plans" / "etymology_fact_check_findings.md"
AUDIT = ETYM / "audit"
SHIPPED = lib.REPO / "Conjuguer" / "Models" / "Etymologies.json"
SEED = 20261221
QUOTAS = {"first": 100, "short": 80, "skeptic": 20}
MAX_REQUESTS = 200
SHARDS = 7


def load(path):
    return json.loads(path.read_text(encoding="utf-8"))


def write(path, data):
    path.parent.mkdir(parents=True, exist_ok=True)
    path.write_text(json.dumps(data, ensure_ascii=False, indent=1), encoding="utf-8")


def groups():
    """first: the 1,001 written before the tail run, never read by a skeptic. short: the tail's
    one-paragraph entries, which only code checked. skeptic: the entries a skeptic read."""
    status, entries = load(ETYM / "status.json"), load(SHIPPED)["en"]
    found = {name: [] for name in QUOTAS}
    for verb in sorted(entries):
        if verb not in status:
            found["first"].append(verb)
        elif status[verb]["note"].startswith("short"):
            found["short"].append(verb)
        else:
            found["skeptic"].append(verb)
    return found


def cmd_sample(_):
    rng = random.Random(SEED)
    population = groups()
    sample = {name: rng.sample(verbs, QUOTAS[name]) for name, verbs in population.items()}
    write(AUDIT / "sample.json", {"seed": SEED, "population": {k: len(v) for k, v in population.items()},
                                  "sample": sample})
    for name, verbs in sample.items():
        print(f"{name}: {len(verbs)} of {len(population[name])}, e.g. {', '.join(verbs[:8])}")


def headword(verb):
    """CNRTL has no entry under the app's parenthesized homographs, such as "sortir (obtain)"."""
    return lib.nfc(verb.split(" (")[0])


def is_homograph(payload):
    header = (payload or {}).get("header") or {}
    return header.get("pos") != "verbe" and any(o.get("pos") == "verbe" for o in header.get("others") or [])


def cmd_fetch(_):
    sample = load(AUDIT / "sample.json")["sample"]
    verbs = [v for name in QUOTAS for v in sample[name]]
    made = 0
    urlopen = urllib.request.urlopen

    def counted(*args, **kwargs):
        nonlocal made
        if made >= MAX_REQUESTS:
            raise SystemExit(f"stopped at {MAX_REQUESTS} requests")
        made += 1
        return urlopen(*args, **kwargs)

    urllib.request.urlopen = counted
    quote = fetch_cnrtl.urllib.parse.quote
    missing, second = [], []
    try:
        for verb in verbs:
            word = headword(verb)
            payload, _ = fetch_cnrtl.fetch_path(word, quote(word))
            if payload is None:
                missing.append(verb)
            elif is_homograph(payload):
                second.append(word)
        # The page for baiser or pouvoir opens on the noun, and the verb is a second request. These
        # come last, so that the cap falls on them and never on a verb's only page.
        for word in second:
            fetch_cnrtl.fetch_path(f"{word}.verbe", quote(word) + "/verbe")
    except urllib.error.HTTPError as error:
        print(f"CNRTL refused with {error.code}; stopping", file=sys.stderr)
    print(f"requests {made}; no page for {len(missing)}: {', '.join(missing)}; homographs: {', '.join(second)}")


def page(verb):
    word = headword(verb)
    for name in (f"{word}.verbe", word):
        path = fetch_cnrtl.cached(name)
        if path.exists():
            return load(path)
    return None


# Copies of entries outside the sample, each with one false claim, so that a clean report means the
# auditors would have caught an error. Every one is contradicted by the verb's own CNRTL page.
# (verb, what was falsified, English pair, French pair); a None leaves that language true.
PLANTS = [
    ("contusionner", "date", ("in 1819 in", "in 1789 in"), ("en 1819 dans", "en 1789 dans")),
    ("crouter", "date", ("in the eleventh century", "in the fourteenth century"), ("au XIᵉ siècle", "au XIVᵉ siècle")),
    ("brouillasser", "date", ("from 1834", "from 1734"), ("dès 1834", "dès 1734")),
    ("bondir", "English and French disagree", ("In the thirteenth century", "In the sixteenth century"), None),
    ("baster", "source language", ("Borrowed from Italian ~bastare~", "Borrowed from Spanish ~bastar~"),
     ("Emprunté à l'italien ~bastare~", "Emprunté à l'espagnol ~bastar~")),
    ("centupler", "source language", ("borrowed from Christian Latin", "borrowed from Italian"),
     ("emprunté au latin chrétien", "emprunté à l'italien")),
    ("allouer", "source word", ("From Latin ~allocāre~, made", "From Latin ~allēgāre~, made"),
     ("Du latin ~allocāre~, formé", "Du latin ~allēgāre~, formé")),
    ("baiser", "root", ("from Latin ~bāsiāre~ (“to kiss”), a verb made on the noun ~bāsium~ (“a kiss”)",
                        "from Latin ~bassiāre~ (“to lower”), a verb made on the adjective ~bassus~ (“low”)"),
     ("du latin ~bāsiāre~ (« donner un baiser »), verbe formé sur le nom ~bāsium~ (« baiser »)",
      "du latin ~bassiāre~ (« abaisser »), verbe formé sur l'adjectif ~bassus~ (« bas »)")),
    ("bucher", "attribution", ("in Flaubert's correspondence", "in Balzac's correspondence"),
     ("la correspondance de Flaubert", "la correspondance de Balzac")),
    ("crailler", "hedge removed", ("It adds, as a possibility, that the word may have passed through",
                                   "It adds that the word passed through"),
     ("Il ajoute, comme possibilité, que le mot ait pu passer par", "Il ajoute que le mot passa par")),
]


def plant(text, pair):
    if pair is None:
        return text
    if text.count(pair[0]) != 1:
        raise SystemExit(f"planted text not found once: {pair[0]}")
    return text.replace(*pair)


def plain(block):
    return fetch_cnrtl.text_of(block.get("content") or []) if block else ""


def closing_etymology(text):
    """Littré and the Académie each end an article with a section headed Étymologie."""
    at = text.rfind("Étymologie ¶")
    return text[at:][:1200] if at >= 0 else ""


def ends(text, head=2500, tail=4000):
    """The TLFi gives the attestations first and the origin last, so a long section keeps both."""
    return text if len(text) <= head + tail else f"{text[:head]} […] {text[-tail:]}"


def evidence(verb):
    """The dictionaries' etymologies. CNRTL gives the TLFi's its own block, and the DMF opens with
    the FEW's etymon."""
    payload = page(verb) or {}
    blocks = {b.get("id"): b for b in payload.get("content", [])}
    found = {"tlfi_etymology": ends(plain(blocks.get("etymology"))),
             "academie9_etymology": closing_etymology(plain(blocks.get("academie9"))),
             "littre_etymology": closing_etymology(plain(blocks.get("littre"))),
             "dmf": plain(blocks.get("dmf"))[:600]}
    return {k: v for k, v in found.items() if v}


def wiktionary_index():
    with open(ETYM / "wiktionary_etym_index.pkl", "rb") as handle:
        return pickle.load(handle)


def record(verb, en, fr, wiktionary):
    """One entry as the agents see it: the texts, and what each source says of the word."""
    word = headword(verb)
    return {"verb": verb, "en": en, "fr": fr, "dictionaries": evidence(verb),
            "wiktionary": {lang: [text for pos, text in wiktionary[lang].get(word, []) if pos == "verb"]
                           for lang in ("fr", "en")}}


def cmd_shards(_):
    sample = load(AUDIT / "sample.json")["sample"]
    shipped = load(SHIPPED)
    wiktionary = wiktionary_index()
    planted = {verb for verb, *_ in PLANTS}
    if planted & {v for verbs in sample.values() for v in verbs}:
        raise SystemExit("a planted verb is in the sample")

    rng = random.Random(SEED + 1)
    decks = [[record(v, shipped["en"][v], shipped["fr"][v], wiktionary) for v in sample[name]] for name in QUOTAS]
    decks.append([record(v, plant(shipped["en"][v], en), plant(shipped["fr"][v], fr), wiktionary)
                  for v, _, en, fr in PLANTS])
    shards = [[] for _ in range(SHARDS)]
    # Dealing the groups one after another spreads each of them evenly over the shards.
    for index, item in enumerate(item for deck in decks for item in deck):
        shards[index % SHARDS].append(item)
    for number, items in enumerate(shards, 1):
        rng.shuffle(items)
        write(AUDIT / "shards" / f"a{number}.json", {"shard": number, "entries": items})
        covered = sum("tlfi_etymology" in i["dictionaries"] for i in items)
        size = (AUDIT / "shards" / f"a{number}.json").stat().st_size
        print(f"a{number}: {len(items)} entries, {covered} with a TLFi etymology, {size // 1000} KB")


def cmd_apply(_):
    """Applies audit/corrections/*.json, each a list of {verb, lang, first, last, new}. The passage
    from the words `first` through the words `last` becomes `new`. `first` must occur exactly once,
    and one bad correction stops the whole batch, so a half-applied batch cannot be saved."""
    shipped, problems, touched = load(SHIPPED), [], set()
    for path in sorted((AUDIT / "corrections").glob("*.json")):
        for fix in load(path):
            verb, lang, first, last = fix["verb"], fix["lang"], fix["first"], fix["last"]
            text = shipped[lang][verb]
            if text.count(first) != 1:
                problems.append(f"{verb} {lang}: found {text.count(first)} times: {first}")
                continue
            start = text.index(first)
            # When `first` already contains `last`, the passage is `first` alone.
            end = text.find(last, start + len(first) - len(last) if first.endswith(last) else start)
            if end < 0:
                problems.append(f"{verb} {lang}: no end: {last}")
                continue
            shipped[lang][verb] = text[:start] + fix["new"] + text[end + len(last):]
            touched.add((verb, lang))
    for verb, lang in sorted(touched):
        text = shipped[lang][verb]
        problems += [f"{verb} {lang}: {p}" for p in etymology_wave.markup_problems(text)]
        if any(bad in text for bad in ("  ", " .", " ,", "..")):
            problems.append(f"{verb} {lang}: spacing")
    if problems:
        raise SystemExit("nothing written:\n" + "\n".join(problems))
    SHIPPED.write_text(json.dumps(shipped, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(touched)} texts of {len({v for v, _ in touched})} entries corrected")


def changed_verbs():
    """The verbs whose shipped entry differs from the last commit's, in either language."""
    path = SHIPPED.relative_to(lib.REPO).as_posix()
    committed = json.loads(subprocess.run(["git", "show", f"HEAD:{path}"], cwd=lib.REPO, check=True,
                                          capture_output=True, text=True).stdout)
    shipped = load(SHIPPED)
    return sorted({v for lang in ("en", "fr") for v, text in shipped[lang].items() if committed[lang].get(v) != text})


def cmd_recheck(_):
    """Shards of the corrected entries, for auditors who are not told that they were corrected."""
    shipped, wiktionary = load(SHIPPED), wiktionary_index()
    verbs = changed_verbs()
    parts = max(1, math.ceil(len(verbs) / 30))
    for part in range(parts):
        items = [record(v, shipped["en"][v], shipped["fr"][v], wiktionary) for v in verbs[part::parts]]
        write(AUDIT / "recheck" / f"r{part + 1}.json", {"shard": part + 1, "entries": items})
        print(f"r{part + 1}: {len(items)} entries")


def cmd_findings(_):
    """Gathers every finding, the planted ones too, for the confirmer to try to refute."""
    items = []
    for path in sorted((AUDIT / "results").glob("a*.json")):
        records = {e["verb"]: e for e in load(AUDIT / "shards" / path.name)["entries"]}
        for result in load(path)["results"]:
            for number, finding in enumerate(result["findings"], 1):
                items.append({"id": f"{result['verb']}#{number}", **records[result["verb"]], "finding": finding})
    # Three readers, each given whole entries, since one file of them all is too long to read well.
    verbs = list(dict.fromkeys(i["verb"] for i in items))
    for part in range(3):
        mine = set(verbs[part::3])
        chosen = [i for i in items if i["verb"] in mine]
        write(AUDIT / "findings" / f"c{part + 1}.json", {"items": chosen})
        print(f"c{part + 1}: {len(chosen)} findings on {len(mine)} entries")


def final_kind(verb, number, finding, verdicts):
    """What a finding counts as once the confirmer has read it, or None if it was refuted."""
    verdict = verdicts.get(f"{verb}#{number}", {}).get("verdict") if verdicts else "confirmed"
    return {"confirmed": finding["kind"], "downgraded": "overstated"}.get(verdict)


def wilson(hits, n):
    """The 95% interval for a rate, which behaves at the small counts expected here."""
    if n == 0:
        return 0.0, 0.0
    z, p = 1.96, hits / n
    middle, spread = p + z * z / (2 * n), z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))
    return (middle - spread) / (1 + z * z / n), (middle + spread) / (1 + z * z / n)


def cmd_score(_):
    """Reads every results file, and the confirmer's verdicts when they exist."""
    sample = load(AUDIT / "sample.json")["sample"]
    results = {}
    for path in sorted((AUDIT / "results").glob("a*.json")):
        items = load(path)["results"]
        expected = {e["verb"] for e in load(AUDIT / "shards" / path.name)["entries"]}
        if {i["verb"] for i in items} != expected:
            print(f"{path.name}: verbs differ from the shard: {expected ^ {i['verb'] for i in items}}")
        results.update({i["verb"]: i for i in items})
    verdicts = {}
    for path in sorted((AUDIT / "verdicts").glob("*.json")):
        verdicts.update({v["id"]: v for v in load(path)["results"]})
    caught = [(v, what, [f["claim"] for f in results[v]["findings"]]) for v, what, *_ in PLANTS if v in results]
    print(f"planted claims: {sum(bool(c) for *_, c in caught)} of {len(caught)} entries flagged")
    for verb, what, claims in caught:
        print(f"  {verb} ({what}): {claims or 'MISSED'}")
    for name, verbs in sample.items():
        read = [v for v in verbs if v in results and results[v]["covered"]]
        kinds = collections.Counter()
        for verb in read:
            kept = {final_kind(verb, i, f, verdicts) for i, f in enumerate(results[verb]["findings"], 1)}
            kinds.update(kept - {None})
        low, high = wilson(kinds["wrong"], len(read))
        print(f"{name}: {len(read)} checkable of {sum(v in results for v in verbs)} read; wrong {kinds['wrong']} "
              f"({kinds['wrong'] / max(len(read), 1):.0%}, 95% {low:.0%} to {high:.0%}); overstated {kinds['overstated']}"
              + ("" if verdicts else "  [unconfirmed]"))


SOURCE_NAMES = {"tlfi_etymology": "TLFi", "academie9_etymology": "Académie", "littre_etymology": "Littré",
                "dmf": "DMF", "wiktionary": "Wiktionary", "en": "our English text", "fr": "our French text"}
GROUP_TITLES = {"first": "The first 1,001 entries", "short": "Short entries", "skeptic": "Entries a skeptic had read"}


def cmd_report(_):
    """Writes the review sheet Josh reads before anything is fixed. It carries only the short
    quotation each finding rests on, because the dictionary pages themselves stay out of the repo."""
    results, verdicts = {}, {}
    for path in sorted((AUDIT / "results").glob("a*.json")):
        results.update({i["verb"]: i for i in load(path)["results"]})
    for path in sorted((AUDIT / "verdicts").glob("*.json")):
        verdicts.update({v["id"]: v for v in load(path)["results"]})
    lines = ["# Etymology fact-check: what was found", "",
             "Generated by `corpus/working/etymology_audit.py report` for",
             "[`etymology_fact_check.md`](etymology_fact_check.md). Every finding in the first sections survived a second",
             "reader who tried to refute it.", ""]
    refuted, doubts = [], []
    for name, verbs in load(AUDIT / "sample.json")["sample"].items():
        for kind, title in (("wrong", "wrong"), ("overstated", "overstated")):
            rows = []
            for verb in sorted(verbs, key=str.casefold):
                for number, finding in enumerate(results[verb]["findings"], 1):
                    verdict = verdicts[f"{verb}#{number}"]
                    if final_kind(verb, number, finding, verdicts) == kind:
                        rows += [f"### {verb}", "", f"- **We say:** {finding['claim'].strip()}",
                                 f"- **{SOURCE_NAMES.get(finding['source'], finding['source'])}:** {finding['quote'].strip()[:300]}",
                                 f"- **Why:** {verdict['reason']}", f"- **Proposed:** {verdict['correction']}", ""]
            if rows:
                lines += [f"## {GROUP_TITLES[name]}: {title}", ""] + rows
        for verb in sorted(verbs, key=str.casefold):
            doubts += [f"- **{verb}:** {d['claim'].strip()} *{d['why'].strip()}*" for d in results[verb]["doubts"]]
            refuted += [f"- **{verb}:** {f['claim'].strip()} *{verdicts[f'{verb}#{n}']['reason']}*"
                        for n, f in enumerate(results[verb]["findings"], 1)
                        if verdicts[f"{verb}#{n}"]["verdict"] == "refuted"]
    lines += ["## Doubts the dictionaries could not settle", "",
              "Raised from the auditors' own knowledge, unverified, and not counted in any rate.", ""] + doubts
    lines += ["", "## Reported, then refuted", ""] + refuted + [""]
    REPORT.write_text("\n".join(lines), encoding="utf-8")
    print(f"{REPORT.name}: {len(doubts)} doubts, {len(refuted)} refuted")


COMMANDS = {"sample": cmd_sample, "fetch": cmd_fetch, "shards": cmd_shards, "findings": cmd_findings,
            "apply": cmd_apply, "recheck": cmd_recheck, "score": cmd_score, "report": cmd_report}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=COMMANDS)
    COMMANDS[parser.parse_args().command](None)
