# Values, Functions, and Control Flow

FizzBuzz gave us a working program before we stopped to examine all of its parts. In this chapter, we'll slow down and look at those parts directly: primitive values, local bindings, functions, expressions, and loops.

We'll build a small number laboratory with deterministic calculations and tests. The examples stay deliberately small, but each one demonstrates a rule we can reuse in larger programs.

## A small number laboratory

Create a new package and pin it to Blood v0.0.28:

```sh
blood new numberlab
cd numberlab
blood toolchain use 0.0.28
```

The manifest names the `numberlab.main` entry point:

```blood
{{#include ../../examples/numberlab/package.blood}}
```

We'll replace the generated code in `main.blood` as we go. If you want to see where a piece belongs, the complete file appears later in the chapter.

## Primitive values and local bindings

A **value** is a piece of data, such as a number, a Boolean, or a string. Every value has a type. Blood's everyday numeric types are:

- signed integers: `i8`, `i16`, `i32`, and `i64`;
- unsigned integers: `u8`, `u16`, `u32`, and `u64`;
- floating-point numbers: `f32` and `f64`.

The number in an integer type's name is its width in bits. Signed integers can represent negative and nonnegative values; unsigned integers represent nonnegative values. The floating-point types provide single- and double-precision numbers. We'll use `u64` for most counts in this chapter, but a small `u8` or a negative `i64` is just as much a typed value.

A `bool` is either `true` or `false`. We've also already used `str` for strings. Let's put several of these values in a test:

```blood
test "primitive values" {
    let small: u8 = 255
    let signed: i64 = -4
    let single: f32 = 0.25
    let double: f64 = 0.5
    let ready: bool = true

    assert small == 255
    assert signed == -4
    assert single == 0.25
    assert double == 0.5
    assert ready
}
```

A `let` binding gives a local name to a value. Here, the type annotation after each name chooses the value's type. The integer literals in the assertions then take their types from the values they are compared with, so we don't need to annotate every literal separately.

We can also attach a type directly to a numeric literal with a suffix, as in `5u64`. This is useful when there isn't enough surrounding context to choose a type. If Blood can't determine a numeric literal's type, it can refuse the program with an `untyped_literal` diagnostic rather than guessing.

The default integer arithmetic is checked. Addition, subtraction, multiplication, and unary integer negation trap if their result doesn't fit the type; division by zero also traps. This doesn't mean every arithmetic mistake becomes a compile error. It means we need to consider the range of values a calculation can receive, and a test can help us observe a failure at runtime.

## Functions and tail expressions

Our first function answers a simple question about a `u64`:

```blood
/// Return true exactly when `n` is divisible by two.
pub fn is_even(n: u64) -> bool {
    n % 2 == 0
}
```

The `fn` keyword introduces a function, and `pub` makes it public. The parameter `n` has type `u64`, and `-> bool` declares the return type. A caller must provide an argument of the parameter's type; the function promises to produce the declared result type.

The body contains one expression, `n % 2 == 0`. The remainder operation and comparison produce a `bool`, which becomes the function's result. This final expression is called a **tail expression**. We don't write `return` before it or put a semicolon after it.

The line beginning with `///` is a documentation comment. It describes the definition that follows, and tools such as `blood show --docs` can display it. Blood also has ordinary line comments beginning with `//`, which we'll use inside a later function. Both kinds run to the end of their line; Blood does not have block comments.

Function parameters have their own borrowing and mutation modes. In this chapter, our functions only read their parameters. We can leave the `mut` and `move` parameter modes for the ownership chapter and still cover the ordinary local behavior here.

## An `if` is an expression

We used `if` to select FizzBuzz labels earlier. The same rule works with any value-producing branches:

```blood
pub fn parity(n: u64) -> str {
    if is_even(n) {
        "even"
    } else {
        "odd"
    }
}
```

The condition must produce a `bool`. We pass `n` to `is_even`, rather than comparing a separate Boolean with `true`. If the call returns `true`, the condition succeeds and the `if` takes its first branch. Otherwise, it takes the `else` branch.

Each branch has a string tail expression, so the entire `if` expression has type `str`. That `if` is also the function's tail expression. There is only one value-producing path through the syntax, even though there are two possible paths at runtime.

This is why we don't need a `return` in either branch. When an `if` supplies a value, the branches must agree on that value's type, and the `else` supplies the result when the condition is false.

We can use the Boolean result directly in assertions too. The `!` operator negates it:

```blood
assert is_even(8)
assert !is_even(7)
```

The first assertion passes when `is_even(8)` is true. The second passes when `is_even(7)` is false.

## An explicit early return

A tail expression is the usual way to return a function's final result. Sometimes an early `return` makes a guard clearer. The `distance` helper is only used within this package and its tests, so we declare it with `priv` rather than `pub`:

```blood
/// Return the nonnegative distance between two counts.
priv fn distance(a: u64, b: u64) -> u64 {
    if a >= b {
        return a - b
    }
    b - a
}
```

We want a nonnegative distance even though the inputs are unsigned. If `a >= b`, subtracting `b` from `a` is safe, and `return a - b` immediately leaves the function with that result. If the condition is false, execution continues to `b - a`, which is safe for the same reason in the opposite direction.

The explicit return handles one case early; the tail expression handles everything else. This is a useful pattern when a guard protects the rest of a calculation. It also matters for unsigned arithmetic: subtracting a larger value would not produce a negative distance, and the default checked arithmetic would trap instead.

## Mutable locals and `while`

A `while` loop repeats its body as long as its condition is true. We can use one to add the integers from a limit down through 1:

```blood
priv fn sum_while(limit: u64) -> u64 {
    let remaining: u64 = limit
    let total: u64 = 0

    while remaining > 0 {
        total += remaining
        remaining -= 1
    }

    total
}
```

