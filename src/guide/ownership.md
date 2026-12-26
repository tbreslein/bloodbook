# Ownership and Views

The previous chapter borrowed strings and byte slices, copied buffers, and consumed a `Bytes` value. Those operations were following one general ownership system. In this chapter, we'll make that system visible in function signatures and calls.

We'll build a small reading log whose entries are owned strings. We'll inspect the log without taking it, append through an exclusive borrow, return views of its entries, and finally move it into an archive operation. Deliberate mistakes will show how Blood reports a use after move, a write during a live view, and a view that tries to escape its local lender.

## Creating the package

Create a new package and pin it to Blood v0.0.22:

```sh
blood new readinglog
cd readinglog
blood toolchain use 0.0.22
```

The manifest selects `readinglog.main` as the entry point:

```blood
{{#include ../../examples/readinglog/package.blood}}
```

We'll replace the generated `main.blood` as we build the example. The complete file, including its tests, appears later in the chapter.

## Owners, views, and holders

Our log starts as a vector of owned strings:

```blood
let entries: Vec<str> = ["Read guide"]
```

This `Vec<str>` is an **owner**. It owns its entries, and Blood releases them when the owner is no longer needed. An owning value can be moved to another owner or cloned to make an independent one.

A **view** is a borrowed value. It lets us read data owned somewhere else without cloning or consuming that data. For example, indexing a vector of strings can lend us one entry:

```blood
let first: view str = entries[0]
assert first == "Read guide"
```

The `view str` annotation makes the borrowing explicit. `first` isn't another owned string; it refers to the string in `entries`. Consequently, `entries` must remain alive and can't be changed in a conflicting way while this view is still in use.

A **holder** is anywhere a view is kept. `first` is a local holder. A `Vec<view str>` can hold several views, a struct field can hold one, and a function can return one. The holder doesn't become the owner of the data it shows. Blood tracks both the holder and the origin of its view so the lender stays valid for every use.

This leads to the central rule: **one writer or many readers**. Several read-only views can coexist. Changing or moving the lender requires that no conflicting view is still live. An exclusive `mut` borrow provides the writer case without giving ownership away.

## A plain parameter is a read borrow

Our first helper only counts entries:

```blood
pub fn entry_count(entries: Vec<str>) -> u64 {
    entries.len()
}
```

The parameter has no mode keyword, so `entries` is a **read borrow**. Calling the function neither clones nor consumes the vector:

```blood
let entries: Vec<str> = ["Read guide"]
assert entry_count(entries) == 1
assert entries.len() == 1
```

The final assertion can use `entries` because `entry_count` only borrowed it. This is the default for function parameters: choose it when a function needs to inspect a value but doesn't need to change or keep it.

A read parameter doesn't grant ownership of the parameter's contents. If a function needs to store or return an owned copy of borrowed data, it must clone that data. If it needs to consume the argument, its parameter must say `move` instead.

## `mut` lends exclusive access

Counting doesn't change the log, but adding an entry does. Our `add_entry` helper states both of its ownership decisions:

```blood
pub fn add_entry(mut entries: Vec<str>, move entry: str) {
    entries.push(move entry)
}
```

The `mut` mode on `entries` is an **exclusive borrow**. The function may change the vector, but the caller still owns it. The `move` mode on `entry` is different: the function takes ownership of that string. It then moves the string into the vector, whose `push` parameter also takes ownership.

The call repeats both modes:

```blood
let draft = "Try a view"
add_entry(mut entries, move draft)
assert entries == ["Read guide", "Try a view"]
```

Writing `mut entries` at this free-function call makes the exclusive loan visible. After the call, the loan is over and we can use `entries` normally. If we omit `mut`, v0.0.22 rejects the call with `convention_mismatch` and the hint `write mut <arg> at the call site`.

Writing `move draft` makes the ownership transfer visible. We won't be able to use `draft` afterward. We'll use this explicit form throughout the chapter so every transfer is easy to see.

### A dot receiver supplies `mut` automatically

Inside `add_entry`, we wrote `entries.push(move entry)`, not `entries.push(mut entries, move entry)` or another receiver argument. The receiver before the dot is already the first argument. When that receiver parameter is `mut`, the dot call supplies the exclusive borrow automatically.

The same rule lets us append directly elsewhere:

```blood
entries.push("Clone owners")
```

