# Collections and Iteration

Our parcel desk gave each parcel a fixed set of fields. Often we don't know how many values a program will need to hold, or we need to find a value by some identity. Collections handle those changing groups of data.

In this chapter, we'll build a small stockroom audit with three collections:

- a `Vec<u64>` keeps weighings in order, including repeated weights;
- a `Map<u64, u64>` associates each crate ID with its current weight;
- a `Set<u64>` records which crate IDs have been inspected, without duplicates.

We'll add, find, remove, and transform values. We'll also compare indexing with safer lookup and see how different iteration forms let us read, change, or consume a vector.

## Creating the package

Create a new package and pin it to Blood v0.0.28:

```sh
blood new stockroom
cd stockroom
blood toolchain use 0.0.28
```

The manifest selects `stockroom.main` as the entry point:

```blood
{{#include ../../examples/stockroom/package.blood}}
```

We'll replace the generated `main.blood` as we build the audit. The complete file, including its tests, appears later in the chapter.

## A `Vec` keeps an ordered sequence

A **vector** is a sequence that can grow and shrink. A vector literal lists its initial elements inside square brackets:

```blood
let weights: Vec<u64> = [4, 7, 5, 7]
```

`Vec<u64>` means a vector whose elements are unsigned 64-bit integers. The two `7` values remain separate elements. A vector preserves their positions; it doesn't try to make them unique.

The `len` method counts elements, and `is_empty` answers whether there are none:

```blood
assert weights.len() == 4
assert !weights.is_empty()
```

We can also create an empty vector with `Vec.new`. The element type goes in angle brackets because there are no elements from which to infer it:

```blood
let empty = Vec.new<u64>()
assert empty.is_empty()
```

### Visit borrowed elements with `for`

Our audit needs the sum of all the weighings. We can put that calculation in a helper:

```blood
priv fn total(weights: Vec<u64>) -> u64 {
    let sum = 0u64
    for weight in weights {
        sum += weight
    }
    sum
}
```

We used `for` with a range in earlier chapters. Here the loop visits the vector's elements in their stored order. Each `weight` is a `u64`, so we can add it directly to `sum`. After four iterations, `sum` is the tail expression's result.

The plain `for weight in weights` form **borrows** the vector's elements. It doesn't consume the vector, and `total(weights)` can be followed by more operations on `weights`. We'll compare this with mutable and consuming loops after introducing the other collections.

### Indexing versus safe lookup

Square brackets read an element at a zero-based index:

```blood
assert weights[1] == 7
```

This is concise when we already know the index is valid. Indexing borrows the element; it doesn't return an optional result. An out-of-range index traps with `bounds_check`, so an index derived from input or another calculation needs care.

When an index might be absent, `get_view` returns an `Option` instead:

```blood
if weights.get_view(1) is .Some(weight) {
    assert weight == 7
} else {
    assert false
}
assert weights.get_view(4).is_none()
```

`Option` is a standard enum with two variants: `.Some(value)` when a result exists and `.None` when it doesn't. Here, `.Some(weight)` matches index 1 and binds its borrowed value. Index 4 is past the end of our four-element vector, so the second lookup is `.None`. These are the same patterns we used with our own enums in the previous chapter.

For these small `u64` values, reading through a borrow is straightforward. We're deliberately keeping elements and keys copyable in this chapter; the ownership chapter will explain views and borrowing in full.

## A small closure and a comprehension

Some transformations are small enough to describe directly at the call site. The `filter` helper builds a new vector from elements that satisfy a condition:

```blood
let heavy = weights.filter { weight => weight >= 7 }
```

The braces contain a **closure**. Its single parameter is `weight`, and the expression after `=>` produces a Boolean. `filter` keeps each element for which that expression is true, so our original weighings produce `[7, 7]`. The original vector remains unchanged.

A **comprehension** can select elements and choose a new expression to collect in one operation:

```blood
let heavy_adjusted = [weight + 1 for weight in weights if weight >= 7]
assert heavy_adjusted == [8, 8]
```

