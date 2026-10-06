<?php
// AST helper for px-cover, run inside the app container from the repo root by loop.py.
//   list   <test file>                    methods with byte spans, data providers and a content hash
//   remove <test file> <method>...        delete methods and the providers only they use
//   move   <from> <to> <method>...        copy methods, their providers and missing imports into <to>
//   merge  <from> <method> <to> <method>  append a test's data-provider cases to the provider of an identical test in <to>
//   deps   <source file>                  what a test of <source> needs: collaborators, models, factories, helpers, fakes
// Uses nikic/php-parser from the repo's own vendor; edits splice text by node position, so the
// rest of the file keeps its formatting.

require getcwd() . '/vendor/autoload.php';

use PhpParser\Node;
use PhpParser\NodeFinder;
use PhpParser\NodeTraverser;
use PhpParser\NodeVisitor\NameResolver;
use PhpParser\ParserFactory;
use PhpParser\PrettyPrinter\Standard;

function parse(string $file): array {
    $code = file_get_contents($file);
    $ast = (new ParserFactory())->createForHostVersion()->parse($code);
    return [$code, $ast];
}

function class_node(array $ast): Node\Stmt\Class_ {
    $class = (new NodeFinder())->findFirstInstanceOf($ast, Node\Stmt\Class_::class);
    if ($class === null) {
        fail('no class in file');
    }
    return $class;
}

function fail(string $message): never {
    fwrite(STDERR, $message . "\n");
    exit(1);
}

function providers(Node\Stmt\ClassMethod $m): array {
    $names = [];
    foreach ($m->attrGroups as $group) {
        foreach ($group->attrs as $attr) {
            if (str_ends_with($attr->name->toString(), 'DataProvider') && isset($attr->args[0])
                && $attr->args[0]->value instanceof Node\Scalar\String_) {
                $names[] = $attr->args[0]->value->value;
            }
        }
    }
    $doc = $m->getDocComment()?->getText() ?? '';
    preg_match_all('/@dataProvider\s+(\w+)/', $doc, $found);
    return array_values(array_unique([...$names, ...$found[1]]));
}

// Whole lines: from the first comment or attribute above the method to the newline after its brace.
function span(string $code, Node\Stmt\ClassMethod $m): array {
    $start = $m->getStartFilePos();
    foreach ($m->getComments() as $comment) {
        $start = min($start, $comment->getStartFilePos());
    }
    $start = strrpos(substr($code, 0, $start), "\n") + 1;
    $end = strpos($code, "\n", $m->getEndFilePos());
    return [$start, $end === false ? strlen($code) : $end + 1];
}

function methods(string $code, array $ast): array {
    $class = class_node($ast);
    $printer = new Standard();
    $byName = [];
    foreach ($class->getMethods() as $m) {
        $byName[$m->name->toString()] = $m;
    }
    $out = [];
    foreach ($byName as $name => $m) {
        $provs = providers($m);
        $body = $printer->prettyPrint($m->stmts ?? []);
        $bodyOnly = $body;
        foreach ($provs as $p) {
            $body .= "\n" . $printer->prettyPrint($byName[$p]->stmts ?? []);
        }
        [$start, $end] = span($code, $m);
        $out[$name] = ['name' => $name, 'line' => $m->getStartLine(), 'start' => $start, 'end' => $end,
            'test' => str_starts_with($name, 'test'), 'providers' => $provs, 'hash' => sha1($body),
            'body_hash' => sha1($bodyOnly)];
    }
    return $out;
}

function cut(string $code, array $spans): string {
    usort($spans, fn ($a, $b) => $b[0] <=> $a[0]);
    foreach ($spans as [$start, $end]) {
        $before = substr($code, 0, $start);
        // Take one blank line with the method so no double gap is left behind.
        if (str_ends_with($before, "\n\n")) {
            $start--;
        }
        $code = substr($code, 0, $start) . substr($code, $end);
    }
    return $code;
}

function cmd_list(string $file): array {
    [$code, $ast] = parse($file);
    return array_values(methods($code, $ast));
}

function cmd_remove(string $file, array $names): array {
    [$code, $ast] = parse($file);
    $all = methods($code, $ast);
    $drop = array_intersect_key($all, array_flip($names));
    $keptProviders = [];
    foreach (array_diff_key($all, $drop) as $m) {
        array_push($keptProviders, ...$m['providers']);
    }
    foreach ($drop as $m) {
        foreach ($m['providers'] as $p) {
            if (isset($all[$p]) && !in_array($p, $keptProviders, true)) {
                $drop[$p] = $all[$p];
            }
        }
    }
    file_put_contents($file, cut($code, array_map(fn ($m) => [$m['start'], $m['end']], $drop)));
    return ['removed' => array_keys($drop)];
}

