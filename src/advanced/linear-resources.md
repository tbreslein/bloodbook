# Linear Resources and Cleanup

Ordinary owners may be dropped when their scope ends. A **linear** owner carries a stronger invariant: every structured path must consume it exactly once. Moving the value transfers that obligation; it does not discharge it. This is the type-level tool for handles whose final operation matters, such as closing a descriptor, joining a task, or releasing a shared reference.

We'll use a deterministic `Ticket` resource and an event log to make that obligation visible. The example also covers optional linear values, replacement and draining, cleanup order, and failure precedence. It uses no host descriptors, threads, or timing.

## An owner that cannot be forgotten

The example package is pinned to Blood v0.0.30 and allows standard output for its small program:

```blood
{{#include ../../examples/linear-resources/package.blood}}
```

`Ticket` is a linear struct. Its acquisition and release operations share an event log:

```blood
pub linear struct Ticket {
    id: u64,
}

pub fn Ticket.acquire(mut events: Vec<str>, id: u64) -> Ticket {
    events.push("acquire:$id")
    Ticket { id }
}

pub fn Ticket.release(move ticket: Ticket, mut events: Vec<str>) {
    let Ticket { id } = move ticket
    events.push("release:$id")
}
```

The `move` parameter makes `release` a **consuming terminal operation**. Destructuring the linear struct takes it apart and leaves no ticket to release again. The log records that release; a real implementation would close or return the resource represented by the ticket.

`linear` does not provide an implicit destructor or choose a release function for us. It prevents silent abandonment. We must return the live owner, move it to another owner, or reach an operation that consumes it. A branch, early return, or propagated failure that skips every such operation is rejected with `linear_not_consumed`.

### See the refusal

Make a scratch copy of `examples/linear-resources`, and in its `main.blood` append this test:

```blood
test "a forgotten ticket" {
    let events: Vec<str> = []
    let ticket = Ticket.acquire(mut events, 70)
    events.push("work")
}
```

Run `blood check` in the scratch copy. The diagnostic below is abridged to the refusal, binding, and hint:

```text
[access] rejected linear_not_consumed: linear value `ticket` must be consumed before scope exit ...
    let ticket = Ticket.acquire(mut events, 70)
hint: consume `ticket` on every exit path (e.g. `close(move ticket)` or return it)
```

The `_` spelling does not grant permission to leak a linear value, and neither does a type with only plain integer fields. The rule concerns ownership, not whether this particular struct owns heap memory. Add `Ticket.release(move ticket, mut events)` or remove the temporary test before continuing.

## Linear enums and generic consumption

A linear enum applies the same rule to a value with variants:

```blood
pub linear enum TicketState {
    Held { ticket: Ticket },
    Empty,
}
```

Its release operation consumes the enum and accounts for every arm:

```blood
match move state {
    .Held { ticket } => Ticket.release(move ticket, mut events),
    .Empty => events.push("state:empty"),
}
```

`match move state` opens the owner. The `.Held` arm must consume the nested ticket; merely matching the outer enum would not release its payload. `.Empty` has no resource, but consuming the linear enum itself is still required. A borrowed match can inspect a state without consuming it, which leaves the original obligation in place.

Generic code needs to state whether it can accept this kind of value. The example contains this small adapter:

```blood
priv fn consume_with<T: ?Discard>(move value: T, consume: |move T| -> () from { consume }) {
    consume(move value)
}
```

On a function, trait, or `impl`, plain `<T>` has an implicit `Discard` bound. `Discard` means a scope **may** drop the value; linear types and types containing them do not satisfy it. Writing `<T: ?Discard>` relaxes that bound, so the function accepts both ordinary and linear values. It does not relax the body's obligations: `consume_with` must consume `value` on every exit, which it does by passing it to the supplied operation.

The tests call this adapter with a `u64` and a `Ticket`. `Discard` is structural and has no methods for us to implement. Data-type headers follow the related rule introduced in the generics chapter: their plain type parameters carry no implicit `Discard` bound.

## Put release beside acquisition

