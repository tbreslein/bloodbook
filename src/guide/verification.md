# Property Testing and Model Checking

An ordinary test asks whether one chosen input produces the right result. That is still useful, but some rules are easier to state over a whole collection of inputs. An airlock that holds two people, for example, should accept a group exactly filling the remaining space, not just the particular examples we happened to write down.

In this chapter, we'll generate admission requests from a seed, deliberately break the boundary rule, and shrink the failure to a small input. Then we'll model the airlock's two doors and exhaustively explore every reachable state. These techniques answer different questions: generated trials provide evidence about inputs, while finite model exploration can prove safety properties **of the model**.

## Create the package and add `verify`

Create a package and pin it to Blood v0.0.30:

```sh
blood new airlock
cd airlock
blood toolchain use 0.0.30
blood pkg add verify --test
blood pkg lock
```

The official `verify` package contains both the property driver and finite-state explorer. `--test` makes it a test dependency, so the runnable program doesn't depend on it:

```blood
{{#include ../../examples/airlock/package.blood}}
```

A `.Blood` dependency follows the compiler's release tag. The first add or fetch needs network access to the official repository. The committed `package.lock` pins `verify` to the `v0.0.30` tag, commit `c28f09053cb2fdabfd3bd6ee6aa8222ad3614309`, and a content hash. Keep that lockfile with the example so a fresh checkout fetches the same package contents rather than whatever happens to be in a local cache.

After a successful fetch, this checks the locked dependency without network access:

```sh
blood pkg fetch --offline
```

An empty cache still needs the initial online fetch. The book's check script deliberately uses a fresh package-cache directory for this example, so its passing result doesn't depend on the maintainer's cache.

## State the admission rule

Our airlock admits a whole group or rejects it. A request that would exceed capacity returns `.None`; an exact fit returns the new occupancy. Put this in `main.blood`:

```blood
pub const CAPACITY: u64 = 2

pub fn admit(occupied: u64, arriving: u64) -> Option<u64> {
    let total = occupied + arriving
    if total <= CAPACITY {
        .Some(total)
    } else {
        .None
    }
}
```

We could test `admit(0, 2)` and `admit(2, 1)` directly. Those are valuable boundary examples. A property lets us also state what should happen for every generated pair:

- If the total fits, admission returns `.Some(total)`.
- If the total is too large, admission returns `.None`.

The generated values will be bounded, so calculating `total` cannot overflow. Properties need the same care about preconditions and arithmetic as ordinary code.

## Draw inputs from a `Tape`

Blood's `std.Tape` records the choices that produce a generated input. The test driver can replay those choices and try simpler ones after a failure. Add this helper below `admit`:

```blood
priv fn admission_property(mut t: std.Tape) -> bool {
    let occupied = t.uint_span(0, CAPACITY)
    let arriving = t.uint_span(0, 4)
    t.show("occupied", occupied)
    t.show("arriving", arriving)

    let total = occupied + arriving
    match admit(occupied, arriving) {
        .Some(after) => total <= CAPACITY && after == total,
        .None => total > CAPACITY,
    }
}
```

`uint_span` includes both endpoints. It can produce occupancies from zero through capacity and groups of up to four people. A seeded run samples from those ranges; it doesn't guarantee that every possible value appears. `t.show` attaches names and values to a failing witness's final replay; it doesn't print every passing trial.

Create `main_tests.blood` with `namespace airlock` at the top. This first version of the property test uses a fixed starting seed and one hundred trials:

```blood
test "admission accepts every exact fit" {
    verify.property(.{ name: "airlock.admission", seed: 37, trials: 100 }) { mut t =>
        admission_property(mut t)
    }
}
```

The closure receives a mutable tape and returns whether the property held. `verify.property` runs the trials, shrinks a failure, and asserts an acceptable verdict. The explicit name becomes part of failure identities and replay tokens. The seed makes the fresh trial sequence deterministic; it doesn't turn generated testing into one fixed example.

Run just this test on the native engine:

```sh
blood test --engine native --timeout 10 'airlock.admission accepts every exact fit'
```