function top_uses(array $ast): array {
    $uses = [];
    foreach ((new NodeFinder())->findInstanceOf($ast, Node\Stmt\Use_::class) as $use) {
        foreach ($use->uses as $u) {
            $uses[$u->name->toString()] = $use;
        }
    }
    return $uses;
}

function provider_array(Node\Stmt\Class_ $class, string $provider): Node\Expr\Array_ {
    $method = $class->getMethod($provider);
    $return = $method ? (new NodeFinder())->findFirstInstanceOf($method->stmts ?? [], Node\Stmt\Return_::class) : null;
    if (!$return || !$return->expr instanceof Node\Expr\Array_ || !$return->expr->items) {
        fail("provider {$provider} does not return a literal array");
    }
    return $return->expr;
}

// Same test body, new data: the cases belong in the destination's provider, where every test that
// shares it (for example the PHP-versus-SQL agreement test) runs them too.
function cmd_merge(string $from, string $method, string $to, string $destMethod): array {
    [$src, $srcAst] = parse($from);
    [$dst, $dstAst] = parse($to);
    $srcProv = providers(class_node($srcAst)->getMethod($method))[0] ?? fail("{$method} has no data provider");
    $dstProv = providers(class_node($dstAst)->getMethod($destMethod))[0] ?? fail("{$destMethod} has no data provider");
    $srcArray = provider_array(class_node($srcAst), $srcProv);
    $dstArray = provider_array(class_node($dstAst), $dstProv);

    $keys = fn ($array) => array_map(fn ($i) => $i->key instanceof Node\Scalar\String_ ? $i->key->value : null, $array->items);
    if ($clash = array_values(array_filter(array_intersect($keys($srcArray), $keys($dstArray))))) {
        fail('case names already in ' . $dstProv . ': ' . implode(', ', $clash));
    }

    $items = rtrim(substr($src, $srcArray->items[0]->getStartFilePos(),
        end($srcArray->items)->getEndFilePos() - $srcArray->items[0]->getStartFilePos() + 1));
    $last = end($dstArray->items);
    $lineStart = strrpos(substr($dst, 0, $last->getStartFilePos()), "\n") + 1;
    $indent = substr($dst, $lineStart, $last->getStartFilePos() - $lineStart);
    $at = $last->getEndFilePos() + 1;
    $comma = preg_match('/\G\s*,/', $dst, $m, 0, $at) ? strlen($m[0]) : 0;
    $insert = ($comma ? '' : ',') . "\n" . $indent . $items . ',';
    file_put_contents($to, substr($dst, 0, $at + $comma) . $insert . substr($dst, $at + $comma));
    return ['merged' => count($srcArray->items), 'into' => $dstProv];
}

function cmd_move(string $from, string $to, array $names): array {
    [$src, $srcAst] = parse($from);
    [$dst, $dstAst] = parse($to);
    $srcMethods = methods($src, $srcAst);
    $dstMethods = methods($dst, $dstAst);

    $take = [];
    foreach ($names as $n) {
        if (!isset($srcMethods[$n])) {
            fail("no method {$n} in {$from}");
        }
        if (isset($dstMethods[$n])) {
            fail("{$to} already has a method named {$n}");
        }
        $take[$n] = $srcMethods[$n];
        foreach ($srcMethods[$n]['providers'] as $p) {
            if (!isset($dstMethods[$p]) && isset($srcMethods[$p])) {
                $take[$p] = $srcMethods[$p];
            }
        }
    }
    $text = '';
    foreach ($take as $m) {
        $text .= "\n" . substr($src, $m['start'], $m['end'] - $m['start']);
    }

    $class = class_node($dstAst);
    $close = strrpos(substr($dst, 0, $class->getEndFilePos() + 1), '}');
    $lineStart = strrpos(substr($dst, 0, $close), "\n") + 1;
    $dst = substr($dst, 0, $lineStart) . $text . substr($dst, $lineStart);

    $missing = array_filter(array_diff_key(top_uses($srcAst), top_uses($dstAst)),
        fn ($fqcn) => preg_match('/\\b' . preg_quote(substr(strrchr('\\' . $fqcn, '\\'), 1), '/') . '\\b/', $text),
        ARRAY_FILTER_USE_KEY);
    if ($missing) {
        $lines = '';
        foreach (array_keys($missing) as $fqcn) {
            $lines .= "use {$fqcn};\n";
        }
        $dstUses = top_uses($dstAst);
        $anchor = $dstUses ? max(array_map(fn ($u) => $u->getEndFilePos(), $dstUses))
            : (new NodeFinder())->findFirstInstanceOf($dstAst, Node\Stmt\Namespace_::class)?->name?->getEndFilePos();
        if ($anchor === null) {
            fail("{$to} has neither a namespace nor imports to anchor new imports");
        }
        $eol = strpos($dst, "\n", $anchor) + 1;
        $dst = substr($dst, 0, $eol) . ($dstUses ? '' : "\n") . $lines . substr($dst, $eol);
    }
    file_put_contents($to, $dst);
    return ['moved' => array_keys($take), 'imports' => array_keys($missing)];
}

