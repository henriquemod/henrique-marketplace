<?php

namespace PxCover;

use Illuminate\Support\Facades\DB;

final class ParallelDatabaseProbeTest extends \Tests\TestCase {
    private string $baseDatabase;

    public function createApplication() {
        $app = parent::createApplication();
        $this->baseDatabase = $app['db']->connection()->getDatabaseName();

        return $app;
    }

    protected function refreshTestDatabase() {
        // Refuse shared-database setup before the parent migrates or seeds it.
        $this->assertSame(
            $this->baseDatabase . '_test_' . $_SERVER['TEST_TOKEN'],
            DB::connection()->getDatabaseName(),
            'Laravel did not isolate the Infection worker database',
        );
        parent::refreshTestDatabase();
    }

    public function test_database_is_prepared(): void {
        $this->assertTrue(DB::getSchemaBuilder()->hasTable('migrations'));
    }
}
