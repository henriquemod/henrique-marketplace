<?php
// Static facts about PHPUnit test methods, for debloat's php-test audit. Run inside the app
// container from the repo root:  php scan.php < list-of-test-files   (one path per line)
// Prints one JSON array: a row per test method. audit.py turns the facts into findings; this file
// only extracts them. Uses nikic/php-parser from the repo's own vendor.

require getcwd() . '/vendor/autoload.php';

use PhpParser\Node;
use PhpParser\Node\Expr;
use PhpParser\NodeFinder;
use PhpParser\NodeTraverser;
use PhpParser\NodeVisitor\NameResolver;
use PhpParser\ParserFactory;

const MOCK = ['mock', 'partialMock', 'spy', 'createMock', 'createStub', 'createPartialMock', 'getMockBuilder', 'createConfiguredMock'];
const EXPECT = ['shouldReceive', 'shouldNotReceive', 'shouldHaveReceived', 'shouldNotHaveReceived', 'expects', 'allows'];
const HTTP = ['get', 'post', 'put', 'patch', 'delete', 'json', 'call', 'getJson', 'postJson', 'putJson', 'patchJson', 'deleteJson', 'options', 'head'];
const DB = ['/^create/', '/^factory$/', '/^save/', '/^insert/', '/^seed/', '/^assertDatabase/', '/^assertModel/', '/^assertSoftDeleted$/'];
const STRUCT = ['getFillable', 'getCasts', 'getHidden', 'getTable', 'getKeyName', 'getGuarded', 'getDates'];
const RELATION = ['BelongsTo', 'HasMany', 'HasOne', 'BelongsToMany', 'MorphTo', 'MorphMany', 'MorphOne', 'HasManyThrough', 'HasOneThrough'];
const REFLECTION_FN = ['method_exists', 'property_exists', 'class_exists', 'file_get_contents', 'get_class_methods'];
const VERIFIES = '/^(assert|expect|should)/';
// Inherited $this-> calls that only build or drive the test. Any other inherited call may assert,
// so it counts as delegated rather than risk calling a test assertion-free.
const DRIVES = '/^(create|make|get|post|put|patch|delete|json|call|acting|authenticate|mock|partialMock|spy|with|travel|freeze|seed|refresh|fake|instance|app|setUp|be|from|follow|handle|artisan|dispatch|mark)/i';

function name_of(?Node $n): ?string {
    if ($n instanceof Node\Name || $n instanceof Node\Identifier) {
        return $n->toString();
    }
    $name = $n?->name ?? null;
    return $name instanceof Node\Identifier || $name instanceof Node\Name ? $name->toString() : null;
}

function is_test(Node\Stmt\ClassMethod $m): bool {
    if (!$m->isPublic() || $m->isStatic()) {
        return false;
    }
    if (str_starts_with($m->name->toString(), 'test')) {
        return true;
    }
    foreach ($m->attrGroups as $g) {
        foreach ($g->attrs as $a) {
            if (str_ends_with($a->name->toString(), 'Test')) {
                return true;
            }
        }
    }
    return str_contains($m->getDocComment()?->getText() ?? '', '@test');
}

function providers(Node\Stmt\ClassMethod $m): array {
    $names = [];
    foreach ($m->attrGroups as $g) {
        foreach ($g->attrs as $a) {
            if (str_ends_with($a->name->toString(), 'DataProvider') && isset($a->args[0])
                && $a->args[0]->value instanceof Node\Scalar\String_) {
                $names[] = $a->args[0]->value->value;
            }
        }
    }
    preg_match_all('/@dataProvider\s+(\w+)/', $m->getDocComment()?->getText() ?? '', $found);
    return array_values(array_unique([...$names, ...$found[1]]));
}

// Cases of a provider that returns an array literal or yields; null when it builds the data dynamically.
function case_count(?Node\Stmt\ClassMethod $p): ?int {
    if ($p === null) {
        return null;
    }
    $finder = new NodeFinder();
    $yields = count($finder->findInstanceOf($p->stmts ?? [], Expr\Yield_::class));
    if ($yields) {
        return $yields;
    }
    $return = $finder->findFirstInstanceOf($p->stmts ?? [], Node\Stmt\Return_::class);
    return $return?->expr instanceof Expr\Array_ ? count($return->expr->items) : null;
}

