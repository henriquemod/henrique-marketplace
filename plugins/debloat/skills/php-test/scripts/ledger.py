#!/usr/bin/env python3
"""debloat's ledger: the one record of every lead's status. Run from the audited repo's root (host side).

    ledger.py start <branch|repo|DIR|FILE> [--junit FILE...] [--junit-source FILE RUN_ID CONCLUSION]...
                    [--limit 40] [--batch 15]
        Runs audit.py, writes runs/<id>/ (manifest, summary, inventory, batches), merges the leads into the
        ledger and prints the run id and the paths it wrote. The ledger is written last.
    ledger.py record <id> <FILE|DIR>   the schema gate: takes reviewer verdict files, moves rows to kept, proposed
                                       or needs_evidence. Any error refuses the whole call and changes no row.
    ledger.py record --verifier <id> [FILE]   takes the verifier's agree/disagree (default runs/<id>/verifier.json)
    ledger.py evidence <id>   one redundancy.py leave-out per source over the `needs_evidence` rows
    ledger.py report <id>     renders runs/<id>/report.md from the manifest, the summary and the ledger
    ledger.py decide <test id> accept|reject "<note>"   the person's decision on a verified or disputed row

Only this script writes storage/coverage/debloat/ledger.json. Agents write verdict files under runs/<id>/.
record and evidence rewrite runs/<id>/verifier-input.json: the proposed rows, without the reviewer's `why`.
Reviewer file: {"batch": N, "verdicts": [{"test", "verdict", "why", ...}]}. Verifier file:
{"results": [{"test", "outcome": "agree"|"disagree", "reason"}]}.
DEBLOAT_SCRIPTS names the directory that holds audit.py and redundancy.py (the tests point it at stubs).
A row that needs evidence carries `source`, the source class whose mutants the leave-out is measured on.
"""

import argparse
import fcntl
import hashlib
import json
import os
import re
import shutil
import subprocess
import sys
from contextlib import contextmanager
from datetime import date, datetime
from pathlib import Path

SCRIPTS = Path(os.environ.get("DEBLOAT_SCRIPTS") or Path(__file__).resolve().parent)
STATE = Path("storage/coverage/debloat")  # px-torre-core ignores storage/coverage
LEDGER, DIGEST, LOCK, RUNS = STATE / "ledger.json", STATE / "ledger.sha1", STATE / "ledger.lock", STATE / "runs"
FORMS = "branch | repo | an existing directory | an existing file"
VERDICTS = ("delete", "replace", "merge", "move", "strengthen", "cheapen", "keep")
LEVERS = ("fixture", "observers")
VERDICT_FIELDS = ("verdict", "why", "reason", "obligations", "replacement", "drops", "lever", "helper", "source")
COST_FACTS = ("creates", "setup_creates", "observer_trait")  # scan.php: what a test builds, and whether observers are off
CHEAPEN_SOURCE = "suite time anatomy 2026-09-29"
OBSERVER_SAVING = "model observers cost 307 ms per test against 154 ms without them"
FIXTURE_SAVING = {"createFreight": "createFreight is used by 9,177 tests and costs 36.4 min"}  # the only helper measured


def sha1(data: bytes) -> str:
    return hashlib.sha1(data).hexdigest()


def key(r: dict) -> str:
    return f"{r['class']}::{r['method']}"


def git(*args: str) -> str:
    got = subprocess.run(["git", *args], capture_output=True, text=True)
    if got.returncode:
        sys.exit(f"git {args[0]} failed: {got.stderr.strip()}")
    return got.stdout


# ---- the ledger: lock, hash guard, history ---------------------------------------------------------------

@contextmanager
def locked():
    STATE.mkdir(parents=True, exist_ok=True)
    fd = os.open(LOCK, os.O_CREAT | os.O_RDWR)
    try:
        fcntl.flock(fd, fcntl.LOCK_EX | fcntl.LOCK_NB)  # released by the OS when the process dies
    except BlockingIOError:
        os.close(fd)
        sys.exit("ledger busy: another ledger.py command is running")
    try:
        yield
    finally:
        os.close(fd)