Read this as "collect `weight + 1` for each weight in `weights`, keeping only weights of at least 7." Unlike `filter` alone, this comprehension both selects the heavy weights and transforms the collected values. The explicit `total` loop remains our accumulation example; these shorter forms are useful when we're building a new vector rather than managing a running total.

## Add, find, and remove vector elements

The `push` method appends an element. `contains` reports whether a particular value occurs anywhere in the vector:

```blood
assert weights.contains(5)
assert !weights.contains(9)

weights.push(9)
assert weights == [4, 7, 5, 7, 9]
```

For removal by index, `try_remove` returns an `Option`:

```blood
assert weights.try_remove(1) == .Some(7)
assert weights == [4, 5, 7, 9]
assert weights.try_remove(4).is_none()
```

The first call removes index 1 and returns its value in `.Some`. Later elements shift down, preserving their relative order. The last call is past the end of the now four-element vector, so it returns `.None` and changes nothing.

Vectors have other operations for different problems. You can inspect their exact signatures with `blood map --sig std/vec.blood`, then use `blood show --docs` for a particular method; we don't need to memorize that inventory here.

## A `Map` associates keys with values

A vector finds values by position. Our stockroom also needs to find a weight by crate ID, which is a job for a **map**. The key type and value type appear separately in `Map<u64, u64>`:

```blood
let stock = Map.new<u64, u64>()
assert stock.is_empty()

stock.insert(101, 4)
stock.insert(102, 7)
stock.insert(103, 5)
stock.insert(102, 8)
```

There is no map literal here, so we fill a new map with `insert`. Each call gives it a key and then a value.

A map holds at most one value for a given key. The final insertion doesn't add a second entry for crate 102; it replaces that entry's weight with 8. Consequently, `stock.len()` is 3 rather than 4:

```blood
assert stock.len() == 3
assert !stock.is_empty()
assert stock.contains(102)
assert !stock.contains(999)
```

`contains` answers only whether a key exists. `lookup` returns the value in an `Option`, using `.None` for a missing key:

```blood
assert stock.lookup(102) == .Some(8)
assert stock.lookup(999).is_none()
```

This gives us a direct present-or-missing result without introducing typed failures.

### Read entries in insertion order

A new key goes at the end of a map, while replacing the value for an existing key keeps that key's original position. Our entries therefore remain ordered as 101, 102, 103 despite the update to 102.

`keys_view` and `values_view` expose the keys and values in that same entry order. We can use an ordinary range loop to print matching entries:

```blood
let ids = stock.keys_view()
let stock_weights = stock.values_view()
for i in 0..stock.len() {
    std.sys.Stdio.write_out("${ids[i]}: ${stock_weights[i]} kg\n")?
}
```

The exclusive range supplies every valid index from zero through `stock.len() - 1`. Both views borrow the map's entries, so `ids[i]` and `stock_weights[i]` read the key and value at the same entry position. This keeps printing in an ordinary loop using the ranges and indexing we've already seen.

### Choose the removal-order behavior

Both `remove` and `shift_remove` return an `Option` containing the removed value, or `.None` if the key was absent. Their order guarantees differ in Blood v0.0.28:

- `remove` lets the final entry move into the removed entry's place, so it can change the order of the remaining entries.
- `shift_remove` moves later entries up, preserving their relative order.

Our map test uses `shift_remove` because it expects 102 to remain before 103:

```blood
assert stock.remove(999).is_none()
assert stock.shift_remove(101) == .Some(4)

let remaining = stock.keys_view()
assert remaining.len() == 2
assert remaining[0] == 102
assert remaining[1] == 103
```

Neither choice is universally right. Use `shift_remove` when the remaining order matters to the program, and ordinary `remove` when it doesn't. After the complete program passes its tests, we'll swap these operations and observe the difference.

## A `Set` keeps unique values

The stockroom's last collection answers a simpler question: which crates have been inspected? We don't need a separate value for each ID, and recording the same inspection twice shouldn't create another entry. A **set** models that directly:

```blood
let inspected = Set.new<u64>()
assert inspected.is_empty()

assert inspected.insert(102)
assert inspected.insert(101)
assert inspected.insert(103)
assert !inspected.insert(102)
```

