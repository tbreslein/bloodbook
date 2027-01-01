# Text, Bytes, and Slices

We've used strings in every program and vectors in the stockroom. Text and bytes are closely related, but they answer different questions. A string can tell us where a character begins; a byte buffer can hold any byte, including one in the middle of a character or data that isn't text at all.

In this chapter, we'll build a small label press around that distinction. We'll measure UTF-8 text, borrow slices, construct owned byte buffers, and decode bytes that might be malformed. Along the way, we'll see when an operation borrows existing storage, makes a copy, or transfers an owner. That's enough ownership to use these APIs; the next chapter will develop the general rules.

## Creating the package

Create a new package and pin it to Blood v0.0.30:

```sh
blood new labelpress
cd labelpress
blood toolchain use 0.0.30
```

The manifest selects `labelpress.main` as the entry point:

```blood
{{#include ../../examples/labelpress/package.blood}}
```

We'll replace the generated `main.blood` as we build the example. The complete file, including its tests, appears later in the chapter.

## A string's length is its byte length

Our first name contains a non-ASCII letter:

```blood
let name = "Café"
assert name.len() == 5
```

A `str` contains UTF-8 text. The ASCII letters `C`, `a`, and `f` each occupy one byte, while `é` occupies two. Consequently, `name.len()` is 5 rather than 4.

The `byte` method reads the byte at a zero-based byte offset:

```blood
assert name.byte(0) == 67
assert name.byte(3) == 195
assert name.byte(4) == 169
```

The final two assertions are the UTF-8 encoding of `é`. Byte indexing is useful when we're inspecting an encoding or constructing a byte-oriented format. It doesn't select a Unicode character: index 3 is only the first half of `é`. As with other direct indexing, an offset past the end traps rather than returning an `Option`.

To visit Unicode scalar values, use `chars` instead. Our helper counts them with the ordinary loop tools we already know:

```blood
pub fn character_count(s: str) -> u64 {
    let count = 0u64
    for _ in s.chars() {
        count += 1
    }
    count
}
```

Each loop item is a `u32` scalar value; `_` says that we only need the number of iterations. `character_count("Café")` returns 4 even though `len` returns 5. More precisely, this is a **scalar-value count**, not necessarily a count of user-perceived characters. Some displayed characters combine several scalar values, so neither byte length nor this count is a general display-width calculation.

## Text slices must stop on UTF-8 boundaries

A range slice of a string uses byte offsets too, but it produces borrowed text:

```blood
let short: view str = name[0..3]
let whole: view str = name[0..5]
assert short == "Caf"
assert whole == name
```

The range is half-open: `0..3` includes offsets 0, 1, and 2. A `view str` is a borrowed view of valid UTF-8 text. Unlike an owned `str`, it doesn't own the underlying storage. These slices borrow `name`; they don't make new strings.

Because the result must still be valid UTF-8, both ends of a string slice must be character boundaries:

```blood
assert name.is_char_boundary(3)
assert !name.is_char_boundary(4)
assert name.is_char_boundary(5)
assert name.floor_char_boundary(4) == 3
```

Offset 4 is between the two bytes of `é`. `is_char_boundary` lets us check an offset, while `floor_char_boundary` rounds it down to the nearest boundary. That makes `name[0..name.floor_char_boundary(4)]` a valid prefix.

Let's make the mistaken slice explicit so we can see its failure. Add this temporary test to `main.blood`:

```blood
test "invalid UTF-8 boundary" {
    let name = "Café"
    let mistaken: view str = name[0..4]
    assert mistaken == "Caf"
}
```

Run just that test:

```sh
blood test 'labelpress.invalid UTF-8 boundary'
```

The following output is abridged to the trap, its hint, and the summary:

```text
blood trap: utf8_boundary in labelpress:labelpress.invalid UTF-8 boundary ...
hint: slice at a character boundary (`s.get_view`, `s.is_char_boundary`, `s.floor_char_boundary`, `s.chars()`, `s.char_indices()`), or validate raw UTF-8 bytes from buffers/FFI with `std.bytes.validate_utf8`
listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0
```