def load() -> dict:
    if not LEDGER.exists():
        return {"version": 1, "tests": {}}
    raw = LEDGER.read_bytes()
    if not DIGEST.exists():
        DIGEST.write_text(sha1(raw))  # first run, or the person deleted it to accept a hand edit
    elif DIGEST.read_text().strip() != sha1(raw):
        sys.exit(f"{LEDGER} was changed outside ledger.py. Delete {DIGEST} to accept the edit.")
    return json.loads(raw)


def save(ledger: dict) -> None:
    data = json.dumps(ledger, indent=1, sort_keys=True, ensure_ascii=False).encode()
    tmp = LEDGER.with_suffix(".tmp")
    tmp.write_bytes(data)
    os.replace(tmp, LEDGER)  # ponytail: two files, so a crash between them locks the ledger; delete the hash to recover
    DIGEST.write_text(sha1(data))


def transition(row: dict, to: str, command: str, **extra) -> None:
    """The only place a status changes: history is append-only."""
    row.setdefault("history", []).append(
        {"from": row.get("status"), "to": to, "command": command, "date": date.today().isoformat(), **extra})
    row["status"] = to


def merge(ledger: dict, rows: list[dict]) -> None:
    """Leads enter as `open`. A row whose method or setUp body changed reopens and keeps its old verdict in history."""
    tests = ledger["tests"]
    for r in rows:
        lead, hashes = "priority" in r, {"body": r["exact"], "setup": r.get("setup_hash", "")}
        row = tests.get(key(r))
        if row is None:
            if not lead:
                continue
            row = tests[key(r)] = {"origin": "audit", "history": []}
            transition(row, "open", "start")
        elif row["hash"] != hashes:
            transition(row, "open", "start", note="body changed", verdict=row.pop("verdict", None))
        row.update(hash=hashes, file=r["file"], line=r["line"], findings=r["findings"])
        if lead:
            row.update(priority=r["priority"], cluster=r.get("cluster"))


# ---- start -----------------------------------------------------------------------------------------------

def batches(leads: list[dict], size: int) -> list[list[dict]]:
    """Leads grouped by file, files in priority order, packed up to `size`; a file over `size` stands alone."""
    by_file: dict[str, list[dict]] = {}
    for r in leads:
        by_file.setdefault(r["file"], []).append(r)
    out, cur = [], []
    for group in by_file.values():
        if cur and (len(group) > size or len(cur) + len(group) > size):
            out.append(cur)
            cur = []
        if len(group) > size:
            out.append(group)
        else:
            cur += group
    return out + ([cur] if cur else [])


def lead_entry(r: dict) -> dict:
    return {"test": key(r), "file": r["file"], "line": r["line"], "end": r["end"], "findings": r["findings"],
            "priority": r["priority"], "cluster": r.get("cluster"), "hint": r.get("hint"),
            "seconds": r["junit"]["time"] if r.get("junit") else None, **{f: r[f] for f in COST_FACTS if f in r}}


