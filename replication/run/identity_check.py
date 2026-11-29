#!/usr/bin/env python3
"""Compare scale_cell CELL lines of the identity step.

Checks:
  1. Bit-identity of tuned/sig5 across thread counts vs the local threads=1 row.
  2. If a box-reference CSV is present, each (dataset, method, k) group's
     output hashes against that reference (the Mac-vs-box test).

Usage:
  identity_check.py CELLS.LOG OUT_DIR
  identity_check.py CELLS.LOG IDENTITY.CSV SUMMARY.MD
  identity_check.py CELLS.LOG ... [--box-ref PATH] [--write-box-ref PATH]

Exit 0 only when every compared cell matches local serial and (if a box
reference was used) the box reference.
"""
from __future__ import annotations

import argparse
import csv
import sys
from collections import defaultdict
from pathlib import Path

KEYS = (
    "bounds_hash", "centers_hash", "upper_hash", "sse_bits",
    "D", "Dprime", "refine_sweeps", "refine_moves", "solver", "k_eff", "sig",
)

REF_FIELDS = (
    "dataset", "method", "k", "n",
    *KEYS,
)


def parse_cell(line: str) -> dict | None:
    if not line.startswith("CELL "):
        return None
    kv = {}
    for p in line.split()[1:]:
        if "=" in p:
            a, b = p.split("=", 1)
            kv[a] = b
    return kv


def group_key(r: dict) -> tuple[str, str, str]:
    return (r.get("dataset", ""), r.get("method", ""), r.get("k", ""))


def load_box_ref(path: Path) -> dict[tuple[str, str, str], dict]:
    refs = {}
    with path.open(newline="") as f:
        for row in csv.DictReader(f):
            refs[group_key(row)] = row
    return refs


def write_box_ref(path: Path, serial_rows: list[dict]) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=REF_FIELDS)
        w.writeheader()
        for r in sorted(serial_rows, key=lambda x: (x.get("dataset", ""), x.get("method", ""), int(x.get("k") or 0))):
            w.writerow({k: r.get(k, "") for k in REF_FIELDS})


def parse_args(argv: list[str]) -> argparse.Namespace:
    p = argparse.ArgumentParser(description=__doc__)
    p.add_argument("cells_log")
    p.add_argument("out2")
    p.add_argument("out3", nargs="?")
    p.add_argument("--box-ref", default=None, help="CSV of box threads=1 output hashes")
    p.add_argument("--write-box-ref", default=None, help="write threads=1 rows to this CSV")
    p.add_argument("--require-box-ref", action="store_true",
                   help="fail if a compared (dataset,method,k) is missing from the box reference")
    return p.parse_args(argv)


