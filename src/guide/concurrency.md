# Structured Concurrency

The packages in the previous chapters did one thing at a time. Splitting work between tasks raises a harder question than merely starting it: when may the caller continue, and what happens to work that is no longer needed?

Blood's answer is **structured concurrency**. A scope owns the tasks forked inside it and joins them before it returns. A successful result, an error, a race, or a timeout can therefore end some work early without letting that work escape into the background. In this chapter, we'll count words in parallel, join explicit task handles, pass counts through a channel, and use a deterministic scheduler to test races, deadlines, and cancellation cleanup.

## Create the package

Create a package named `wordworks` and pin it to Blood v0.0.25:

```sh
blood new wordworks
cd wordworks
blood toolchain use 0.0.25
```

We'll add two capability ceilings to the generated manifest:

```blood
{{#include ../../examples/wordworks/package.blood}}
```

The program uses standard output and a scheduler, so `caps` allows `.Stdio` and `.Scheduler`. The separate `test_caps` row grants tests `.Scheduler` and `.Clock` authority; it doesn't select implementations. Each test's `provide` block selects `PoolTasks`, or `Tasks.Deterministic` together with `SimClock`. These package limits work with the service signatures we used in the Effects and Services chapter: selecting `PoolTasks` requires scheduler authority, but it does not add `Tasks` to every helper's signature.

Keep `namespace wordworks` in `main.blood`, and repeat that declaration at the top of both sibling test files. We'll use `native_tests.blood` for the thread pool and `main_tests.blood` for deterministic VM scheduling.

## Parallel counting with `par_map`

Our first operation counts space-separated words in one line. Empty pieces produced by repeated spaces don't count:

```blood
pub fn words_in(line: str) -> u64 {
    let count = 0u64
    for word in line.split(" ") {
        if !word.is_empty() {
            count += 1
        }
    }
    count
}
```

This deliberately simple counter recognizes spaces, not every kind of whitespace. It gives us independent CPU work with easy-to-check results.

The next function applies it to every line:

```blood
pub fn count_lines(lines: Vec<str>) -> Vec<u64> needs { std.tasks.Tasks } {
    std.tasks.par_map(lines, { line => words_in(line) })
}
```

`par_map` may evaluate different lines concurrently, but its result vector preserves the input order. The closure captures no mutable state; each call reads one line and returns one count. This is a useful first parallel operation because there is no shared result vector for a worker to lock or update. `par_map` owns the arrangement that writes each result into its proper slot.

The `needs { std.tasks.Tasks }` clause says that this function needs a task scheduler. Its caller still passes only `lines`. At a program or test root, we'll provide a layer that implements that service.

Create `native_tests.blood` with the package declaration at the top:

```blood
namespace wordworks
```

Add an `@timeout(ms: 5000)` test named `par_map counts every line in input order`. Its body provides `std.tasks.PoolTasks`, then supplies these lines and checks their counts:

```blood
let lines: Vec<str> = [
    "one two",
    "one  two   three",
    "",
    "four",
]
let counts = count_lines(lines)
assert counts[0] == 2
assert counts[1] == 3
assert counts[2] == 0
assert counts[3] == 1
```

Use the ordinary `test "par_map counts every line in input order" { ... }` wrapper from the Testing Fundamentals chapter. The complete file near the end of this chapter shows the attribute, provider, and wrapper together.

`PoolTasks` runs native tasks on Blood's process-wide thread pool. The `@timeout` attribute bounds the test if a mistake ever leaves it waiting; it isn't needed for the counting itself.

Run only the test we've written so far, with a separate command-line timeout as well:

```sh
blood test --engine native --timeout 10 'wordworks.par_map counts every line in input order'
```

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

The full test name includes the `wordworks` namespace. Later, `native_tests.blood` will also contain the scope and channel tests below; running the file without this name filter will select all three native tests and none of the VM-only timing tests.

Workers may finish in a different order on another run, but the assertions at fixed positions check that `par_map` doesn't expose that scheduling order as the vector order. You can inspect the exact generic signature and its capture rules with `blood map --sig std.tasks.par_map` and `blood show --docs std.tasks.par_map`. We don't need to duplicate those details here; the important practical contract is independent work with ordered results.

## A scope owns its tasks

`par_map` is enough when every item needs the same operation. For differently shaped pieces of work, a **scope** and explicit forks give us more control:

```blood
pub fn scoped_total() -> u64 needs { std.tasks.Tasks } {
    scope {
        let first = fork { words_in("structured concurrency") }
        let second = fork { words_in("tasks join before scopes return") }
        let a = std.tasks.Task.join_ok(move first)
        let b = std.tasks.Task.join_ok(move second)
        a + b
    }
}
```

