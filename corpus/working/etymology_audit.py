#!/usr/bin/env python3
"""Fact-check the shipped etymologies against CNRTL. See plans/etymology_fact_check.md.

Consumes Conjuguer/Models/Etymologies.json, the tail run's status.json (which says how each entry
was checked when it was written), and one CNRTL page per verb. Everything it writes goes to the
ignored corpus/working/etymology/audit/, because the pages are copyrighted evidence and never ship.

There are two runs. The default is the random sample of 200 (2026-12-21), which writes to audit/.
`--run first` is the 901 of the first 1,001 verbs that the sample did not draw
(plans/etymology_fact_check_first_1001.md), and writes to audit/first/. Every command takes it.

`--run rel1` and `--run rel2` check something else, the other French words that an entry names as
relatives or doublets (plans/etymology_relatives.md). A verb's own dictionary page says nothing about
them, so their evidence is the etymology of each such word in the local Wiktionary index, and there is
nothing to fetch. rel1 is the first 1,001 verbs and rel2 the 1,113 later entries of two paragraphs.

    python3 corpus/working/etymology_audit.py sample   # choose the verbs (fixed seed)
    python3 corpus/working/etymology_audit.py fetch    # one slow request per verb, up to the run's cap
    python3 corpus/working/etymology_audit.py shards   # the auditors' files, planted claims included
    python3 corpus/working/etymology_audit.py check    # every quotation is really in its source
    python3 corpus/working/etymology_audit.py findings # gather the findings for the confirmers
    python3 corpus/working/etymology_audit.py report   # write the review sheet in plans/
    python3 corpus/working/etymology_audit.py doubts   # relatives runs: old doubts they found alone
    python3 corpus/working/etymology_audit.py fixes    # the correctors' files, one per batch
    python3 corpus/working/etymology_audit.py apply    # make the corrections in audit/corrections/
    python3 corpus/working/etymology_audit.py recheck  # shards of the corrected, uncommitted entries
    python3 corpus/working/etymology_audit.py rescore  # what the recheck found, after findings --recheck
    python3 corpus/working/etymology_audit.py score    # rates per group, planted claims caught
"""
import argparse
import collections
import dataclasses
import json
import math
import pathlib
import pickle
import random
import re
import subprocess
import sys
import urllib.error
import urllib.request

import etymology_wave
import fetch_cnrtl
import verb_pass_lib as lib

ETYM = lib.WORKING / "etymology"
SHIPPED = lib.REPO / "Conjuguer" / "Models" / "Etymologies.json"
SEED = 20261221
QUOTAS = {"first": 100, "short": 80, "skeptic": 20}


@dataclasses.dataclass(frozen=True)
class Run:
    """What differs between the runs. `requests` is what Josh agreed to for that run, so raise it
    only with his word."""
    folder: pathlib.Path
    report: pathlib.Path
    plan: str
    requests: int
    shards: int
    findings_per_file: int
    relatives: bool = False


RUNS = {
    "sample": Run(ETYM / "audit", lib.REPO / "plans" / "etymology_fact_check_findings.md",
                  "etymology_fact_check.md", requests=200, shards=7, findings_per_file=20),
    "first": Run(ETYM / "audit" / "first", lib.REPO / "plans" / "etymology_fact_check_first_1001_findings.md",
                 "etymology_fact_check_first_1001.md", requests=900, shards=30, findings_per_file=25),
    "rel1": Run(ETYM / "audit" / "rel1", lib.REPO / "plans" / "etymology_relatives_first_1001_findings.md",
                "etymology_relatives.md", requests=0, shards=34, findings_per_file=30, relatives=True),
    "rel2": Run(ETYM / "audit" / "rel2", lib.REPO / "plans" / "etymology_relatives_later_findings.md",
                "etymology_relatives.md", requests=0, shards=37, findings_per_file=30, relatives=True),
}
RUN = RUNS["sample"]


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
    if RUN.relatives:
        first, entries = groups()["first"], load(SHIPPED)["en"]
        later = [v for v in sorted(entries) if "\n\n" in entries[v] and v not in set(first)]
        name, verbs = ("first", first) if RUN is RUNS["rel1"] else ("later", later)
        write(RUN.folder / "sample.json", {"population": {name: len(verbs)}, "sample": {name: verbs}})
        print(f"{name}: {len(verbs)}")
        return
    if RUN is RUNS["first"]:
        drawn = set(load(RUNS["sample"].folder / "sample.json")["sample"]["first"])
        verbs = [v for v in groups()["first"] if v not in drawn]
        write(RUN.folder / "sample.json", {"population": {"first": len(verbs)}, "sample": {"first": verbs}})
        print(f"first: {len(verbs)}")
        return
    rng = random.Random(SEED)
    population = groups()
    sample = {name: rng.sample(verbs, QUOTAS[name]) for name, verbs in population.items()}
    write(RUN.folder / "sample.json", {"seed": SEED, "population": {k: len(v) for k, v in population.items()},
                                  "sample": sample})
    for name, verbs in sample.items():
        print(f"{name}: {len(verbs)} of {len(population[name])}, e.g. {', '.join(verbs[:8])}")


def headword(verb):
    """CNRTL has no entry under the app's parenthesized homographs, such as "sortir (obtain)"."""
    return lib.nfc(verb.split(" (")[0])