There is no `mut` before `entries` at this dot call. This exception applies to the receiver, not to a separate free-function argument and not to ownership of the item being pushed. The signature remains the place to check whether an operation reads, changes, or consumes its inputs.

## `move` transfers an owner

At the end of our program, we no longer need the log as a vector. Archiving it can consume the vector and return just the final count:

```blood
pub fn archive_entries(move entries: Vec<str>) -> u64 {
    entries.len()
}
```

The `move` parameter receives the owner. A caller hands it over explicitly:

```blood
assert archive_entries(move entries) == 2
```

After this call, `archive_entries` owns the vector. The caller's old `entries` binding no longer contains a usable value. Moving isn't a copy followed by two owners; ownership has changed hands.

## Clone when both owners must remain

Cloning creates an independent owner. Our test clones a vector, changes only the duplicate, and then consumes that duplicate:

```blood
let original: Vec<str> = ["Original"]
let duplicate = original.clone()
duplicate.push("Copy only")

assert original == ["Original"]
assert duplicate == ["Original", "Copy only"]
assert archive_entries(move duplicate) == 2
assert original.len() == 1
```

The move consumes `duplicate`, while `original` remains available. Unlike a view, `duplicate` doesn't borrow `original`, so appending to it doesn't conflict with a live view or change the original's entries.

This is why `.clone()` is explicit. It says that we want another owner rather than a borrow or a transfer, and it marks where duplication occurs. Cloning everything would make ownership questions disappear only by creating values we don't need; borrowing is usually the first choice when the lender can remain in place.

## `Copy` values are the contrast

Some values support `Copy`, so using them doesn't require choosing between a move and an explicit clone. Our reading log includes a small bookmark:

```blood
@derive(Copy, Eq)
pub struct Bookmark {
    page: u64,
}
```

Because `Bookmark` is `Copy`, ordinary assignment leaves both names usable:

```blood
let original = Bookmark { page: 12 }
let duplicate = original
assert original == duplicate
assert original.page == 12
assert duplicate.page == 12
```

There's no ownership transfer to resolve here and no `.clone()` call to write. This doesn't make `Copy` a way to duplicate every owner: our `Vec<str>` still requires borrowing, moving, or explicit cloning. The earlier parcel and delivery types used `Copy` for the same reason; now we can see which ownership rule it exempts them from.

## Indexing and lookups can borrow or clone

The same choice appears inside collection APIs. Direct indexing and `get_view` borrow an element, while the cloning lookups return owned values. Our tests use all of them on a `Vec<str>`:

```blood
let entries: Vec<str> = ["Ada"]
let indexed: view str = entries[0]
assert indexed == "Ada"
assert (entries.get_view(0) ?? "") == "Ada"
assert entries.get_view(1).is_none()
```

Both `indexed` and the value returned by `get_view(0)` borrow from `entries`. The difference is how they handle an invalid index. Direct indexing traps when the index is out of range; `get_view` returns `.None`, which is why index 1 produces no view here. The `?? ""` supplies an empty string view for this comparison, although our present entry takes the `.Some` path.

When we need an owned string instead, make the clone part of the lookup:

```blood
let cloned = entries.get_cloned(0) ?? ""
assert cloned == "Ada"
assert entries.get(0)? == "Ada"
assert entries.get_cloned(1).is_none()
```

`get_cloned` returns an `Option` containing an owned clone when the element exists. `get` also clones, but reports a missing index as `std.NotFound`; the test propagates that failure with `?` because this index is known to exist. Neither result borrows the element.

The distinction becomes visible when we change the vector:

```blood
entries.push("Bea")
assert cloned == "Ada"
assert entries == ["Ada", "Bea"]
```

The earlier borrowed values have all reached their last use, so the append is allowed. `cloned` remains valid independently afterward. Use indexing or `get_view` when a borrow is enough, and `get_cloned` or `get` when the result must own its value.

## Slices are views too

A slice borrows existing storage rather than constructing an owner. Our reading log takes the first four bytes of an entry as a short tag:

```blood
pub fn entry_tag(entry: str) -> view str from { entry } {
    entry[0..4]
}
```

The parameter is an ordinary read borrow. The range slice is a `view str`, just like the text slices in the previous chapter. Its bounds are byte offsets, and a string slice still needs valid UTF-8 boundaries; our ASCII test entries satisfy both requirements.