Each `fork` returns a `Task<T, E>` handle. The handle is **linear**: it must be consumed exactly once. Here, `Task.join_ok(move first)` and `Task.join_ok(move second)` consume the two handles and wait for their infallible tasks. Joining in source order does not require the tasks to finish in that order; it determines where we use each result.

Use `join_ok` for a task whose error type is `NoError`. For a task that can fail, `Task.join(move task)` returns `Result<T, E>` instead. Both operations preserve the outcome inside the task until we consume its handle.

The scope supplies an additional guarantee. It joins any remaining work on every exit, including cancellation. A task cannot outlive the lexical scope whose captures and scheduler frame it uses.

### An unconsumed handle is a compile-time error

To see the linear rule, temporarily append this test to `native_tests.blood`:

```blood
test "a task handle must be consumed" {
    provide { std.tasks.PoolTasks } {
        scope {
            let task = fork { words_in("one two") }
        }
    }
}
```

Run `blood check`. This diagnostic is abridged to the refusal and source expression:

```text
[access] rejected linear_not_consumed: linear value `task` must be consumed before scope exit; ...
    let task = fork { words_in("one two") }
error: 1 definition(s) refused
```

The scope can join the running work, but it can't decide what we intended to do with the typed result handle. Consume it and check its value:

```blood
assert std.tasks.Task.join_ok(move task) == 2
```

Remove the temporary test after the experiment. The completed `scoped_total` already consumes both handles.

## Channels need a lifecycle too

Independent results avoid shared mutation, but sometimes one task needs to hand values to another. A `Channel<T>` is a linear, thread-safe FIFO owner. Our next function sends three counts from one producer and receives them in the scope's caller:

```blood
pub fn collect_counts() -> u64 needs { std.tasks.Tasks } {
    let ch = std.sync.Channel.unbounded<u64>()
    let total = scope {
        let producer = fork {
            for count in [2u64, 5, 1] {
                assert ch.send(count).is_ok()
            }
            std.sync.Channel.close(ch)
        }
        let sum = 0u64
        loop {
            match try ch.recv() {
                .Ok(count) => sum += count,
                .Err(_) => break,
            }
        }
        std.tasks.Task.join_ok(move producer)
        sum
    }
    assert std.sync.Channel.into_vec(move ch).is_empty()
    total
}
```

`Channel.unbounded<u64>()` is shorthand for a growable channel with capacity zero. `send` transfers each item and returns a `Result`; this known-open channel has room, so the producer asserts success. `recv` returns the next item or fails with `ChannelClosed`. Wrapping it in `try` turns that failure into a `Result` we can match. Because this channel has one producer, its three values arrive in FIFO order: 2, 5, then 1.

The producer's `Channel.close(ch)` is part of the protocol, not optional tidying. Closing wakes waiters and prevents later sends, but buffered items remain available. The receive loop stops only after it has drained those items and observed the closed, empty channel. If the producer sent three items without closing, the next `recv` would wait for a fourth item that can never arrive.

The order of operations matters:

1. Producers close their input channel when no more items will come.
2. Receivers drain until closure.
3. Only then does the caller join the producer.

Joining before draining can deadlock when a bounded producer is blocked waiting for room. Closing inputs before joining and draining bounded outputs before joining blocked senders are the rules to carry into larger pipelines. The `@timeout` test guard is a backstop for mistakes, not a substitute for this lifecycle.

After the scope returns, `Channel.into_vec(move ch)` consumes the linear channel and returns any remaining values. The empty result confirms that our loop drained everything. We have shared a channel safely without sharing a mutable sum or vector between workers.

## Deterministic tasks and virtual time

Native thread scheduling is a poor source of exact race expectations. A five-millisecond operation will often beat a fifty-millisecond one, but a test suite shouldn't depend on machine load to decide its output. Blood's deterministic task layer gives us cooperative VM fibers instead, and `SimClock` supplies virtual time.

Our small simulated sources use `std.tasks.sleep`:

```blood
priv struct Unavailable {
    source: str,
}

priv fn available(source: str, delay_ms: i64) -> str needs { std.tasks.Tasks } fails { std.tasks.Cancelled } {
    std.tasks.sleep(std.time.millis(delay_ms))?
    source.clone()
}

priv fn unavailable(source: str, delay_ms: i64) -> str needs { std.tasks.Tasks } fails { std.tasks.Cancelled, Unavailable } {
    std.tasks.sleep(std.time.millis(delay_ms))?
    fail Unavailable { source: source.clone() }
}
```

