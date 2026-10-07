#!/usr/bin/env python3
"""Proof that scan.php lists the fixture helpers a test builds, whether its class disables model observers, and the
facts php-speed folds and trims by: assert_calls, entry_points, setup_props, reads_props, sleeps and provider_keys.

Run from px-torre-core's root, the same way audit.py runs scan.php (so DEBLOAT_EXEC applies):

    DEBLOAT_EXEC='docker exec -i -u 1000:1000 -e HOME=/tmp -w /var/www/html px-app' python3 scan_check.py

Creates temporary fixtures under git-ignored storage/coverage/debloat/.
Run from the mounted checkout; the app container must see those files.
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
        $this->assertEquals(2, $n, message: 'named');
        $this->assertDatabaseHas('freights', ['id' => 1]);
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

    public function test_interpolated_query(): void
    {
        $this->getJson("/api/freights?filter[operation]={$op->id}")->assertStatus(422);
    }

    public function test_concatenated_query(): void
    {
        $this->getJson('/api/freights?filter[operation]=' . $op->id)->assertStatus(  422  );
    }

    public function test_concatenated_literal_path(): void
    {
        $this->getJson('/api/' . 'freights' . '?filter[operation]=' . $op->id);
    }

    public function test_interpolated_path(): void
    {
        $this->getJson("/api/{$route}?filter[operation]=1");
    }

    public function test_concatenated_path(): void
    {
        $this->getJson('/api/' . $route . '?filter[operation]=1');
    }

    public function test_variable_path(): void
    {
        $this->getJson($route);
    }

    public function test_response_with_double_space(): void
    {
        $this->getJson('/api/freights')->assertSee('a  b');
    }

    public function test_response_with_single_space(): void
    {
        $this->getJson('/api/freights')->assertSee('a b');
    }

    private function helper(): void
    {
        $this->user;
    }
}
"""

HELPERS = """<?php
namespace ScanCheck;

class HelperTest extends \\Tests\\TestCase
{
    private string $listEndpoint = '/api/summary';
    private string $otherEndpoint = '/api/other';
    private string $mutableEndpoint = '/api/initial';

    protected function setUp(): void
    {
        parent::setUp();
        $this->prepareCompany();
    }

    private function prepareCompany(): void
    {
        Company::factory()->create();
    }

    public function test_summary(): void
    {
        $this->get_summary()->assertOk();
    }

    private function get_summary()
    {
        return $this->load_summary(false);
    }

    private function load_summary(bool $retry)
    {
        if ($retry) {
            return $this->get_summary();
        }
        return $this->getJson('/api/summary');
    }

    public function test_persists(): void
    {
        $this->prepareCompany();
    }

    public function test_pure(): void
    {
        $this->assertSame(1, 1);
    }

    private function authGet(string $url)
    {
        return $this->withHeaders([])->getJson($url);
    }

    public function test_helper_query_routes(): void
    {
        $this->authGet($this->listEndpoint . '?filter[phase]=nope')->assertStatus(422);
        $this->authGet($this->listEndpoint . '?filter[status]=999')->assertStatus(422);
    }

    public function test_helper_calls_two_routes(): void
    {
        $this->authGet($this->listEndpoint);
        $this->authGet(url: $this->otherEndpoint);
    }

    public function test_mutable_endpoint(): void
    {
        $this->mutableEndpoint = $dynamic;
        $this->authGet($this->mutableEndpoint);
    }

    private function transformedGet(string $url)
    {
        $url .= $dynamic;
        return $this->getJson($url);
    }

    public function test_reassigned_helper_argument(): void
    {
        $this->transformedGet($this->listEndpoint);
    }
}
"""