def cmd_fetch(_):
    """One page per verb. `/api/word/<word>` opens on the noun for baiser or pouvoir, so ask for
    `<word>/verbe` first, which answers for a verb with no homograph too. A verb the first request
    misses gets a plain one at the end, so that the cap falls on those and never on a verb's only
    page. ledger.json keeps the count and the 404s, so a restarted run neither exceeds the cap nor
    asks again."""
    path = RUN.folder / "ledger.json"
    ledger = load(path) if path.exists() else {"requests": 0, "missing": []}
    urlopen = urllib.request.urlopen

    def counted(*args, **kwargs):
        if ledger["requests"] >= RUN.requests:
            raise SystemExit(f"stopped at {RUN.requests} requests")
        ledger["requests"] += 1
        write(path, ledger)
        return urlopen(*args, **kwargs)

    urllib.request.urlopen = counted
    quote = fetch_cnrtl.urllib.parse.quote
    words = [headword(v) for verbs in load(RUN.folder / "sample.json")["sample"].values() for v in verbs]

    def ask(name, route):
        if name not in ledger["missing"] and fetch_cnrtl.fetch_path(name, route)[0] is None:
            ledger["missing"].append(name)
            write(path, ledger)

    try:
        for index, word in enumerate(words):
            if not page(word):
                ask(f"{word}.verbe", quote(word) + "/verbe")
            if index % 50 == 0:
                print(f"{index} of {len(words)}, {ledger['requests']} requests", flush=True)
        for word in words:
            if not page(word):
                ask(word, quote(word))
    except urllib.error.HTTPError as error:
        print(f"CNRTL refused with {error.code}; stopping", file=sys.stderr)
    print(f"requests {ledger['requests']}; no page for: {', '.join(w for w in words if not page(w))}")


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

# Twenty more for the 901, in copies of long entries from the sample, since those look like the
# entries beside them. They follow the kinds of error the sample turned up: sense order, a borrowing
# where the TLFi has a derivation, a date a century off, a rejected account told as fact. The one for
# justifier turned out weak: the TLFi's 1521 is another typographic sense, so its page does not
# contradict the planted date, and a confirmer rightly refuted the finding.
LONG_PLANTS = [
    ("louer", "source language", ("descends instead from Latin ~laudāre~ (“to praise”)", "descends instead from Frankish *~lobōn~ (“to praise”)"),
     ("descend quant à lui du latin ~laudāre~ (« louer »)", "descend quant à lui du francique *~lobōn~ (« louer »)")),
    ("rouler", "date", ("(around 1180)", "(around 1280)"), ("(vers 1180)", "(vers 1280)")),
    ("financer", "borrowed, not derived",
     ("Denominal verb from the noun ~finance~, which arose", "Borrowed in the sixteenth century from Italian ~finanziare~, built on the noun ~finance~, which arose"),
     ("Verbe dénominal tiré du nom ~finance~, apparu", "Emprunté au seizième siècle à l'italien ~finanziare~, formé sur le nom ~finance~, apparu")),
    ("rendre", "source of the change",
     ("contamination from ~prendere~ (“to take, to seize”), so that the verb for “giving back” reshaped itself on the verb for “taking.”",
      "contamination from ~vendere~ (“to sell”), so that the verb for “giving back” reshaped itself on the verb for “selling.”"),
     ("contamination de ~prendere~ (« prendre, saisir »), si bien que le verbe du « rendre » se refit sur le verbe du « prendre »",
      "contamination de ~vendere~ (« vendre »), si bien que le verbe du « rendre » se refit sur le verbe du « vendre »")),
    ("respecter", "English and French disagree", ("follows by 1566", "follows by 1656"), None),
    ("couler", "Latin noun", ("derived from the noun ~cōlum~ (“a strainer, sieve”)", "derived from the noun ~collum~ (“a neck, a narrow passage”)"),
     ("dérivé du nom ~cōlum~ (« passoire, tamis »)", "dérivé du nom ~collum~ (« cou, passage étroit »)")),
    ("justifier", "date of a sense", ("A delightful late detour is the typographer's sense", "A delightful detour of the eighteenth century is the typographer's sense"),
     ("Un charmant détour tardif est le sens typographique", "Un charmant détour du XVIIIe siècle est le sens typographique")),
    ("résider", "sense order",
     ("French keeps that core in ~résider~, “to dwell, to have one's home,” and extends it figuratively: a difficulty, a power, or a quality can ~résider~ in something, that is, abide or be located there.",
      "French first took the figurative sense: a difficulty, a power, or a quality can ~résider~ in something, that is, abide or be located there. Only later did the verb mean “to dwell, to have one's home.”"),
     ("Le français en garde le cœur dans ~résider~, « habiter, avoir son domicile », et l'étend au figuré : une difficulté, un pouvoir, une qualité peuvent ~résider~ en quelque chose, c'est-à-dire s'y tenir ou s'y trouver.",
      "Le français prit d'abord le sens figuré : une difficulté, un pouvoir, une qualité peuvent ~résider~ en quelque chose, c'est-à-dire s'y tenir ou s'y trouver. Le verbe ne signifia que plus tard « habiter, avoir son domicile ».")),
    ("prolonger", "date", ("Attested from 1213", "Attested from 1313"), ("Attesté dès 1213", "Attesté dès 1313")),
    ("sanctionner", "sense order",
     ("French ~sanctionner~ inherits both: to ~sanctionner~ a law is to give it official approval and force, yet to ~sanctionner~ an offender is to punish —",
      "French ~sanctionner~ first meant to punish an offender, and only in the twentieth century did it come to mean giving a law official approval and force —"),
     ("~Sanctionner~ hérite des deux : ~sanctionner~ une loi, c'est lui donner force et approbation officielles, mais ~sanctionner~ un coupable, c'est le punir —",
      "~Sanctionner~ signifia d'abord punir un coupable, et ce n'est qu'au vingtième siècle qu'il en vint à signifier donner à une loi force et approbation officielles —")),
    ("copier", "French and English disagree", None, ("Du latin médiéval ~copiare~", "De l'italien ~copiare~")),
    ("abandonner", "date", ("Attested around 1100", "Attested around 1200"), ("Attesté vers 1100", "Attesté vers 1200")),
    ("guérir", "source language", ("It comes from Frankish *~warjan~", "It comes from Gothic ~warjan~"),
     ("Il vient du vieux-francique *~warjan~", "Il vient du gotique ~warjan~")),
    ("choquer", "dialect", ("in the Picard form ~chuquier~", "in the Norman form ~chuquier~"),
     ("sous la forme picarde ~chuquier~", "sous la forme normande ~chuquier~")),
    ("jeter", "root", ("the frequentative of ~jacere~ (“to throw”)", "the frequentative of ~jacēre~ (“to lie, to be stretched out”)"),
     ("fréquentatif de ~jacere~ (« jeter »)", "fréquentatif de ~jacēre~ (« être étendu »)")),
    ("achever", "rejected account told as fact",
     ("From Old French ~achever~ (“to bring to a head, complete”), a derivative formed with the prefix ~a-~ (from Latin ~ad-~, “to, toward”) on ~chief~ (“head, end”), the Old French outcome of Latin ~caput~ (“head”).",
      "From Vulgar Latin *~accapāre~ (“to bring to a head, complete”), formed in Latin from ~ad-~ (“to, toward”) and ~caput~ (“head”), whence also Old French ~chief~ (“head, end”)."),
     ("De l'ancien français ~achever~ (« mener à terme, achever »), dérivé formé avec le préfixe ~a-~ (du latin ~ad-~, « vers ») sur ~chief~ (« tête, bout »), l'aboutissement en ancien français du latin ~caput~ (« tête »).",
      "Du latin vulgaire *~accapāre~ (« mener à terme, achever »), formé en latin de ~ad-~ (« vers ») et de ~caput~ (« tête »), d'où vient aussi l'ancien français ~chief~ (« tête, bout »).")),
    ("lancer", "formed in French, not inherited",
     ("from Late Latin ~lanceāre~ (“to wield or hurl a lance”), derived from ~lancea~ (“lance, light spear”)",
      "a verb formed in French on the noun ~lance~, from Latin ~lancea~ (“lance, light spear”)"),
     ("du bas latin ~lanceāre~ (« manier ou jeter la lance »), dérivé de ~lancea~ (« lance, javelot léger »)",
      "verbe formé en français sur le nom ~lance~, du latin ~lancea~ (« lance, javelot léger »)")),
    ("privilégier", "date", ("From the noun French built the verb ~privilégier~", "From the noun French built, in the nineteenth century, the verb ~privilégier~"),
     ("Du nom le français bâtit le verbe ~privilégier~", "Du nom le français bâtit au XIXe siècle le verbe ~privilégier~")),
    ("commercialiser", "borrowed, not derived",
     ("Derived from the adjective ~commercial~ plus the suffix ~-iser~, which forms", "Borrowed from English ~to commercialize~, made on the adjective ~commercial~ with the suffix that French writes ~-iser~, which forms"),
     ("Dérivé de l'adjectif ~commercial~ augmenté du suffixe ~-iser~, qui forme", "Emprunté à l'anglais ~to commercialize~, tiré de l'adjectif ~commercial~ au moyen du suffixe que le français écrit ~-iser~ et qui forme")),
    ("chercher", "date of a change", ("In doing so ~chercher~ displaced the older ~querre~", "By the thirteenth century ~chercher~ had displaced the older ~querre~"),
     ("Ce faisant, ~chercher~ supplanta l'ancien ~querre~", "Dès le XIIIe siècle, ~chercher~ avait supplanté l'ancien ~querre~")),
]


