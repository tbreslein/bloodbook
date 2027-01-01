# Compile-Time Derivation

We've used `@derive(Copy, Eq)` for small structs and enums, and `@derive(Show)` when a value needed readable debug output. So far, we've treated those annotations as requests for useful behavior. In this chapter, we'll look at how Blood satisfies such a request and use the same mechanism for a larger job: converting structured data to and from JSON.

Our example is a small profile card. It will compare and print `Profile` values, choose JSON names independently of Blood field names, leave empty fields out of the wire format, and report malformed input without trapping. Then we'll inspect the generated implementations so that derivation becomes ordinary code we can read rather than an invisible convenience.

## Create the profile package

Create a package and pin it to Blood v0.0.30:

```sh
blood new profilecard
cd profilecard
blood toolchain use 0.0.30
```

The generated manifest needs no extra dependency for JSON:

```blood
{{#include ../../examples/profilecard/package.blood}}
```

`std.Json` and the `std.json` functions are part of the standard library available to this package.

## Ask for three implementations

Replace the generated `main.blood` contents with this declaration, keeping `namespace profilecard` at the top:

```blood
@derive(Eq, Show, std.Json)
pub struct Profile {
    pub id: u64,
    @std.Json(rename: "displayName")
    pub name: str,
    @std.Json(omit_empty)
    pub bio: str,
    @std.Json(omit_empty)
    pub tags: Vec<str>,
}
```

The three names in `@derive` have different jobs:

- `Eq` compares two profiles field by field, so our tests can use `==`.
- `Show` produces the human-readable representation used by string interpolation.
- `std.Json` generates the operations needed by `std.json.encode` and `std.json.decode`.

These are trait implementations generated while Blood compiles the package. Derivation doesn't make the fields acquire capabilities they lack: each field must support the operation being generated. Our `u64`, `str`, and `Vec<str>` fields already support these three traits.

We haven't derived `Copy` here. A profile owns a string and a vector, so ordinary assignment shouldn't silently duplicate that storage. `Copy` is also a structural capability rather than a trait implementation we can write ourselves. It shares the `@derive(...)` spelling, but it isn't an invitation to supply a custom copying method.

The two `@std.Json(...)` lines are **field attributes**. They configure JSON derivation without changing the Blood fields. Our code still constructs `Profile { name: ... }` and reads `profile.name`; only the JSON key becomes `displayName`. `omit_empty` applies to the following field, first `bio` and then `tags`.

## Encode a value

Add a small `main` function below the struct:

```blood
pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError } {
    let original = Profile { id: 7, name: "Ada", bio: "", tags: [] }
    let encoded = std.json.encode(original)
    std.sys.Stdio.write_out("encoded: $encoded\n")?
}
```

The explicit `std.json.encode` path is a generic function call. Its argument has type `Profile`, and the derived `std.Json` implementation tells it how to write that value. Run the program:

```sh
blood run
```

```text
encoded: {"id":7,"displayName":"Ada"}
```

There are two details to notice. The key for `name` is `displayName`, exactly as its field attribute requested. Neither `bio` nor `tags` appears: an empty string and an empty vector are both empty values for `omit_empty`.

This doesn't discard the fields from the Blood value. They still exist in `original`, and decoding this object will give them empty values again. The attribute changes their representation on the wire, not the struct's shape.

Empty values are omitted, not all values. Our second test in the complete package uses a nonempty profile:

```blood
let original = Profile {
    id: 8,
    name: "Grace",
    bio: "Compiler pioneer",
    tags: ["navy", "compilers"],
}
let encoded = std.json.encode(original)
assert encoded == "{\"id\":8,\"displayName\":\"Grace\",\"bio\":\"Compiler pioneer\",\"tags\":[\"navy\",\"compilers\"]}"
```

Now both keys are present. These exact strings also record the field order produced by this pinned deriver; the round-trip assertions below check the more important property that the value survives encoding and decoding.

## Decode and compare a round trip

For the valid JSON we just produced, extend `main` with:

```blood
let decoded = try std.json.decode<Profile>(encoded)
match decoded {
    .Ok(profile) => {
        std.sys.Stdio.write_out("decoded: ${profile.name}\n")?
        std.sys.Stdio.write_out("round trip: ${profile == original}\n")?
        std.sys.Stdio.write_out("shown: $profile\n")?
    },
    .Err(bad) => {
        std.sys.Stdio.write_out("could not decode our own JSON: $bad\n")?
        return
    },
}
```

