#!/usr/bin/env python3
"""docfind -- tiny BM25 keyword search over this skill's references.

Usage: docfind.py <words...>   (e.g. docfind.py column width niri)
       docfind.py -h | --help

Prints the best-matching reference files with the lines that matched.
No dependencies and no index to build: it tokenizes SKILL.md and
references/*.md next to this script on every run.
"""
import math
import pathlib
import re
import sys
from collections import Counter

HERE = pathlib.Path(__file__).resolve().parent.parent
K1, B = 1.5, 0.75


def tokens(text):
    return re.findall(r"[a-z0-9][a-z0-9_-]*", text.lower())


def main(argv):
    if not argv or any(a in ("-h", "--help") for a in argv):
        print(__doc__.strip() if __doc__ else "usage: docfind.py <words...>")
        return 0 if argv else 2
    query = tokens(" ".join(argv))
    docs = {}
    for path in [HERE / "SKILL.md", *sorted((HERE / "references").glob("*.md"))]:
        if path.is_file():
            docs[path.name if path.parent == HERE else f"references/{path.name}"] = path.read_text(encoding="utf-8")
    if not docs:
        print("docfind: no skill files found next to this script", file=sys.stderr)
        return 1
    tokenized = {name: tokens(text) for name, text in docs.items()}
    avgdl = sum(len(t) for t in tokenized.values()) / len(tokenized)
    df = Counter()
    for toks in tokenized.values():
        for tok in set(toks):
            df[tok] += 1
    scored = []
    for name, toks in tokenized.items():
        tf = Counter(toks)
        dl = len(toks) or 1
        score = 0.0
        for term in query:
            if term not in tf:
                continue
            idf = math.log(1 + (len(docs) - df[term] + 0.5) / (df[term] + 0.5))
            f = tf[term]
            score += idf * f * (K1 + 1) / (f + K1 * (1 - B + B * dl / avgdl))
        if score > 0:
            scored.append((score, name))
    if not scored:
        print("docfind: nothing matched — try fewer or more general words")
        return 1
    for score, name in sorted(scored, reverse=True)[:5]:
        print(f"\n== {name} ({score:.1f})")
        shown = 0
        for line in docs[name].splitlines():
            if shown >= 4:
                break
            if any(t in line.lower() for t in query):
                print("   " + line.strip()[:160])
                shown += 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