def cmd_start(a) -> None:
    scope = a.scope
    if not (scope in ("branch", "repo") or scope and (Path(scope).is_dir() or Path(scope).is_file())):
        print(f"scope '{scope}' is not one of: {FORMS}", file=sys.stderr)
        sys.exit(2)
    phpunit = Path("phpunit.xml")
    if not phpunit.exists():
        sys.exit("run from the repo root, where phpunit.xml is")
    sha = git("rev-parse", "HEAD").strip()
    dirty = bool(git("status", "--porcelain", "--", ".", ":(exclude)storage/coverage").strip())
    junit = list(dict.fromkeys([*a.junit, *(s[0] for s in a.junit_source)]))

    with locked():
        ledger = load()
        n = max([int(d.name) for d in RUNS.glob("[0-9]*") if d.name.isdigit()] + [0]) + 1
        run_id = f"{n:04d}"
        run = RUNS / run_id
        cmd = [sys.executable, str(SCRIPTS / "audit.py"), scope, "--out", str(run), "--top", str(a.limit)]
        got = subprocess.run(cmd + (["--junit", *junit] if junit else []), capture_output=True, text=True)
        if got.stderr.strip():
            print(got.stderr.strip(), file=sys.stderr)
        if got.returncode:
            shutil.rmtree(run, ignore_errors=True)
            sys.exit(f"audit.py failed with exit {got.returncode}; the ledger is unchanged")
        rows = json.loads((run / "inventory.json").read_text())
        merge(ledger, rows)

        leads = sorted((r for r in rows if "priority" in r and ledger["tests"][key(r)]["status"] == "open"),
                       key=lambda r: (-r["priority"], r["file"], r["line"]))[:a.limit]
        groups = batches(leads, a.batch)
        manifest = {
            "run": run_id, "started": datetime.now().isoformat(timespec="seconds"), "git_sha": sha, "dirty": dirty,
            "phpunit_sha1": sha1(phpunit.read_bytes()), "scope": scope,
            "plugin_version": json.loads((Path(__file__).resolve().parents[3] / ".claude-plugin" / "plugin.json").read_text())["version"],
            "junit_sources": [{"path": p, "ci_run_id": i, "conclusion": c} for p, i, c in a.junit_source],
            "methods_timed": sum(1 for r in rows if r.get("junit")), "methods_in_scope": len(rows),
            "limit": a.limit, "batch": a.batch, "selected": [key(r) for r in leads],
        }
        written = [run / "manifest.json", run / "summary.json"]
        written[0].write_text(json.dumps(manifest, indent=1))
        written[1].write_text(got.stdout)
        (run / "batches").mkdir()
        for i, group in enumerate(groups, 1):
            files = {r["file"] for r in group}
            body = {"batch": i, "leads": [lead_entry(r) for r in group],
                    "inventory": [{"test": key(r), "file": r["file"], "line": r["line"], "end": r["end"],
                                   "findings": r["findings"], "hash": {"body": r["exact"], "setup": r.get("setup_hash", "")},
                                   **{f: r[f] for f in COST_FACTS if f in r}}
                                  for r in rows if r["file"] in files]}
            written.append(run / "batches" / f"batch-{i:02d}.json")
            written[-1].write_text(json.dumps(body, indent=1, ensure_ascii=False))
        save(ledger)
    print("\n".join([run_id, *map(str, written)]))


# ---- record: the schema gate -----------------------------------------------------------------------------

def destination_error(dest) -> str | None:
    """An obligation's destination is an existing path:line, `obsolete: <reason>` or `vacuous: <reason>`."""
    dest = dest.strip() if isinstance(dest, str) else ""
    if not dest:
        return "an obligation has an empty destination"
    for tag in ("obsolete", "vacuous"):
        if dest.startswith(tag + ":"):
            return None if dest[len(tag) + 1:].strip() else f"'{dest}' gives no reason"
    m = re.fullmatch(r"(.+):(\d+)", dest)
    if not m:
        return f"'{dest}' is not path:line, obsolete: <reason> or vacuous: <reason>"
    if not Path(m[1]).is_file():
        return f"destination {dest}: {m[1]} does not exist"
    lines = len(Path(m[1]).read_text(errors="replace").splitlines())
    return None if 1 <= int(m[2]) <= lines else f"destination {dest}: {m[1]} has {lines} lines"


def judge(v: dict) -> tuple[list[str], str]:
    """The errors in one verdict, and the status it earns."""
    verdict = v.get("verdict")
    if verdict not in VERDICTS:
        return [f"verdict {verdict!r} is not one of {', '.join(VERDICTS)}"], ""
    errors = []
    if verdict in ("delete", "merge"):
        obligations = v.get("obligations")
        if not isinstance(obligations, list) or not obligations:
            errors.append(f"{verdict} has no obligation")
        else:
            errors += [e for o in obligations if (e := destination_error(o.get("destination") if isinstance(o, dict) else None))]
    if verdict == "replace":
        rep = v.get("replacement")
        missing = [k for k in ("registry", "property", "cluster") if not (isinstance(rep, dict) and str(rep.get(k) or "").strip())]
        if missing:
            errors.append(f"replace needs a replacement naming {', '.join(missing)}")
    if verdict == "cheapen" and v.get("lever") not in LEVERS:
        errors.append(f"cheapen lever {v.get('lever')!r} is not one of {', '.join(LEVERS)}")
    if verdict == "cheapen" and v.get("lever") == "fixture" and not str(v.get("helper") or "").strip():
        errors.append("cheapen with lever fixture needs the helper the test does not use")
    needs_evidence = (verdict == "delete" and v.get("reason") == "duplicate") or (verdict == "merge" and bool(v.get("drops")))
    if needs_evidence and not str(v.get("source") or "").strip():
        errors.append(f"{verdict} needs the source path its leave-out is measured on")
    return errors, "kept" if verdict == "keep" else "needs_evidence" if needs_evidence else "proposed"