The return type says that this function lends text rather than returning an owned `str`. The **`from { entry }` clause** says that the returned view can originate from `entry`. This connection lets the caller keep the lender alive for as long as it uses the result.

`first_entry` uses the same idea with a vector element:

```blood
pub fn first_entry(entries: Vec<str>) -> view str from { entries } {
    entries[0]
}
```

This helper assumes a nonempty vector, and our calls supply one. Its result borrows from `entries`; it doesn't remove or clone the first string. We can pass that view to another borrowing function:

```blood
let entries: Vec<str> = ["Borrow views", "Clone owners"]
let first = first_entry(entries)
assert first == "Borrow views"
assert entry_tag(first) == "Borr"
```

The tag originates from `first`, which in turn originates from `entries`. Blood follows that chain back to the owner.

A returned view may have more than one possible source. In that case, the clause lists the relevant parameters, as in `from { a, b }`. It records possible origins; it doesn't clone either input or turn the result into an owner.

### Why there are no lifetime annotations

Blood needs no lifetime annotation syntax for these examples. The compiler already has the ownership relationships it needs: parameter modes state how arguments are accessed, slices and indexing create views, `from { ... }` identifies returned origins, and the checker follows holders to their last use. It can therefore reject a conflicting write or an escaping view without asking us to name a lifetime.

That doesn't remove the ownership decisions. We still have to choose whether an API should borrow, change, consume, or clone, and an origin clause must describe the actual sources of a returned view. The checker can enforce these relationships in the code it checks; it can't decide which ownership choice best fits the program or test whether our reading-log rules are correct.

## Loans end at their last use

A view doesn't necessarily restrict its lender until the end of the enclosing block. Its loan ends at the holder's **last use**. This lets us read through several views and then mutate the owner without manually ending each borrow.

Our test continues from the origin chain above. It creates another read view and stores both views in a vector:

```blood
let selected: Vec<view str> = []
let second: view str = entries[1]
selected.push(first)
selected.push(second)
assert selected.len() == 2
assert selected[0] == "Borrow views"
assert selected[1] == "Clone owners"
```

`first`, `second`, and the views held by `selected` are all readers, so they can coexist. `selected` is a holder of views, not a new `Vec<str>` full of owned copies. Moving a view into this holder doesn't move the underlying strings out of `entries`.

The last use of `selected` is its second indexing assertion. After that, no view in the holder is used again, so we can append to the original vector:

```blood
entries.push("Move values")
assert entries.len() == 3
```

Last-use behavior applies to the whole live holder. Moving `first` into `selected` doesn't end the loan while `selected` can still read that view.

## A local view cannot escape

Returning a view of a caller's data works because the caller retains the lender. Returning a view of a local owner is different: that owner is about to leave scope.

To see the distinction, temporarily add this function to `main.blood`:

```blood
pub fn local_tag() -> view str {
    let entry = "Local entry"
    entry_tag(entry)
}
```

Run `blood check`. The diagnostic is abridged to the refusal and returned expression:

```text
[access] rejected view_escapes: borrowed view ...
    entry_tag(entry)
```

Blood explains that the view borrows local `entry` past its scope. The `from { entry }` on `entry_tag` faithfully records where the view came from; it can't extend the local owner's life or make this return valid.

One fix is to return an owner and clone the slice where we create it:

```blood
pub fn local_tag() -> str {
    let entry = "Local entry"
    entry[0..4].clone()
}
```

Now the returned string owns its contents and has no dependency on `entry`. This direct clone is important: the original version tried to return the still-borrowed result of `entry_tag`, not an owner. For ordinary borrowed input, `entry_tag` remains the better illustration—there's no reason to clone when the caller can keep its lender alive.

Remove the temporary function after observing the error, or keep only the owned version while experimenting. The complete package below uses `entry_tag` and doesn't include `local_tag`.

## Completing and testing the reading log

The `main` function puts the choices in sequence. It borrows the log to count it, lends it exclusively while moving in a draft, and reads through a returned view. It then clones one entry before appending, so the saved text remains independent. Finally, it moves the whole log into `archive_entries`.

Here is the complete `main.blood`, including five tests:

```blood
{{#include ../../examples/readinglog/main.blood}}
```

The tests cover read borrows, explicit `mut` and `move` calls, returned slices, multiple view holders and last-use mutation, borrowing and cloning lookups, independent cloned owners, and `Copy`. These passing tests give us a clean starting point for the intentional mistakes in the next section.