const FAKES = [
    'Http' => 'Http::fake() and assert the request with Http::assertSent()',
    'Queue' => 'Queue::fake()', 'Bus' => 'Bus::fake()', 'Event' => 'Event::fake()',
    'Mail' => 'Mail::fake()', 'Notification' => 'Notification::fake()', 'Storage' => "Storage::fake('<disk>')",
    'DB' => 'real px_tests database (Tests\TestCase)', 'Cache' => 'array driver from phpunit.xml, no fake needed',
];

function cmd_deps(string $file): array {
    [, $ast] = parse($file);
    $traverser = new NodeTraverser(new NameResolver());
    $ast = $traverser->traverse($ast);
    $class = class_node($ast);

    $refs = [];
    foreach ((new NodeFinder())->findInstanceOf($ast, Node\Name::class) as $name) {
        $refs[$name->toString()] = true;
    }
    $refs = array_keys($refs);

    $facades = [];
    foreach ($refs as $r) {
        $short = str_starts_with($r, 'Illuminate\Support\Facades\\') ? substr($r, 27) : $r;
        if (isset(FAKES[$short])) {
            $facades[$short] = FAKES[$short];
        }
    }

    [$tcCode, $tcAst] = parse(getcwd() . '/tests/TestCase.php');
    $helpers = array_map(fn ($m) => $m->name->toString(), class_node($tcAst)->getMethods());

    $models = [];
    foreach ($refs as $r) {
        if (str_starts_with($r, 'App\\') && class_exists($r) && is_subclass_of($r, \Illuminate\Database\Eloquent\Model::class)) {
            $short = substr($r, strrpos($r, '\\') + 1);
            $factory = "database/factories/{$short}Factory.php";
            $models[$r] = [
                'factory' => file_exists($factory) ? $factory : null,
                'helpers' => array_values(array_filter($helpers, fn ($h) => preg_match("/^(create|make){$short}(s|With\\w*|For\\w*)?$/", $h))),
            ];
        }
    }

    $fqcn = $class->namespacedName?->toString();
    $collaborators = [];
    if ($fqcn && class_exists($fqcn) && ($ctor = (new ReflectionClass($fqcn))->getConstructor())) {
        foreach ($ctor->getParameters() as $p) {
            $collaborators[] = ['name' => $p->getName(), 'type' => (string) $p->getType()];
        }
    }

    $app = array_values(array_filter($refs, fn ($r) => str_starts_with($r, 'App\\') && $r !== $fqcn && !isset($models[$r])
        && (class_exists($r) || interface_exists($r) || enum_exists($r))));
    return [
        'class' => $fqcn,
        'uses_database' => $models !== [] || isset($facades['DB']),
        'constructor' => $collaborators,
        'models' => $models,
        'facades' => $facades,
        'app_classes' => $app,
    ];
}

$args = array_slice($argv, 1);
$command = array_shift($args);
$result = match ($command) {
    'list' => cmd_list($args[0]),
    'remove' => cmd_remove($args[0], array_slice($args, 1)),
    'move' => cmd_move($args[0], $args[1], array_slice($args, 2)),
    'deps' => cmd_deps($args[0]),
    'merge' => cmd_merge($args[0], $args[1], $args[2], $args[3]),
    default => fail('usage: tests.php list|remove|move|deps ...'),
};
echo json_encode($result, JSON_PRETTY_PRINT | JSON_UNESCAPED_SLASHES | JSON_UNESCAPED_UNICODE), "\n";