This is a trap, not a recoverable `std.Malformed` failure. A `str` already promises valid UTF-8, so slicing through a scalar value violates that operation's requirements. Remove the temporary test after observing it. Later we'll decode arbitrary bytes, where malformed input is an ordinary, recoverable possibility instead.

## Byte strings, fixed arrays, and borrowed byte slices

Text isn't the right representation for arbitrary input. Blood's byte-string literal gives us a fixed array of raw bytes:

```blood
let record: [u8; 7] = b"TAG:Ada"
assert record.len() == 7
assert record[0] == 84
```

The type `[u8; 7]` is a fixed-size array: seven `u8` values, with no spare capacity for appending. The `b` prefix makes the literal's elements bytes rather than UTF-8 text. Here, 84 is the ASCII encoding of `T`.

Once we know a record starts with the four bytes `TAG:`, we can borrow everything after that prefix:

```blood
pub fn tag_payload(data: [u8]) -> [u8] from { data } {
    data[4..]
}
```

The parameter type `[u8]` is a **borrowed byte slice**. It can view a fixed array, part of a vector, a `Bytes` buffer, or the bytes of a string. It neither owns nor resizes that storage. The return type is also `[u8]`, and `from { data }` records that the returned view comes from the input. The ownership chapter will explain origin rules in full; for now, the important point is that this helper returns a view rather than a new buffer.

We can call it directly with the fixed array:

```blood
let payload = tag_payload(record)
assert payload.len() == 3
assert payload == b"Ada"
```

The range `4..` means “from byte 4 through the end.” Byte slices have no UTF-8 boundary rule. Their ranges still need valid byte bounds, however, and an invalid range traps with `bounds_check`. This particular helper assumes the caller has already established the four-byte prefix and sufficient length.

Fixed arrays, strings, vectors, and `Bytes` can all auto-borrow when passed to a `[u8]` parameter. That convenience doesn't make `str` and `[u8]` the same type. For example, `std.bytes.eq(a, b)` compares two byte inputs and can borrow a string as one of them, but a direct `byte_slice == text_string` comparison is a type mismatch.

## Build owned byte buffers

A borrowed slice is enough when we only need to inspect existing bytes. To create or change a sequence, we need an owner.

### `Vec<u8>` is a general owned vector

`std.bytes.of_str` copies a string's bytes into a fresh vector:

```blood
let copied: Vec<u8> = std.bytes.of_str(name)
copied.push_byte(33)
let copied_text = copied.to_str()?
copied.push_byte(63)
assert copied_text == "Café!"
assert copied.to_str()? == "Café!?"
assert copied[0..3] == b"Caf"
assert name == "Café"
```

The byte values 33 and 63 are ASCII `!` and `?`. `Vec<u8>` is the byte-specialized use of the same growable vector we used for stock weights. It supports ordinary vector operations, byte slices such as `copied[0..3]`, and byte-specific helpers such as `push_byte` and `push_str`.

The vector is independent of `name`. Also, `copied.to_str()` returns an independent string: appending `?` to the vector doesn't change `copied_text`. We'll compare that copying conversion with a consuming one shortly.

### `Bytes` is a dedicated owned byte buffer

`std.bytes.Bytes` is another owned, growable byte buffer. Its API brings together byte views, appends, and conversions, which makes it convenient for assembling output. Our label builder reserves room for a fixed prefix and the name:

```blood
pub fn make_label(name: str) -> std.bytes.Bytes {
    let prefix: [u8; 5] = b"TAG: "
    let out = std.bytes.Bytes.with_capacity(prefix.len() + name.len())
    out.push_bytes(prefix)
    out.push_str(name)
    out
}
```

`with_capacity` reserves room but doesn't add elements, so a newly created buffer still has length zero. `push_bytes` appends the fixed array by borrowing it as `[u8]`, and `push_str` appends the name's UTF-8 bytes. After those calls, `make_label("Café").len()` is 10: five prefix bytes plus five name bytes. The buffer can grow later if we append more.

Use `view_of()` to borrow the whole buffer as `[u8]`, or `view_range(from, to)` for a range. For example, this borrows just the name before we append any punctuation:

```blood
let label = make_label(name)
assert std.bytes.eq(label.view_range(5, label.len()), name)
```