`insert` returns `true` when it adds a new value and `false` when the value was already present. The final call therefore changes nothing. As with a map, `len` counts entries and `contains` tests membership:

```blood
assert inspected.len() == 3
assert inspected.contains(101)
assert !inspected.contains(999)
```

New items go at the end, and inserting a duplicate leaves the original item in place. Use `items_view` to visit the IDs in that insertion order:

```blood
for id in inspected.items_view() {
    std.sys.Stdio.write_out(" $id")?
}
```

The three collections now have distinct jobs. Use a vector when position and repeated elements matter, a map when a key identifies an associated value, and a set when only unique membership matters.

## Borrowed, mutable, and consuming vector loops

We've already used plain `for` to read vectors without consuming them. Blood spells out two other iteration modes in the loop header:

```blood
for weight in weights {
    // Read each element; weights remains available.
}

for weight in mut weights {
    weight += 1
}

for weight in move weights {
    // Consume the vector's elements.
}
```

The second form lends each element for mutation. The transformation test starts with a fresh `[4, 7, 5, 7]`; adding 1 represents a packaging adjustment to every weighing. After that loop, its vector contains `[5, 8, 6, 8]`, and we can still call `total(weights)`.

The third form consumes the vector. Our `main` uses it only after every other operation on `weights` is finished:

```blood
let adjusted_total = 0u64
for weight in move weights {
    adjusted_total += weight
}
std.sys.Stdio.write_out("adjusted total: $adjusted_total kg\n")?
```

The loop produces the same total of 27, but `weights` is no longer available afterward. We won't go further into ownership here; for now, use plain `for` for reading, `mut` for changing elements in place, and `move` only when we're finished with the original vector.

The map and set views we used support ordinary `for` loops and indexing. Blood v0.0.28 doesn't provide `Vec.iter()` or `Map.iter()` methods, so those aren't alternative spellings we need to look for.

## Completing and testing the stockroom

The `main` function brings the pieces together. It totals and filters the weighings, updates and prints the stock map, prints the unique inspection IDs, and finally adjusts and consumes the weight vector. Here is the complete `main.blood`, including the four tests:

```blood
{{#include ../../examples/stockroom/main.blood}}
```

The tests cover empty and nonempty collections, repeated vector elements and map/set keys, successful and missing lookups, valid and invalid vector removal, a pure closure and comprehension, all three vector iteration modes, and order-preserving map removal.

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

Then run the audit:

```sh
blood run
```

```text
4 weighings, 23 kg
heavy weights: 7 7
stock:
101: 4 kg
102: 8 kg
103: 5 kg
inspected: 102 101
adjusted total: 27 kg
```

The repeated weight 7 appears twice in the vector and its filtered result. The repeated map insertion updates crate 102 without moving it, and the repeated set insertion adds nothing. The final total is 27 because four separate weighings each receive the 1 kg adjustment.

## Let ordinary map removal change the order

Now that we have the complete file and a passing test run, let's make the map-order distinction visible. In the test named `maps update values and shift remove preserves order`, change only this line:

```blood
assert stock.shift_remove(101) == .Some(4)
```

to:

```blood
assert stock.remove(101) == .Some(4)
```

Run `blood test` again. This output is abridged to the failed comparison and summary:

```text
103 != 102
listed=0 picked=4 executed=4 passed=3 failed=1 skipped=0 refused=0
```

Removing 101 leaves a hole at the front. Ordinary `remove` moves the final entry, crate 103, into that hole, so the keys become 103, 102. The assertion expected 102 first and reports the difference.

Restore `shift_remove(101)` and run `blood test` once more. All four tests pass again because the remaining keys now retain their original relative order.

## Exercises

1. Append a weighing of 6 kg to `weights` in `main`. Predict the first two output lines and the adjusted total before running the program.
2. Change the `filter` closure's condition from `weight >= 7` to `weight > 7`. Predict the filtered vector, update its test expectation, and then restore the original condition.
3. Write a comprehension that collects twice each weight below 7. Add an assertion for the resulting vector.
4. Change the mutable vector loop to add 2 to every weighing. Predict the new vector and total, update the test expectations, and check your answer with `blood test`.
