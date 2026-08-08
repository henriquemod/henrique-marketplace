# Language Annex

Per-stack idiom. Read a section only when writing tests in that language — the laws in [`../SKILL.md`](../SKILL.md) do not change here, and they apply identically in a stack this file never mentions.

The through-line: **every mocking library makes the useless test easier to write than the real one.** A double will happily accept any call, return any value, and assert against itself. These sections list the specific place each ecosystem makes that easy, and the specific way to not take it.

---

## TypeScript / JavaScript — Vitest, Jest, Playwright

### The circular assertion

```ts
// ❌ Empty out PaymentService.pay() entirely and this still passes
const gateway = { charge: vi.fn().mockResolvedValue({ ok: true, id: 'ch_1' }) }
await new PaymentService(gateway).pay(order)
expect(gateway.charge).toHaveBeenCalled()

// ✅ Assert the result the caller gets, from a requirement-derived value
const gateway = { charge: vi.fn().mockResolvedValue({ ok: true, id: 'ch_1' }) }
const receipt = await new PaymentService(gateway).pay(order)
expect(receipt.status).toBe('paid')
expect(receipt.chargeId).toBe('ch_1')
expect(gateway.charge).toHaveBeenCalledWith({ amountCents: 4990, currency: 'EUR' })
```

The last line is legitimate here and only here: charging an external gateway with the right amount *is* the observable behavior, and `4990` comes from the order's stated price — not from logging what the code passed.

### Untyped doubles drift silently

`vi.fn()` and `jest.fn()` accept any call. A double built by hand as an object literal will happily satisfy a method the real interface renamed six months ago, and the test stays green forever.

```ts
// ❌ compiles, passes, and the real Gateway has no charge() anymore
const gateway = { charge: vi.fn() } as any

// ✅ typed against the real contract — a rename breaks the test, which is the point
const gateway: Gateway = { charge: vi.fn(), refund: vi.fn() }
// or, for a real module: vi.mocked(realGateway, true)
```

Never reach for `as any` or `as unknown as X` on a double. That cast is the exact moment the test stops being connected to the production contract.

### Determinism

`vi.useFakeTimers()` / `jest.useFakeTimers()` with `advanceTimersByTime`, and inject anything else non-deterministic rather than patching globals. A test asserting on `new Date()` output is a test that fails at midnight, in another timezone, or on a leap day.

### Snapshots

`toMatchSnapshot()` on a rendered tree is a rubber stamp — `-u` is reflexive and the diff is unreadable. Assert the values that carry the contract: the label, the count, the disabled state, the total. Use inline snapshots only where the exact string *is* the specification and the snapshot is small enough to review on every change.

### Playwright

Never `waitForTimeout`. Web-first assertions (`expect(locator).toHaveText(...)`) retry on their own — that is the built-in mechanism for waiting on state instead of time. Use `data-testid`, seed state through an API request context rather than by clicking, and use `storageState` to skip the login UI in every journey except the one testing login.

---

## PHP — PHPUnit, Pest, Laravel

### The API already encodes Rule 2

PHPUnit 12 draws the line for you: `createStub()` for a collaborator whose calls you do **not** verify, `createMock()` with `expects()` only when the call itself is the behavior under test. Reach for the stub by default.

```php
// ❌ a mock created only to be asserted against — nothing of the service is verified
$gateway = $this->createMock(Gateway::class);
$gateway->expects($this->once())->method('charge')->willReturn(new Receipt('ch_1'));
$service->pay($order);

// ✅ stub the collaborator, assert the outcome
$gateway = $this->createStub(Gateway::class);
$gateway->method('charge')->willReturn(new Receipt('ch_1'));

$receipt = $service->pay($order);

$this->assertSame('paid', $receipt->status);
$this->assertSame(4990, $receipt->amountCents);
```

`any()` is deprecated, and `with()` on a stub is deprecated and does nothing — both because they exist only to make an unverifying test look like a verifying one.

