#!/usr/bin/env python3
"""px-cover's ledger and file surgery. Run from the px-torre-core root; edits go through tests.php in the container.

    loop.py deps      <RUN> <source.php>                  collaborators, models, factories, helpers, fakes -> RUN/deps.json
    loop.py dedup     <RUN> <candidate.php>...            drop candidates identical to a rejected, existing or sibling test
    loop.py snapshot  <RUN> <candidate.php>...            keep a copy before the Fixer edits
    loop.py record    <RUN> <round result.json>           ledger update, prune rejected methods, roll back a harmful fix
    loop.py mark      <RUN> <Class::method> <status> <reason>   validator drop or fixer possible-bug: record and remove
    loop.py integrate <RUN> <destination.php>             move accepted methods into the destination, delete tests/PxCover
"""

import json
import shutil
import sys
from pathlib import Path

import check

CANDIDATES = Path("tests/PxCover")
MAX_FAILURES = 3  # the first failure plus two Fixer attempts
REMOVED = {"no_new_kills", "skipped", "frozen", "duplicate", "dropped", "possible-bug"}


def next_row(row: dict, result_status: str) -> tuple[dict, bool]:
    """New ledger row for one method after a check round, and whether to delete it from its file."""
    row = {**row}
    if result_status == "unscored":
        return row, False
    if result_status == "accepted":
        row.update(status="accepted", accepted_once=True, reason=None)
        return row, False
    if result_status == "failing":
        row["attempts"] = row.get("attempts", 0) + 1
        if row["attempts"] >= MAX_FAILURES:
            row.update(status="frozen", reason=f"still failing after {MAX_FAILURES - 1} fixes")
            return row, True
        row["status"] = "failing"
        return row, False
    # Kill credit goes to whichever test fails first in a mutant run, and that order shifts between
    # rounds, so a method proven once keeps its place.
    if row.get("accepted_once"):
        row["status"] = "accepted"
        return row, False
    row.update(status=result_status, reason={"no_new_kills": "kills no mutant the existing tests miss",
                                             "skipped": "skipped"}[result_status])
    return row, True


def duplicates(candidates: dict[str, list[dict]], ledger: dict, existing: set[str]) -> list[tuple[str, str, str]]:
    """(file, method, reason) for candidate tests whose body and data repeat one already rejected, already in the
    destination, or already written by a sibling candidate."""
    rejected = {r["hash"]: m for m, r in ledger.items() if r.get("status") in REMOVED and r.get("hash")}
    seen: dict[str, str] = {}
    out = []
    for file, methods in candidates.items():
        for m in methods:
            if not m["test"]:
                continue
            h, mid = m["hash"], f"{class_of(file)}::{m['name']}"
            if h in existing:
                out.append((file, m["name"], "same as a test already in the destination"))
            elif h in rejected:
                out.append((file, m["name"], f"same as {rejected[h]}, rejected before"))
            elif h in seen:
                out.append((file, m["name"], f"same as {seen[h]}"))
            else:
                seen[h] = mid
    return out


def merge_targets(names: list[str], candidate: list[dict], destination: list[dict]) -> dict[str, str]:
    """Accepted candidates whose body is an existing destination test fed by a provider: their cases go into
    that provider instead of a copy of the test."""
    dest = {m["body_hash"]: m["name"] for m in destination if m["test"] and m["providers"]}
    return {m["name"]: dest[m["body_hash"]] for m in candidate
            if m["name"] in names and m["providers"] and m["body_hash"] in dest}


def class_of(test_file: str) -> str:
    """PSR-4 'Tests\\' => 'tests/'."""
    return "Tests\\" + str(Path(test_file).relative_to("tests").with_suffix("")).replace("/", "\\")


def file_of(method_id: str) -> str:
    return "tests/" + method_id.split("::")[0][len("Tests\\"):].replace("\\", "/") + ".php"


def php(*args: str) -> dict | list:
    helper = check.STATE / "tests.php"
    helper.parent.mkdir(parents=True, exist_ok=True)
    shutil.copy(Path(__file__).with_name("tests.php"), helper)
    got = check.run(["php", check.container_path(str(helper)), *args])
    if got.returncode:
        sys.exit(f"tests.php {args[0]} failed: {got.stderr.strip() or got.stdout.strip()}")
    return json.loads(got.stdout)


def load(run: Path) -> dict:
    f = run / "ledger.json"
    return json.loads(f.read_text()) if f.exists() else {}


def save(run: Path, ledger: dict) -> None:
    (run / "ledger.json").write_text(json.dumps(ledger, indent=1, ensure_ascii=False))


def remove(by_file: dict[str, list[str]]) -> None:
    for file, names in by_file.items():
        if Path(file).exists() and names:
            php("remove", file, *names)
            if not [m for m in php("list", file) if m["test"]]:
                Path(file).unlink()


def cmd_dedup(run: Path, files: list[str]) -> dict:
    ledger = load(run)
    target_map = run / "target-map.json"
    dest = json.loads(target_map.read_text()).get("destination") if target_map.exists() else None
    existing = {m["hash"] for m in php("list", dest)} if dest and Path(dest).exists() else set()
    found = duplicates({f: php("list", f) for f in files}, ledger, existing)
    by_file: dict[str, list[str]] = {}
    for file, name, reason in found:
        by_file.setdefault(file, []).append(name)
        ledger[f"{class_of(file)}::{name}"] = {"file": file, "status": "duplicate", "reason": reason}
    remove(by_file)
    save(run, ledger)
    return {"removed": [f"{class_of(f)}::{n}: {r}" for f, n, r in found]}