A manual release at the bottom of a function misses early exits. `defer` registers a consuming action in the current block:

```blood
let ticket = Ticket.acquire(mut events, 2)
defer Ticket.release(move ticket, mut events)
return 22
```

The `return` still produces 22, and the log is exactly:

```text
acquire:2
release:2
```

This is the key division of responsibility: linearity requires consumption, while `defer` places that consumption on every structured exit from the block. Moving a ticket into a deferred action counts as the planned consumption; executing the action performs the release once.

### `defer` and `errdefer` share reverse order

The example registers three actions in this order:

```blood
defer events.push("defer:outer")
errdefer events.push("errdefer:middle")
defer events.push("defer:inner")
events.push("body")
```

On ordinary fallthrough, only the two `defer` actions run. On failure, the `errdefer` participates at its position in the same reverse-registration sequence:

| Exit | Events after `body` |
| --- | --- |
| Success | `defer:inner`, `defer:outer` |
| `fail WorkFailed { .. }` | `defer:inner`, `errdefer:middle`, `defer:outer` |

`errdefer` runs only when failure leaves the block. It cannot itself fail. Use it for failure-only rollback; use `defer` for resources that must be released on success and failure alike.

All of these are structured exits for cleanup purposes:

- ordinary fallthrough and `return`;
- direct `fail` and failure propagated by `?`;
- `break` and `continue`.

The loop test makes the block boundary visible. Each iteration registers an `iteration:$i` action. Iteration 0 continues and iteration 1 breaks, producing:

```text
enter:0
iteration:0
enter:1
iteration:1
after:loop
function:end
```

Loop control exits the iteration body, so it runs that body's action. It does not exit the function; `function:end` runs later. The separate propagation test uses `fail_work(id)?` and confirms that `?` releases the ticket before the caller catches `WorkFailed`.

### Traps are different