# False relatives for the relatives runs, each a look-alike put into a true list, after the word before the
# colon: trahir, from tradere, among the family of trahere. Each run's are in copies of the other run's
# entries. All were checked against the index, whose text for the word contradicts the list's root.
RELATIVE_PLANTS = {
    "rel1": "manier:manuel:manoir décapiter:chef:capture colporter:porter:portrait subvenir:venir:venin "
            "obséder:siège:séduire abstenir:tenir:ténèbres déférer:transférer:ferveur cueillir:lire:léger "
            "mouvoir:mouvement:moudre transcrire:scribe:scrupule traîner:trait:trahir divertir:vers:vertu "
            "corrompre:rompre:rumeur transfuser:fondre:fonder enfreindre:fraction:franchise "
            "disjoindre:joindre:jongler luire:lumière:luxure disloquer:lieu:loquace colloquer:élocution:locataire "
            "départir:part:parvis rapatrier:patrie:patrouille oppresser:pression:premier enquérir:quérir:querelle "
            "convoyer:voie:viande récoler:culture:colère infirmer:ferme:ferment fléchir:flexion:flèche "
            "gratifier:gré:gratter exciser:incision:céder réséquer:section:sécher",
    "rel2": "encourager:cœur:corps disposer:position:pont constater:station:estimer introduire:conduire:duel "
            "profiter:faire:facétie interdire:dire:digérer parcourir:courir:courroie exécuter:suite:sequin "
            "convoquer:vocation:vœu inclure:clore:client foncer:fond:fondue gérer:gestion:germe "
            "mentionner:mental:menton naître:natif:nager nommer:nom:nombre ordonner:ordre:ordure "
            "répéter:pétition:petit sentir:sens:sentier résoudre:solution:solide déterminer:terme:ternir "
            "enterrer:terrain:terreur valoir:valeur:valet élire:lire:léger renverser:vers:vertu "
            "participer:part:parvis requérir:quérir:querelle contenir:tenir:ténèbres prévoir:vision:vider "
            "voyager:voie:viande présider:siège:séduire",
}


def plants():
    if RUN.relatives:
        name = next(k for k, run in RUNS.items() if run is RUN)
        found = []
        for item in RELATIVE_PLANTS[name].split():
            verb, before, false = item.split(":")
            pair = (f"~{before}~, ~", f"~{before}~, ~{false}~, ~")
            found.append((verb, f"false relative {false}", pair, pair))
        return found
    return PLANTS + (LONG_PLANTS if RUN is RUNS["first"] else [])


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