def read_json(path: Path, errors: list[str]):
    try:
        return json.loads(path.read_text())
    except (OSError, ValueError) as e:
        errors.append(f"{path}: cannot read: {e}")


def plan_verdicts(run: Path, ledger: dict, files: list[Path]) -> tuple[list[str], list]:
    errors, plan, seen = [], [], set()
    for f in files:
        data = read_json(f, errors)
        if data is None:
            continue
        n = data.get("batch") if isinstance(data, dict) else None
        batch_file = run / "batches" / f"batch-{n:02d}.json" if isinstance(n, int) else run
        if not batch_file.is_file() or not isinstance(data.get("verdicts"), list):
            errors.append(f"{f}: needs a batch number of this run and a verdicts list")
            continue
        batch = json.loads(batch_file.read_text())
        leads, inventory = {x["test"] for x in batch["leads"]}, {x["test"]: x for x in batch["inventory"]}
        errors += [f"{f}: missing a verdict for {t}" for t in sorted(leads - {v.get("test") for v in data["verdicts"]})]
        for v in data["verdicts"]:
            t = v.get("test")
            row = ledger["tests"].get(t)
            if t not in inventory:
                errors.append(f"{f}: {t} is in no method of batch {data['batch']}")
            elif t in seen:
                errors.append(f"{f}: {t} has two verdicts")
            elif row and row["status"] != "open":
                errors.append(f"{f}: {t} is already {row['status']}")
            else:
                found, status = judge(v)
                errors += [f"{f}: {t}: {e}" for e in found]
                plan.append((t, v, status, inventory[t], t in leads))
            seen.add(t)
    return errors, plan


def apply_verdicts(ledger: dict, plan: list) -> None:
    for t, v, status, entry, lead in plan:
        row = ledger["tests"].get(t)
        if row is None:
            row = ledger["tests"][t] = {"origin": "reviewer", "history": [], "file": entry["file"], "line": entry["line"],
                                        "hash": entry["hash"], "findings": entry["findings"]}
            transition(row, "open", "record")
        elif not lead:
            row["origin"] = "reviewer"
        for k in (*VERDICT_FIELDS, "evidence", "verifier", "decision"):
            row.pop(k, None)
        row.update({k: v[k] for k in VERDICT_FIELDS if k in v})
        transition(row, status, "record", verdict=v["verdict"])


def plan_verifier(ledger: dict, path: Path) -> tuple[list[str], list]:
    errors: list[str] = []
    data = read_json(path, errors)
    results = data.get("results") if isinstance(data, dict) else None
    if errors or not isinstance(results, list):
        return errors or [f"{path}: needs a results list"], []
    plan, seen = [], set()
    for r in results:
        t, row = r.get("test"), ledger["tests"].get(r.get("test"))
        if row is None or t in seen:
            errors.append(f"{t} is not a ledger row, or has two results")
        elif row["status"] != "proposed":
            errors.append(f"{t} is {row['status']}, not proposed")
        elif r.get("outcome") not in ("agree", "disagree") or not str(r.get("reason") or "").strip():
            errors.append(f"{t}: needs an outcome of agree or disagree and a reason")
        else:
            plan.append((row, r["outcome"], r["reason"]))
        seen.add(t)
    return errors, plan


def write_verifier_input(run: Path, ledger: dict) -> None:
    """What the verifier may read: each proposed row, never the reviewer's `why`."""
    extra = ("file", "line", "verdict", "reason", "replacement", "drops", "lever", "helper", "source")
    rows = [{"test": k, **{f: row[f] for f in extra if f in row}, "evidence": row.get("evidence"),
             "obligations": [{f: o[f] for f in ("obligation", "destination") if f in o} for o in row.get("obligations") or [] if isinstance(o, dict)]}
            for k, row in sorted(ledger["tests"].items()) if row["status"] == "proposed"]
    (run / "verifier-input.json").write_text(json.dumps(rows, indent=1, ensure_ascii=False))