A trap is not a structured exit in v0.0.30. **Traps skip both `defer` and `errdefer`.** Do not use a trapping operation as a substitute for a failure path when cleanup matters, and do not describe deferred cleanup as a trap-safety guarantee. [Common Traps and Current Gaps](../reference/traps.md#runtime-traps-and-conversion-surprises) holds the canonical checked trap experiment, including its status and missing cleanup markers.

## Cleanup failures and action restrictions

A deferred release can itself be fallible. The example's `release_checked` consumes its ticket, records the attempt, and fails with `ReleaseFailed` for ticket 13. It is registered with the supported fallible-defer form:

```blood
defer Ticket.release_checked(move ticket, mut events)?
```

The tests establish two precedence rules:

1. On an otherwise normal exit, a cleanup failure cancels that normal exit and propagates `ReleaseFailed`.
2. While an existing `WorkFailed` is already unwinding, that original failure wins. The cleanup still runs and records its attempt, but its failure does not replace the first one.

The catch arms map `ReleaseFailed { id: 13 }` to the assertion value 213 by adding 200 to `id`, and `WorkFailed { id: 13 }` to 113 by adding 100. Both logs contain `acquire:13` followed by `release:13`. Notice also that `release_checked` destructures the ticket before it can fail. A fallible terminal operation must either discharge its linear input on every outcome or explicitly return the live handle.

There are two related restrictions:

- A `return`, `break`, `continue`, or early-returning `?` cannot jump out of an arbitrary deferred action block. The `?` immediately applied to the deferred call above is the supported way to propagate a cleanup failure on normal exit; it is not permission to exit from inside a larger action block.
- If a function returns another linear value, a fallible deferred action must handle its cleanup error locally. Otherwise the failing action can cancel the return transfer, and v0.0.30 rejects the result with `linear_not_consumed`. Catching and deliberately handling the cleanup error inside the action makes the transfer well-defined.

For example, this function is refused:

```blood
priv fn jump_out_of_cleanup() -> u64 {
    defer { return 1 }
    0
}
```

The abridged diagnostic is:

```text
[check] rejected jump_out_of_defer: `return` cannot leave a `defer` action ...
    defer { return 1 }
```

These rules make the exit's result and ownership explicit instead of leaving a half-returned resource when cleanup fails.

## `Option<linear T>` needs moving patterns

An optional resource moves the same obligation into `Option<Ticket>`. This helper consumes both variants:

```blood
priv fn release_option(move value: Option<Ticket>, mut events: Vec<str>) {
    match move value {
        .Some(ticket) => Ticket.release(move ticket, mut events),
        .None => events.push("option:empty"),
    }
}
```

Even `.None` must reach a consuming operation when its type is `Option<Ticket>`: the option's type still contains a potentially linear payload.

For an existing local option, an ordinary pattern borrows:

```blood
if slot is .Some(ticket) {
    assert ticket.id == 4
}
```

The test then uses `std.mem.take(mut slot)` and `match move` on the returned option to release the payload. Writing `move` on the scrutinee is what lets the pattern transfer the ticket rather than borrow it.

For a freshly returned option, v0.0.30 also accepts a consuming `let`-else pattern:

```blood
let .Some(ticket) = optional_ticket(mut events, present) else { return }
Ticket.release(move ticket, mut events)
```

The `.None` path returns without a ticket; the `.Some` path owns and releases one. For an existing local, use an explicit move, a moving `match`, or `std.mem.take` rather than assuming this fresh-temporary rule applies.

## Take, replace, pop, and drain

Moving a linear value out of a place leaves an ownership problem behind. The standard helpers make the replacement explicit.

### `std.mem.take` and `std.mem.replace`

`std.mem.replace(mut place, move value)` installs `value` and returns the previous owner. Neither value is dropped implicitly. The example replaces one optional ticket with another, releases the old option, and later releases the new one.

`std.mem.take(mut place)` is replacement with `Default.default()`. For `Option<Ticket>`, that default is `.None`. This is why `take` works for optional linear slots even though `Ticket` itself has no default.

If work after `take` can fail, restore the slot with `defer`. The example uses `replace` in that restoration action:

```blood
let held = std.mem.take(mut slot)
defer {
    let empty = std.mem.replace(mut slot, move held)
    release_option(move empty, mut events)
}
```

On success and on `WorkFailed`, the held option goes back into `slot`; the displaced empty option is consumed too. The failure test then releases the restored ticket. This avoids both an abandoned ticket and an overwritten linear placeholder.

### Vector helpers preserve the same invariant

The example uses the vector operations whose documentation explicitly covers possibly linear elements:

- `Vec.new_linear<T>()` and `push_linear` construct and append;
- `pop_linear` returns the last item or `NotFound`;
- `Vec.drain_with(move values) { move item => ... }` consumes the vector and passes every item to the callback in order;
- `Vec.take(mut values, i)` takes an item and leaves its default, so it works for `Option<Ticket>` slots.

For direct linear elements, replace an occupied slot with `std.mem.replace(mut values[i], move replacement)` and consume the returned old value. `Vec.replace<T: Storable>` lacks the `?Discard` relaxation required by direct linear elements, so the direct `std.mem.replace` form is the appropriate operation here.

The `*_linear` spellings document intent; in v0.0.30 they forward to the ordinary vector operations, whose relevant type parameters also accept `?Discard`. They do not create a second vector representation or an automatic cleanup loop.

One subtle consequence appears in the example's pop and take code. This would not be sufficient:

```blood
let last = tickets.pop_linear()?
Ticket.release(move last, mut events)
Vec.drain_with(move tickets, { move ticket => Ticket.release(move ticket, mut events) })
```

The `NotFound` path would leave `tickets` unconsumed, so the compiler rejects the function. Instead, the example handles `try tickets.pop_linear()` with `.Ok` and `.Err` arms and then reaches `drain_with` on both paths. The same rule applies to `slots.take(0)`. Using `?` is fine only when the remaining owner is already accounted for on that early-exit path.

`drain_with` consumes items in order, and its callback is infallible. The consolidated vector test replaces ticket 3 with 4, adds 5, pops and releases 5, then drains the remaining ticket 4:

```text
acquire:3
acquire:4
release:3
acquire:5
release:5
release:4
```

## The same shape in standard resources

The resource-specific operation changes; the ownership rule does not.

| Resource | Consuming operations and cleanup consequence |
| --- | --- |
| `std.os.Fd` | `std.os.close(move fd)` is the fallible low-level close. `std.sys.Fs.close_quiet(move fd)` consumes a descriptor during cleanup without masking an existing failure. |
| `std.sync.Shared<T>` | `Shared.release` consumes one reference to a discardable payload. `release_with`, `release_mutex_with`, and `try_unwrap` expose payload disposal or transfer where the selected API permits it. |

For task handles, use the consuming join or cancellation lifecycle demonstrated in [Structured Concurrency](../guide/concurrency.md#a-scope-owns-its-tasks); that chapter also retains the canonical unconsumed-handle experiment.

The example's shared case uses `Shared<Mutex<Ticket>>`:

```blood
let shared = std.sync.Shared.new_mutex(Ticket.acquire(mut events, 1))
std.sync.Shared.release_mutex_with(move shared, { move ticket => Ticket.release(move ticket, mut events) })
```

Here, with no poisoning or live lock, the last release passes the linear payload to the callback by `move`; the test observes exactly one ticket release. `release_mutex` is sufficient for a discardable payload, while `release_mutex_with` makes the linear payload's terminal operation explicit. This is a cleanup example, not a claim that putting a resource behind a mutex supplies a lifecycle protocol for its users.

For an `Fd`, place `Fs.close_quiet(move fd)` in `defer` when cleanup must not replace the operation's original error. `blood guide ffi` documents the surrounding foreign-function boundary; here the important point is that every acquired handle has a named consuming end.

## Complete example and observed output

Here is the complete package source, including all nine passing tests:

```blood
{{#include ../../examples/linear-resources/main.blood}}
```

From the repository root, return to the original example directory and run the ordinary checks and program:

```sh
cd examples/linear-resources
blood check
blood lint
blood test
blood run
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=9 executed=9 passed=9 failed=0 skipped=0 refused=0
acquire:1, work, release:1
```

The printed release appears after `work` because the inner block has exited. The other assertions stay in tests so cleanup order and failure precedence are exact rather than dependent on printed diagnostics.

To reproduce the central ownership failure, append the forgotten-ticket test and require the `linear_not_consumed` refusal. Restore the original `main.blood` and rerun the passing checks before trying another cleanup experiment. Do not expect the ordinary test command to pass while an intentional compile failure is present. `scripts/check.sh` performs these steps on fresh copies.

The rules and APIs in this chapter come from the pinned [ownership guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/ownership.md), [effects guide](https://github.com/anomalyco/blood/blob/v0.0.30/docs/guide/effects.md), [`std.mem`](https://github.com/anomalyco/blood/blob/v0.0.30/std/mem.blood) and [`Vec` sources](https://github.com/anomalyco/blood/blob/v0.0.30/std/vec.blood), and [VM/native cleanup tests](https://github.com/anomalyco/blood/blob/v0.0.30/compiler/eval/vm_native_cleanup_tests.blood). For another pinned toolchain, inspect the live contracts rather than relying on remembered names:

```sh
blood guide ownership
blood guide effects
blood map --sig std/mem.blood
blood map --sig std/vec.blood
blood map --sig std.sync.Shared std.os.Fd std.os.close std.sys.Fs.close_quiet
```

## Exercises

1. Swap the last `defer` and `errdefer` registrations in `ordered_exit`. Predict both event lists before running the focused test, then restore the original order.
2. Replace the moving `match` in `release_option` with a borrowed match. Which values remain unconsumed in each arm, and what does the compiler report?
3. Change `match try tickets.pop_linear()` to the direct `pop_linear()?` fragment shown above. Confirm the early-exit ownership refusal, then restore the version that drains on every path.
4. Add a `TicketState.Suspended { ticket: Ticket }` variant and release it in a separate test. Why does adding the variant require updating every consuming match even though the new payload has the same type as `.Held`?