// Token streams of the body: exact (literals kept) and structural (variables, strings, numbers abstracted).
function shapes(string $code, Node\Stmt\ClassMethod $m): array {
    if ($m->stmts === null) {
        return [0, '', ''];
    }
    $from = $m->getStartFilePos();
    $body = substr($code, $from, $m->getEndFilePos() - $from + 1);
    $body = substr($body, strpos($body, '{'));
    $exact = $struct = [];
    foreach (token_get_all("<?php " . $body) as $t) {
        if (!is_array($t)) {
            $exact[] = $struct[] = $t;
            continue;
        }
        [$id, $text] = $t;
        if (in_array($id, [T_OPEN_TAG, T_WHITESPACE, T_COMMENT, T_DOC_COMMENT], true)) {
            continue;
        }
        $exact[] = $text;
        $struct[] = match ($id) {
            T_VARIABLE => '$V',
            T_CONSTANT_ENCAPSED_STRING, T_ENCAPSED_AND_WHITESPACE => 'S',
            T_LNUMBER, T_DNUMBER => 'N',
            default => $text,
        };
    }
    return [count($struct), sha1(implode(' ', $exact)), sha1(implode(' ', $struct))];
}

// What a method calls, asserts and builds. Shared by test methods and by setUp.
function facts(array $stmts, array $own, array $verifying): array {
    $f = ['asserts' => [], 'status' => [], 'true_true' => 0, 'mocks' => 0, 'expectations' => 0, 'http' => 0,
          'db' => false, 'no_assert_ok' => false, 'expect_exception' => false,
          'delegates' => false, 'route_registry' => false, 'eloquent_struct' => false, 'reflection' => false,
          'creates' => []];
    foreach ((new NodeFinder())->find($stmts, fn ($n) => $n instanceof Expr\MethodCall || $n instanceof Expr\StaticCall
        || $n instanceof Expr\NullsafeMethodCall || $n instanceof Expr\FuncCall || $n instanceof Expr\New_) as $call) {
        $name = name_of($call instanceof Expr\New_ ? $call->class : $call) ?? '';
        if ($call instanceof Expr\New_) {
            $f['reflection'] = $f['reflection'] || str_starts_with(ltrim($name, '\\'), 'Reflection');
            continue;
        }
        if ($call instanceof Expr\FuncCall) {
            $f['reflection'] = $f['reflection'] || in_array($name, REFLECTION_FN, true);
            if (str_starts_with($name, 'assert')) {
                $f['asserts'][] = $name;
            }
            continue;
        }
        $class = $call instanceof Expr\StaticCall ? name_of($call->class) : null;
        if (preg_match('/^(expects|doesntExpect)\w+/', $name)) {
            $f['asserts'][] = $name;  // artisan's expectsOutput, doesntExpectOutput, expectsQuestion
        }
        if (str_starts_with($name, 'assert')) {
            $f['asserts'][] = $name;
            $arg = $call->args[0]->value ?? null;
            if ($name === 'assertStatus' && $arg instanceof Node\Scalar\Int_) {
                $f['status'][] = $arg->value;
            }
            if ($name === 'assertTrue' && ($arg instanceof Expr\ConstFetch && strtolower($arg->name->toString()) === 'true'
                || $arg instanceof Node\Scalar\Int_ && $arg->value === 1)) {
                $f['true_true']++;
            }
            if ($name === 'assertInstanceOf' && $arg instanceof Expr\ClassConstFetch
                && in_array(basename(str_replace('\\', '/', name_of($arg->class) ?? '')), RELATION, true)) {
                $f['eloquent_struct'] = true;
            }
        }
        if (str_starts_with($name, 'expectException')) {
            $f['expect_exception'] = true;
        }
        if ($name === 'expectNotToPerformAssertions') {
            $f['no_assert_ok'] = true;
        }
        if (in_array($name, MOCK, true) || $class === 'Mockery' && in_array($name, ['mock', 'spy'], true)) {
            $f['mocks']++;
        }
        if (in_array($name, EXPECT, true)) {
            $f['expectations']++;
        }
        if ($call instanceof Expr\MethodCall && in_array($name, HTTP, true)) {
            $f['http']++;
        }
        if ($class === 'DB' || array_filter(DB, fn ($re) => preg_match($re, $name)) || in_array($name, ['artisan', 'dispatch', 'dispatchSync'], true)) {
            $f['db'] = true;
        }
        if ($class === 'Route' && in_array($name, ['has', 'getRoutes', 'getByName'], true)) {
            $f['route_registry'] = true;
        }
        if (in_array($name, STRUCT, true)) {
            $f['eloquent_struct'] = true;
        }
        $onThis = $call instanceof Expr\MethodCall && $call->var instanceof Expr\Variable && $call->var->name === 'this';
        if ($onThis && str_starts_with($name, 'create') && !in_array($name, MOCK, true)) {
            $f['creates'][] = $name;  // fixture helpers; PHPUnit's own createMock and createStub are not
        }
        if ($onThis
            && (isset($verifying[$name]) || !isset($own[$name]) && !preg_match(DRIVES, $name) && !in_array($name, HTTP, true))) {
            $f['delegates'] = true;
        }
    }
    $f['db'] = $f['db'] || $f['http'] > 0;
    $f['creates'] = array_values(array_unique($f['creates']));
    return $f;
}