The two `let` bindings create mutable local variables. We initialize `remaining` from the parameter and `total` to zero. Inside the loop, `+=` adds to `total`, and `-=` reduces `remaining` by one. Blood evaluates the condition before every iteration, including the first one. When `remaining` reaches zero, the loop ends and the final `total` expression returns the accumulated value.

For `limit == 0`, the condition is false immediately, so the function returns zero without entering the body. For `limit == 5`, the loop adds 5, 4, 3, 2, and 1.

Notice that neither local binding has a `mut` keyword. In Blood, a local `let` binding is already mutable. There isn't a separate immutable-local spelling that we need to choose here.

### Try the old local syntax

If you're coming from a language that uses `let mut`, this rule can take a moment to settle. Let's make that change deliberately. Change only the first binding in `sum_while`:

```blood
let mut remaining: u64 = limit
```

Now run `blood check`. Blood rejects the program. The following diagnostic is abridged to its layout-independent message; the line and column numbers in your output will depend on where you placed the function:

```text
[load] rejected old_syntax: `let mut` was removed; write `let` instead (locals are mutable until borrowed) ...
```

The compiler isn't saying that mutation is forbidden. It's telling us that `mut` doesn't belong in a local `let`, because the binding is already mutable until a borrow restricts changes to it. We'll examine borrows in the ownership chapter. For now, restore `let remaining: u64 = limit` and keep `mut` out of local declarations.

## A `for` loop over a range

When we already have a range of values to visit, `for` can express the iteration without a separate counter update:

```blood
priv fn sum_for(limit: u64) -> u64 {
    let total: u64 = 0

    for n in 1u64..=limit {
        total += n
    }

    total
}
```

The inclusive range `1u64..=limit` supplies `n` with each value from 1 through `limit`. The suffix on `1` makes the range's values `u64`, matching the parameter and the accumulator. The loop updates `n` itself; only `total` needs to be changed in the body.

Our tests will check `sum_for(0)` as well as positive limits. With this start and end, the range is empty, so the function returns zero. The `while` and `for` versions calculate the same results, but they emphasize different things: `while` repeats based on a condition we manage, while `for` visits values supplied by a range.

## A stateful `loop` with a value

Some calculations don't have a fixed range, and their next step depends on more than one piece of state. Blood's stateful `loop` makes that state explicit.

Our example counts steps in a Collatz sequence. For a current value `n`, we divide by two when `n` is even and calculate `3 * n + 1` when it's odd. We stop when the value is at most 1 and report how many transformations we performed:

```blood
priv fn collatz_steps(start: u64) -> u64 {
    loop (n: u64 = start, steps: u64 = 0) {
        if n <= 1 {
            break steps
        }

        if is_even(n) {
            continue(n / 2, steps + 1)
        }

        // The next iteration receives both new state values.
        continue(3 * n + 1, steps + 1)
    }
}
```

The parentheses after `loop` declare two state variables and their initial values. On the first iteration, `n` is `start` and `steps` is zero.

Each path then does one of two things:

- `break steps` exits the loop and makes `steps` the loop's value.
- `continue(...)` starts the next iteration with new values for all of the state variables, in their declared order.

For example, starting at 6 takes the even branch, so the next state has `n == 3` and `steps == 1`. Starting at 3 takes the odd branch and continues with 10 and 1. The next iteration halves 10 to 5. Every path through the loop body must either continue with a `continue(...)` carrying the complete next state or leave the loop with `break`, `return`, `fail`, or a non-unit tail value.

The whole `loop` is the function's tail expression. Therefore, the value supplied by `break steps` becomes the value returned by `collatz_steps`. This is different from merely updating a local and reading it after the loop: the loop itself produces the result.

The explicit state also makes the calculation's transitions easy to inspect. We won't claim that this function terminates for every possible `u64`; our tests use small starting values whose sequences stay within range and reach 1. The ordinary checked-arithmetic rules still apply to `3 * n + 1`.

## Printing results and completing the package

The `main` function calls one of our calculations and interpolates its result into a string:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out("7 is ${parity(7)}\n")?
}
```

There is no `->` return type because `main` doesn't produce a separate result value. A function like this returns `()`, called **unit**, when its work is complete. The `needs` and `fails` clauses and the `?` operator have the same roles as in the previous projects.

After replacing the generated code, the complete `main.blood` is:

```blood
{{#include ../../examples/numberlab/main.blood}}
```

The four tests cover different parts of the example. The primitive-value test checks our type annotations. The parity and distance test covers both branches of each calculation, including equal values. The sum test checks that both loop implementations agree at zero, one, and five. The Collatz test covers stopping immediately, taking an even step, taking odd steps, and accumulating more than one step.

Let's check, lint, and test the finished package:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0
```

Then run it:

```sh
blood run
```

```text
7 is odd
```

We now have several ways to shape a computation. A tail expression returns a final value, while `return` leaves early. An `if` chooses a value, `while` repeats while a condition holds, and `for` visits a range. A stateful `loop` carries explicit state from one iteration to the next and can return the value supplied to `break`. These are general building blocks; none of them is specific to the number examples we used here.

## Exercises

1. Add an `is_odd` function that returns the negation of `is_even`. Test it with both zero and a positive odd number.
2. Add a test asserting that `sum_while(10)` and `sum_for(10)` agree. Predict their result before running the test.
3. Work through `collatz_steps(7)` on paper, writing the next `n` and `steps` values for each iteration. Then add a test for the final step count.
4. Change `sum_for` to use an exclusive range, `1u64..limit`. Which existing assertion fails, and why? Restore the inclusive range after observing the result.
