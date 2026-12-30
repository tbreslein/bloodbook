# Building a Complete Application

The earlier chapters each emphasized one part of Blood. This time we'll keep those parts together long enough to finish a small command-line application. Our **taskleaf** program will add tasks, list them, mark them complete, and summarize their states. It will save ordinary JSON between invocations, so running a command changes what the next command sees.

The application is deliberately small, but its boundaries are real:

- the domain owns task identifiers, titles, completion, and summary rules;
- the store owns JSON encoding, decoding, and filesystem replacement;
- the command layer owns arguments, output text, and exit statuses;
- `main` selects live services, while tests select deterministic replacements.

We'll also verify the summary rule for every completion state of four tasks. Sixteen states are few enough to check exhaustively, so adding concurrency or a generated-testing dependency would make this example harder without answering a better question.

## Requirements and package boundaries

Create the package and pin it to Blood v0.0.28:

```sh
blood new taskleaf
cd taskleaf
blood toolchain use 0.0.28
```

Add explicit capability ceilings for the filesystem, environment, and standard I/O:

```blood
{{#include ../../examples/taskleaf/package.blood}}
```

The application needs no external packages. JSON derivation and every service we use come from the standard library.

Our command contract is:

| Command | Successful result |
| --- | --- |
| `taskleaf add TITLE` | Add an open task with the next sequential ID. |
| `taskleaf list` | Print tasks in insertion order, with `[ ]` or `[x]`. |
| `taskleaf done ID` | Mark a task complete; repeating this is harmless. |
| `taskleaf summary` | Print total, completed, and open counts. |

An empty title or malformed command is a usage error with status 2. So is an unknown task ID. Filesystem and stored-data failures receive status 1. Running without arguments prints the usage line and exits successfully, which is convenient for discovering the interface.

By default, the store is `taskleaf.json` in the current directory. Setting `TASKLEAF_FILE` selects another path. That one environment control gives us a straightforward way to keep demonstrations and tests away from unrelated files.

We'll use four implementation files:

| File | Responsibility |
| --- | --- |
| `domain.blood` | Task data and rules, with no service requirements. |
| `store.blood` | JSON persistence through `std.sys.Fs`. |
| `cli.blood` | Argument parsing, command execution, output, and error presentation. |
| `main.blood` | Live provider selection and the `u8` process status. |

These are files in one package, not four packages. They share the `taskleaf` namespace and one authority boundary, but each file has a clear reason to change.

## Start with the domain

A `Task` contains exactly the facts our commands need: an unsigned `id`, an owned `title`, and a Boolean `done` state. Its derived `Eq` supports whole-value assertions, `Show` makes failures readable, and `std.Json` will let the store encode and decode tasks. A task owns its title, so we don't derive `Copy`. The store will also use the standard `std.Json` implementation for `Vec<Task>`; no hand-written collection encoding is necessary.

`Summary` is a separate value rather than three unrelated return values. It contains only integer counts, so deriving `Copy` is appropriate alongside `Eq` and `Show`. Domain failures form the closed `TaskError` enum. `EmptyTitle` needs no payload, while `UnknownTask` retains the requested identifier for the command layer's diagnostic. These are expected domain outcomes, not usage strings hidden inside a Boolean result.

### Adding and completing tasks

`add_task` borrows the vector exclusively and takes ownership of the proposed title. It trims the title into an owned string, rejects an empty result, and only then changes the vector. Our application has no removal command, and every stored task came from this operation. Consequently, `tasks.len() + 1` is the next ID, starting at 1. Validation precedes `push`, so an empty title can't consume an ID or add a partial task.

`complete_task` searches by ID rather than treating the ID as an unchecked vector index. Its returned title is an owned clone that the command can print after its mutable loan has ended. Setting an already completed task to `true` again is idempotent. If no task matches, the function fails without changing an unrelated element and without risking an out-of-bounds trap.

