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
function facts(array $stmts, array $own, array $verifying, array &$seen = []): array {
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
        if ($onThis && isset($own[$name]) && !isset($seen[$name])) {
            $seen[$name] = true;
            $helper = facts($own[$name]->stmts ?? [], $own, $verifying, $seen);
            $f['http'] += $helper['http'];
            $f['db'] = $f['db'] || $helper['db'];
        }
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

// php-speed's facts: what a fold must keep, what it calls, what setUp builds and who reads it.

// Every assertion call in source order. `message` says whether PHPUnit's $message parameter is filled; it is null
// for an assertion that is not on PHPUnit\Framework\Assert (a response's, or one of Laravel's), which has none.
function assert_calls(string $code, array $stmts): array {
    $out = [];
    $printer = new PhpParser\PrettyPrinter\Standard();
    foreach ((new NodeFinder())->find($stmts, fn ($n) => ($n instanceof Expr\MethodCall || $n instanceof Expr\StaticCall)
        && str_starts_with(name_of($n) ?? '', 'assert')) as $call) {
        $name = name_of($call);
        $own = $call instanceof Expr\StaticCall
            ? in_array(strtolower(name_of($call->class) ?? ''), ['self', 'static', 'parent'], true)
            : $call->var instanceof Expr\Variable && $call->var->name === 'this';
        $message = null;
        $bare = $call->args;
        if ($own && method_exists(PHPUnit\Framework\Assert::class, $name)) {
            $message = false;
            foreach ((new ReflectionMethod(PHPUnit\Framework\Assert::class, $name))->getParameters() as $i => $param) {
                if ($param->getName() === 'message') {
                    $named = fn ($a) => $a instanceof Node\Arg && $a->name?->toString() === 'message';
                    $message = count($call->args) > $i || (bool) array_filter($call->args, $named);
                    $bare = array_values(array_filter($call->args, fn ($a, $j) => $j !== $i && !$named($a), ARRAY_FILTER_USE_BOTH));
                }
            }
        }
        $from = $call->getStartFilePos();
        $out[] = ['name' => $name, 'on' => $own ? 'this' : 'other', 'message' => $message,
                  'text' => substr($code, $from, $call->getEndFilePos() - $from + 1),
                  'signature' => $printer->prettyPrintExpr(new Expr\FuncCall(new Node\Name($name), $call->args)),
                  // the call without its message argument: a carrier may gain a message and nothing else
                  'bare' => $printer->prettyPrintExpr(new Expr\FuncCall(new Node\Name($name), $bare))];
    }
    return $out;
}

// HTTP calls as "VERB /path" (query string dropped, a non-literal path is "VERB ?"), then the public methods of the
// class under test: static calls on it, and calls on a variable that holds a new instance or a container-made one.
function entry_points(array $stmts, string $sut, array $own = [], array $context = []): array {
    $finder = new NodeFinder();
    $held = [];
    foreach ($finder->findInstanceOf($stmts, Expr\Assign::class) as $as) {
        $made = $as->expr instanceof Expr\New_ ? name_of($as->expr->class)
            : (in_array(name_of($as->expr), ['app', 'resolve', 'make'], true)
                && ($as->expr->args[0]->value ?? null) instanceof Expr\ClassConstFetch ? name_of($as->expr->args[0]->value->class) : null);
        if ($as->var instanceof Expr\Variable && $made !== null && short($made) === $sut) {
            $held[$as->var->name] = true;
        }
    }
    $out = [];
    foreach ($finder->find($stmts, fn ($n) => $n instanceof Expr\MethodCall || $n instanceof Expr\StaticCall) as $call) {
        $name = name_of($call) ?? '';
        if ($call instanceof Expr\StaticCall) {
            if (short(name_of($call->class) ?? '') === $sut) {
                $out[] = "$sut::$name";
            }
            continue;
        }
        if ($call->var instanceof Expr\Variable && isset($held[$call->var->name])) {
            $out[] = "$sut::$name";
            continue;
        }
        if ($call->var instanceof Expr\Variable && $call->var->name === 'this' && isset($own[$name]) && !isset($context['seen'][$name])) {
            $child = $context;
            $child['seen'][$name] = true;
            $child['values'] = [];
            foreach ($own[$name]->params as $i => $param) {
                $arg = isset($call->args[$i]) && $call->args[$i] instanceof Node\Arg && $call->args[$i]->name === null
                    ? $call->args[$i]->value : $param->default;
                foreach ($call->args as $named) {
                    if ($named instanceof Node\Arg && $named->name?->toString() === $param->var->name) {
                        $arg = $named->value;
                    }
                }
                $child['values'][$param->var->name] = literal_prefix($arg, $context);
            }
            foreach ($finder->findInstanceOf(writes($own[$name]->stmts ?? []), Expr\Variable::class) as $var) {
                if (is_string($var->name)) {
                    unset($child['values'][$var->name]);
                }
            }
            $out = [...$out, ...entry_points($own[$name]->stmts ?? [], $sut, $own, $child)];
        }
        if (in_array($name, HTTP, true) && on_this_chain($call)) {
            $args = $call->args;
            $verb = strtoupper(preg_replace('/Json$/', '', $name));
            if ($name === 'call' || $name === 'json') {
                $verb = ($args[0]->value ?? null) instanceof Node\Scalar\String_ ? strtoupper($args[0]->value->value) : '?';
                array_shift($args);
            }
            [$prefix, $complete] = literal_prefix($args[0]->value ?? null, $context);
            $path = $complete || str_contains($prefix, '?') ? explode('?', $prefix)[0] : '?';
            $out[] = "$verb $path";
        }
    }
    return array_values(array_unique($out));
}


function literal_prefix(?Node $expr, array $context = []): array {
    if ($expr instanceof Node\Scalar\String_) {
        return [$expr->value, true];
    }
    if ($expr instanceof Expr\Variable && is_string($expr->name)) {
        return $context['values'][$expr->name] ?? ['', false];
    }
    if ($expr instanceof Expr\PropertyFetch && $expr->var instanceof Expr\Variable && $expr->var->name === 'this'
        && $expr->name instanceof Node\Identifier) {
        return $context['props'][$expr->name->toString()] ?? ['', false];
    }
    if ($expr instanceof Expr\BinaryOp\Concat) {
        [$left, $complete] = literal_prefix($expr->left, $context);
        if (!$complete) {
            return [$left, false];
        }
        [$right, $complete] = literal_prefix($expr->right, $context);
        return [$left . $right, $complete];
    }
    if ($expr instanceof Node\Scalar\InterpolatedString) {
        $prefix = '';
        foreach ($expr->parts as $part) {
            [$text, $complete] = $part instanceof Node\InterpolatedStringPart ? [$part->value, true] : literal_prefix($part, $context);
            $prefix .= $text;
            if (!$complete) {
                return [$prefix, false];
            }
        }
        return [$prefix, true];
    }
    return ['', false];
}

function writes(array $nodes): array {
    $out = [];
    foreach ((new NodeFinder())->find($nodes, fn ($n) => $n instanceof Expr\Assign || $n instanceof Expr\AssignRef
        || $n instanceof Expr\AssignOp || $n instanceof Expr\PreInc || $n instanceof Expr\PostInc
        || $n instanceof Expr\PreDec || $n instanceof Expr\PostDec || $n instanceof Node\Stmt\Unset_) as $write) {
        $out = [...$out, ...($write instanceof Node\Stmt\Unset_ ? $write->vars : [$write->var])];
    }
    return $out;
}

function literal_props(Node\Stmt\Class_ $class): array {
    $props = [];
    foreach ($class->getProperties() as $property) {
        if ($property->isPrivate()) {
            foreach ($property->props as $prop) {
                if ($prop->default instanceof Node\Scalar\String_) {
                    $props[$prop->name->toString()] = [$prop->default->value, true];
                }
            }
        }
    }
    foreach ((new NodeFinder())->findInstanceOf(writes($class->stmts), Expr\PropertyFetch::class) as $write) {
        if ($write->var instanceof Expr\Variable && $write->var->name === 'this') {
            if (!$write->name instanceof Node\Identifier) {
                return [];
            }
            unset($props[$write->name->toString()]);
        }
    }
    return $props;
}

function short(string $name): string {
    return basename(str_replace('\\', '/', $name));
}

function on_this_chain(Expr $e): bool {
    while ($e instanceof Expr\MethodCall) {
        $e = $e->var;
    }
    return $e instanceof Expr\Variable && $e->name === 'this';
}

function assigned_props(array $stmts): array {
    $out = [];
    foreach ((new NodeFinder())->findInstanceOf($stmts, Expr\Assign::class) as $as) {
        if ($as->var instanceof Expr\PropertyFetch && $as->var->var instanceof Expr\Variable
            && $as->var->var->name === 'this' && $as->var->name instanceof Node\Identifier) {
            $out[] = $as->var->name->toString();
        }
    }
    return array_values(array_unique($out));
}

// $this->prop names read by the method and by the class's own methods it calls, at any depth.
function read_props(Node\Stmt\ClassMethod $m, array $own, array &$seen = []): array {
    $seen[$m->name->toString()] = true;
    $finder = new NodeFinder();
    $written = [];
    foreach ($finder->findInstanceOf($m->stmts ?? [], Expr\Assign::class) as $as) {
        $written[spl_object_id($as->var)] = true;
    }
    $out = [];
    foreach ($finder->findInstanceOf($m->stmts ?? [], Expr\PropertyFetch::class) as $f) {
        if ($f->var instanceof Expr\Variable && $f->var->name === 'this' && $f->name instanceof Node\Identifier
            && !isset($written[spl_object_id($f)])) {
            $out[] = $f->name->toString();
        }
    }
    foreach ($finder->findInstanceOf($m->stmts ?? [], Expr\MethodCall::class) as $call) {
        $name = name_of($call);
        if ($call->var instanceof Expr\Variable && $call->var->name === 'this' && isset($own[$name]) && !isset($seen[$name])) {
            $out = [...$out, ...read_props($own[$name], $own, $seen)];
        }
    }
    $out = array_values(array_unique($out));
    sort($out);
    return $out;
}

// true when every case of every provider has a string key, false when one has not or the cases are built
// dynamically, null when the test has no provider.
function provider_keys(array $provs, array $byName): ?bool {
    if (!$provs) {
        return null;
    }
    $finder = new NodeFinder();
    foreach ($provs as $p) {
        $stmts = ($byName[$p] ?? null)?->stmts;
        if ($stmts === null) {
            return false;
        }
        $yields = $finder->findInstanceOf($stmts, Expr\Yield_::class);
        $return = $finder->findFirstInstanceOf($stmts, Node\Stmt\Return_::class);
        $keys = $yields ? array_map(fn ($y) => $y->key, $yields)
            : ($return?->expr instanceof Expr\Array_ ? array_map(fn ($i) => $i?->key, $return->expr->items) : null);
        if ($keys === null || !$keys || array_filter($keys, fn ($k) => !$k instanceof Node\Scalar\String_)) {
            return false;
        }
    }
    return true;
}

function struct_tokens(string $code, Node\Stmt\ClassMethod $m): array {
    if ($m->stmts === null) {
        return [];
    }
    $from = $m->getStartFilePos();
    $body = substr($code, $from, $m->getEndFilePos() - $from + 1);
    $out = [];
    foreach (token_get_all("<?php " . substr($body, strpos($body, '{'))) as $t) {
        if (!is_array($t)) {
            $out[] = $t;
        } elseif (!in_array($t[0], [T_OPEN_TAG, T_WHITESPACE, T_COMMENT, T_DOC_COMMENT], true)) {
            $out[] = match ($t[0]) {
                T_VARIABLE => '$V', T_CONSTANT_ENCAPSED_STRING, T_ENCAPSED_AND_WHITESPACE => 'S', T_LNUMBER, T_DNUMBER => 'N',
                default => $t[1],
            };
        }
    }
    return $out;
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
    $traits = [];
    foreach ($class->getTraitUses() as $use) {
        foreach ($use->traits as $trait) {
            $observerTrait = $observerTrait || $trait->getLast() === 'DisableModelObserver';
            $traits[] = $trait->toString();
        }
    }
    $sut = preg_replace('/Test$/', '', $class->name->toString());
    $context = ['props' => literal_props($class)];
    $setupProps = assigned_props(($byName['setUp'] ?? null)?->stmts ?? []);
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
            'setup_creates' => $setUp['creates'], 'observer_trait' => $observerTrait, 'traits' => $traits,
            'assert_calls' => assert_calls($code, $m->stmts ?? []), 'entry_points' => entry_points($m->stmts ?? [], $sut, $byName, $context),
            'setup_props' => $setupProps, 'reads_props' => read_props($m, $byName),
            'sleeps' => (bool) (new NodeFinder())->findFirst($m->stmts ?? [], fn ($n) => $n instanceof Expr\FuncCall
                && in_array(name_of($n), ['sleep', 'usleep'], true)),
            'provider_keys' => provider_keys($provs, $byName), 'struct_tokens' => struct_tokens($code, $m),
            ...facts($m->stmts ?? [], $byName, $verifying)];
    }
}
echo json_encode($rows, JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE);
