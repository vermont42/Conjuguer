#!/usr/bin/env python3
"""The app's daily verb draw, and the "built on" links it depends on, worked out from the etymologies.

A verb is built on another when one of RelatedVerbs.swift's prefixes leaves a verb whose name is bold in
its etymology (VerbBase.base). Verbs with no base weigh double in the widget's and the daily challenge's
draws, so correcting an etymology can move them, and VerbDrawTests and DailyChallengeTests pin a few days
of each. This prints the links that the working tree adds or removes against a commit, and both sets of
draws, so that a changed pin can be traced to the link that changed it before it is repinned.

    python3 corpus/working/daily_draw.py          # the working tree against HEAD
    python3 corpus/working/daily_draw.py 5bb333f  # against another commit

Written on 2026-12-22 to explain three failing pins, whose old and new values it both reproduced. It
repeats rules that live in VerbDraw.swift and SplitMix64, so if it stops agreeing
with the tests, those have changed.
"""
import json
import re
import subprocess
import sys
from datetime import date, timedelta

import verb_pass_lib as lib
from etymology_audit import built_on

sys.path.insert(0, str(lib.REPO / "frequency"))
import generate_frequencies_txt as frequencies  # noqa: E402  (needs the path above)

SHIPPED = "Conjuguer/Models/Etymologies.json"
MASK = (1 << 64) - 1


def split_mix(seed):
    state = (seed + 0x9E3779B97F4A7C15) & MASK
    state = ((state ^ (state >> 30)) * 0xBF58476D1CE4E5B9) & MASK
    state = ((state ^ (state >> 27)) * 0x94D049BB133111EB) & MASK
    return state ^ (state >> 31)


def draws(entries, built, mine=None, days=10, start=date(2026, 11, 22)):
    """The verb of each day. `mine` stands for the user's own verbs, which take every third day."""
    weights = [(2 if model == "1-9" or int(model.split("-")[0]) >= 3 else 1) * (1 if verb in built else 2)
               for verb, model in entries]
    drawn, last = [], {}
    for offset in range(days):
        day = (start + timedelta(offset) - date(2025, 1, 1)).days
        if mine and day % 3 == 0:
            verb = min(mine, key=lambda v: (last.get(v, -1), v))
            last[verb] = offset
            drawn.append(verb)
            continue
        rest = split_mix(day) % sum(weights)
        for (verb, _), weight in zip(entries, weights):
            if rest < weight:
                drawn.append(verb)
                break
            rest -= weight
    return drawn


def main():
    commit = sys.argv[1] if len(sys.argv) > 1 else "HEAD"
    order, _ = frequencies.ordered_verbs()
    tags = {}
    for tag in re.findall(r"<verb [^>]*/>", open(frequencies.VERBS_XML, encoding="utf-8").read()):
        extra = re.search(r'\bex="([^"]+)"', tag)
        tags.setdefault(re.search(r'\bin="([^"]+)"', tag).group(1), []).append(
            (extra.group(1) if extra else "", re.search(r'\bmo="([^"]+)"', tag).group(1)))
    # Two entries of one infinitive, such as sortir, are both in the draw.
    entries = [(verb, model) for verb in order[:1000] for _, model in sorted(tags[verb], key=lambda t: t[0])]

    before = json.loads(subprocess.run(["git", "show", f"{commit}:{SHIPPED}"], cwd=lib.REPO, check=True,
                                       capture_output=True, text=True).stdout)
    now = json.loads((lib.REPO / SHIPPED).read_text(encoding="utf-8"))
    links = {}
    for name, texts in ((commit, before), ("working tree", now)):
        links[name], french = ({v: base for v, base in built_on(texts[lang]).items() if base} for lang in ("en", "fr"))
        differ = [v for v in tags if links[name].get(v) != french.get(v)]
        print(f"{name}: {len(links[name])} verbs built on another; English and French differ on {differ or 'none'}")
        print("  frequent:", " ".join(draws(entries, links[name])))
        print("  with être and venir as mine:", " ".join(draws(entries, links[name], ["être", "venir"])))
    old, new = links[commit], links["working tree"]
    for verb in sorted(v for v in tags if old.get(v) != new.get(v)):
        rank = f"rank {order.index(verb) + 1}" if verb in order else "unranked"
        print(f"  {verb}: {old.get(verb)} → {new.get(verb)} ({rank})")


if __name__ == "__main__":
    main()