Let's check, lint, and test the finished package:

```sh
blood check
blood lint
blood test
```

```text
ok: check
ok: 0 lint findings
ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0
```

Then run it:

```sh
blood run
```

```text
entries: 1
first: Read guide
tag: Read
saved copy: Read guide
archived: 3 entries
```

The first count borrows the log, so there is still a log for `add_entry`. The tag borrows the first entry rather than creating another string. The saved copy is owned, which is why it survives the later append without borrowing the vector. The last line comes from the consuming archive operation, after which `main` doesn't use the old vector again.

## Two intentional ownership mistakes

Now that we've seen the complete file and its passing tests, we can check two rules directly. Each experiment starts from the restored, passing package.

### Use an owner after moving it

Earlier, `archive_entries(move entries)` consumed the vector and left the old binding unusable. Let's check that rule in the test named `read borrows and explicit call-site modes preserve their contracts`. Immediately after the final `archive_entries(move entries)` assertion, add:

```blood
assert entries.len() == 0
```

Run `blood check`. This diagnostic is abridged to the refusal and the two relevant source lines:

```text
[access] rejected use_after_move: use of moved value `entries` ... — `.clone()` `entries` before moving it ...
    assert entries.len() == 0
    assert archive_entries(move entries) == 2
```

The second source line is where ownership left; the first tried to use the empty binding afterward. If we're finished with an owner, moving it is enough. If we need both the original and a value to consume, we need the explicit clone we used earlier. Remove the added assertion and run `blood check` to restore a clean starting point for the next experiment.

### Write while a view is live

The last-use rule allowed `entries.push("Move values")` after the final read of `selected`. Let's move that append upward instead, placing it immediately after `assert selected.len() == 2` and before the two assertions that read `selected` in `returned slices and view holders borrow their lenders`. Run `blood check` again.

The following diagnostic is abridged to the main refusal and the attempted write:

```text
[access] rejected live_view: cannot mutate or move `entries` while view `first` borrows it ... — finish using `first` first or `.clone()` it ...
    entries.push("Move values")
```

The diagnostic names `first`, even though our next assertions use `selected`, because Blood has followed the held view back to its origin. The write would occur while that view still has future uses. Restore the append after the final `selected` assertion, then run `blood check` and `blood test` to confirm the package passes again. The rule isn't that a vector can never change after we create a view; it's that we must finish the conflicting view first, or make an owned clone when we need independent data.

## A practical borrow, move, and copy ladder

When an operation needs a value, ask these questions in order:

| What does the operation need? | Choose | What happens to the original? |
| --- | --- | --- |
| Read it for now | A plain parameter, indexing, `get_view`, or a slice | It remains owned by the lender; conflicting writes wait until the view's last use. |
| Change it for now | A `mut` parameter or a mutable dot receiver | It remains owned by the caller, but this borrow is exclusive. |
| Hand it over and stop using it here | `move` | The old binding can't be used until it is assigned a new value. |
| Keep the original and create an independent owner | `.clone()`, `get_cloned`, or cloning a slice | Both owners remain usable independently. |
| Use a value that implements `Copy` | Ordinary value use | The original remains usable without an explicit clone or move. |

Start with a borrow when it expresses the whole job. Use `mut` when the job is in-place change, and `move` when ownership really should transfer. Add a clone when two independent owners are a requirement, not merely as a way to silence a borrow diagnostic. For `Copy` data, ordinary use already has copying behavior.

The signatures and call sites make these decisions visible. The compiler then checks the resulting origins, moves, exclusive accesses, and last uses, while our tests check that the resulting program still does what we intended.

## Exercises

1. Add a helper that returns the final entry as `view str`. What `from` clause does it need? Test it with a nonempty vector, then predict what happens if you index an empty one.
2. In the first test, remove `mut` from the `add_entry` call and run `blood check`. Restore it, then add a use of `draft` after the call and compare that diagnostic with the `entries` use-after-move example.
3. Change `selected` to a `Vec<str>` and clone each selected entry before pushing it. Predict whether the append to `entries` can now occur before the assertions that read `selected`, and test your prediction.
4. Add a `Copy` struct containing two `Bookmark` values and derive `Copy` and `Eq` for it. Then try the same experiment with a struct containing a `Vec<str>`; use the compiler's response to explain why an owning vector doesn't gain `Copy` merely from a derive annotation.
