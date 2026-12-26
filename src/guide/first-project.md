# A First Project

We now know how to create, check, test, and run a Blood package. In this chapter, we'll use that workflow to build a small number game called FizzBuzz. Along the way, we'll work with a typed function, conditions, a range, string interpolation, and several assertions.

We won't need to memorize these features before using them. We'll try them in a complete program, inspect the output, and then make a mistake on purpose to see what our test can tell us.

## The rules of the game

Our program will consider the numbers from 1 through 15. For each number, it will print:

- `FizzBuzz` if the number is divisible by both 3 and 5;
- `Fizz` if it is divisible by 3 but not 5;
- `Buzz` if it is divisible by 5 but not 3;
- the number itself otherwise.

This is a useful first project because the output is predictable. We can test each rule without providing interactive input or relying on random numbers.

## Creating the package

Let's create a new package and pin it to the same Blood version we used in Getting Started:

```sh
blood new fizzbuzz
cd fizzbuzz
blood toolchain use 0.0.22
```

The package manifest now names our new project and its entry point:

```blood
{{#include ../../examples/fizzbuzz/package.blood}}
```

The structure is the same as the `hello` package's. This time, `entry` selects `main` in the `fizzbuzz` namespace.

## Choosing a label for one number

We'll separate the game's rules from the code that prints the sequence. Open `main.blood`, keep its `namespace fizzbuzz` line, and replace the generated `greet` function with this one:

```blood
pub fn label(n: i64) -> str {
    if n % 15 == 0 {
        "FizzBuzz"
    } else if n % 3 == 0 {
        "Fizz"
    } else if n % 5 == 0 {
        "Buzz"
    } else {
        "$n"
    }
}
```

The parameter `n` has type `i64`, a signed 64-bit integer. The function returns a `str`, just as `greet` did. This time, though, the result depends on the argument.

The `%` operator calculates a remainder. If `n % 3` is zero, for example, then `n` is divisible by 3. We check divisibility by 15 first because a number divisible by both 3 and 5 is also divisible by 15.

An `if` is an expression in Blood: it produces a value. Each branch here produces a string, and that string becomes the value of the function. We don't need a `return` keyword or semicolons after the branch expressions.

The last branch uses **interpolation** to turn the number into text. Within a string, `$n` inserts the value of `n`. If none of the divisibility conditions is true, `label(7)` therefore returns `"7"`.

The order of these branches matters. We'll come back to that after we have a test.

## Printing the sequence

Next, replace the generated `main` function with this version:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    for n in 1i64..=15i64 {
        std.sys.Stdio.write_out("${label(n)}\n")?
    }
}
```

The `for` loop visits every integer in an **inclusive range**. The `..=` operator includes both endpoints, so this range contains 1, 15, and the integers between them.

The `i64` suffix on each endpoint gives it the same integer type as `label`'s parameter. That lets us pass each `n` directly to `label`. Types can often be inferred, but an explicit suffix is useful when we want to choose a particular integer type.

Inside the loop, `${label(n)}` interpolates the result of a function call. We use braces because the expression is more than a simple variable name. The `\n` adds a newline after each label. The `std.sys.Stdio` service and `?` error propagation are the same ones we used for our first greeting; later chapters will look at services and failures in more detail.

## Testing the rules

Finally, replace the generated test with four assertions that exercise the different paths through `label`:

```blood
test "labels multiples and other numbers" {
    assert label(1) == "1"
    assert label(3) == "Fizz"
    assert label(5) == "Buzz"
    assert label(15) == "FizzBuzz"
}
```

The first assertion covers an ordinary number. The next two cover the individual Fizz and Buzz rules. The last one is especially important: 15 must not be handled by either of those earlier-looking rules.

At this point, the complete file should look like this:

```blood
{{#include ../../examples/fizzbuzz/main.blood}}
```

Let's check the package and run its test:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0
```

There is one test containing four assertions, so the summary reports one executed and passed test.

Now we can run the whole sequence:

```sh
blood run
```

```text
1
2
Fizz
4
Buzz
Fizz
7
8
Fizz
Buzz
11
Fizz
13
14
FizzBuzz
```

The pure `label` function made the rules easy to test without capturing program output. The small `main` function then used those rules to produce something we could observe directly.

## Put the branches in the wrong order

Our test passes, but it isn't decoration. Let's see what it catches when we make a plausible editing mistake. Move the check for multiples of 15 below the other two checks, leaving this intentionally incorrect function:

```blood
pub fn label(n: i64) -> str {
    if n % 3 == 0 {
        "Fizz"
    } else if n % 5 == 0 {
        "Buzz"
    } else if n % 15 == 0 {
        "FizzBuzz"
    } else {
        "$n"
    }
}
```

Run `blood test` again. The following output is abridged to the failed assertion and summary:

```text
"Fizz" != "FizzBuzz"

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The assertions for 1, 3, and 5 still pass. When we reach 15, however, the first condition is true because 15 is divisible by 3. Blood takes that branch and returns `Fizz`; it never reaches the `FizzBuzz` branch.

To fix the program, restore the most specific condition to the top:

```blood
if n % 15 == 0 {
    "FizzBuzz"
} else if n % 3 == 0 {
    "Fizz"
} else if n % 5 == 0 {
    "Buzz"
} else {
    "$n"
}
```

Run `blood test` once more to confirm that all four assertions pass. The mistake wasn't a syntax error: both versions are valid Blood. The test helped us find a difference between the rules we intended and the rules we wrote.

## What we've built

We now have a complete, deterministic command-line program. We used a function to isolate its rules, `if` expressions to choose a result, a typed inclusive range to generate numbers, and interpolation to turn those results into output. We also saw why a test for an overlapping case can be more useful than tests for only the easiest inputs.

In the next chapter, we'll slow down and look more closely at values, functions, and control flow. For now, the complete project and its commands are enough to experiment on your own.

## Exercises

1. Change the range so the program prints through 30. Predict the last three lines before running it, then add an assertion for `label(30)`.
2. Replace `..=` with `..` in the range. What happens to the final line? Check the `Loops` section of `blood guide language` if the result surprises you.
3. Swap the `Fizz` and `Buzz` strings without changing the conditions. Which assertion fails first? Restore the correct strings after observing the failure.
