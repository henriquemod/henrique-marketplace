#!/usr/bin/env python3
"""Proof that scan.php lists the fixture helpers a test builds and whether its class disables model observers.

Run from px-torre-core's root, the same way audit.py runs scan.php (so DEBLOAT_EXEC applies):

    DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 scan_check.py

Writes two fixture test classes under storage/coverage/debloat/, which the container mounts and git ignores,
scans them and removes them. Exits 0 when every fact holds, 1 when one does not.
"""

import os
import shutil
import sys
from pathlib import Path

sys.path.insert(0, str(Path(__file__).resolve().parent))
import audit  # noqa: E402

FIXTURE = """<?php
namespace ScanCheck;

use Tests\\TestCase;
{use_trait}
class {name} extends TestCase
{{
    {trait_line}
    protected function setUp(): void
    {{
        parent::setUp();
        $this->createFreight();
    }}

    public function test_it_pays_the_driver(): void
    {{
        $mock = $this->createMock(\\stdClass::class);
        $this->createDriver();
        $this->assertSame(1, 1);
    }}
}}
"""


def main() -> None:
    folder = audit.STATE / f"scan-check-{os.getpid()}"  # relative: the container resolves it from its own root
    folder.mkdir(parents=True, exist_ok=True)
    try:
        plain, traited = folder / "PlainTest.php", folder / "TraitedTest.php"
        plain.write_text(FIXTURE.format(name="PlainTest", use_trait="", trait_line=""))
        traited.write_text(FIXTURE.format(name="TraitedTest", use_trait="use Tests\\Traits\\DisableModelObserver;\n",
                                          trait_line="use DisableModelObserver;"))
        rows = {r["file"]: r for r in audit.run_scan([str(plain), str(traited)])}
    finally:
        shutil.rmtree(folder, ignore_errors=True)

    expected = {
        str(plain): {"creates": ["createDriver"], "setup_creates": ["createFreight"], "observer_trait": False},
        str(traited): {"creates": ["createDriver"], "setup_creates": ["createFreight"], "observer_trait": True},
    }
    failed = [f"{Path(f).name}: {k} is {rows.get(f, {}).get(k)!r}, expected {want!r}"
              for f, facts in expected.items() for k, want in facts.items() if rows.get(f, {}).get(k) != want]
    if failed:
        sys.exit("scan_check FAILED\n" + "\n".join(failed))
    print("scan_check ok: body helpers, setUp helpers and the observer trait read as expected on 2 fixtures")


if __name__ == "__main__":
    main()