The equivalent whole-buffer view is `label.view_of()`. A vector also has `view_of()` and supports range slicing directly; for a `Bytes` range, use `view_range(from, to)`. These views borrow their lender; keeping them valid means not mutating the lender while the view is live and not letting the view outlive it.

We now have all the representations used in this chapter:

| Type | What it represents |
| --- | --- |
| `str` | An owning UTF-8 text value; string literals may use static storage. |
| `view str` | Borrowed UTF-8 text. |
| `[u8; N]` | A fixed array of exactly `N` bytes. |
| `[u8]` | A borrowed view of bytes, with no UTF-8 requirement. |
| `Vec<u8>` | An owned, growable general-purpose vector of bytes. |
| `std.bytes.Bytes` | An owned, growable byte buffer with byte-oriented views and conversions. |

Choose by the work at hand. Keep text as `str` when its UTF-8 meaning matters, accept `[u8]` when a function can read bytes from any lender, and use an owned vector or `Bytes` when constructing or changing bytes. The fixed array is a natural fit for a small, known prefix.

## Validate and decode UTF-8

A byte slice can contain invalid UTF-8, so converting one to `str` is fallible. Our decoder borrows the input and produces a fresh owned string:

```blood
pub fn decode_label(data: [u8]) -> str fails { std.Malformed } {
    std.text.from_utf8_slice(data)?
}
```

`from_utf8_slice` validates the input and copies it into a `str`. On invalid input it fails with `std.Malformed { at }`, where `at` is a byte offset. The `?` propagates that failure to `decode_label`'s caller, using the same `fails` rule as the ferry desk. Declaring `fails { std.Malformed }` doesn't remove the need for `?` on the call.

At a display boundary, we may prefer a diagnostic string instead of propagating the failure:

```blood
pub fn decode_for_display(data: [u8]) -> str {
    try {
        decode_label(data)?
    } catch {
        std.Malformed { at } => "invalid UTF-8 at byte $at",
    }
}
```

The successful path returns the decoded label. The catch arm handles `Malformed` and includes its offset in the message, so this function needs no `fails` clause.

Our tests use two invalid byte arrays:

```blood
let invalid: [u8; 5] = [67, 97, 102, 195, 40]
let truncated: [u8; 4] = [67, 97, 102, 195]
```

The first starts with `Caf`, followed by byte 195, which begins a two-byte UTF-8 sequence. Byte 40 is `(`, not a valid continuation byte, so decoding fails at offset 4. The second input ends immediately after 195. An incomplete sequence at the end reports the input's length, so that error also has `at == 4`.

We can inspect the failure with `try` and `catch` just as we did in the previous chapter:

```blood
try {
    let _ = decode_label(invalid)?
    assert false
} catch {
    std.Malformed { at: invalid_at } => assert invalid_at == 4,
}
assert decode_for_display(invalid) == "invalid UTF-8 at byte 4"
assert (try decode_label(truncated)) == .Err { error: std.Malformed { at: 4 } }
```

The first `try` block handles the error by checking its field. The final expression instead converts one failure type to a `Result`, allowing a direct comparison with `.Err`.

Sometimes we only want to check validity and keep using the original bytes. `std.bytes.validate_utf8(data)` performs that check without allocating or copying and fails with the same `Malformed` type. `std.bytes.is_valid_utf8(data)` returns a Boolean when we don't need the offset. Strict decoding is usually the right default for labels. If replacement is an explicit product decision, `std.text.from_utf8_lossy` instead returns an owned string with malformed subsequences replaced by `U+FFFD`.

## Choose borrowing, copying, or ownership transfer

The conversion names expose an important choice. We can summarize the operations used here:

| Operation | Result and effect on the input |
| --- | --- |
| Byte `data[a..b]`, `view_of()`, `view_range(a, b)` | Borrow existing bytes; no copy and no UTF-8 validation. |
| `std.bytes.of_str(s)` | Copy text into a fresh `Vec<u8>`. |
| `std.text.from_utf8_slice(data)` | Validate borrowed bytes and copy them into a fresh `str`. |
| `bytes.to_str()` on `Vec<u8>` or `Bytes` | Validate and copy into a fresh `str`; the buffer remains usable. |
| `std.Vec.into_str(move v)` or `std.bytes.Bytes.into_str(move b)` | Validate and transfer the buffer into a `str` without copying; the original owner is consumed. |