```text
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

One passing `cases=1` test case contains the driver's generated trials. The test-runner case count is not the number of property trials.

## A boundary bug and a shrunk counterexample

Let's make the exact-fit condition deliberately wrong in `main.blood`:

```blood
if total < CAPACITY {
```

Now a total of exactly two is rejected. Run the same seeded property command again. This output is abridged to the property failure, replay token, and summary:

```text
expected proved or sampled, got violated airlock.admission property custom:falsified: property: airlock.admission failed at trial 7 of 100: draws [1, 1] (2 draws, 7 shrink replays); trace: occupied=1, arriving=1; seed 37; replay bt1_17_airlock.admission_5389422738910306235_1_1 (trial_seed 5389422738910306235, campaign_seed 37)
  replay token: bt1_17_airlock.admission_5389422738910306235_1_1

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The command exits with status 1. The fresh run started at campaign seed 37, and the failing trial had seed 5389422738910306235. More importantly, the reported input has only two draws: `occupied=1` and `arriving=1`. One person is already inside and one arrives, so the total is exactly two. The buggy `<` rejects it.

Shrinking tries simpler tapes while preserving the same failure. Here it simplified the drawn values to `[1, 1]` in seven shrink replays. This property always consumes two draws, so shrinking couldn't reduce the draw count; the useful simplification was in the values themselves. Treat the result as a **small counterexample**, not proof that no simpler failing input exists anywhere. Blood's shrinker uses a replay budget and heuristics; if that budget runs out, the detail says so. Our job is to understand the reported input, not to infer a global minimality guarantee.

The `t.show` calls explain the draws in domain terms. Without them, we would have to work out which span consumed each draw before seeing the admission request.

## Replay once, then keep a regression

The `bt1_` token contains the information needed for strict replay. This token belongs to the in-process `verify` driver, so pass it back through `replay` or `regress`. Don't paste it into `blood test --replay`: that CLI option expects a test-runner token for an exact seeded test root, not the nested `airlock.admission` property suite.

To run only this witness while investigating, temporarily replace the property's other options with `replay`:

```blood
verify.property(.{
    name: "airlock.admission",
    replay: "bt1_17_airlock.admission_5389422738910306235_1_1",
}) { mut t =>
    admission_property(mut t)
}
```

The suite name and property body must still match what the token represents. Replay checks the recorded draws rather than hoping the same fresh trial appears again. A changed body that consumes a different sequence of draws can be rejected as a drifted replay instead of silently testing something else.

For a one-off replay, `replay` ignores `trials` and `regress`. After restoring `total <= CAPACITY`, the same witness should pass. To run it before every new seeded batch, keep it in `regress` instead:

```blood
test "admission accepts every exact fit" {
    verify.property(.{
        name: "airlock.admission",
        seed: 38,
        trials: 100,
        regress: ["bt1_17_airlock.admission_5389422738910306235_1_1"],
    }) { mut t =>
        admission_property(mut t)
    }
}
```

Each strict regression replay runs first, followed by the fresh trials. The completed configuration uses fresh seed 38 rather than repeating the original 37 campaign, so the saved witness doesn't merely duplicate a fresh trial we would run anyway. A regression that fails or cannot be replayed stops the run; it isn't skipped to make room for a green result. New failing witnesses can be added to this vector as they are found. This complements an ordinary named test for an important boundary: the token preserves the exact generated witness, while a hand-written example keeps the requirement easy to read.

The completed example uses this regression-enabled version. Its passing result confirms that the old failing request now succeeds and that the new seeded trials also hold.

## Sampled is not proved

A property driver returns the same `Proof` verdict family used by the model explorer. `verify.property` asserts that verdict for us. When we want to inspect it, `verify.check` runs the same kind of property without asserting:

```blood
let proof = verify.check(.{ name: "airlock.sample", seed: 37, trials: 12 }) { mut t =>
    admission_property(mut t)
}
assert proof is .Sampled { accepted: 12, rejected: 0, masked: 0 }
```

Twelve accepted trials produce `.Sampled`. This is useful evidence, but it doesn't establish the rule for every possible input. Increasing the trial count can find more bugs; it cannot turn sampling into an exhaustive proof.

An empty run is different again:

```blood
let proof = verify.check(.{ name: "airlock.empty", trials: 0 }) { mut t =>
    admission_property(mut t)
}
assert proof is .Unknown { reason: .NoTrials, .. }
```

Zero trials decide nothing, so the verdict is `.Unknown`, not a successful sample. Rejecting every generated request with tape assumptions can also produce `.Unknown` with `.AllRejected`. The asserting property driver doesn't accept these outcomes as passes.

## Move from input space to state space

Admission has one pure input and result. The doors have history: whether we may open the inner door depends on the outer door's current state. A finite model makes that state and its transitions explicit.

Our model has four actions and two boolean state fields. Put these declarations in `main_tests.blood`, above the tests:

```blood
@derive(Copy, Eq, Hash, Show)
pub enum Action {
    OpenOuter,
    OpenInner,
    CloseOuter,
    CloseInner,
}

@derive(Copy, Eq, Hash)
pub struct Doors {
    pub outer_open: bool,
    pub inner_open: bool,
}

@derive(Copy)
pub struct DoorModel {
    pub interlock: bool,
}
```

`Eq` and `Hash` let the explorer recognize a state it has already visited. `Copy` provides the small values and cloning this model needs. `Show` on `Action` lets `dbg` print a readable witness later.

The `interlock` flag is deliberate configuration for our experiment. `false` plants a broken model that lets both doors open; `true` restores the intended rule. In a real model, configuration should represent facts or variations we mean to check, not hide an unexplained way to make a proof pass.

## Initial states, actions, and steps

A `verify.Model<S, A>` implements four operations. Here is the complete `impl` block for our door model; read it one operation at a time:

```blood
impl verify.Model<Doors, Action> for DoorModel {
    fn init(_m: Self, mut out: Vec<Doors>) {
        out.push(Doors { outer_open: false, inner_open: false })
    }

    fn actions(m: Self, s: Doors, mut out: Vec<Action>) {
        if !s.outer_open && (!s.inner_open || !m.interlock) {
            out.push(.OpenOuter)
        }
        if !s.inner_open && (!s.outer_open || !m.interlock) {
            out.push(.OpenInner)
        }
        if s.outer_open {
            out.push(.CloseOuter)
        }
        if s.inner_open {
            out.push(.CloseInner)
        }
    }

    fn step(m: Self, s: Doors, a: Action) -> Option<Doors> {
        match a {
            .OpenOuter => if !s.outer_open && (!s.inner_open || !m.interlock) {
                .Some(Doors { outer_open: true, ..s })
            } else {
                .None
            },
            .OpenInner => if !s.inner_open && (!s.outer_open || !m.interlock) {
                .Some(Doors { inner_open: true, ..s })
            } else {
                .None
            },
            .CloseOuter => if s.outer_open {
                .Some(Doors { outer_open: false, ..s })
            } else {
                .None
            },
            .CloseInner => if s.inner_open {
                .Some(Doors { inner_open: false, ..s })
            } else {
                .None
            },
        }
    }

    fn check(_m: Self, s: Doors, mut broken: Vec<verify.FailureId>) {
        if s.outer_open && s.inner_open {
            broken.push(verify.FailureId.invariant("doors", .Custom("both_open")))
        }
    }
}
```

- `init` appends every initial state to a caller-owned vector. We have one: both doors closed.
- `actions` appends the actions legal in a state. Opening a door requires it to be closed and, when the interlock is enabled, the other door to be closed too. Closing is legal only when that door is open.
- `step` computes a transition without mutating a hidden world. It returns `.Some(next)` for a legal action and `.None` for an illegal one. Its conditions repeat those in `actions`; keeping those two views of legality consistent is part of writing the model.
- `check` appends an entry for each broken safety invariant. Our rule is that both doors are never open together. The operation name `doors` and custom kind `both_open` will appear in a violation.

Checking only some states, or forgetting the invariant in `check`, would change what the explorer can establish.

Bind the model, state, and action types once with `verify.spec`:

```blood
priv fn door_spec(interlock: bool) -> verify.Spec<DoorModel, Doors, Action, verify.Exact<DoorModel, Doors>> {
    verify.spec<DoorModel, Doors, Action>(DoorModel { interlock })
}
```

We can then ask the same specification for an asserting exploration or a returned verdict.

## A shortest path to a broken invariant

Start with the broken configuration. Temporarily add this named test and ask for exhaustive exploration:

```blood
test "intentional broken interlock proof" {
    let _space = door_spec(false).explore(.{ name: "airlock.bug" })
}
```

Run that exact test:

```sh
blood test --engine native --timeout 10 'airlock.intentional broken interlock proof'
```

`explore` asserts `.Proved`, so this run fails. The following output is abridged to that failure and summary:

```text
expected proved, got violated airlock.bug doors custom:both_open: airlock.bug breaks doors custom:both_open after 2 steps

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The explorer found a violation in two actions. Replace the temporary test with this passing negative control. It uses `try_explore`, which returns an `Explored` value without asserting its verdict:

```blood
test "a broken interlock has a two-action counterexample" {
    let spec = door_spec(false)
    let found = spec.try_explore(.{ name: "airlock.bug" })
    let .Violated { id, detail, witness: .Trace { steps, .. }, .. } = found.verdict else {
        assert false
        return
    }
    dbg(detail.clone())
    dbg(steps.clone())
    assert id.kind == .Custom("both_open")
    assert detail == "airlock.bug breaks doors custom:both_open after 2 steps"
    assert steps == [.OpenOuter, .OpenInner]
}
```

A `.Violated` verdict carries a witness. For this safety failure it is `.Trace`, whose `steps` lead from an initial state to the bad state. Breadth-first exploration records a shortest path: open the outer door, then open the inner door. There is no need to infer the sequence from the final state alone.

The two `dbg` calls print the detail and action list before the assertions. Run this named test with output enabled:

```sh
blood test --engine native 'airlock.a broken interlock has a two-action counterexample' --show-output
```

This output is abridged to the two debug lines and summary:

```text
main_tests.blood:110: airlock.bug breaks doors custom:both_open after 2 steps
main_tests.blood:111: [Action.OpenOuter, Action.OpenInner]

ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

The test passes because finding this particular bug is the intended outcome. `try_explore` is therefore useful for negative controls and verdict inspection; `explore` is the fail-by-default choice for a model that should be safe.

## Fix the model and exhaust the space

Change the configuration to enable the interlock:

```blood
let space = door_spec(true).explore(.{ name: "airlock.proof" })
assert space.states_len() == 3
assert space.generated_edges() == 4
```

Now `explore` returns a `Space` only after a `.Proved` verdict. The three reachable states are:

1. both doors closed;
2. only the outer door open;
3. only the inner door open.

The four edges open either door from the closed state and close it again. The both-open state is unreachable. Because `explore` has already asserted `.Proved`, reaching these assertions means the walk finished without a state or depth bound stopping it; we don't need a separate exhaustion assertion.

This is a real exhaustive result, but its scope matters. We proved the stated safety invariant for this finite door model. We did not prove that a physical interlock works, that another implementation matches the model, or that some property we didn't write is true.

## Read all five verdicts without overclaiming

`Proof<A>` has five variants. Our example deliberately observes each one:

| Verdict | Where we saw it | What it means |
| --- | --- | --- |
| `.Proved` | Exhaustive exploration with the interlock enabled | Every reachable state and edge in this exact finite exploration was checked. This is a proof within the model and its stated checks. |
| `.Bounded` | `try_explore` with `max_depth: .Some(0)` | Exploration stopped at a state or depth limit. It is not a proof, even if every visited state passed. |
| `.Sampled` | Twelve passing admission trials | The accepted generated trials passed. This is evidence, not exhaustive coverage. |
| `.Violated` | Broken admission or broken doors | The driver found a concrete counterexample, with details and a witness appropriate to the driver. |
| `.Unknown` | A property configured with zero trials | The driver couldn't decide. Inspect its reason and detail instead of treating it as either a pass or a counterexample. |

The bounded check in the completed tests is explicit:

```blood
let found = door_spec(true).try_explore(.{ name: "airlock.bound", max_depth: .Some(0) })
assert found.verdict is .Bounded {
    states: 1,
    edges: 0,
    depth: 0,
    reason: .MaxDepth,
}
```

At depth zero, the explorer has visited only the initial state. It hasn't checked the open-door states. A larger finite graph or an unbounded one makes this distinction even more important: stopping within budget says nothing about what lies beyond the budget.

Use `explore` when only an exhaustive proof is acceptable and `try_explore` when the test will handle every verdict. Similarly, use `verify.property` for fail-by-default property tests and `verify.check` when inspecting the result. Don't replace a verdict assertion with a match that ignores `.Bounded` or `.Unknown`.

## Complete example and checked commands

Here is the complete `main.blood`, including the admission property and small runnable program:

```blood
{{#include ../../examples/airlock/main.blood}}
```

The complete `main_tests.blood` contains the door model, regression token, negative control, and verdict checks:

```blood
{{#include ../../examples/airlock/main_tests.blood}}
```

Check and lint the example's own source files. The explicit lint targets avoid mixing advice about the upstream dependency with findings in this package:

```sh
blood check
blood lint main.blood main_tests.blood
blood test --engine native --timeout 10
blood run
```

On a fresh copy with the locked dependency fetched, the output is:

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0
0 + 2: 2
2 + 1: rejected
```

The six tests cover the property and its regression, sampled and empty property outcomes, the broken model's exact witness, exhaustive exploration of the fixed model, and a bounded exploration. Passing them doesn't combine these into one stronger claim: the property remains sampled, and the proof remains a proof of the door model.

Use `blood map --sig 'verify.*'` and `blood show --docs verify.Model verify.Proof` to inspect the pinned APIs as they evolve. This chapter has stayed with deterministic properties and finite safety exploration; liveness, conformance, linearizability, and mutation campaigns need their own treatment.

## Exercises

1. Change the completed admission property's fresh seed from 38 to 39 and run it. Predict whether the saved regression still runs before the new fresh trials, then check by temporarily restoring the `<` bug.
2. Change the bounded exploration's `max_depth` from 0 to 1. Inspect the new verdict and statistics. Why is a larger successful bound still not `.Proved`?
3. Temporarily remove the `both_open` entry from `check` and explore the broken model. What does the resulting proof say, and which important rule did it never check? Restore the invariant afterward.
4. Add a fixed unit test that starts with only the outer door open and verifies that `verify.Model.step` rejects `OpenInner` when the interlock is enabled. Then check that `CloseOuter` returns to the both-closed state.