FACT_EXPECTED = {
    "test_labelled": {
        "assert_calls": [{"name": "assertSame", "on": "this", "message": True, "text": "$this->assertSame(1, $n, 'one is one')",
                          "signature": "assertSame(1, $n, 'one is one')", "bare": "assertSame(1, $n)"},
                         {"name": "assertTrue", "on": "this", "message": False, "text": "$this->assertTrue(true)", "signature": "assertTrue(true)",
                          "bare": "assertTrue(true)"},
                         {"name": "assertOk", "on": "other", "message": None, "text": "$response->assertOk()", "signature": "assertOk()",
                          "bare": "assertOk()"},
                         {"name": "assertEquals", "on": "this", "message": True, "text": "$this->assertEquals(2, $n, message: 'named')",
                          "signature": "assertEquals(2, $n, message: 'named')", "bare": "assertEquals(2, $n)"},
                         {"name": "assertDatabaseHas", "on": "this", "message": None,
                          "text": "$this->assertDatabaseHas('freights', ['id' => 1])",
                          "signature": "assertDatabaseHas('freights', ['id' => 1])", "bare": "assertDatabaseHas('freights', ['id' => 1])"}],
        "entry_points": ["GET /api/freights"],
        "setup_props": ["company", "user"],
        "reads_props": ["user"],
        "sleeps": False,
        "provider_keys": True,
    },
    "test_sleeps": {"entry_points": ["POST /api/freights", "BrazilianPhoneHelper::canonicalize"], "reads_props": [],
                    "sleeps": True, "provider_keys": False},
    "test_no_provider": {"sleeps": True, "provider_keys": None, "assert_calls": []},
    "test_interpolated_query": {"entry_points": ["GET /api/freights"]},
    "test_concatenated_query": {"entry_points": ["GET /api/freights"]},
    "test_concatenated_literal_path": {"entry_points": ["GET /api/freights"]},
    "test_interpolated_path": {"entry_points": ["GET ?"]},
    "test_concatenated_path": {"entry_points": ["GET ?"]},
    "test_variable_path": {"entry_points": ["GET ?"]},
    "test_summary": {"http": 1, "db": True, "setup_db": True, "entry_points": ["GET /api/summary"]},
    "test_persists": {"http": 0, "db": True, "setup_db": True},
    "test_pure": {"http": 0, "db": False, "setup_db": True},
    "test_helper_query_routes": {"entry_points": ["GET /api/summary"]},
    "test_helper_calls_two_routes": {"entry_points": ["GET /api/summary", "GET /api/other"]},
    "test_mutable_endpoint": {"entry_points": ["GET ?"]},
    "test_reassigned_helper_argument": {"entry_points": ["GET ?"]},
}


def main() -> None:
    folder = audit.STATE / f"scan-check-{os.getpid()}"  # relative: the container resolves it from its own root
    folder.mkdir(parents=True, exist_ok=True)
    try:
        plain, traited, facts = folder / "PlainTest.php", folder / "TraitedTest.php", folder / "BrazilianPhoneHelperTest.php"
        helpers = folder / "HelperTest.php"
        facts.write_text(FACTS)
        helpers.write_text(HELPERS)
        plain.write_text(FIXTURE.format(name="PlainTest", use_trait="", trait_line=""))
        traited.write_text(FIXTURE.format(name="TraitedTest", use_trait="use Tests\\Traits\\DisableModelObserver;\n",
                                          trait_line="use DisableModelObserver;"))
        scanned = audit.run_scan([str(plain), str(traited), str(facts), str(helpers)])
        rows = {r["file"]: r for r in scanned}
        by_method = {r["method"]: r for r in scanned if r["file"] in (str(facts), str(helpers))}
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
    signatures = [[x.get("signature") for x in by_method[m]["assert_calls"]]
                  for m in ("test_interpolated_query", "test_concatenated_query")]
    if signatures != [["assertStatus(422)"], ["assertStatus(422)"]]:
        failed.append(f"chained response assertions have different signatures: {signatures}")
    else:
        print("ok response assertion signatures exclude the request chain")
    spaced = [[x.get("signature") for x in by_method[m]["assert_calls"]]
              for m in ("test_response_with_double_space", "test_response_with_single_space")]
    if spaced != [["assertSee('a  b')"], ["assertSee('a b')"]]:
        failed.append(f"response assertion signatures changed whitespace inside an argument: {spaced}")
    else:
        print("ok response assertion signatures preserve whitespace inside arguments")
    if failed:
        sys.exit("scan_check FAILED\n" + "\n".join(failed))
    print("scan_check ok: helpers, setup, routes and assertion signatures read as expected on 4 fixtures")


if __name__ == "__main__":
    main()