The difference between the last two string conversions is visible in this test fragment:

```blood
let label = make_label(name)
let label_text = label.to_str()?
assert std.bytes.eq(label.view_range(5, label.len()), name)
label.push_byte(33)
assert label_text == "TAG: Café"
let moved_text = std.bytes.Bytes.into_str(move label)?
assert moved_text == "TAG: Café!"
```

`to_str` copies, so `label_text` remains `"TAG: Café"` after the buffer gains `!`. The buffer was still available for that append. In contrast, `into_str(move label)` consumes `label`. We can use `moved_text` afterward, but not `label`; choose this form when we're finished with the buffer and want to transfer its storage rather than duplicate it.

Consumption also matters on an error path. In v0.0.30, `into_str` consumes and releases the incoming buffer if validation fails. If we need to inspect or retry with that buffer after an error, use `validate_utf8` or copying `to_str` instead.

That's all the ownership machinery we need for this chapter: borrow to read, copy when both values must remain independent, and move when the old owner is no longer needed.

## Completing and testing the label press

The `main` function combines text measurement, raw byte slicing, owned buffers, both string conversions, and malformed-input recovery. Here is the complete `main.blood`, including four tests:

```blood
{{#include ../../examples/labelpress/main.blood}}
```

The tests cover byte and scalar counts, valid and invalid text boundaries, fixed arrays and borrowed slices, buffer capacity, copies and transfers, strict and Boolean validation, malformed continuation bytes, truncated input, and lossy replacement. They also mutate buffers after `to_str` to check that the returned text is independent.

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
Café: 5 bytes, 4 characters
é bytes: 195 169
tag payload: Ada
owned Vec copy: Café!; original: Café
copied from Bytes: TAG: Café
moved from Bytes: TAG: Café
invalid UTF-8 at byte 4
```

The first two lines show why byte offsets and character counts can't be used interchangeably. The next lines move from borrowed raw bytes to owned copies and finally to a consumed `Bytes` buffer. The last line is recovered output: malformed input produced a useful note rather than an uncaught failure or a trap.

## Check a mistaken malformed-offset expectation

It's easy to expect the malformed sequence above to report its lead byte at offset 3. Let's test that expectation rather than guess. In `strict decoding reports malformed and truncated UTF-8`, change only this catch arm:

```blood
std.Malformed { at: invalid_at } => assert invalid_at == 4,
```

to:

```blood
std.Malformed { at: invalid_at } => assert invalid_at == 3,
```

Run `blood test`. This output is abridged to the failed comparison and summary:

```text
4 != 3
listed=0 picked=4 executed=4 passed=3 failed=1 skipped=0 refused=0
```

For `[67, 97, 102, 195, 40]`, v0.0.30 reports offset 4, the invalid continuation byte. A sequence that ends too soon instead reports the input length. Restore 4 and run the tests again. Checking exact offsets in a small example is more reliable than inferring them from the lead byte's position.

## Exercises

1. Add a separate test named `Tokyo text measurements`, leaving `main` and every existing Café binding and assertion unchanged. Inside only the new test, write `let tokyo = "東京"`. Predict `tokyo.len()` and `character_count(tokyo)`, add assertions for both, and inspect each byte with `byte`. Run `blood test 'labelpress.Tokyo text measurements'`. If a prediction was wrong, update only the expectations in this new test.
2. Use `std.bytes.of_str("Aé")` to make a vector. Slice it at offsets 1, 2, and 3, and predict which slices decode successfully. Use `is_char_boundary` on the original string to check your reasoning.
3. Change the final byte of `invalid` from 40 to 169. Predict the new `decode_for_display` result, update the affected tests, and run them. Which malformed-input test now needs a different input?
4. In the buffer test, try to call `label.len()` after `std.bytes.Bytes.into_str(move label)?`. Read the ownership diagnostic, then remove that call. Why would moving the label earlier make the preceding `push_byte` impossible?