def main(argv: list[str] | None = None) -> int:
    args = parse_args(argv if argv is not None else sys.argv[1:])
    log = Path(args.cells_log)
    if args.out3:
        csv_path = Path(args.out2)
        summary_path = Path(args.out3)
        out = csv_path.parent
    else:
        out = Path(args.out2)
        out.mkdir(parents=True, exist_ok=True)
        csv_path = out / "identity.csv"
        summary_path = out / "summary.md"
    out.mkdir(parents=True, exist_ok=True)

    rows = []
    for line in log.read_text().splitlines():
        kv = parse_cell(line)
        if kv:
            rows.append(kv)

    groups = defaultdict(list)
    for r in rows:
        meth = r.get("method", "")
        if meth not in ("tuned", "sig5"):
            continue
        groups[group_key(r)].append(r)

    box_refs = {}
    box_ref_path = Path(args.box_ref) if args.box_ref else None
    if box_ref_path is not None and box_ref_path.is_file():
        box_refs = load_box_ref(box_ref_path)

    ident = []
    serial_for_ref = []
    failures_serial = 0
    failures_box = 0
    missing_box = 0
    cells = 0
    for key in sorted(groups, key=lambda x: (str(x[0]), str(x[1]), int(x[2] or 0))):
        runs = groups[key]
        serial = next((r for r in runs if r.get("threads") == "1"), None)
        if serial is None:
            failures_serial += 1
            ident.append(dict(
                dataset=key[0], method=key[1], k=key[2], threads="-",
                status="fail", match_serial="no", match_box="",
                note="no threads=1 row",
            ))
            continue
        serial_for_ref.append(serial)
        bref = box_refs.get(key)
        for r in runs:
            cells += 1
            mismatches = []
            for k in KEYS:
                if r.get(k, "") != serial.get(k, ""):
                    mismatches.append(f"{k}:{r.get(k)}!={serial.get(k)}")
            ok_serial = not mismatches
            if not ok_serial:
                failures_serial += 1
            note_box = ""
            match_box = ""
            if box_refs:
                if bref is None:
                    match_box = "MISSING"
                    missing_box += 1
                    note_box = "no box reference row"
                else:
                    box_mis = []
                    for k in KEYS:
                        if r.get(k, "") != bref.get(k, ""):
                            box_mis.append(f"{k}:{r.get(k)}!={bref.get(k)}")
                    if box_mis:
                        match_box = "FAIL"
                        failures_box += 1
                        note_box = "box: " + "; ".join(box_mis)
                    else:
                        match_box = "ok"
            notes = []
            if not ok_serial:
                notes.append("; ".join(mismatches))
            if note_box:
                notes.append(note_box)
            ident.append({
                "dataset": r.get("dataset", key[0]),
                "method": r.get("method", key[1]),
                "k": r.get("k", key[2]),
                "n": r.get("n", ""),
                "M": r.get("M", ""),
                "threads": r.get("threads", ""),
                "eff_threads": r.get("eff_threads", ""),
                "status": r.get("status", ""),
                "match_serial": "ok" if ok_serial else "FAIL",
                "match_box": match_box,
                **{k: r.get(k, "") for k in KEYS},
                "note": " | ".join(notes),
            })

    if args.write_box_ref:
        write_box_ref(Path(args.write_box_ref), serial_for_ref)

    fields = [
        "dataset", "method", "k", "n", "M", "threads", "eff_threads", "status",
        "match_serial", "match_box", *KEYS, "note",
    ]
    csv_path.parent.mkdir(parents=True, exist_ok=True)
    with csv_path.open("w", newline="") as f:
        w = csv.DictWriter(f, fieldnames=fields)
        w.writeheader()
        for row in ident:
            w.writerow({k: row.get(k, "") for k in fields})

    n_ds = len({r.get("dataset") for r in rows if r.get("method") in ("tuned", "sig5")})
    thread_set = sorted({r.get("threads", "") for r in rows if r.get("method") in ("tuned", "sig5")})
    used_box = bool(box_refs)
    lines = [
        "# Identity on the shipped input bytes",
        "",
        f"Datasets: {n_ds}. Methods: tuned, sig5. Threads compared: {', '.join(thread_set)}.",
        "A row matches serial if bounds_hash, centers_hash, upper_hash, sse_bits, D, Dprime,",
        "refine_sweeps, refine_moves, solver, k_eff and sig equal the local threads=1 row.",
        "A row matches the box if those same fields equal the shipped box-reference row",
        "for that (dataset, method, k). The box reference was produced on Linux x86_64",
        "from the same shipped little-endian .f64 files (see data/box_reference.csv).",
        "",
        f"Compared cells: {cells}.",
        f"Mismatches vs local threads=1: {failures_serial}.",
        f"Box reference used: {'yes, ' + str(box_ref_path) if used_box else 'no'}.",
        f"Mismatches vs box reference: {failures_box}.",
        f"Compared groups missing from box reference: {missing_box}.",
        "",
    ]
    box_ok = (not used_box and not args.require_box_ref) or (failures_box == 0 and missing_box == 0)
    if args.require_box_ref and not used_box:
        box_ok = False
        lines.append("**FAIL**: --require-box-ref was set but no box reference was loaded.")
        lines.append("")
    ok = failures_serial == 0 and cells > 0 and box_ok
    if ok:
        if used_box:
            lines.append(
                f"**PASS**: all {cells} compared cells are bit-identical to local serial "
                "and to the box reference."
            )
        else:
            lines.append(
                f"**PASS**: all {cells} compared cells are bit-identical to local serial. "
                "No box reference was compared."
            )
    else:
        lines.append(
            f"**FAIL**: serial_mismatches={failures_serial}  "
            f"box_mismatches={failures_box}  missing_box={missing_box}."
        )
        for row in ident:
            if row.get("match_serial") != "ok" or row.get("match_box") in ("FAIL", "MISSING"):
                lines.append(
                    f"- {row['dataset']} {row['method']} k={row['k']} "
                    f"threads={row['threads']}: {row['note']}"
                )
    summary_path.write_text("\n".join(lines) + "\n")
    (out / "PASS").unlink(missing_ok=True)
    (out / "FAIL").unlink(missing_ok=True)
    if ok:
        (out / "PASS").write_text(f"PASS cells={cells} serial=0 box={failures_box}\n")
        print(
            f"identity: PASS  cells={cells}  datasets={n_ds}  "
            f"serial_mismatches=0  box_mismatches={failures_box}  missing_box={missing_box}",
            flush=True,
        )
        return 0
    (out / "FAIL").write_text(
        f"FAIL cells={cells} serial={failures_serial} box={failures_box} missing={missing_box}\n"
    )
    print(
        f"identity: FAIL  cells={cells}  serial_mismatches={failures_serial}  "
        f"box_mismatches={failures_box}  missing_box={missing_box}",
        flush=True,
    )
    return 1


if __name__ == "__main__":
    sys.exit(main())
