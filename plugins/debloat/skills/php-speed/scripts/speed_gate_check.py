#!/usr/bin/env python3
"""Proof that speed.py's gate runs for real: Infection on both sides, lost kills, an outcome, and a checkout left
as it was. Run from px-torre-core's root, on a clean tree:

    DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' \\
    PX_COVER_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 speed_gate_check.py

It ships one `move` candidate: test_canonicaliza_telefone leaves tests/Unit/BrazilianPhoneHelperTest.php for a new
tests/Unit/BrazilianPhoneHelperCanonicalizeTest.php on PHPUnit\\Framework\\TestCase. It applies the candidate as the
squeezer would, gates it, then switches back and deletes the branch and the run folder whatever the outcome.
Exits 0 when every claim holds, 1 when one does not. Takes a few minutes: two Infection runs.
"""

import json
import re
import shutil
import subprocess
import sys
from pathlib import Path

SPEED = Path(__file__).resolve().with_name("speed.py")
TARGET = "tests/Unit/BrazilianPhoneHelperTest.php"
NEW = "tests/Unit/BrazilianPhoneHelperCanonicalizeTest.php"
SOURCE = "app/PHP8/Helpers/BrazilianPhoneHelper.php"
SLUG = "brazilian-phone-helper-test"
BRANCH = f"debloat/speed-{SLUG}"
RUN = Path("storage/coverage/debloat/speed") / SLUG
CANDIDATE = {"lever": "move", "tests": [f"{TARGET}::test_canonicaliza_telefone"],
             "replacements": [f"{NEW}::test_canonicaliza_telefone"],
             "why": "pure logic: canonicalize() needs no database, so the cases need no Laravel boot"}
MOVED = r'''    /**
     * @dataProvider casosDeCanonicalizacao
     */
    public function test_canonicaliza_telefone(?string $entrada, string $esperado): void {
        $this->assertSame($esperado, BrazilianPhoneHelper::canonicalize($entrada));
    }

'''
NEW_FILE = r'''<?php

namespace Tests\Unit;

use App\PHP8\Helpers\BrazilianPhoneHelper;
use PHPUnit\Framework\Attributes\DataProviderExternal;
use PHPUnit\Framework\TestCase;

class BrazilianPhoneHelperCanonicalizeTest extends TestCase {
    #[DataProviderExternal(BrazilianPhoneHelperTest::class, 'casosDeCanonicalizacao')]
    public function test_canonicaliza_telefone(?string $entrada, string $esperado): void {
        $this->assertSame($esperado, BrazilianPhoneHelper::canonicalize($entrada));
    }
}
'''


def git(*args: str) -> str:
    return subprocess.run(["git", *args], capture_output=True, text=True, check=True).stdout


def speed(*args: str) -> subprocess.CompletedProcess:
    got = subprocess.run([sys.executable, str(SPEED), *args], capture_output=True, text=True)
    print(got.stdout + got.stderr, end="", flush=True)
    return got


def main() -> None:
    if not Path(TARGET).exists() or git("status", "--porcelain", "--untracked-files=no").strip():
        sys.exit("run from a clean px-torre-core checkout")
    if git("branch", "--list", BRANCH).strip():
        sys.exit(f"{BRANCH} already exists; delete it first")
    home = git("branch", "--show-current").strip()
    failed = []
    try:
        if speed("start", TARGET).returncode:
            sys.exit("speed.py start failed")
        proposal = RUN / "gate-check-candidate.json"
        proposal.write_text(json.dumps({"candidates": [CANDIDATE]}))
        if speed("propose", SLUG, str(proposal)).returncode:
            sys.exit("speed.py propose failed")
        cid = next(c["id"] for c in json.loads((RUN / "run.json").read_text())["candidates"]
                   if c.get("replacements") == CANDIDATE["replacements"])
        text = Path(TARGET).read_text()
        if MOVED not in text:
            sys.exit(f"{TARGET} no longer holds test_canonicaliza_telefone as shipped")
        Path(TARGET).write_text(text.replace(MOVED, ""))
        Path(NEW).write_text(NEW_FILE)

        gate = speed("gate", SLUG, cid)
        c = next(x for x in json.loads((RUN / "run.json").read_text())["candidates"] if x["id"] == cid)
        mutation = (c.get("numbers") or {}).get("mutation") or {}
        sides = [RUN / "mutation" / side / "infection.json" for side in ("r", "n")]
        if gate.returncode:
            failed.append(f"gate exited {gate.returncode}")
        if mutation.get("sources") != [SOURCE]:
            failed.append(f"the gate mutated {mutation.get('sources')}, expected [{SOURCE}]")
        missing = [str(p) for p in sides if not p.exists()]
        if missing:
            failed.append(f"Infection did not run on both sides: no {', '.join(missing)}")
        if not mutation.get("killed_r"):
            failed.append("the removed test killed no mutant, so an empty lost list proves nothing")
        if not re.search(r"^lost kills: ", gate.stdout, re.M):
            failed.append("the gate printed no lost kills")
        if not re.search(rf"^{cid} move: (accepted|rejected)", gate.stdout, re.M) or c["status"] is None:
            failed.append("the gate printed no outcome")
    finally:
        restore = subprocess.run(["git", "status", "--porcelain", "--untracked-files=no"], capture_output=True, text=True).stdout
        if restore.strip():
            git("checkout", "-q", "--", ".")
        Path(NEW).unlink(missing_ok=True)
        git("switch", "-q", home)
        if git("branch", "--list", BRANCH).strip():
            git("branch", "-q", "-D", BRANCH)
        shutil.rmtree(RUN, ignore_errors=True)
    if git("branch", "--show-current").strip() != home:
        failed.append(f"the checkout is not back on {home}")
    if git("branch", "--list", "debloat/speed-*").strip():
        failed.append("a debloat/speed-* branch is left behind")
    if failed:
        sys.exit("speed_gate_check FAILED\n" + "\n".join(f"- {f}" for f in failed))
    print(f"speed_gate_check ok: {c['status']}, Infection ran on both sides over {SOURCE} (killed by the removed test "
          f"{mutation['killed_r']}, by the moved one {mutation['killed_n']}), checkout back on {home}")


if __name__ == "__main__":
    main()