def cmd_snapshot(run: Path, files: list[str]) -> dict:
    (run / "snapshots").mkdir(parents=True, exist_ok=True)
    for f in files:
        shutil.copy(f, run / "snapshots" / Path(f).name)
    return {"snapshots": files}


def cmd_record(run: Path, result_file: str) -> dict:
    result = json.loads(Path(result_file).read_text())
    ledger = load(run)
    ours = {mid: r for mid, r in result["methods"].items() if mid.startswith("Tests\\PxCover\\")}

    # Do no harm: a fix that breaks a test that had passed is undone whole, and the round is rerun.
    harmed = {file_of(mid) for mid, r in ours.items()
              if r["status"] == "failing" and ledger.get(mid, {}).get("accepted_once")}
    restored = []
    for f in sorted(harmed):
        snap = run / "snapshots" / Path(f).name
        if snap.exists():
            shutil.copy(snap, f)
            restored.append(f)

    hashes = {f: {m["name"]: m["hash"] for m in php("list", f)} for f in {file_of(m) for m in ours}
              if Path(f).exists() and f not in restored}
    by_file: dict[str, list[str]] = {}
    for mid, r in ours.items():
        f = file_of(mid)
        if f in restored or f not in hashes:
            continue
        name = mid.split("::")[1]
        row, drop = next_row(ledger.get(mid, {"file": f}), r["status"])
        row.update(hash=hashes[f].get(name), new_kills=r["new_kills"], new_lines=len(r["new_lines"]),
                   failure=r["failure"] if r["status"] == "failing" else None)
        ledger[mid] = row
        if drop:
            by_file.setdefault(f, []).append(name)
    remove(by_file)
    save(run, ledger)
    return {
        "restored": restored,
        "accepted": [m for m, r in ledger.items() if r.get("status") == "accepted"],
        "failing": {m: r["failure"] for m, r in ledger.items() if r.get("status") == "failing"},
        "removed": {f"{class_of(f)}::{n}": ledger[f"{class_of(f)}::{n}"]["reason"]
                    for f, names in by_file.items() for n in names},
    }


def cmd_mark(run: Path, method_id: str, status: str, reason: str) -> dict:
    if status not in {"dropped", "possible-bug"}:
        sys.exit("mark takes dropped or possible-bug")
    ledger = load(run)
    ledger[method_id] = {**ledger.get(method_id, {"file": file_of(method_id)}), "status": status, "reason": reason}
    if status == "possible-bug":
        # The test is the evidence for the report; keep a copy before it leaves the candidate file.
        (run / "possible-bugs").mkdir(exist_ok=True)
        shutil.copy(file_of(method_id), run / "possible-bugs" / f"{method_id.split(chr(92))[-1].replace('::', '__')}.php")
    remove({file_of(method_id): [method_id.split("::")[1]]})
    save(run, ledger)
    return {method_id: status}


def cmd_integrate(run: Path, destination: str) -> dict:
    ledger = load(run)
    keep: dict[str, list[str]] = {}
    for mid, r in ledger.items():
        if r.get("status") == "accepted" and Path(file_of(mid)).exists():
            keep.setdefault(file_of(mid), []).append(mid.split("::")[1])
    if not keep:
        return {"moved": [], "destination": destination}
    dest = Path(destination)
    if not dest.exists():
        first = next(iter(keep))
        text = Path(first).read_text()
        text = text.replace("namespace Tests\\PxCover;", f"namespace {class_of(destination).rsplit(chr(92), 1)[0]};", 1)
        text = text.replace(f"class {Path(first).stem} ", f"class {dest.stem} ", 1)
        dest.parent.mkdir(parents=True, exist_ok=True)
        dest.write_text(text)
        unwanted = [m["name"] for m in php("list", destination) if m["test"] and m["name"] not in keep.pop(first)]
        if unwanted:
            php("remove", destination, *unwanted)
    moved, merged = [], []
    for f, names in keep.items():
        into = merge_targets(names, php("list", f), php("list", destination))
        for name, dest_method in into.items():
            php("merge", f, name, destination, dest_method)
            merged.append(f"{name} -> cases of {dest_method}")
        rest = [n for n in names if n not in into]
        if rest:
            moved += php("move", f, destination, *rest)["moved"]
    shutil.rmtree(CANDIDATES)
    return {"moved": moved, "merged": merged, "destination": destination}


def main() -> None:
    if len(sys.argv) < 3:
        sys.exit(__doc__)
    cmd, run, rest = sys.argv[1], Path(sys.argv[2]), sys.argv[3:]
    run.mkdir(parents=True, exist_ok=True)
    if cmd == "deps":
        out = php("deps", rest[0])
        (run / "deps.json").write_text(json.dumps(out, indent=1))
    elif cmd == "dedup":
        out = cmd_dedup(run, rest)
    elif cmd == "snapshot":
        out = cmd_snapshot(run, rest)
    elif cmd == "record":
        out = cmd_record(run, rest[0])
    elif cmd == "mark":
        out = cmd_mark(run, *rest)
    elif cmd == "integrate":
        out = cmd_integrate(run, rest[0])
    else:
        sys.exit(__doc__)
    print(json.dumps(out, indent=1, ensure_ascii=False))


if __name__ == "__main__":
    main()