# An etymology that names one of these reaches past French, so its reader needs no further step.
ANCESTORS = re.compile(r"latin|grec|greek|franci|frankish|gaul|german|italien|italian|espagnol|spanish|anglais|"
                       r"english|occitan|proven|néerl|dutch|norr|norse|arab|celt|portug|onomatop|indo-europ|allemand|picard|normand", re.I)
BASE = re.compile(r"(?:\b(?:de|du|sur|from|of|verbe?|nom|noun|participe|participle)\s+|\bd['’])([a-zà-ÿœ-]{3,})")
NOT_BASES = {"old", "middle", "french", "the", "moyen", "ancien", "français", "verbe", "verb", "nom", "noun", "même", "feminine",
             "participe", "participle", "past", "adjectif", "adjective", "present", "voir", "féminin", "son", "ses", "cette", "avec",
             "suffixe", "préfixe", "sens", "dérivé", "substantif", "aussi", "forme", "form", "with", "des", "les", "une"}


def word_etymology(word, wiktionary):
    """What each Wiktionary says of a French word, homographs included, short enough that a whole list
    of relatives can be read beside its entry. The origin comes first in both, so the start is kept."""
    found = {}
    for lang in ("fr", "en"):
        texts = {}
        for pos, text in wiktionary[lang].get(word, []):
            text = " ".join(flat(text).split())
            if text:
                texts.setdefault(text if len(text) <= 280 else text[:280] + "…", pos)
        if texts:
            found[lang] = [f"{pos}: {text}" for text, pos in texts.items()]
    return found


def relatives(verb, en, fr, wiktionary):
    """The etymology of every other French word that an entry has in bold. Wiktionary often says only
    that rempart comes from remparer, and that from emparer, so such a word brings its bases' etymologies
    with it, up to three steps, under `then`."""
    found = {}
    # The asterisk is matched and then skipped, since a lookbehind would pair the wrong tildes.
    for star, bold in re.findall(r"(\*?)~([^~]+)~", en + " " + fr):
        if star:
            continue
        word = re.sub(r"^(?:s['’]|se |une? |l['’]|les? |la )", "", lib.nfc(bold).strip())
        for form in (word, word.lower()):
            if form == headword(verb) or form in found or form.startswith("-") or form.endswith("-"):
                break
            said = word_etymology(form, wiktionary)
            if said:
                found[form] = dict(said)
                seen, steps = {form}, {}
                while len(steps) < 3:
                    texts = " ".join(t for ts in said.values() for t in ts)
                    bases = [] if ANCESTORS.search(texts) else [b for b in BASE.findall(texts) if b not in NOT_BASES | seen]
                    base = next((b for b in bases if word_etymology(b, wiktionary)), None)
                    if base is None:
                        break
                    seen.add(base)
                    said = steps[base] = word_etymology(base, wiktionary)
                if steps:
                    found[form]["then"] = steps
                break
    return found


def record(verb, en, fr, wiktionary):
    """One entry as the agents see it: the texts, and what each source says of the word."""
    word = headword(verb)
    entry = {"verb": verb, "en": en, "fr": fr, "dictionaries": {} if RUN.relatives else evidence(verb),
             "wiktionary": {lang: [text for pos, text in wiktionary[lang].get(word, []) if pos == "verb"]
                            for lang in ("fr", "en")}}
    if RUN.relatives:
        entry["relatives"] = relatives(verb, en, fr, wiktionary)
    return entry


def cmd_shards(_):
    sample = load(RUN.folder / "sample.json")["sample"]
    shipped = load(SHIPPED)
    wiktionary = wiktionary_index()
    planted = {verb for verb, *_ in plants()}
    if planted & {v for verbs in sample.values() for v in verbs}:
        raise SystemExit("a planted verb is in the sample")

    rng = random.Random(SEED + 1)
    decks = [[record(v, shipped["en"][v], shipped["fr"][v], wiktionary) for v in verbs] for verbs in sample.values()]
    decks.append([record(v, plant(shipped["en"][v], en), plant(shipped["fr"][v], fr), wiktionary)
                  for v, _, en, fr in plants()])
    shards = [[] for _ in range(RUN.shards)]
    # Dealing the groups one after another spreads each of them evenly over the shards.
    for index, item in enumerate(item for deck in decks for item in deck):
        shards[index % RUN.shards].append(item)
    for number, items in enumerate(shards, 1):
        rng.shuffle(items)
        write(RUN.folder / "shards" / f"a{number}.json", {"shard": number, "entries": items})
        size = (RUN.folder / "shards" / f"a{number}.json").stat().st_size
        covered = (f"{sum(len(i['relatives']) for i in items)} relatives" if RUN.relatives
                   else f"{sum('tlfi_etymology' in i['dictionaries'] for i in items)} with a TLFi etymology")
        print(f"a{number}: {len(items)} entries, {covered}, {size // 1000} KB")


# Faults that are not errors of fact, seen by the auditors and confirmers of the 901. caler was in the
# sample. The désormais correction rests on both Wiktionaries' entries for that word.
NOTES = {
    "contrôler": "English: a stray word, “a roadside check, false.”",
    "analyser": "French: a stray English word, « c'est ~loosen~ un enchevêtrement ». Say it in French, without bold.",
    "assister": "Both: “the worked example ~ester~” / « l'exemple ~ester~ » is wording left from drafting. Name ~ester~ "
                "as a French verb from the same root.",
    "caler": "Both: “the senses asked about belong to the second” / « les sens demandés relèvent du second » is wording "
             "left from drafting. The reader asked about nothing.",
    "demeurer": "Both: the -mais of ~désormais~ does not go back to ~mora~. French Wiktionary: « Composé de dès, ore et "
                "mais, ore ou or au sens de heure et mais au sens de davantage ». Take ~désormais~ out of the family.",
}