### Make summary a partition

The final domain operation, `summarize`, counts the two possible states and returns a `Summary`. Every task is either open or done, so `open + done == total`. That rule is easy to state, but testing only one example would leave many combinations unexamined. For four tasks there are exactly `2^4 = 16` completion states. The test at the bottom of `domain.blood` enumerates all sixteen bit patterns, independently counts the set bits, and checks both individual counts and the partition equation.

This is a small exhaustive verification, not a sampled property. It establishes the rule for all states in the finite space we chose; it doesn't establish the same test for an unbounded task collection. That's a useful fit here, and it keeps the package dependency-free.

Here is the complete domain file, including its ordinary unit tests and the exhaustive test:

```blood
{{#include ../../examples/taskleaf/domain.blood}}
```

The domain tests need no providers. Adding, completing, and summarizing are pure decisions over values, which is why we can test them before choosing a filesystem or an output layer.

## Persist values with derived JSON

The store has two operations. `load` turns a missing file into an empty vector, while other failures remain visible:

```blood
{{#include ../../examples/taskleaf/store.blood}}
```

The `try`/`catch` in `load` handles only `IoError` with kind `.NotFound`. Permission errors, other I/O failures, invalid UTF-8, and malformed JSON repropagate. Treating every read failure as an empty store could make the next `add` overwrite data that merely happened to be unavailable.

For an existing file, `std.json.decode<Vec<Task>>(text)?` uses both the derived `Task` implementation and the standard vector implementation. After two successful additions, the file contains one JSON array:

```json
[{"id":1,"title":"Write the book","done":false},{"id":2,"title":"Review","done":false}]
```

`save` moves in the opposite direction with `std.json.encode(tasks)`. It passes the encoded UTF-8 bytes to `std.sys.Fs.write_atomic`. In v0.0.28, that operation writes a sibling temporary file and atomically renames it over the destination. A failure before the rename removes the temporary file and leaves an existing destination intact. This is a better fit than streaming directly over our only copy of the store.

Atomic replacement is not a durability or concurrency promise. `write_atomic` omits `fsync`; use the durable filesystem operations when power-loss guarantees are required. Two independent taskleaf processes can also both read the same old vector and then replace it, with the later writer losing the earlier writer's update. Our small application deliberately doesn't add locking or merge concurrent processes.

The store's signature declares only `Fs`. It doesn't read `TASKLEAF_FILE`, parse arguments, or print errors. Those decisions belong to its callers.

## Turn arguments into commands

The command layer begins with two pieces of configuration. `USAGE` records the command shapes in one string, and `store_path` is the only helper that decides where the store lives. Its `needs { std.sys.Env }` row makes the environment dependency visible, and `??` supplies `taskleaf.json` only when `TASKLEAF_FILE` is absent.

Command parsing uses `std.os.args()`, which also reads through `Env`. As the standard documentation confirms, element zero is the first argument after the program name; there is no program-name element for us to skip. The `add` branch joins every remaining argument with a space. Both of these commands therefore have the same meaning:

```sh
taskleaf add "Write the book"
taskleaf add Write the book
```

The `done` branch requires exactly one ID argument. `parse_id` uses `std.num.parse_u64`, converts both malformed input and overflow into `CommandError.InvalidId`, and rejects zero because our generated IDs start at 1. Keeping that conversion here prevents parsing failures from being confused with an unknown, but well-formed, task number.

### Execute first, print after success

`execute` returns the complete successful output as a string. For `add` and `done`, it builds that output but doesn't return it until `save` succeeds. The top-level caller therefore won't print `added` or `done` for a change that couldn't be stored.

Read-only commands share the same loading path. `list` prints `no tasks` for an empty or missing store, while `summary` reports three zero counts. Extra arguments and unknown commands produce `CommandError.Usage` instead of being silently ignored.

The complete command file also defines `run`, our testable application root beneath `main`:

```blood
{{#include ../../examples/taskleaf/cli.blood}}
```

`run` has three service requirements:

- `Env` supplies the arguments and optional store path;
- `Fs` lets `execute` load and save;
- `Stdio` writes successful output or a diagnostic.

Its `try`/`catch` is where typed failures become process behavior. Usage and domain errors return status 2. I/O, UTF-8, and JSON errors return status 1. The `IoError` arm retains the failing path and uses `IoKind.message`; the JSON arm uses `Bad.format` to retain the decoder's expectation, token, and byte offset. Standard-error writes use `eprintln`, so successful stdout remains suitable for redirection.

The final catch-all `bad` is unambiguous because every earlier arm has left only `std.json.Bad`. It handles that value rather than discarding the diagnostic information.

The live entry point is now very small:

```blood
{{#include ../../examples/taskleaf/main.blood}}
```

`Host` provides the live filesystem, environment, and standard-I/O implementations. `main` returns the status produced by `run`; it contains no command rules of its own. Tests can call the same `run` function with different providers instead of maintaining a second application path.

## Test the workflow with replacement services

A command test needs more than an empty filesystem. It must also control arguments and observe both output streams. Blood's test layers provide all three kinds of state:

```blood
provide { std.sys.MemFs, std.sys.Env.Test, std.sys.Stdio.Capture } {
    // Seed arguments, run commands, and inspect output here.
}
```

Each provider owns fresh state. `MemFs` supplies `Fs` without host files. `Env.Test` supplies both `Env` and `Env.TestControl`, allowing the test to call `Env.Test.set`, `push_arg`, and `clear_args`. `Stdio.Capture` similarly supplies `Stdio` and `Stdio.CaptureControl`; `stdout_text` and `stderr_text` read independent captured streams without draining them.

The small `arguments` helper in `cli_tests.blood` declares `Env.TestControl` because it changes the test argument table. The complete integration test then performs five invocations inside one provider block. That is important: clearing arguments between runs doesn't reset the memory filesystem, so the second command sees the first command's saved tasks.

Here are all four command-level tests:

```blood
{{#include ../../examples/taskleaf/cli_tests.blood}}
```

The first test checks the complete `add`, `add`, `done`, `list`, `summary` sequence and the final JSON bytes. The second checks usage, an empty title, and a malformed ID. The last two start with existing stored bytes, invoke a failing command, and verify that those bytes were not rewritten. These are integration tests of the same `run` function the live binary calls, not simulations of its output logic.

The store tests focus on persistence itself:

```blood
{{#include ../../examples/taskleaf/store_tests.blood}}
```

They verify that a missing store isn't created merely by loading it, derived JSON round-trips through `MemFs`, replacement leaves no sibling temporary file, and malformed input produces `std.json.Bad` without rewriting the input. The command-level malformed-JSON test separately checks the formatted byte location. Together with the domain tests, the package has ten deterministic cases.

Run the complete finish gates:

```sh
blood check
blood lint
BLOOD_NO_VERDICT_CACHE=1 blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=10 executed=10 passed=10 failed=0 skipped=0 refused=0
```

We disable verdict reuse here so the counters describe fresh executions after our experiments. The tests never need the host's arguments, environment variables, files, or output streams.

## Run the real workflow

Unit and integration tests don't replace observing the actual executable. From the package directory, save its location and build into a fresh demonstration directory. Using `mktemp` gives each run a new store instead of reusing tasks from an earlier demonstration:

```sh
package_dir=$PWD
demo_dir=$(mktemp -d "${TMPDIR:-/tmp}/taskleaf-demo.XXXXXX")
blood build -o "$demo_dir/taskleaf"
cd "$demo_dir"
export TASKLEAF_FILE="$PWD/tasks.json"
```

Now run these commands in order:

```sh
./taskleaf add Write the book
./taskleaf add Review
./taskleaf list
./taskleaf done 1
./taskleaf summary
./taskleaf list
```