The sleep can fail with `Cancelled`, so `available` and `unavailable` propagate that outcome. Their string results and errors are owned values: `source.clone()` doesn't return a view of a caller's string.

Create `main_tests.blood` with the same package declaration at the top:

```blood
namespace wordworks
```

Its tests select both layers in each `provide` block:

```blood
provide { std.tasks.Tasks.Deterministic, std.tasks.SimClock } {
    // Scheduler-sensitive assertions run here.
}
```

Under `blood test --engine vm`, `Tasks.Deterministic` runs forks as cooperative fibers. `SimClock` makes a sleeping fiber wait on the VM clock rather than the machine clock, so virtual milliseconds pass without a corresponding wall-clock delay.

Native deterministic execution has different scheduling behavior: its forks run inline, and the first race arm can finish before a later arm with a shorter nominal sleep. This is why our scheduler-sensitive tests explicitly use the VM. The native tests use `PoolTasks` instead and assert only behavior that doesn't depend on a particular completion order.

## Wait for all, race results, or race for success

The three combinators answer different questions.

### `all` keeps every result

```blood
priv fn both_sources() -> (str, str) needs { std.tasks.Tasks } fails { std.tasks.Cancelled } {
    all {
        available("cache", 20)?,
        available("archive", 5)?,
    }
}
```

`all` waits for both arms and returns a tuple in arm order, even though the archive's virtual delay is shorter. Its test checks `cache == "cache"` and `archive == "archive"`. If an arm fails, `all` cancels and joins its siblings before propagating the failure.

### `race` takes the first outcome

```blood
priv fn first_result() -> str needs { std.tasks.Tasks } fails { std.tasks.Cancelled } {
    race {
        available("cache", 5)?,
        available("archive", 20)?,
    }
}
```

`race` takes the first result, whether it is a value or a typed failure. It then cancels the other arms and joins them before returning. The first test expects `cache`.

A second test puts the slower source first to make virtual scheduling visible:

```blood
let winner = race {
    available("slow", 50)?,
    available("fast", 5)?,
}
assert winner == "fast"
```

The five-millisecond fiber finishes first even though its arm appears second. This is a VM test; native inline deterministic execution would not prove the same timing rule.

The `?` inside each arm propagates that arm's failure into the task outcome being coordinated. The combinator then applies its own rule for cancellation and propagation.

### `race_ok` waits for a success

Sometimes an early error should not end the operation. `race_ok` keeps waiting when an arm fails:

```blood
priv fn first_success() -> str needs { std.tasks.Tasks } fails { std.tasks.Cancelled, Unavailable } {
    race_ok {
        unavailable("cache", 1)?,
        available("archive", 10)?,
    }
}
```

The cache error doesn't cancel the archive, so the result is `archive`. By contrast, the test that replaces `race_ok` with `race` catches `Unavailable { source: "cache" }`: an ordinary race takes that early error as its first result.

If every arm fails, `race_ok` raises the first error **in source order**, not whichever error happened to finish first. Our test makes the distinction explicit:

```blood
let first = try {
    let _ = race_ok {
        unavailable("cache", 20)?,
        unavailable("archive", 5)?,
    }
    ""
} catch {
    std.tasks.Cancelled {} => "cancelled",
    Unavailable { source } => source,
}
assert first == "cache"
```

The archive fails first in virtual time, but the cache is the first source arm. `race_ok` waits for both outcomes and then chooses `cache` according to that rule.

Use `all` when every result is required, `race` when the first outcome decides the operation, and `race_ok` when failures may be skipped while another arm can still succeed. All three join their remaining work rather than abandoning it.

## Deadlines cancel and join

`with_timeout` gives a body a deadline:

```blood
let timed_out = try {
    let _ = with_timeout(std.time.millis(5)) {
        available("archive", 50)?
    }
    false
} catch {
    std.tasks.Timeout {} => true,
    std.tasks.Cancelled {} => false,
}
assert timed_out
```

The body needs fifty virtual milliseconds, but its deadline is five. `with_timeout` cancels the body, joins it, and fails with `std.tasks.Timeout`. The catch turns that expected error into a boolean the test can assert.

A non-positive duration is a separate boundary case: `with_timeout` fails immediately without running its body. Our test puts `assert false` inside a zero-millisecond body. Passing proves that the body was skipped rather than executed before the timeout was reported.

Deadline cancellation needs a scheduler that can run the timer and body concurrently. VM fibers and native `PoolTasks` provide that concurrency. Native inline deterministic execution can't preempt a long-running body merely because a timer was requested. More generally, cancellation is not arbitrary instruction-level preemption: the cancelled work must return or reach an operation that responds to cancellation.