def read_folder(name):
    found = {}
    for path in sorted((RUN.folder / name).glob("*.json")):
        found.update({i.get("id", i["verb"] if "verb" in i else None): i for i in load(path)["results"]})
    return found


def cmd_fixes(options):
    """Every entry with a finding that survived, and those in NOTES, for the correctors. With --recheck,
    it gathers the recheck's findings instead, and the notes are left out as already fixed."""
    before = "recheck_" if options.recheck else ""
    notes = NOTES if RUN is RUNS["first"] and not options.recheck else {}
    results, verdicts = read_folder(before + "results"), read_folder(before + "verdicts")
    shipped, wiktionary = load(SHIPPED), wiktionary_index()
    drawn = {v for verbs in load(RUN.folder / "sample.json")["sample"].values() for v in verbs}
    if options.recheck:
        drawn = set(results)
    items = []
    for verb in sorted(drawn | set(notes), key=str.casefold):
        found = []
        for number, finding in enumerate(results.get(verb, {"findings": []})["findings"] if verb in drawn else [], 1):
            kind = final_kind(verb, number, finding, verdicts)
            if kind:
                verdict = verdicts[f"{verb}#{number}"]
                found.append({"id": f"{verb}#{number}", "kind": kind, "where": finding["where"], "claim": finding["claim"],
                              **({"word": finding["word"]} if "word" in finding else {}),
                              "evidence": finding["quote"], "reason": verdict["reason"], "proposed": verdict["correction"]})
        if found or verb in notes:
            entry = record(verb, shipped["en"][verb], shipped["fr"][verb], wiktionary)
            items.append({"verb": verb, "en": entry.pop("en"), "fr": entry.pop("fr"), "findings": found,
                          "notes": notes.get(verb, ""),
                          **{k: entry[k] for k in ("dictionaries", "wiktionary", "relatives") if entry.get(k)}})
    parts = max(1, math.ceil(len(items) / 23))
    for part in range(parts):
        mine = items[part::parts]
        write(RUN.folder / (before + "fixes") / f"{'z' if before else 'x'}{part + 1}.json", {"batch": part + 1, "entries": mine})
        print(f"{'z' if before else 'x'}{part + 1}: {len(mine)} entries, {sum(len(i['findings']) for i in mine)} findings")


def prose_problems(lang, old, new):
    """The house rules a script can see, for the new words only: the shipped text breaks some of them."""
    problems = []
    if lang == "en" and ("«" in new or "»" in new) and "«" not in old:
        problems.append("guillemets in English")
    if lang == "fr" and ("“" in new or "”" in new):
        problems.append("curly quotes in French")
    if new.count("—") > old.count("—"):
        problems.append("a new em dash")
    if lang == "fr" and re.search(r"[^\s«»0-9][:;!?](?:\s|$)", new):
        problems.append("no space before French punctuation")
    if re.search(r"«\S|\S»", new):
        problems.append("no space inside guillemets")
    if re.search(r"\bthe (?:sources|evidence)\b|\bles sources\b", new, re.I):
        problems.append("speaks of the sources")
    return problems


def built_on(texts):
    """`VerbBase.base(of:)` of RelatedVerbs.swift, over every verb: the app finds the verb that another is
    built on by looking for it in bold in the etymology. So an edit can add or remove a link on the verb
    page, and it changes the weights of the daily draws, which VerbDrawTests and DailyChallengeTests pin."""
    source = (lib.REPO / "Conjuguer" / "Models" / "RelatedVerbs.swift").read_text(encoding="utf-8")

    def between(start, end):
        return source[source.index(start):source.index(end)]

    def pairs(text):
        return set(re.findall(r'Pair\(verb: "([^"]+)", base: "([^"]+)"\)', text))

    prefixes = re.findall(r'"([^"]+)"', between("static let prefixes", "static let minimumBaseLength"))
    false, known = pairs(between("falsePairs: Set", "knownPairs: Set")), pairs(between("knownPairs: Set", "struct Pair"))
    found = {}
    for verb, text in texts.items():
        bases = [verb[len(p):] for p in prefixes if verb.startswith(p)]
        bases = [b for b in bases if len(b) >= 3 and b in texts
                 and ((verb, b) in known or ((verb, b) not in false and f"~{b}~" in text))]
        found[verb] = max(bases, key=len, default=None)
    return found