Here `decode<Profile>` selects the result type explicitly. Unlike `encode`, decoding can fail, so `try` turns the result into `Result<Profile, std.json.Bad>` for our `match`. The success arm prints the renamed Blood field, compares the complete decoded value with `original`, and interpolates the profile through its derived `Show` implementation.

The comparison works because `Eq` compares field values, including the empty `bio` and `tags` restored by decoding. It doesn't compare the original and re-encoded text. That distinction lets the test describe a semantic round trip rather than merely checking that two strings happen to match.

Running the program now produces:

```text
encoded: {"id":7,"displayName":"Ada"}
decoded: Ada
round trip: true
shown: Profile { id: 7, name: Ada, bio: , tags: [] }
```

The last line is derived `Show` output. It uses the Blood type and field names, not JSON's `displayName`, and its purpose is readable diagnostics rather than a wire format.

## Malformed input is an ordinary failure

A decoder must handle input that doesn't match the type. Add this helper above `main`:

```blood
pub fn describe_decode(text: str) -> str {
    try {
        let profile = std.json.decode<Profile>(text)?
        "ok: ${profile.name}"
    } catch {
        std.json.Bad { at, field, expected, found } => {
            let where = field ?? "<root>"
            "at $at, field $where: expected $expected, found $found"
        },
    }
}
```

The `?` asks the generated decoder for a `Profile` and leaves the `try` early if that fails. The `catch` handles `std.json.Bad`, retaining four useful pieces of the error: its byte offset, optional field name, expectation, and the token it found. `field ?? "<root>"` supplies a label for errors that aren't inside a named field.

We'll try an object whose `tags` value is a string rather than a list. Add this at the end of `main`:

```blood
let malformed = "{\"id\":7,\"displayName\":\"Ada\",\"tags\":\"none\"}"
std.sys.Stdio.write_out("malformed: ${describe_decode(malformed)}\n")?
```

The new line follows the four lines shown above:

```text
malformed: at 35, field tags: expected a list, found Token.Str
```

Byte 35 is the opening quote of `"none"`. The generated decoder recognized the `tags` field, attempted to read its declared `Vec<str>`, and returned a located `std.json.Bad` when it found a string token instead. No trap or partial `Profile` is involved. The caller decides how to present or recover from that failure.

The test makes this behavior precise:

```blood
test "wrong JSON types produce a located failure" {
    let malformed = "{\"id\":7,\"displayName\":\"Ada\",\"tags\":\"none\"}"
    assert describe_decode(malformed) == "at 35, field tags: expected a list, found Token.Str"
}
```

Testing only that decoding failed would miss a wrong field or a misleading location. This assertion protects the diagnostic our small command-line program promises to show.

### Check the expectation itself

Let's make sure that test can catch a mistake. In its assertion, change only the expected offset from 35 to 34. Leave the malformed input and `describe_decode` unchanged, then run:

```sh
blood test 'profilecard.wrong JSON types produce a located failure'
```

The command exits with status 1. This output is abridged to the comparison and summary:

```text
"at 35, field tags: expected a list, found Token.Str" != "at 34, field tags: expected a list, found Token.Str"

listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

The actual value is on the left and our deliberately wrong expectation is on the right. Restore 35 and run the complete tests again before continuing. Testing error details has the same failure-and-fix loop as testing successful results.

## Inspect the generated implementations

We don't have to infer all of this behavior from the annotation. Blood can print the expansion for our type:

```sh
blood show --expanded profilecard.Profile
```

The output contains implementations for all three derived traits. The JSON decoder is fairly long because it includes field matching, missing-field checks, nesting checks, and error paths. We can start with the much smaller equality implementation:

```blood
impl std.Eq for Profile {
    fn eq(v0: Profile, v1: Profile) -> bool {
        std.Eq.eq(v0.id, v1.id) && std.Eq.eq(v0.name, v1.name) && (std.Eq.eq(v0.bio, v1.bio) && std.Eq.eq(v0.tags, v1.tags))
    }
}
```

This is exactly the field-by-field comparison we used for round trips. Each field's own `Eq` implementation supplies its comparison.

Next, find `fn to_json` in the expanded `std.Json` implementation. This excerpt omits the decoder and the other generated functions:

```blood
fn to_json(v0: Profile, mut v1: [u8], mut v2: u64) {
    std.json.put(mut v1, mut v2, "{")
    std.json.put(mut v1, mut v2, "\"id\":")
    std.Json.to_json(v0.id, mut v1, mut v2)
    std.json.put(mut v1, mut v2, ",\"displayName\":")
    std.Json.to_json(v0.name, mut v1, mut v2)
    if v0.bio != "" {
        std.json.put(mut v1, mut v2, ",\"bio\":")
        std.Json.to_json(v0.bio, mut v1, mut v2)
    }
    if std.buf.len(v0.tags.items) > 0 {
        std.json.put(mut v1, mut v2, ",\"tags\":")
        std.Json.to_json(v0.tags, mut v1, mut v2)
    }
    std.json.put(mut v1, mut v2, "}")
}
```

Now the field attributes have visible consequences. The encoder writes the literal key `displayName`; it writes `bio` only when the string isn't empty and `tags` only when the vector has elements. Other fields delegate to their own `std.Json` implementations, just as equality delegated to each field's `Eq`.

The expansion also contains `Show` and the JSON decoding functions. There's no runtime discovery of fields in this path: the compiler has already produced Blood implementations for this concrete struct. Generated names such as `v0` and the exact expansion text are implementation details, not an API to depend on. Use the command to inspect and debug derivation; keep editing your source declaration rather than trying to edit generated output.

## The deriver is a Blood function

For traits such as `Eq`, `Show`, and `std.Json`, the connection between a trait and its generator is explicit in the standard library. `blood show std.Json` includes this registration; the `uses` list is abridged here:

```blood
@deriver(
    std.meta.derive_json,
    attrs: std.json.Attrs,
    uses: [...],
)
pub trait std.Json {
    // ...
}
```

The `attrs` argument is why the compiler knows the shape of the `@std.Json(...)` field options. The first argument names the deriver function. We can inspect its signature directly:

```sh
blood show --sig std.meta.derive_json
```

```text
pub fn std.meta.derive_json(s: std.meta.Schema) -> std.meta.DerivePlan
```

When we write `@derive(std.Json)`, Blood invokes this function at compile time with a `std.meta.Schema` describing the target. The returned `std.meta.DerivePlan` describes the implementation to emit. `Eq` and `Show` use the same overall mechanism with their own deriver functions. This work happens before our program runs; `std.meta.derive_json` is not called each time we encode a profile.

Writing a new deriver means registering one on a trait and constructing a derive plan with the `std.meta` builder APIs. Those APIs expose compiler-level types, patterns, and expressions, and deserve a focused treatment of their own. We won't build a custom deriver in this chapter. Using the shipped derivers and inspecting their expansions is enough to understand the mechanism without taking on that meta-programming surface.

## Complete example and checks

Here is the complete `main.blood`, including both round-trip tests and the malformed-input test:

```blood
{{#include ../../examples/profilecard/main.blood}}
```

Check, lint, and test the package:

```sh
blood check
blood lint
BLOOD_NO_VERDICT_CACHE=1 blood test
```

We disable the verdict cache for this final run because these tests already passed before our deliberate mismatch. Without that option, Blood can reuse those earlier verdicts and report cached tests instead of the three fresh executions shown here.

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0
```

The first test covers empty-field omission and the restoration of empty values. The second covers nonempty fields and a complete value round trip. The third covers the wrong-type failure and its location. `blood run` produces the five lines shown earlier.

We now have a practical boundary between two representations. Blood code works with a `Profile`; JSON uses `displayName` and may leave empty fields out. Derivation generates the conversions, while ordinary tests make their behavior explicit. When a question remains, `blood show --expanded` lets us inspect the implementations instead of guessing.

## Exercises

1. Remove `@std.Json(omit_empty)` from only `bio`. Predict the new encoding of the empty Ada profile and which exact-string assertion fails. Make the test match the new intended format, then decode the new JSON and check that it still round trips.
2. Change the rename from `displayName` to `title`. Update both successful fixtures and the malformed-input fixture. If you leave `displayName` in the malformed object, which failure do you see instead of the `tags` type error, and why?
3. Run `blood show --expanded profilecard.Profile` and locate the decoder's checks for duplicate and missing fields. Compare those paths with the shorter encoder. Which field mask bits correspond to `id` and `displayName` in this v0.0.30 expansion?
4. Add an optional `website: str` field with `omit_empty`. Add one empty and one nonempty round-trip case, then inspect the expansion to confirm the new conditional write.