The output is:

```text
added 1: Write the book
added 2: Review
1 [ ] Write the book
2 [ ] Review
done 1: Write the book
summary: 2 total, 1 done, 1 open
1 [x] Write the book
2 [ ] Review
```

Every invocation is a new process. The later commands know about earlier tasks only because they decode the same `tasks.json`. After the final command, that file contains:

```json
[{"id":1,"title":"Write the book","done":true},{"id":2,"title":"Review","done":false}]
```

A malformed ID follows the documented error path:

```sh
./taskleaf done nope
echo $?
```

```text
taskleaf: invalid task ID: nope
2
```

The command writes no successful output and leaves the store unchanged. The integration tests check the same status and stderr text through the captured services. Store preservation is checked in this live workflow for a malformed ID, and in separate integration tests for an unknown ID and malformed JSON.

Before editing the package again, return to the directory we saved:

```sh
cd "$package_dir"
```

## Break the summary rule on purpose

The exhaustive test gives us a useful place to check the test suite itself. In `domain.blood`, change only the condition in `summarize`:

```blood
if !task.done {
```

Run the focused test without reusing an earlier passing verdict:

```sh
BLOOD_NO_VERDICT_CACHE=1 blood test 'taskleaf.summary partitions every four-task completion state'
```

The command exits with status 1. This output is abridged to the first comparison and summary:

```text
4 != 0

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The first bit pattern represents four open tasks, so `expected_done` is zero. Our reversed condition counts all four as done and produces four instead. The test stops at that concrete state rather than merely reporting that some generated input failed.

Restore `if task.done {` and run the full gates again. Then repeat a real command in another new store inside the same fresh demonstration directory:

```sh
TASKLEAF_FILE="$demo_dir/restored.json" blood run -- add After fix
```

```text
added 1: After fix
```

This sequence matters: the focused failure, restored source, ten passing tests, and successful new invocation are separate observations. A green cached verdict after editing wouldn't demonstrate the same restoration.

## What this application ties together

The path through taskleaf is now visible from input to result:

1. `Env` supplies arguments and the store path.
2. `cli.blood` validates command shape and parses IDs.
3. `store.blood` loads a `Vec<Task>` or returns an empty vector for a missing file.
4. `domain.blood` applies the requested rule or returns `TaskError`.
5. `Fs.write_atomic` publishes changed JSON for mutating commands.
6. Only successful execution returns output for `Stdio` to print.
7. The top-level catch chooses a diagnostic and exit status for every declared failure.

Ownership explains the data movement along that path. The domain borrows the vector to change it, moves in new titles, and clones only text that must outlive a mutable loan. Derivation handles the JSON representation without hiding service requirements. Explicit providers make the live and test environments different at the root while leaving the application logic unchanged.

There are still deliberate limits. Each command that loads tasks reads the whole store, and each successful mutating command rewrites it. There is no schema migration, semantic validation of hand-edited duplicate IDs, file locking, or merge protocol. Those are reasonable next design questions, not features we need to hide in this capstone. Within its stated single-writer workflow, we now have a useful application whose commands, persistence, failures, and deterministic tests all agree.

## Exercises

1. Add a test that runs `summary` with no store and expects `summary: 0 total, 0 done, 0 open`. Then add a task, delete its file through `Fs`, and confirm that a later `list` starts empty again.
2. Add an `open ID` command that changes a completed task back to open. Which domain and command tests belong beside the existing completion cases? Check its behavior when repeated.
3. Add a `remove ID` command. Before implementing it, decide why `tasks.len() + 1` would then reuse an identifier. Change the stored representation or ID rule so removal doesn't cause reuse, and add a persistence test for that decision.
4. Replace `write_atomic` with `std.sys.write_text` after inspecting its documentation. Which stronger durability guarantee does that operation request, and which limitations from this chapter still remain?