**Do not mock concrete classes you own.** `createMock(OrderRepository::class)` on a class welds the test to that class's shape; give it an interface, or build a real in-memory implementation and reuse it.

### Laravel

- `Http::fake()` at the transport layer, not a mocked client class — the request building, serialization, and error handling still run.
- `Bus::fake()`, `Queue::fake()`, `Event::fake()` and `Mail::fake()` assert real framework-boundary behavior; that is a legitimate `toHaveBeenCalled`-shaped assertion.
- `RefreshDatabase` against the **real** database engine. SQLite standing in for a Postgres production database silently removes the type, constraint, and transaction differences that integration tests exist to catch.
- Model factories per test. Never assert against seeded rows the whole suite shares.
- `assertDatabaseHas` after writing through the HTTP endpoint is a proper seam crossing. Asserting on the model instance you just called `save()` on is not.

### Pest

`it('rejects a transfer that would overdraw the account')` reads as the requirement — use that. Datasets are excellent for boundary tables and terrible for hiding six unrelated behaviors in one case list. `expect($x)->toBe(...)` with an exact value; `toBeTruthy()` and `not->toBeNull()` are the two weakest assertions in the language and are almost always Rule 4 in progress.

---

## Python — pytest, unittest.mock

### `Mock()` accepts everything, including your typos

This is the single most dangerous default in the ecosystem. A bare `Mock` returns a new `Mock` for **any** attribute, so a call to a method that does not exist passes silently — and so does a call to a method that was renamed in production a year ago.

```python
# ❌ passes forever, even after Gateway.charge was renamed to capture
gateway = Mock()
gateway.charge.return_value = Receipt("ch_1")
service.pay(order)
gateway.chrage.assert_called()          # typo. Still passes. Asserts nothing.

# ✅ autospec binds the double to the real signature — the typo and the rename both fail
gateway = create_autospec(Gateway, instance=True)
gateway.charge.return_value = Receipt("ch_1")

receipt = service.pay(order)

assert receipt.status == "paid"
assert receipt.amount_cents == 4990
```

Always `create_autospec(...)` or `patch(..., autospec=True)`. A double without a spec is not connected to production code at all.

`assert mock.called` and `assert mock.call_count == 1` assert the test's own setup. `assert_called_once_with(...)` is only legitimate when the call is an out-of-process side effect that *is* the specified behavior.

### Patch where it is looked up

`patch("myapp.service.gateway")`, not `patch("myapp.gateway.gateway")`. Patching the wrong path is one of the most common ways a Python test ends up exercising the real dependency, or nothing at all, while still going green.

### Assertions

`assert result == 4990` — plain `assert`, exact value, pytest shows the diff. `assert result` and `assert result is not None` are Rule 4.

`pytest.raises` always with `match=`, or it passes on an unrelated exception of the same class:

```python
# ❌ passes on any ValueError, including one from a broken test fixture
with pytest.raises(ValueError):
    transfer(account, 500)

# ✅
with pytest.raises(InsufficientFunds, match="balance is 100"):
    transfer(account, 500)
```

### Fixtures and determinism

Function-scoped fixtures by default. A `scope="session"` fixture holding mutable state is order dependence waiting to happen.

Inject the clock, or use `freezegun`. Stub HTTP at the transport layer with `responses` / `respx`, not by mocking your own client class. Seed anything random explicitly.

`parametrize` for boundary tables. Never a `for` loop inside a test — it reports one failure for many behaviors and stops at the first.

---

## Proving the failure, per stack

The proof obligation from [`../SKILL.md`](../SKILL.md) needs one command that runs a single test fast:

| Stack | Run one test |
| --- | --- |
| Vitest | `vitest run -t "name of the test"` |
| Jest | `jest -t "name of the test"` |
| PHPUnit | `vendor/bin/phpunit --filter testName` |
| Pest | `vendor/bin/pest --filter "name of the test"` |
| pytest | `pytest path/to/test.py::test_name` |
| Playwright | `playwright test --grep "journey name"` |

Break the production line the test claims to guard, run that command, confirm red, restore, confirm green.
