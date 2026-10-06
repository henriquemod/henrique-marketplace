#!/usr/bin/env python3
"""Proof that scan.php lists the fixture helpers a test builds, whether its class disables model observers, and the
facts php-speed folds and trims by: assert_calls, entry_points, setup_props, reads_props, sleeps and provider_keys.

Run from px-torre-core's root, the same way audit.py runs scan.php (so DEBLOAT_EXEC applies):

    DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 scan_check.py

Writes three fixture test classes under storage/coverage/debloat/, which the container mounts and git ignores,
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

FACTS = """<?php
namespace ScanCheck;

use App\\PHP8\\Helpers\\BrazilianPhoneHelper;
use Tests\\TestCase;

class BrazilianPhoneHelperTest extends TestCase
{
    private $company;
    private $user;

    protected function setUp(): void
    {
        parent::setUp();
        $this->company = $this->createCompany();
        $this->user = 1;
    }

    public static function named(): array
    {
        return ['first rule' => [1], 'second rule' => [2]];
    }

    public static function unnamed(): array
    {
        return [[1], 'named' => [2]];
    }

    /** @dataProvider named */
    public function test_labelled(int $n): void
    {
        $response = $this->getJson('/api/freights?status=1');
        $this->assertSame(1, $n, 'one is one');
        $this->assertTrue(true);
        $response->assertOk();
        $this->helper();
    }

    /** @dataProvider unnamed */
    public function test_sleeps(int $n): void
    {
        usleep(10);
        $this->post('/api/freights');
        BrazilianPhoneHelper::canonicalize('1');
    }

    public function test_no_provider(): void
    {
        sleep(0);
    }

    public function test_twin_one(): void
    {
        $alpha = 'x';
        $this->assertSame(1, $alpha);
    }

    public function test_twin_two(): void
    {
        $beta = "y";
        $this->assertSame(2.5, $beta);
    }

    private function helper(): void
    {
        $this->user;
    }
}
"""

FACT_EXPECTED = {
    "test_labelled": {
        "assert_calls": [{"name": "assertSame", "on": "this", "message": True, "text": "$this->assertSame(1, $n, 'one is one')"},
                         {"name": "assertTrue", "on": "this", "message": False, "text": "$this->assertTrue(true)"},
                         {"name": "assertOk", "on": "other", "message": None, "text": "$response->assertOk()"}],
        "entry_points": ["GET /api/freights"],
        "setup_props": ["company", "user"],
        "reads_props": ["user"],
        "sleeps": False,
        "provider_keys": True,
    },
    "test_sleeps": {"entry_points": ["POST /api/freights", "BrazilianPhoneHelper::canonicalize"], "reads_props": [],
                    "sleeps": True, "provider_keys": False},
    "test_no_provider": {"sleeps": True, "provider_keys": None, "assert_calls": []},
}


def main() -> None:
    folder = audit.STATE / f"scan-check-{os.getpid()}"  # relative: the container resolves it from its own root
    folder.mkdir(parents=True, exist_ok=True)
    try:
        plain, traited, facts = folder / "PlainTest.php", folder / "TraitedTest.php", folder / "BrazilianPhoneHelperTest.php"
        facts.write_text(FACTS)
        plain.write_text(FIXTURE.format(name="PlainTest", use_trait="", trait_line=""))
        traited.write_text(FIXTURE.format(name="TraitedTest", use_trait="use Tests\\Traits\\DisableModelObserver;\n",
                                          trait_line="use DisableModelObserver;"))
        scanned = audit.run_scan([str(plain), str(traited), str(facts)])
        rows = {r["file"]: r for r in scanned}
        by_method = {r["method"]: r for r in scanned if r["file"] == str(facts)}
    finally:
        shutil.rmtree(folder, ignore_errors=True)

    expected = {
        str(plain): {"creates": ["createDriver"], "setup_creates": ["createFreight"], "observer_trait": False},
        str(traited): {"creates": ["createDriver"], "setup_creates": ["createFreight"], "observer_trait": True},
    }
    failed = [f"{Path(f).name}: {k} is {rows.get(f, {}).get(k)!r}, expected {want!r}"
              for f, facts in expected.items() for k, want in facts.items() if rows.get(f, {}).get(k) != want]
    for m, facts_of in FACT_EXPECTED.items():
        for k, want in facts_of.items():
            got = by_method.get(m, {}).get(k)
            if got != want:
                failed.append(f"{m}: {k} is {got!r}, expected {want!r}")
            else:
                print(f"ok {m}: {k}")
    twins = [by_method.get(m, {}).get("struct_tokens") for m in ("test_twin_one", "test_twin_two")]
    if not twins[0] or twins[0] != twins[1] or "$V" not in twins[0] or "S" not in twins[0] or "N" not in twins[0]:
        failed.append(f"struct_tokens of bodies that differ only in a variable and literals differ: {twins}")
    else:
        print("ok test_twin_one, test_twin_two: struct_tokens match with $V, S and N")
    if failed:
        sys.exit("scan_check FAILED\n" + "\n".join(failed))
    print("scan_check ok: body helpers, setUp helpers, the observer trait and the six php-speed facts read as expected"
          " on 3 fixtures")


if __name__ == "__main__":
    main()