// Only a skip that always runs: a markTestSkipped inside an `if` is a guard, not a dead test.
function always_skips(?Node\Stmt\ClassMethod $m): bool {
    foreach ($m?->stmts ?? [] as $stmt) {
        if ($stmt instanceof Node\Stmt\Expression && in_array(name_of($stmt->expr), ['markTestSkipped', 'markTestIncomplete'], true)) {
            return true;
        }
    }
    return false;
}

function sut_is_enum(Node\Stmt\Class_ $class, array $ast): bool {
    $short = preg_replace('/Test$/', '', $class->name?->toString() ?? '');
    foreach ((new NodeFinder())->findInstanceOf($ast, Node\Stmt\UseUse::class) as $use) {
        if ($use->name->getLast() === $short) {
            return enum_exists($use->name->toString());
        }
    }
    return false;
}

$parser = (new ParserFactory())->createForHostVersion();
$rows = [];
foreach (array_filter(array_map('trim', file('php://stdin'))) as $file) {
    $code = file_get_contents($file);
    try {
        $ast = $parser->parse($code);
    } catch (Throwable $e) {
        fwrite(STDERR, "$file: {$e->getMessage()}\n");
        continue;
    }
    $traverser = new NodeTraverser(new NameResolver(null, ['replaceNodes' => false]));
    $traverser->traverse($ast);
    $class = (new NodeFinder())->findFirstInstanceOf($ast, Node\Stmt\Class_::class);
    if ($class === null || $class->isAbstract()) {
        continue;
    }
    $byName = [];
    foreach ($class->getMethods() as $m) {
        $byName[$m->name->toString()] = $m;
    }
    $verifying = [];
    foreach ($byName as $name => $m) {
        if (!is_test($m) && (new NodeFinder())->findFirst($m->stmts ?? [], fn ($n) => ($n instanceof Expr\MethodCall
            || $n instanceof Expr\StaticCall || $n instanceof Expr\FuncCall) && preg_match(VERIFIES, name_of($n) ?? ''))) {
            $verifying[$name] = true;
        }
    }
    $setUp = facts(($byName['setUp'] ?? null)?->stmts ?? [], $byName, $verifying);
    $fqcn = $class->namespacedName?->toString() ?? $class->name->toString();
    $extends = $class->extends?->getAttribute('resolvedName')?->toString() ?? $class->extends?->toString();
    $enum = sut_is_enum($class, $ast);
    $observerTrait = false;
    foreach ($class->getTraitUses() as $use) {
        foreach ($use->traits as $trait) {
            $observerTrait = $observerTrait || $trait->getLast() === 'DisableModelObserver';
        }
    }
    foreach ($byName as $name => $m) {
        if (!is_test($m)) {
            continue;
        }
        [$ntok, $exact, $struct] = shapes($code, $m);
        $provs = providers($m);
        $cases = null;
        foreach ($provs as $p) {
            $n = case_count($byName[$p] ?? null);
            $cases = $n === null ? null : ($cases ?? 0) + $n;
        }
        $rows[] = ['file' => $file, 'class' => $fqcn, 'method' => $name, 'line' => $m->getStartLine(),
            'end' => $m->getEndLine(), 'extends' => $extends, 'sut_is_enum' => $enum,
            'providers' => $provs, 'cases' => $provs ? $cases : 1, 'ntok' => $ntok, 'exact' => $exact, 'struct' => $struct,
            'setup_hash' => isset($byName['setUp']) ? shapes($code, $byName['setUp'])[1] : '',
            'skips' => always_skips($m) || always_skips($byName['setUp'] ?? null), 'setup_db' => $setUp['db'],
            'setup_creates' => $setUp['creates'], 'observer_trait' => $observerTrait,
            ...facts($m->stmts ?? [], $byName, $verifying)];
    }
}
echo json_encode($rows, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