def cmd_apply(_):
    """Applies audit/corrections/*.json: a list of {verb, lang, first, last, new}, or an object whose
    `corrections` is that list. The passage from the words `first` through the next `last` becomes
    `new`. `first` must occur exactly once, and one bad correction stops the whole batch, so a
    half-applied batch cannot be saved. Applied files move to corrections/applied/, so that a second
    run cannot apply them again. A correction with "accept": true skips the prose rules."""
    shipped, problems, touched, done = load(SHIPPED), [], set(), []
    before = built_on(shipped["en"])
    folder = RUN.folder / "corrections"
    answered = set()
    for path in sorted(folder.glob("*.json")):
        data = load(path)
        done.append(path)
        if isinstance(data, dict):
            answered |= {s["id"] for s in data.get("skipped", [])}
        for fix in data["corrections"] if isinstance(data, dict) else data:
            verb, lang, first, last = fix["verb"], fix["lang"], fix["first"], fix["last"]
            answered |= set(fix.get("ids", []))
            text = shipped[lang][verb]
            where = f"{path.name} {verb} {lang}"
            if text.count(first) != 1:
                problems.append(f"{where}: found {text.count(first)} times: {first}")
                continue
            start = text.index(first)
            # When `first` already contains `last`, the passage is `first` alone.
            end = text.find(last, start + len(first) - len(last) if first.endswith(last) else start)
            if end < 0:
                problems.append(f"{where}: no end: {last}")
                continue
            old = text[start:end + len(last)]
            if "\n\n" in old and "\n\n" not in fix["new"]:
                problems.append(f"{where}: runs across the paragraph break: {first}")
            if not fix.get("accept"):
                problems += [f"{where}: {p}: {fix['new'][:140]}" for p in prose_problems(lang, old, fix["new"])]
            shipped[lang][verb] = text[:start] + fix["new"] + text[end + len(last):]
            touched.add((verb, lang))
    for verb, lang in sorted(touched):
        text = shipped[lang][verb]
        problems += [f"{verb} {lang}: {p}" for p in etymology_wave.markup_problems(text)]
        if any(bad in text for bad in ("  ", " .", " ,", "..", " \n", "\n ")) or text != text.strip():
            problems.append(f"{verb} {lang}: spacing")
    if (RUN.folder / "fixes").exists() and not (folder / "applied").exists():
        wanted = {f["id"] for p in (RUN.folder / "fixes").glob("*.json") for e in load(p)["entries"] for f in e["findings"]}
        problems += [f"no correction answers {i}" for i in sorted(wanted - answered)]
    if problems:
        raise SystemExit("nothing written:\n" + "\n".join(problems))
    SHIPPED.write_text(json.dumps(shipped, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    (folder / "applied").mkdir(exist_ok=True)
    for path in done:
        path.rename(folder / "applied" / path.name)
    print(f"{len(touched)} texts of {len({v for v, _ in touched})} entries corrected")
    after = built_on(shipped["en"])
    for verb in sorted(v for v in after if after[v] != before[v]):
        print(f"built-on link changed, so check it and the pinned draws: {verb}, {before[verb]} → {after[verb]}")


def changed_verbs():
    """The verbs whose shipped entry differs from the last commit's, in either language."""
    path = SHIPPED.relative_to(lib.REPO).as_posix()
    committed = json.loads(subprocess.run(["git", "show", f"HEAD:{path}"], cwd=lib.REPO, check=True,
                                          capture_output=True, text=True).stdout)
    shipped = load(SHIPPED)
    return sorted({v for lang in ("en", "fr") for v, text in shipped[lang].items() if committed[lang].get(v) != text})


def cmd_rescore(_):
    """What the recheck found, for the corrected entries and for the 60 clean ones apart. The second
    figure is the audit's miss rate: errors a fresh reader sees where the first one saw none."""
    clean = set(load(RUN.folder / "recheck_clean.json")["verbs"])
    results, verdicts = read_folder("recheck_results"), read_folder("recheck_verdicts")
    for name, verbs in (("corrected", [v for v in results if v not in clean]), ("clean", sorted(clean))):
        raw, tally = 0, collections.defaultdict(list)
        for verb in verbs:
            findings = results[verb]["findings"]
            raw += len(findings)
            for kind in {final_kind(verb, n, f, verdicts) for n, f in enumerate(findings, 1)} - {None}:
                tally[kind].append(verb)
        print(f"{name}: {len(verbs)} entries, {raw} findings before confirming")
        for kind in ("wrong", "overstated"):
            low, high = wilson(len(tally[kind]), len(verbs))
            print(f"  {kind}: {len(tally[kind])} ({len(tally[kind]) / len(verbs):.0%}, 95% range {low:.0%} to {high:.0%})"
                  f" {', '.join(tally[kind])}")


def cmd_doubts(_):
    """How many of the doubts that the two fact-checks left on file, about a word whose etymology is in
    the shards, the relatives audit raised by itself. Its auditors are not told of them. A doubt was a
    reader's memory and not evidence, so some are mistaken, and a miss here is not always an error."""
    mine = read_folder("results")
    shards = {e["verb"]: e for p in (RUN.folder / "shards").glob("a*.json") for e in load(p)["entries"]}
    tally = collections.Counter()
    for folder in (RUNS["sample"].folder / "results", RUNS["first"].folder / "results",
                   RUNS["first"].folder / "recheck_results"):
        for path in sorted(folder.glob("*.json")):
            for item in load(path)["results"]:
                verb = item["verb"]
                if verb not in mine or verb not in shards:
                    continue
                entry = shards[verb]
                for doubt in item.get("doubts", []):
                    said = squeezed(doubt["claim"])
                    words = [w for w in re.findall(r"~([^~]+)~", doubt["claim"]) if w in entry["relatives"]]
                    if not words or not any(said in squeezed(entry[lang]) for lang in ("en", "fr")):
                        continue
                    raised = " ".join(f.get("word", "") + " " + f["claim"] for f in mine[verb]["findings"])
                    again = " ".join(d["claim"] for d in mine[verb].get("doubts", []))
                    how = "finding" if any(w in raised for w in words) else "doubt" if any(w in again for w in words) else "missed"
                    tally[how] += 1
                    if how == "missed":
                        print(f"  {verb}: {doubt['claim']} — {doubt['why']}")
    print(dict(tally))


def cmd_recheck(_):
    """Shards of the corrected entries, for auditors who are not told that they were corrected. The
    later runs mix in 60 entries in which the audit found nothing, because what a fresh reader finds
    there is what one reading misses. recheck_clean.json names them, outside the shards."""
    shipped, wiktionary = load(SHIPPED), wiktionary_index()
    verbs = changed_verbs()
    if RUN.relatives:
        # Both relatives runs are made before a commit, so each takes only its own verbs.
        verbs = [v for v in verbs if v in {v for vs in load(RUN.folder / "sample.json")["sample"].values() for v in vs}]
    if RUN is not RUNS["sample"]:
        rng = random.Random(SEED + 2)
        clean = sorted(v for v, r in read_folder("results").items()
                       if r["covered"] and not r["findings"] and v not in {p[0] for p in plants()} and v not in verbs)
        chosen = rng.sample(clean, 60)
        write(RUN.folder / "recheck_clean.json", {"population": len(clean), "verbs": sorted(chosen)})
        verbs = verbs + chosen
        rng.shuffle(verbs)
    parts = max(1, math.ceil(len(verbs) / 30))
    for part in range(parts):
        items = [record(v, shipped["en"][v], shipped["fr"][v], wiktionary) for v in verbs[part::parts]]
        write(RUN.folder / "recheck" / f"r{part + 1}.json", {"shard": part + 1, "entries": items})
        print(f"r{part + 1}: {len(items)} entries")


def cmd_findings(options):
    """Gathers every finding, the planted ones too, for the confirmer to try to refute. With --recheck,
    it gathers the recheck's findings instead."""
    given, written, out = (("recheck", "recheck_results", "recheck_findings") if options.recheck
                           else ("shards", "results", "findings"))
    items = []
    for path in sorted((RUN.folder / written).glob("*.json")):
        records = {e["verb"]: e for e in load(RUN.folder / given / path.name)["entries"]}
        for result in load(path)["results"]:
            for number, finding in enumerate(result["findings"], 1):
                items.append({"id": f"{result['verb']}#{number}", **records[result["verb"]], "finding": finding})
    # Each reader gets whole entries, since one file of them all is too long to read well.
    verbs = list(dict.fromkeys(i["verb"] for i in items))
    parts = max(1, round(len(items) / RUN.findings_per_file))
    for part in range(parts):
        mine = set(verbs[part::parts])
        chosen = [i for i in items if i["verb"] in mine]
        if RUN.relatives:
            # A list of relatives often has several at fault, so each entry goes in once, with them all.
            grouped = {}
            for item in chosen:
                entry = grouped.setdefault(item["verb"], {**{k: item[k] for k in ("verb", "en", "fr")}, "findings": [],
                                                          **{k: item[k] for k in ("wiktionary", "relatives")}})
                entry["findings"].append({"id": item["id"], **item["finding"]})
            write(RUN.folder / out / f"c{part + 1}.json", {"items": list(grouped.values())})
        else:
            write(RUN.folder / out / f"c{part + 1}.json", {"items": chosen})
        print(f"c{part + 1}: {len(chosen)} findings on {len(mine)} entries")


def squeezed(text):
    """Letters and digits only, since agents retype the spaces and the quotation marks."""
    return "".join(c for c in lib.nfc(text).casefold() if c.isalnum())


def flat(value):
    """The words of a Wiktionary section, which is a string in one language and a list in the other."""
    if isinstance(value, str):
        return value
    return " ".join(flat(v) for v in (value.values() if isinstance(value, dict) else value))


def cmd_check(options):
    """Every results file covers its shard, every claim is in the entry, and every quotation is in the
    evidence. A quotation may elide with an ellipsis, so each piece is looked for on its own. With
    --recheck, it reads the recheck's files instead."""
    problems, read, counts = [], 0, collections.Counter()
    given, written = ("recheck", "recheck_results") if options.recheck else ("shards", "results")
    for path in sorted((RUN.folder / written).glob("*.json")):
        entries = {e["verb"]: e for e in load(RUN.folder / given / path.name)["entries"]}
        results = load(path)["results"]
        if [r["verb"] for r in results] != list(entries):
            problems.append(f"{path.name}: verbs or their order differ from the shard")
        for result in results:
            entry = entries.get(result["verb"])
            if entry is None:
                continue
            read += 1
            counts.update(f["kind"] for f in result["findings"])
            counts["doubts"] += len(result["doubts"])
            counts["not covered"] += not result["covered"]
            texts = squeezed(entry["en"]) + "|" + squeezed(entry["fr"])
            sources = {**{k: squeezed(v) for k, v in entry["dictionaries"].items()}, "en": squeezed(entry["en"]),
                       "fr": squeezed(entry["fr"]),
                       "wiktionary": squeezed(flat(entry["wiktionary"])), "relatives": squeezed(flat(entry.get("relatives", {})))}
            for number, finding in enumerate(result["findings"], 1):
                for field, where in (("claim", texts), ("quote", "|".join(sources.values()))):
                    pieces = [squeezed(p) for p in re.split(r"…|\[…\]|\.\.\.", finding[field])]
                    missing = [p for p in pieces if p and p not in where]
                    if missing or not any(pieces):
                        problems.append(f"{path.name} {result['verb']}#{number} {field} not found: {finding[field][:160]}")
    print(f"{read} entries: " + ", ".join(f"{k} {v}" for k, v in sorted(counts.items())))
    print("\n".join(problems) or "every claim and quotation found")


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
    sample = load(RUN.folder / "sample.json")["sample"]
    results = {}
    for path in sorted((RUN.folder / "results").glob("a*.json")):
        items = load(path)["results"]
        expected = {e["verb"] for e in load(RUN.folder / "shards" / path.name)["entries"]}
        if {i["verb"] for i in items} != expected:
            print(f"{path.name}: verbs differ from the shard: {expected ^ {i['verb'] for i in items}}")
        results.update({i["verb"]: i for i in items})
    verdicts = {}
    for path in sorted((RUN.folder / "verdicts").glob("*.json")):
        verdicts.update({v["id"]: v for v in load(path)["results"]})
    caught = [(v, what, [f["claim"] for f in results[v]["findings"]]) for v, what, *_ in plants() if v in results]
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


SOURCE_NAMES = {"relatives": "Wiktionary", "tlfi_etymology": "TLFi", "academie9_etymology": "Académie", "littre_etymology": "Littré",
                "dmf": "DMF", "wiktionary": "Wiktionary", "en": "our English text", "fr": "our French text"}
GROUP_TITLES = {"later": "The 1,113 later long entries", "first": "The first 1,001 entries", "short": "Short entries", "skeptic": "Entries a skeptic had read"}


def source_name(finding, entry):
    """Auditors write `fr` for our French text and sometimes for French Wiktionary, whose key in the
    shard is also `fr`. The quotation itself says which."""
    key = finding["source"].removeprefix("wiktionary.")
    if key in ("fr", "en") and squeezed(finding["quote"]) not in squeezed(entry[key]):
        key = "wiktionary"
    return SOURCE_NAMES.get(key, key)


def named(verb, finding):
    """The heading of a finding: in a relatives run, the related word at fault too."""
    return f"{verb}: {finding['word']}" if "word" in finding else verb


def recheck_section():
    """What fresh readers found after the corrections: the findings that stood, then their doubts,
    which are about the entries as corrected and so are more current than the audit's own."""
    results, verdicts = read_folder("recheck_results"), read_folder("recheck_verdicts")
    clean = set(load(RUN.folder / "recheck_clean.json")["verbs"])
    lines = ["## Found by the recheck", "",
             "Fresh readers read the corrected entries, and 60 in which the audit had found nothing. These faults",
             "were corrected too.", ""]
    for verb in sorted(results, key=str.casefold):
        for number, finding in enumerate(results[verb]["findings"], 1):
            kind = final_kind(verb, number, finding, verdicts)
            if kind:
                verdict = verdicts[f"{verb}#{number}"]
                lines += [f"### {named(verb, finding)}", "", f"- **We said:** {finding['claim'].strip()}",
                          f"- **Kind:** {kind}, in {'an entry the audit had passed' if verb in clean else 'a corrected entry'}",
                          f"- **Why:** {verdict['reason']}", f"- **Proposed:** {verdict['correction']}", ""]
    lines += ["## The recheck's doubts", "", "Unverified, like the audit's, and about the entries as they now stand.", ""]
    for verb in sorted(results, key=str.casefold):
        lines += [f"- **{verb}:** {d['claim'].strip()} *{d['why'].strip()}*" for d in results[verb]["doubts"]]
    return lines + [""]


def cmd_report(_):
    """Writes the review sheet Josh reads before anything is fixed. It carries only the short
    quotation each finding rests on, because the dictionary pages themselves stay out of the repo."""
    results, verdicts, entries = {}, {}, {}
    for path in sorted((RUN.folder / "results").glob("a*.json")):
        results.update({i["verb"]: i for i in load(path)["results"]})
        entries.update({e["verb"]: e for e in load(RUN.folder / "shards" / path.name)["entries"]})
    for path in sorted((RUN.folder / "verdicts").glob("*.json")):
        verdicts.update({v["id"]: v for v in load(path)["results"]})
    title = "Related words in the etymologies: what was found" if RUN.relatives else "Etymology fact-check: what was found"
    lines = [f"# {title}", "",
             "Generated by `corpus/working/etymology_audit.py report` for",
             f"[`{RUN.plan}`]({RUN.plan}). Every finding in the first sections survived a second",
             "reader who tried to refute it. “We say” is the entry as it stood before the corrections.", ""]
    refuted, doubts = [], []
    for name, verbs in load(RUN.folder / "sample.json")["sample"].items():
        for kind, title in (("wrong", "wrong"), ("overstated", "overstated")):
            rows = []
            for verb in sorted(verbs, key=str.casefold):
                for number, finding in enumerate(results[verb]["findings"], 1):
                    verdict = verdicts[f"{verb}#{number}"]
                    if final_kind(verb, number, finding, verdicts) == kind:
                        rows += [f"### {named(verb, finding)}", "", f"- **We say:** {finding['claim'].strip()}",
                                 f"- **{source_name(finding, entries[verb])}:** {finding['quote'].strip()[:300]}",
                                 f"- **Why:** {verdict['reason']}", f"- **Proposed:** {verdict['correction']}", ""]
            if rows:
                group = "The other 901 common verbs" if RUN is RUNS["first"] else GROUP_TITLES[name]
                lines += [f"## {group}: {title}", ""] + rows
        for verb in sorted(verbs, key=str.casefold):
            doubts += [f"- **{verb}:** {d['claim'].strip()} *{d['why'].strip()}*" for d in results[verb]["doubts"]]
            refuted += [f"- **{verb}:** {f['claim'].strip()} *{verdicts[f'{verb}#{n}']['reason']}*"
                        for n, f in enumerate(results[verb]["findings"], 1)
                        if verdicts[f"{verb}#{n}"]["verdict"] == "refuted"]
    lines += ["## Doubts the dictionaries could not settle", "",
              "Raised from the auditors' own knowledge, unverified, and not counted in any rate.", ""] + doubts
    lines += ["", "## Reported, then refuted", ""] + refuted + [""]
    if (RUN.folder / "recheck_verdicts").exists():
        lines += recheck_section()
    RUN.report.write_text("\n".join(lines), encoding="utf-8")
    print(f"{RUN.report.name}: {len(doubts)} doubts, {len(refuted)} refuted")


COMMANDS = {"sample": cmd_sample, "fetch": cmd_fetch, "shards": cmd_shards, "check": cmd_check,
            "findings": cmd_findings, "fixes": cmd_fixes, "rescore": cmd_rescore, "doubts": cmd_doubts, "apply": cmd_apply, "recheck": cmd_recheck, "score": cmd_score, "report": cmd_report}

if __name__ == "__main__":
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument("command", choices=COMMANDS)
    parser.add_argument("--run", choices=RUNS, default="sample")
    parser.add_argument("--recheck", action="store_true", help="check the recheck's files, not the audit's")
    options = parser.parse_args()
    RUN = RUNS[options.run]
    COMMANDS[options.command](options)