def cmd_record(a) -> None:
    run = RUNS / a.run
    if not (run / "manifest.json").exists():
        sys.exit(f"no run {a.run} under {RUNS}")
    if a.verifier:
        source = Path(a.path or run / "verifier.json")
    elif a.path:
        source = Path(a.path)
    else:
        sys.exit("record needs the verdicts file or directory")
    with locked():
        ledger = load()
        if a.verifier:
            errors, plan = plan_verifier(ledger, source)
        else:
            files = sorted(source.glob("*.json")) if source.is_dir() else [source]
            errors, plan = plan_verdicts(run, ledger, files) if files else ([f"{source}: no verdict files"], [])
        if errors:
            sys.exit("record refused, the ledger is unchanged:\n" + "\n".join(f"- {e}" for e in errors))
        if a.verifier:
            for row, outcome, reason in plan:
                row["verifier"] = {"outcome": outcome, "reason": reason}
                transition(row, "verified" if outcome == "agree" else "disputed", "record --verifier")
        else:
            apply_verdicts(ledger, plan)
        save(ledger)
        write_verifier_input(run, ledger)


# ---- evidence --------------------------------------------------------------------------------------------

def cmd_evidence(a) -> None:
    if not (RUNS / a.run / "manifest.json").exists():
        sys.exit(f"no run {a.run} under {RUNS}")
    with locked():
        ledger = load()
        tests = ledger["tests"]
        by_source: dict[str, list[str]] = {}
        for k, row in tests.items():
            if row["status"] == "needs_evidence":
                by_source.setdefault(row["source"], []).append(k)
        results = {}
        for source, ids in sorted(by_source.items()):
            files = sorted({tests[k]["file"] for k in ids})
            got = subprocess.run([sys.executable, str(SCRIPTS / "redundancy.py"), "leave-out", source, *files,
                                  "--without", *ids], capture_output=True, text=True)
            if got.returncode:
                sys.exit(f"redundancy.py failed for {source}; the ledger is unchanged: {(got.stdout + got.stderr)[-1500:]}")
            results[source] = json.loads(got.stdout)
        for source, res in results.items():
            for k in by_source[source]:
                tests[k]["evidence"] = {"lost": res["lost"], "inconclusive": res["inconclusive"], "msi": res["msi"]}
                if not res["lost"] and not res["inconclusive"]:
                    transition(tests[k], "proposed", "evidence")
        save(ledger)
        write_verifier_input(RUNS / a.run, ledger)


# ---- report ----------------------------------------------------------------------------------------------