## Cancellation still includes cleanup

We can observe the difference between requesting cancellation and finishing the task with a small event log. Before the example, we need one cleanup rule: `defer action` registers an action for the current block. On structured exits—including ordinary fallthrough, `return`, `?` propagation, and `fail`—Blood runs deferred actions; multiple defers run in reverse registration order. Traps are different in v0.0.25: they skip deferred actions.

Here, cancellation wakes `sleep`, which fails with `Cancelled`. Propagating that failure exits the worker through its deferred cleanup. Inside another test with the deterministic providers, use a channel to record that cleanup:

```blood
let events = std.sync.Channel.unbounded<str>()
scope {
    let worker = fork {
        defer { assert events.send("cleanup").is_ok() }
        std.tasks.sleep(std.time.seconds(60))?
        assert events.send("finished").is_ok()
    }
    std.tasks.Task.cancel(move worker)
}
std.sync.Channel.close(events)
assert std.sync.Channel.into_vec(move events) == ["cleanup"]
```

`Task.cancel(move worker)` consumes the handle and marks the task's scope cancelled. It doesn't pretend that the worker has already stopped. Cancellation wakes the `sleep`, so control leaves the worker through its `defer`, which records `cleanup`. The code after the sleep never records `finished`.

The assertion is outside the scope. Its exact event list, `["cleanup"]`, demonstrates that scope exit waited for the worker and its cleanup before returning. Closing and consuming the channel afterward follows the same lifecycle as our producer example.

For code that doesn't sleep or wait on a cancellation-aware operation, `std.tasks.scope_token()` provides `is_cancelled` and `cancel` for cooperative checks. A long computation should check at suitable boundaries; the scope still waits for that computation to return. The guarantee is joined cleanup, not instant termination at an arbitrary instruction.

## Complete example and checked commands

Here is the complete `main.blood`. Its `main` root selects the native pool and live standard output. Because it provides those layers itself, it doesn't repeat `Tasks` or `Stdio` in a `needs` row:

```blood
{{#include ../../examples/wordworks/main.blood}}
```

The three native tests are in `native_tests.blood`:

```blood
{{#include ../../examples/wordworks/native_tests.blood}}
```

The eight deterministic tests are in `main_tests.blood`:

```blood
{{#include ../../examples/wordworks/main_tests.blood}}
```

Run the whole mixed suite first:

```sh
blood check
blood lint
blood test --timeout 10
```

On a fresh copy, the output is:

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=11 executed=11 passed=11 failed=0 skipped=0 refused=0
```

The ordinary test run chooses native execution for the `PoolTasks` tests and VM execution for the deterministic ones. `blood test --list` shows those engine choices next to the full test names.

To execute each lane separately after the full run, bypass verdict reuse so the counters show fresh executions:

```sh
BLOOD_NO_VERDICT_CACHE=1 blood test --engine native native_tests.blood --timeout 10
BLOOD_NO_VERDICT_CACHE=1 blood test --engine vm main_tests.blood --timeout 10
```

```text
ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0
ok listed=0 picked=8 executed=8 passed=8 failed=0 skipped=0 refused=0
```

`BLOOD_NO_VERDICT_CACHE=1` changes only verdict reuse; it doesn't change the scheduler. Without it, unchanged focused tests may report `cached` instead of `executed`.

Finally, run the native program:

```sh
blood run
```

```text
line counts: 2 5 1
scoped total: 7
channel total: 8
```

The printed order is deterministic even though the line counts and explicit tasks may execute concurrently. `par_map` preserves result positions, the scope joins its task handles, and the channel example drains and closes before finishing.

The practical model is consistent throughout: choose a scheduler at a root, declare `Tasks` in helpers that need it, consume every task handle, close and drain channels before joining, and let scope exit account for remaining work. Deterministic fibers and virtual time then let tests check the ordering and cancellation rules without depending on machine timing.

## Exercises

1. Add a line containing only spaces to the `par_map` test. Predict its count, then add assertions for a line with leading and trailing spaces.
2. Change `collect_counts` to `Channel.new<u64>(1)`. Why can the bounded producer still finish while the caller receives? Run the native channel test, then restore whichever capacity you prefer.
3. Swap the delays in the all-errors `race_ok` test. Which error should still be returned? Change the expectation only after predicting the source-order rule, and run the VM tests.
4. Add a second deferred event to the cancellation worker. Apply the reverse-registration-order rule to predict which deferred event is recorded first, update the exact event expectation, and run its focused VM test.
5. Change the positive deadline to `std.time.millis(0)`. Which existing test now covers the same rule, and why doesn't the slow source's fifty-millisecond delay matter?