def render(manifest: dict, summary: dict, ledger: dict) -> str:
    rows = {k: ledger["tests"].get(k, {"status": "open"}) for k in manifest["selected"]}
    status = {k: r["status"] for k, r in rows.items()}
    n = lambda *names: sum(s in names for s in status.values())  # noqa: E731
    unreviewed = n("open")
    header = ", ".join([f"methods: {manifest['methods_in_scope']}", f"leads: {len(rows)}",
                        f"reviewed: {len(rows) - unreviewed}", f"kept: {n('kept')}", f"proposed: {n('proposed')}",
                        f"needs evidence: {n('needs_evidence')}", f"verified: {n('verified')}",
                        f"disputed: {n('disputed')}", f"unreviewed: {unreviewed}"])
    out = [header, "", f"{manifest['methods_timed']} of {manifest['methods_in_scope']} methods timed"]
    out += [f"- JUnit {s['path']}: CI run {s['ci_run_id']}, {s['conclusion']}" for s in manifest["junit_sources"]]
    out += ["", "Leads are listed in order of `priority`: the prior low-value rate times seconds per run. It orders the review and says nothing about value."]

    def section(title: str, lines: list[str]) -> None:
        out.extend(["", f"## {title}", "", *(lines or ["None."])])

    def line(k: str, extra: str = "") -> str:
        return f"- `{k}` ({status[k]}){extra}"

    def destinations(r: dict) -> str:
        found = [o.get("destination") for o in r.get("obligations") or []]
        return f" Obligation goes to: {'; '.join(map(str, found))}." if found else ""

    def saving(r: dict) -> str:
        if r.get("verdict") != "cheapen":
            return ""
        measured = OBSERVER_SAVING if r["lever"] == "observers" else FIXTURE_SAVING.get(r.get("helper"))
        if measured is None:
            return f" Saving: not measured for {r.get('helper') or 'this helper'}."
        return f" Saving (estimate, source: {CHEAPEN_SOURCE}): {measured}."

    section("Proposals", [line(k, f": {rows[k].get('verdict')}. {rows[k].get('why', '')}{destinations(rows[k])}{saving(rows[k])}") for k in rows
                          if status[k] in ("proposed", "verified", "accepted", "rejected")])
    clusters = {}
    for k, r in rows.items():
        if "cross_file_template" in r.get("findings", []) and r.get("cluster"):
            clusters.setdefault(r["cluster"]["id"], []).append(k)
    section("Templates and database-free files",
            [f"- cluster {c}: {', '.join(f'`{k}`' for k in ks)}" for c, ks in clusters.items()]
            + [f"- `{f['file']}`: {f['methods']} methods, {f['seconds']} s" for f in summary.get("db_free_files", [])])
    section("Kept on purpose", [line(k) for k in rows if status[k] == "kept"])
    section("Disputed", [line(k, f": {rows[k].get('verifier', {}).get('reason', '')}") for k in rows if status[k] == "disputed"])
    settled = []
    for k, r in rows.items():
        if status[k] == "open":
            settled.append(f"- `{k}` (unreviewed)")
        elif status[k] == "needs_evidence":
            ev = r.get("evidence", {})
            settled.append(line(k, f": lost {ev.get('lost') or 'none'}" + (f", inconclusive: {ev['inconclusive']}" if ev.get("inconclusive") else "")))
    section("Not settled", settled)
    return "\n".join(out) + "\n"


def cmd_report(a) -> None:
    run = RUNS / a.run
    if not (run / "manifest.json").exists():
        sys.exit(f"no run {a.run} under {RUNS}")
    with locked():
        text = render(json.loads((run / "manifest.json").read_text()), json.loads((run / "summary.json").read_text()), load())
    (run / "report.md").write_text(text)
    print(run / "report.md")


# ---- decide ----------------------------------------------------------------------------------------------

def cmd_decide(a) -> None:
    with locked():
        ledger = load()
        row = ledger["tests"].get(a.test)
        if row is None:
            sys.exit(f"{a.test} is not a ledger row; the ledger is unchanged")
        if row["status"] not in ("verified", "disputed"):
            sys.exit(f"{a.test} is {row['status']}, not verified or disputed; the ledger is unchanged")
        row["decision"] = {"outcome": a.outcome, "note": a.note, "date": date.today().isoformat()}
        transition(row, "accepted" if a.outcome == "accept" else "rejected", "decide")
        save(ledger)


def main() -> None:
    ap = argparse.ArgumentParser()
    sub = ap.add_subparsers(dest="cmd", required=True)
    s = sub.add_parser("start")
    s.add_argument("scope")
    s.add_argument("--junit", nargs="*", default=[], help="JUnit reports with per-test time")
    s.add_argument("--junit-source", nargs=3, action="append", default=[], metavar=("FILE", "CI_RUN_ID", "CONCLUSION"))
    s.add_argument("--limit", type=int, default=40)
    s.add_argument("--batch", type=int, default=15)
    r = sub.add_parser("record")
    r.add_argument("run")
    r.add_argument("path", nargs="?")
    r.add_argument("--verifier", action="store_true")
    for name in ("evidence", "report"):
        sub.add_parser(name).add_argument("run")
    d = sub.add_parser("decide")
    d.add_argument("test")
    d.add_argument("outcome", choices=("accept", "reject"))
    d.add_argument("note")
    a = ap.parse_args()
    {"start": cmd_start, "record": cmd_record, "evidence": cmd_evidence, "report": cmd_report, "decide": cmd_decide}[a.cmd](a)


if __name__ == "__main__":
    main()
