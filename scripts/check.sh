#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)
cd "$root"

export BLOOD_TOOLCHAIN=local
export BLOOD_TOOLCHAIN_AUTO=0

tmp=$(mktemp -d "${TMPDIR:-/tmp}/bloodbook-check.XXXXXX")
trap 'chmod -R u+w "$tmp" 2>/dev/null || true; rm -rf "$tmp"' EXIT

assert_exact() {
    local actual=$1 expected=$2 label=$3
    if ! cmp -s "$actual" "$expected"; then
        diff -u "$expected" "$actual" >&2 || true
        printf 'unexpected %s output\n' "$label" >&2
        exit 1
    fi
}

assert_contains() {
    local actual=$1 text=$2 label=$3
    if ! grep -Fq -- "$text" "$actual"; then
        cat "$actual" >&2
        printf 'missing expected %s text: %s\n' "$label" "$text" >&2
        exit 1
    fi
}

assert_status() {
    local actual=$1 expected=$2 label=$3
    if [[ "$actual" -ne "$expected" ]]; then
        printf 'unexpected %s exit status: got %s, want %s\n' "$label" "$actual" "$expected" >&2
        exit 1
    fi
}

assert_not_contains() {
    local actual=$1 text=$2 label=$3
    if grep -Fq "$text" "$actual"; then
        cat "$actual" >&2
        printf 'unexpected %s text: %s\n' "$label" "$text" >&2
        exit 1
    fi
}

mkdir "$tmp/fresh"
blood new "$tmp/fresh/hello" > /dev/null
(
    cd "$tmp/fresh/hello"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/hello/package.blood" examples/getting-started/package.blood "generated package.blood"
assert_exact "$tmp/fresh/hello/main.blood" examples/getting-started/main.blood "generated main.blood"

blood new "$tmp/fresh/fizzbuzz" > /dev/null
(
    cd "$tmp/fresh/fizzbuzz"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/fizzbuzz/package.blood" examples/fizzbuzz/package.blood "generated fizzbuzz package.blood"
sed -e 's/^namespace hello$/namespace fizzbuzz/' -e 's/from hello/from fizzbuzz/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/fizzbuzz-main.expected"
assert_exact "$tmp/fresh/fizzbuzz/main.blood" "$tmp/fizzbuzz-main.expected" "generated fizzbuzz main.blood"

blood new "$tmp/fresh/numberlab" > /dev/null
(
    cd "$tmp/fresh/numberlab"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/numberlab/package.blood" examples/numberlab/package.blood "generated numberlab package.blood"
sed -e 's/^namespace hello$/namespace numberlab/' -e 's/from hello/from numberlab/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/numberlab-main.expected"
assert_exact "$tmp/fresh/numberlab/main.blood" "$tmp/numberlab-main.expected" "generated numberlab main.blood"

blood new "$tmp/fresh/parceldesk" > /dev/null
(
    cd "$tmp/fresh/parceldesk"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/parceldesk/package.blood" examples/parceldesk/package.blood "generated parceldesk package.blood"
sed -e 's/^namespace hello$/namespace parceldesk/' -e 's/from hello/from parceldesk/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/parceldesk-main.expected"
assert_exact "$tmp/fresh/parceldesk/main.blood" "$tmp/parceldesk-main.expected" "generated parceldesk main.blood"

blood new "$tmp/fresh/stockroom" > /dev/null
(
    cd "$tmp/fresh/stockroom"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/stockroom/package.blood" examples/stockroom/package.blood "generated stockroom package.blood"
sed -e 's/^namespace hello$/namespace stockroom/' -e 's/from hello/from stockroom/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/stockroom-main.expected"
assert_exact "$tmp/fresh/stockroom/main.blood" "$tmp/stockroom-main.expected" "generated stockroom main.blood"

blood new "$tmp/fresh/ferrydesk" > /dev/null
(
    cd "$tmp/fresh/ferrydesk"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/ferrydesk/package.blood" examples/ferrydesk/package.blood "generated ferrydesk package.blood"
sed -e 's/^namespace hello$/namespace ferrydesk/' -e 's/from hello/from ferrydesk/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/ferrydesk-main.expected"
assert_exact "$tmp/fresh/ferrydesk/main.blood" "$tmp/ferrydesk-main.expected" "generated ferrydesk main.blood"

blood new "$tmp/fresh/labelpress" > /dev/null
(
    cd "$tmp/fresh/labelpress"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/labelpress/package.blood" examples/labelpress/package.blood "generated labelpress package.blood"
sed -e 's/^namespace hello$/namespace labelpress/' -e 's/from hello/from labelpress/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/labelpress-main.expected"
assert_exact "$tmp/fresh/labelpress/main.blood" "$tmp/labelpress-main.expected" "generated labelpress main.blood"

blood new "$tmp/fresh/readinglog" > /dev/null
(
    cd "$tmp/fresh/readinglog"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/readinglog/package.blood" examples/readinglog/package.blood "generated readinglog package.blood"
sed -e 's/^namespace hello$/namespace readinglog/' -e 's/from hello/from readinglog/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/readinglog-main.expected"
assert_exact "$tmp/fresh/readinglog/main.blood" "$tmp/readinglog-main.expected" "generated readinglog main.blood"

blood new "$tmp/fresh/scorecard" > /dev/null
(
    cd "$tmp/fresh/scorecard"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/scorecard/package.blood" examples/scorecard/package.blood "generated scorecard package.blood"
sed -e 's/^namespace hello$/namespace scorecard/' -e 's/from hello/from scorecard/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/scorecard-main.expected"
assert_exact "$tmp/fresh/scorecard/main.blood" "$tmp/scorecard-main.expected" "generated scorecard main.blood"

blood new "$tmp/fresh/notedesk" > /dev/null
(
    cd "$tmp/fresh/notedesk"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/notedesk/package.blood" examples/notedesk/package.blood "generated notedesk package.blood"
sed -e 's/^namespace hello$/namespace notedesk/' -e 's/from hello/from notedesk/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/notedesk-main.expected"
assert_exact "$tmp/fresh/notedesk/main.blood" "$tmp/notedesk-main.expected" "generated notedesk main.blood"

blood new "$tmp/fresh/qualitydesk" > /dev/null
(
    cd "$tmp/fresh/qualitydesk"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/qualitydesk/package.blood" examples/qualitydesk/package.blood "generated qualitydesk package.blood"
sed -e 's/^namespace hello$/namespace qualitydesk/' -e 's/from hello/from qualitydesk/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/qualitydesk-main.expected"
assert_exact "$tmp/fresh/qualitydesk/main.blood" "$tmp/qualitydesk-main.expected" "generated qualitydesk main.blood"

blood new "$tmp/fresh/profilecard" > /dev/null
(
    cd "$tmp/fresh/profilecard"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/profilecard/package.blood" examples/profilecard/package.blood "generated profilecard package.blood"
sed -e 's/^namespace hello$/namespace profilecard/' -e 's/from hello/from profilecard/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/profilecard-main.expected"
assert_exact "$tmp/fresh/profilecard/main.blood" "$tmp/profilecard-main.expected" "generated profilecard main.blood"

blood new "$tmp/fresh/taskleaf" > /dev/null
(
    cd "$tmp/fresh/taskleaf"
    blood toolchain use 0.0.30 > /dev/null
)
sed 's/^    toolchain: "0.0.30"$/    toolchain: "0.0.30"\
    caps: [.Fs, .Env, .Stdio]/' \
    "$tmp/fresh/taskleaf/package.blood" > "$tmp/taskleaf-package.expected"
assert_exact "$tmp/taskleaf-package.expected" examples/taskleaf/package.blood "generated taskleaf package.blood"
sed -e 's/^namespace hello$/namespace taskleaf/' -e 's/from hello/from taskleaf/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/taskleaf-main.expected"
assert_exact "$tmp/fresh/taskleaf/main.blood" "$tmp/taskleaf-main.expected" "generated taskleaf main.blood"

blood new "$tmp/fresh/wordworks" > /dev/null
(
    cd "$tmp/fresh/wordworks"
    blood toolchain use 0.0.30 > /dev/null
)
sed 's/^    toolchain: "0.0.30"$/    toolchain: "0.0.30"\
    caps: [.Stdio, .Scheduler]\
    test_caps: [.Scheduler, .Clock]/' \
    "$tmp/fresh/wordworks/package.blood" > "$tmp/wordworks-package.expected"
assert_exact "$tmp/wordworks-package.expected" examples/wordworks/package.blood "generated wordworks package.blood"
sed -e 's/^namespace hello$/namespace wordworks/' -e 's/from hello/from wordworks/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/wordworks-main.expected"
assert_exact "$tmp/fresh/wordworks/main.blood" "$tmp/wordworks-main.expected" "generated wordworks main.blood"

blood new "$tmp/fresh/airlock" > /dev/null
(
    cd "$tmp/fresh/airlock"
    blood toolchain use 0.0.30 > /dev/null
    export BLOOD_PKG_CACHE="$tmp/airlock-template-pkg-cache"
    blood pkg add verify --test > "$tmp/airlock-add.actual"
    blood pkg lock > "$tmp/airlock-template-lock.actual"
)
assert_exact "$tmp/fresh/airlock/package.blood" examples/airlock/package.blood "generated airlock package.blood"
assert_exact "$tmp/fresh/airlock/package.lock" examples/airlock/package.lock "generated airlock package.lock"
cat > "$tmp/airlock-add.expected" <<'EOF'
pkg: added verify
  Dep { name: "verify", source: .Blood }
  + verify 0.1.0 (c28f09053cb2)
EOF
assert_exact "$tmp/airlock-add.actual" "$tmp/airlock-add.expected" "airlock dependency addition"
sed -e 's/^namespace hello$/namespace airlock/' -e 's/from hello/from airlock/g' \
    "$tmp/fresh/hello/main.blood" > "$tmp/airlock-main.expected"
assert_exact "$tmp/airlock-main.expected" "$tmp/fresh/airlock/main.blood" "generated airlock main.blood"

blood new "$tmp/fresh/chapterdesk" > /dev/null
(
    cd "$tmp/fresh/chapterdesk"
    blood toolchain use 0.0.30 > /dev/null
    export BLOOD_PKG_CACHE="$tmp/chapterdesk-template-pkg-cache"
    status=0
    blood pkg add tui --caps .Env --allow-ffi > "$tmp/chapterdesk-add.actual" 2>&1 || status=$?
    assert_status "$status" 3 "chapterdesk dependency authority review"
)
cat > "$tmp/chapterdesk-add.expected" <<'EOF'
pkg: authority approval required (no files modified)
  transitive dependency 'terminal' (via tui -> terminal) requires caps: [.Env], allow_ffi: true (ffi (0 c_sources, 0 libs))
    grants:   Grant { via: ["tui", "terminal"], source: .Blood, caps: [.Env], allow_ffi: true }
EOF
assert_exact "$tmp/chapterdesk-add.actual" "$tmp/chapterdesk-add.expected" "chapterdesk dependency authority output"
sed 's/^    toolchain: "0.0.30"$/    toolchain: "0.0.30"\
    ffi: Ffi {}\
    deps: [Dep { name: "terminal", source: .Blood, caps: [.Env], allow_ffi: true }, Dep { name: "ui.tokens", source: .Blood }, Dep { name: "tui", source: .Blood, caps: [.Env], allow_ffi: true }]/' \
    "$tmp/fresh/chapterdesk/package.blood" > "$tmp/chapterdesk-package.expected"
assert_exact "$tmp/chapterdesk-package.expected" examples/chapterdesk/package.blood "chapterdesk reviewed dependency manifest"
cp "$tmp/chapterdesk-package.expected" "$tmp/fresh/chapterdesk/package.blood"
(
    cd "$tmp/fresh/chapterdesk"
    BLOOD_PKG_CACHE="$tmp/chapterdesk-template-pkg-cache" blood pkg lock > "$tmp/chapterdesk-template-lock.actual"
)
assert_exact "$tmp/fresh/chapterdesk/package.lock" examples/chapterdesk/package.lock "chapterdesk generated package.lock"

blood new "$tmp/fresh/targetprobe" > /dev/null
(
    cd "$tmp/fresh/targetprobe"
    blood toolchain use 0.0.30 > /dev/null
)
sed 's/^    toolchain: "0.0.30"$/    toolchain: "0.0.30"\
    caps: [.Stdio, .Scheduler]\
    ffi: Ffi { symbols: ["targetprobe_add"] }/' \
    "$tmp/fresh/targetprobe/package.blood" > "$tmp/targetprobe-package.expected"
assert_exact "$tmp/targetprobe-package.expected" examples/targetprobe/package.blood "generated targetprobe package.blood"

blood new "$tmp/fresh/shelfspace" --workspace > /dev/null
blood new "$tmp/fresh/shelfspace/shelfdesk" > /dev/null
blood new "$tmp/fresh/shelfspace/shelfmath" --lib > /dev/null
sed 's/^    members: \[\]$/    members: ["shelfdesk", "shelfmath"]/' \
    "$tmp/fresh/shelfspace/workspace.blood" > "$tmp/shelfspace-workspace.expected"
mv "$tmp/shelfspace-workspace.expected" "$tmp/fresh/shelfspace/workspace.blood"
(
    cd "$tmp/fresh/shelfspace"
    blood toolchain use 0.0.30 > /dev/null
)
assert_exact "$tmp/fresh/shelfspace/workspace.blood" examples/shelfspace/workspace.blood "generated shelfspace workspace.blood"
(
    cd "$tmp/fresh/shelfspace/shelfdesk"
    blood pkg add ../shelfmath > "$tmp/shelfspace-add.actual"
)
cat > "$tmp/shelfspace-add.expected" <<'EOF'
pkg: added shelfmath
  Dep { name: "shelfmath", source: .Path { path: "../shelfmath" } }
EOF
assert_exact "$tmp/shelfspace-add.actual" "$tmp/shelfspace-add.expected" "shelfspace path dependency addition"
sed \
    -e 's/^    entry: "shelfdesk.main"$/    entry: "shelfdesk.main"\
    caps: [.Stdio]/' \
    -e 's/^    deps: .*$/    deps: [\
        Dep { name: "shelfmath", source: .Path { path: "..\/shelfmath" }, caps: [] }\
    ]/' \
    "$tmp/fresh/shelfspace/shelfdesk/package.blood" > "$tmp/shelfdesk-package.expected"
mv "$tmp/shelfdesk-package.expected" "$tmp/fresh/shelfspace/shelfdesk/package.blood"
assert_exact "$tmp/fresh/shelfspace/shelfdesk/package.blood" examples/shelfspace/shelfdesk/package.blood "generated shelfdesk package.blood"
sed 's/^    version: "0.1.0"$/    version: "0.1.0"\
    caps: []/' \
    "$tmp/fresh/shelfspace/shelfmath/package.blood" > "$tmp/shelfmath-package.expected"
mv "$tmp/shelfmath-package.expected" "$tmp/fresh/shelfspace/shelfmath/package.blood"
assert_exact "$tmp/fresh/shelfspace/shelfmath/package.blood" examples/shelfspace/shelfmath/package.blood "generated shelfmath package.blood"

blood guide language > "$tmp/guide-language.actual"
assert_contains "$tmp/guide-language.actual" '## Loops' "language-guide Loops section"
assert_contains "$tmp/guide-language.actual" 'for i in 0..n { }' "language-guide for-loop syntax"
assert_contains "$tmp/guide-language.actual" '// or 1..=n' "language-guide inclusive-range syntax"
assert_contains "$tmp/guide-language.actual" '`let` is mutable (no `mut`).' "language-guide local mutability"
assert_contains "$tmp/guide-language.actual" 'continue(i + 1, acc + i)' "language-guide stateful continue syntax"
assert_contains "$tmp/guide-language.actual" '`break val` is the loop value' "language-guide loop values"
assert_contains "$tmp/guide-language.actual" 'bare `break`/`return` yield `()`' "language-guide unit values"
assert_contains "$tmp/guide-language.actual" 'pub struct Line { sku: str, qty: u64 = 1 }' "language-guide struct defaults"
assert_contains "$tmp/guide-language.actual" '`Row { n: 6, ..old }` takes the rest from `old`' "language-guide struct update syntax"
assert_contains "$tmp/guide-language.actual" 'pub fn Line.total(l: Line) -> u64' "language-guide method syntax"
assert_contains "$tmp/guide-language.actual" '`if x is .Some(v)`' "language-guide if-is syntax"
assert_contains "$tmp/guide-language.actual" '`let .Some(v) = x else { return }`' "language-guide let-else syntax"
assert_contains "$tmp/guide-language.actual" '`match` is exhaustive' "language-guide exhaustive matches"
assert_contains "$tmp/guide-language.actual" 'Plain `<T>` on `fn`/`impl`/`trait` requires `Discard`; `?Discard` accepts linear values.' "language-guide generic Discard bounds"
assert_contains "$tmp/guide-language.actual" '`==`/`!=` dispatch via `std.Eq`, `< <= > >=` via `std.Ord` (only operator traits; arithmetic built-in).' "language-guide operator traits"
assert_contains "$tmp/guide-language.actual" '`type Percent = u64 where self <= 100` traps on violation; `Percent.check(n)` -> `Option`.' "language-guide refinement checks"
assert_contains "$tmp/guide-language.actual" 'No imports: write `p.thing`, or a bare `@prelude` name' "language-guide qualified names"
assert_contains "$tmp/guide-language.actual" '`pub` exports an item or field. A `priv` item is for its file' "language-guide visibility"

blood guide packages > "$tmp/guide-packages.actual"
assert_contains "$tmp/guide-packages.actual" 'One `package.blood` per package; `workspace.blood` groups members.' "packages-guide project roots"
assert_contains "$tmp/guide-packages.actual" '.Path { path: "../shared" }' "packages-guide path dependencies"
assert_contains "$tmp/guide-packages.actual" '.Git { url, tag | branch | rev, path? }' "packages-guide Git dependencies"
assert_contains "$tmp/guide-packages.actual" '`blood check` refuses ungranted access.' "packages-guide external authority"
assert_contains "$tmp/guide-packages.actual" 'Transitive deps need a `Grant` with `via` (from a direct dep) and `source`' "packages-guide grant source requirement"
assert_contains "$tmp/guide-packages.actual" 'Fetched `grants` are ignored and their `test_deps` aren'"'"'t fetched.' "packages-guide root grants"
assert_contains "$tmp/guide-packages.actual" '`toolchain: "X.Y.Z"` pins the compiler' "packages-guide toolchain pins"
assert_contains "$tmp/guide-packages.actual" 'Optional: `grants`, `toolchain` (below), `default` (no effect yet).' "packages-guide workspace fields"
assert_contains "$tmp/guide-packages.actual" '`default` (no effect yet)' "packages-guide ineffective workspace default"
assert_contains "$tmp/guide-packages.actual" 'Crypto and TLS:** No default backend.' "packages-guide backend selection"
assert_contains "$tmp/guide-packages.actual" 'for tests (unaudited, along with `std.crypto`, BLAKE3' "packages-guide cryptography and BLAKE3 warning"
blood pkg show abi > "$tmp/pkg-abi.actual"
assert_contains "$tmp/pkg-abi.actual" 'abi  [pure]  C, Metal, WGSL and HLSL headers from Blood structs' "abi availability and role"

blood guide ui > "$tmp/guide-ui.actual"
assert_contains "$tmp/guide-ui.actual" '`pkg/tui` gives retained-frame terminal UIs' "ui-guide terminal toolkit"
assert_contains "$tmp/guide-ui.actual" 'zero C, no `pkg/ui` desktop/GPU dependency' "ui-guide terminal dependency boundary"
assert_contains "$tmp/guide-ui.actual" '`TestApp`' "ui-guide headless harness"

blood guide ffi > "$tmp/guide-ffi.actual"
assert_contains "$tmp/guide-ffi.actual" '`blood build app.main --target wasm32-wasip1 -o app.wasm`' "ffi-guide WASI build"
assert_contains "$tmp/guide-ffi.actual" 'wasm32-unknown-unknown --emit cdylib' "ffi-guide freestanding Wasm build"
assert_contains "$tmp/guide-ffi.actual" 'WASI: `std.sys.Stdio` only' "ffi-guide WASI service ceiling"
assert_contains "$tmp/guide-ffi.actual" 'refresh views on `memory.grow`' "ffi-guide JS memory views"
assert_contains "$tmp/guide-ffi.actual" '## `abi.C`, `bind.Pack`' "ffi-guide abi.C availability"
assert_contains "$tmp/guide-ffi.actual" '`abi.C.c_decl(Option<Quad>.None)` -> C11' "ffi-guide abi.C declaration role"
assert_contains "$tmp/guide-ffi.actual" '`abi.c_header("TYPES_H", [d1, d2])`' "ffi-guide abi header role"

blood guide style > "$tmp/guide-style.actual"
assert_contains "$tmp/guide-style.actual" 'call a private free function by its short name.' "style-guide private free functions"
assert_contains "$tmp/guide-style.actual" 'A private method stays in its' "style-guide private methods"
blood guide naming > "$tmp/guide-naming.actual"
assert_contains "$tmp/guide-naming.actual" 'kebab-case for app folders and app package names' "naming-guide application packages"

blood guide traps > "$tmp/guide-traps.actual"
assert_contains "$tmp/guide-traps.actual" 'Annotate/suffix: `let x: u64 = 5`, `5u64`.' "traps-guide numeric literal annotations"
assert_contains "$tmp/guide-traps.actual" 'Checked: `+ - *` and unary `-` (`integer_overflow`)' "traps-guide checked arithmetic"
assert_contains "$tmp/guide-traps.actual" 'division (`division_by_zero`)' "traps-guide division by zero"
assert_contains "$tmp/guide-traps.actual" '`bounds_check` (`v[i]`, `std.buf.get`; `Vec.get` fails `NotFound`)' "traps-guide indexing bounds check"
assert_contains "$tmp/guide-traps.actual" 'No `Map.iter()` or `Vec.iter()`' "traps-guide collection iterator gap"
assert_contains "$tmp/guide-traps.actual" 'Int conversions wrap (`(-4i64).to_u64()` is `std.u64.MAX - 3`); clamp first' "traps-guide integer conversion behavior"
assert_contains "$tmp/guide-traps.actual" 'Float-to-int saturates; NaN gives 0.' "traps-guide float conversion behavior"

blood guide bytes > "$tmp/guide-bytes.actual"
assert_contains "$tmp/guide-bytes.actual" '`b"..."` is fixed `[u8; N]`' "bytes-guide fixed byte strings"
assert_contains "$tmp/guide-bytes.actual" '`b.to_str()` / `to_str_range(a, b)`: validate UTF-8, owned `str`; fails `Malformed { at }`' "bytes-guide copying conversion"
assert_contains "$tmp/guide-bytes.actual" '`Bytes.into_str(move b)`: validates, transfers storage, no copy' "bytes-guide consuming conversion"
assert_contains "$tmp/guide-bytes.actual" '`validate_utf8(d) fails { std.Malformed }`: no alloc' "bytes-guide UTF-8 validation"

blood guide ownership > "$tmp/guide-ownership.actual"
assert_contains "$tmp/guide-ownership.actual" 'A slice `s[a..b]` is a view too, even as a `str`' "ownership-guide text slices"
assert_contains "$tmp/guide-ownership.actual" '`as_*` borrows, `to_*` copies, `into_*` consumes, `from_*` constructs' "ownership-guide conversion names"
assert_contains "$tmp/guide-ownership.actual" '64-bit `buf<T>` is 24B `{ ptr, len, cap }` (`Vec`); `Box<T>` is 8B. `str` is 24B, <=23 inline.' "ownership-guide 64-bit buffer representations"
assert_contains "$tmp/guide-ownership.actual" 'No hidden refcounts/CoW. `Shared<T>`, `Channel<T>`/`Sink<T>`, `std.sys.Waker` use atomics. Recursive enum cells are headerless, uniquely owned, deep-copied on `.clone()`.' "ownership-guide ordinary and atomic ownership"
assert_contains "$tmp/guide-ownership.actual" 'Static (`cap == 0`) and borrowed text are never freed in place.' "ownership-guide static and borrowed cleanup"
assert_contains "$tmp/guide-ownership.actual" "Views don't keep buffers alive" "ownership-guide view lifetime consequence"

blood guide effects > "$tmp/guide-effects.actual"
assert_contains "$tmp/guide-effects.actual" '`?` propagates: on `Result<T, E>`' "effects-guide propagation"
assert_contains "$tmp/guide-effects.actual" 'cover all or end `_ => ?` / `_ => v`' "effects-guide catch repropagation"
assert_contains "$tmp/guide-effects.actual" 'Roots (`main`, tests) wire `provide { L } { .. }`' "effects-guide root providers"
assert_contains "$tmp/guide-effects.actual" '`missing_provider` | layer needs unprovided service' "effects-guide missing-provider diagnostic"
assert_contains "$tmp/guide-effects.actual" '`defer action` runs reverse on fallthrough' "effects-guide reverse defer order"
assert_contains "$tmp/guide-effects.actual" 'traps skip defers' "effects-guide traps skip defers"
assert_contains "$tmp/guide-effects.actual" '`service_wiring` | `provide` capability fn cannot hold, or no provider' "effects-guide service-wiring diagnostic"

blood guide testing > "$tmp/guide-testing.actual"
assert_contains "$tmp/guide-testing.actual" '`dbg(expr)` returns `expr`, prints stderr (silent: Wasm, release, `--emit ir` even with `--dev`,' "testing-guide dbg"
assert_contains "$tmp/guide-testing.actual" 'No match exits `2`.' "testing-guide no-match status"
assert_contains "$tmp/guide-testing.actual" '`-k TEXT`, `--list` | Name filter; list only.' "testing-guide listing and filtering"
assert_contains "$tmp/guide-testing.actual" 'Fresh per `provide`: `std.sys.Clock.Test`' "testing-guide fresh replacement state"

blood guide concurrency > "$tmp/guide-concurrency.actual"
assert_contains "$tmp/guide-concurrency.actual" '`scope { ... }` joins on exit.' "concurrency-guide scoped join"
assert_contains "$tmp/guide-concurrency.actual" '`Task.join(move t) -> Result<T,E>`' "concurrency-guide fallible join"
assert_contains "$tmp/guide-concurrency.actual" '`race_ok`: first success, else first error.' "concurrency-guide race_ok"
assert_contains "$tmp/guide-concurrency.actual" 'Natively, deterministic forks run inline' "concurrency-guide native deterministic scheduling"
assert_contains "$tmp/guide-concurrency.actual" 'Close inputs before joining; bounded outputs before joining blocked senders.' "concurrency-guide channel lifecycle"

blood test --help > "$tmp/test-help.actual"
assert_contains "$tmp/test-help.actual" '[--exact]' "test-help exact filtering"
assert_contains "$tmp/test-help.actual" '[--show-output]' "test-help output display"
blood update --help > "$tmp/update-help.actual"
assert_contains "$tmp/update-help.actual" 'exits 0 if current, 1 if an update is available, or 2 on error' "update-help exit statuses"
blood cache prune --help > "$tmp/cache-help.actual"
assert_contains "$tmp/cache-help.actual" 'usage: blood cache prune [--max-gb N] [--dry-run]' "cache-help prune options"
status=0
blood daemon --help > "$tmp/daemon-help.actual" 2>&1 || status=$?
assert_status "$status" 2 "daemon retired status"
assert_contains "$tmp/daemon-help.actual" '`blood daemon` is retired; run `blood check` and `blood build` directly' "daemon retired message"
blood lsp --help > "$tmp/lsp-help.actual"
assert_contains "$tmp/lsp-help.actual" 'usage: blood lsp' "lsp-help command"

for project in examples/*; do
    [[ -f "$project/package.blood" ]] || continue
    name=${project##*/}
    work="$tmp/work/$name"
    mkdir -p "$work"
    cp -R "$project/." "$work/"
    chmod -R u+w "$work"
    rm -rf "$work/.blood"
    (
        cd "$work"
        if [[ "$name" == airlock || "$name" == chapterdesk ]]; then
            export BLOOD_PKG_CACHE="$tmp/$name-pkg-cache"
            blood pkg fetch > "$tmp/$name.fetch"
        fi
        blood check > "$tmp/$name.check"
        if [[ "$name" == wasm-lab ]]; then
            blood lint > "$tmp/$name.lint"
        elif [[ "$name" == airlock ]]; then
            blood lint main.blood main_tests.blood > "$tmp/$name.lint"
            blood test --engine native --timeout 10 > "$tmp/$name.test"
        elif [[ "$name" == chapterdesk ]]; then
            blood lint app.blood main.blood app_tests.blood > "$tmp/$name.lint"
            blood test --timeout 20 > "$tmp/$name.test"
        else
            blood lint > "$tmp/$name.lint"
            blood test > "$tmp/$name.test"
        fi
        if [[ "$name" == targetprobe ]]; then
            BLOOD_CPU=generic blood build -o "$tmp/$name"
            BLOOD_THREADS=2 BLOOD_CPU=generic blood run > "$tmp/$name.run"
        elif [[ "$name" != wasm-lab ]]; then
            blood build -o "$tmp/$name"
        fi
        if [[ "$name" != chapterdesk && "$name" != targetprobe && "$name" != wasm-lab ]]; then
            blood run > "$tmp/$name.run"
        fi
    )
done

# Standard Library: exercise the documented inspection workflow and security/effect boundaries.
(
    cd "$tmp/work/stockroom"
    blood guide std > "$tmp/guide-std.actual"
    blood guide list > "$tmp/guide-list.actual"
    blood guide perf > "$tmp/guide-perf.actual"
    blood map --sig std/vec.blood > "$tmp/stdlib-vec.map"
    blood map --sig std/mem.blood > "$tmp/layout-mem.map"
    blood show std.Vec std.Box > "$tmp/layout-buffer-types.show"
    blood map --sig 'bind.*' > "$tmp/stdlib-bind.map"
    blood map --sig std.Vec.get_view std.Vec.get_cloned std.Vec.get \
        std.SecureMap.new std.SecureMap.get_view std.perf.now_ns > "$tmp/stdlib-selected.map"
    blood show --docs std.Map > "$tmp/stdlib-map.show"
    tr '\n' ' ' < "$tmp/stdlib-map.show" > "$tmp/stdlib-map.normalized"
    blood show std.Set > "$tmp/stdlib-set.show"
    blood show --docs std.OrderedMap > "$tmp/stdlib-ordered-map.show"
    blood show --docs std.SecureMap > "$tmp/stdlib-secure-map.show"
    blood show --docs std.sys.Host > "$tmp/stdlib-host.show"
    blood show --docs std.Json std.json.Attrs > "$tmp/stdlib-json.show"
    blood show --docs std.perf.now_ns > "$tmp/stdlib-perf-clock.show"
    blood show --docs bind.Pack > "$tmp/stdlib-bind-pack.show"
    blood show --docs bind.Reader > "$tmp/stdlib-bind-reader.show"
    blood map --sig bind.charge bind.enter bind.leave > "$tmp/stdlib-bind-reader.map"
    blood show --docs cli.Command > "$tmp/stdlib-cli-command.show"
    blood show --docs cli.Spec > "$tmp/stdlib-cli-spec.show"
    blood map --sig cli.parse_self cli.run > "$tmp/stdlib-cli-services.map"
    blood show --docs cli.RawOperand > "$tmp/stdlib-raw-operand.show"
    blood show --docs ws.FileSpan > "$tmp/stdlib-ws-file-span.show"
    blood show --docs ws.Stage > "$tmp/stdlib-ws-stage.show"
    blood show --docs ws.TraceStep > "$tmp/stdlib-ws-trace-step.show"
    blood map --sig std/ws/api.blood > "$tmp/stdlib-ws-api.map"
)
status=0
(cd "$tmp/work/stockroom" && blood map --sig 'abi.*' > "$tmp/stdlib-abi-default.log" 2>&1) || status=$?
assert_status "$status" 1 "abi is not in the default standard map"
assert_contains "$tmp/stdlib-abi-default.log" "error: no match for 'abi.*'" "abi default-map diagnostic"
assert_contains "$tmp/guide-list.actual" 'std' "guide topic list"
assert_contains "$tmp/guide-perf.actual" 'std.perf.Bencher' "performance guide Bencher"
assert_contains "$tmp/guide-perf.actual" 'Any matched benchmark declaring `needs` exits 1' "benchmark service boundary"
assert_contains "$tmp/guide-perf.actual" 'exits 2 if instructions, allocations or copies rise' "performance guide comparison exit contract"
assert_contains "$tmp/stdlib-vec.map" 'pub fn std.Vec.get_view<T>(v: std.Vec<T>, i: u64) -> std.Option<view T>' "Vec module signature map"
assert_contains "$tmp/layout-mem.map" 'pub fn std.mem.size_of<T: ?Discard>() -> u64' "size_of inspection signature"
assert_contains "$tmp/layout-mem.map" 'pub fn std.mem.align_of<T: ?Discard>() -> u64' "align_of inspection signature"
assert_contains "$tmp/layout-buffer-types.show" 'items: buf<T>' "Vec buffer wrapper inspection"
assert_contains "$tmp/layout-buffer-types.show" 'priv slot: buf<T>' "Box source-level buffer wrapper inspection"
assert_contains "$tmp/stdlib-bind.map" 'pub trait bind.Pack' "bind namespace signature map"
assert_contains "$tmp/guide-std.actual" 'std.Vec<T>' "standard-library guide collections"
assert_contains "$tmp/guide-std.actual" 'std.json' "standard-library guide JSON"
assert_contains "$tmp/stdlib-selected.map" 'pub fn std.Vec.get_view<T>(v: std.Vec<T>, i: u64) -> std.Option<view T>' "borrowing Vec lookup signature"
assert_contains "$tmp/stdlib-selected.map" 'pub fn std.Vec.get_cloned<T: std.Clone>(v: std.Vec<T>, i: u64) -> std.Option<T>' "cloning Vec lookup signature"
assert_contains "$tmp/stdlib-selected.map" 'pub fn std.Vec.get<T: std.Clone>(v: std.Vec<T>, i: u64) -> T fails { std.NotFound }' "failing Vec lookup signature"
assert_contains "$tmp/stdlib-selected.map" 'pub fn std.SecureMap.new<K, V>() -> SecureMap<K, V> needs { std.sys.Random } fails { std.sys.IoError }' "SecureMap constructor authority"
assert_contains "$tmp/stdlib-selected.map" 'pub fn std.SecureMap.get_view<K: Eq + SipHash, V>(m: SecureMap<K, V>, k: K) -> Option<view V>' "SecureMap lookup bounds"
assert_contains "$tmp/stdlib-map.normalized" 'fast deterministic unseeded hash' "Map deterministic unseeded hashing"
assert_contains "$tmp/stdlib-map.normalized" 'Not HashDoS-safe: use `std.SecureMap` for untrusted keys' "Map negated HashDoS warning"
assert_contains "$tmp/stdlib-set.show" 'A set of items: a `Map` with no values.' "Set Map-backed role"
assert_contains "$tmp/stdlib-set.show" 'priv map: Map<T, ()>' "Set Map-backed representation"
assert_contains "$tmp/stdlib-ordered-map.show" 'Backed by a fast deterministic unseeded hash' "OrderedMap deterministic unseeded hashing"
assert_contains "$tmp/stdlib-ordered-map.show" 'Do not feed untrusted' "OrderedMap HashDoS warning"
assert_contains "$tmp/stdlib-secure-map.show" 'Keyed hash map defending untrusted-key workloads against algorithmic hash-flooding (HashDoS).' "SecureMap intended boundary"
assert_contains "$tmp/stdlib-host.show" 'Every machine layer std has, as one provider' "Host aggregate role"
assert_contains "$tmp/stdlib-json.show" 'A type that [[std.json.decode]] reads from JSON text' "std.Json role"
assert_contains "$tmp/stdlib-perf-clock.show" 'Monotonic clock in nanoseconds since boot' "performance clock monotonic documentation"
assert_contains "$tmp/stdlib-perf-clock.show" 'not wall-clock time' "performance clock wall-time distinction"
assert_contains "$tmp/stdlib-bind-pack.show" 'Positional bytes for a value' "bind.Pack role"
assert_contains "$tmp/stdlib-bind-reader.show" 'A cursor belongs to one message.' "bind.Reader cursor role"
assert_contains "$tmp/stdlib-bind-reader.show" 'Discard it after Malformed.' "bind.Reader failure lifecycle"
assert_contains "$tmp/stdlib-bind-reader.show" 'Depth counts' "bind.Reader nesting depth"
assert_contains "$tmp/stdlib-bind-reader.show" 'depth: u64' "bind.Reader depth field"
assert_contains "$tmp/stdlib-bind-reader.show" 'priv budget: u64' "bind.Reader budget field"
assert_contains "$tmp/stdlib-bind-reader.show" 'budget is shared by all arguments of a call.' "bind.Reader shared budget"
assert_contains "$tmp/stdlib-bind-reader.map" 'pub fn bind.charge(mut r: Reader, n: u64) fails { Malformed }' "bind.Reader budget failure"
assert_contains "$tmp/stdlib-bind-reader.map" 'pub fn bind.enter(mut r: Reader) fails { Malformed }' "bind.Reader nesting failure"
assert_contains "$tmp/stdlib-cli-command.show" '`header` names the program' "cli.Command role"
assert_contains "$tmp/stdlib-cli-spec.show" 'Every command and argument of a program' "cli.Spec shared metadata"
assert_contains "$tmp/stdlib-cli-spec.show" 'all read this one value.' "cli.Spec consumers"
assert_contains "$tmp/stdlib-cli-services.map" 'pub fn cli.parse_self<T: cli.Command>() -> T needs { std.sys.Env, std.sys.Process } fails { cli.Usage }' "cli.parse_self service needs"
assert_contains "$tmp/stdlib-cli-services.map" 'pub fn cli.run<T: cli.Command>(body: |T| -> u8 fails E) -> u8 needs { std.sys.Env, std.sys.Process, std.sys.Stdio } fails E' "cli.run service needs"
assert_contains "$tmp/stdlib-raw-operand.show" 'One positional argument carrying lossless OS bytes' "cli.RawOperand lossless paths"
assert_contains "$tmp/stdlib-raw-operand.show" 'appeared after a literal `--`' "cli.RawOperand double-dash field"
assert_contains "$tmp/stdlib-raw-operand.show" 'a literal file named `-`' "cli.RawOperand literal dash distinction"
assert_contains "$tmp/stdlib-ws-file-span.show" '1-based `line` and `col`' "ws.FileSpan coordinates"
assert_contains "$tmp/stdlib-ws-file-span.show" 'half-open `[byte_lo, byte_hi)`' "ws.FileSpan byte range"
assert_contains "$tmp/stdlib-ws-stage.show" 'Compiler or lint stage that produced a diagnostic.' "ws.Stage role"
assert_contains "$tmp/stdlib-ws-trace-step.show" 'pub struct ws.TraceStep' "ws.TraceStep shape"
assert_contains "$tmp/stdlib-ws-trace-step.show" 'span: std.Option<FileSpan>' "ws.TraceStep source span"
assert_contains "$tmp/stdlib-ws-api.map" 'impl std.Json for ws.Diagnostic' "ws.Diagnostic JSON capability"
assert_contains "$tmp/stdlib-ws-api.map" 'impl std.Json for ws.FileSpan' "ws.FileSpan JSON capability"
assert_contains "$tmp/stdlib-ws-api.map" 'impl std.Json for ws.Stage' "ws.Stage JSON capability"
assert_contains "$tmp/stdlib-ws-api.map" 'impl std.Json for ws.TraceStep' "ws.TraceStep JSON capability"

printf 'ok: check\n' > "$tmp/check.expected"
printf 'ok: 0 lint findings\n' > "$tmp/lint.expected"
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/test.expected"

# Language Reference: check the complete custom-provider example and process-level trap behavior.
blood new "$tmp/fresh/language-reference" --name language_reference > /dev/null
(
    cd "$tmp/fresh/language-reference"
    blood toolchain use 0.0.30 > /dev/null
    cat > main.blood <<'EOF'
namespace language_reference

pub service Greeter default Greeter.Plain {
    fn greet(name: str) -> str;
}

pub layer Greeter.Plain: Greeter {
    fn greet(name: str) -> str {
        "hello $name"
    }
}

pub bundle Quiet = { Greeter.Plain }

pub fn greeting(name: str) -> str needs { Greeter } {
    Greeter.greet(name)
}

test "uses the selected layer" {
    provide { Quiet } {
        assert greeting("Blood") == "hello Blood"
    }
}

pub fn positive(n: u64) -> u64 requires n > 0 {
    n
}

pub fn wrong_successor(n: u64) -> u64 ensures { r => r > n } {
    n
}

pub fn requires_main() {
    let n = std.num.parse_u64("0") ?? 1
    let _ = positive(n)
}

pub fn ensures_main() {
    let n = std.num.parse_u64("4") ?? 0
    let _ = wrong_successor(n)
}

@derive(Copy, Show)
pub struct ProbeError {
    pub code: u64,
}

pub fn failure_main() fails { ProbeError } {
    fail ProbeError { code: 7 }
}
EOF
    BLOOD_NO_VERDICT_CACHE=1 blood check > "$tmp/language-reference.check"
    BLOOD_NO_VERDICT_CACHE=1 blood test > "$tmp/language-reference.test"
    blood build language_reference.requires_main -o "$tmp/language-reference-requires" > /dev/null
    blood build language_reference.ensures_main -o "$tmp/language-reference-ensures" > /dev/null
    blood build language_reference.failure_main -o "$tmp/language-reference-failure" > /dev/null

    status=0
    "$tmp/language-reference-requires" > "$tmp/language-reference-requires.log" 2>&1 || status=$?
    assert_status "$status" 101 "built requires violation"
    status=0
    "$tmp/language-reference-ensures" > "$tmp/language-reference-ensures.log" 2>&1 || status=$?
    assert_status "$status" 101 "built ensures violation"
    status=0
    "$tmp/language-reference-failure" > "$tmp/language-reference-failure.log" 2>&1 || status=$?
    assert_status "$status" 1 "built uncaught failure"
    status=0
    blood run language_reference.requires_main > "$tmp/language-reference-run-requires.log" 2>&1 || status=$?
    assert_status "$status" 101 "blood run requires violation"
    status=0
    blood run language_reference.failure_main > "$tmp/language-reference-run-failure.log" 2>&1 || status=$?
    assert_status "$status" 1 "blood run uncaught failure"
)
assert_exact "$tmp/language-reference.check" "$tmp/check.expected" "Language Reference probe blood check"
assert_exact "$tmp/language-reference.test" "$tmp/test.expected" "Language Reference custom-provider test"
assert_contains "$tmp/language-reference-requires.log" 'blood trap: requires_violation' "requires trap name"
assert_contains "$tmp/language-reference-ensures.log" 'blood trap: ensures_violation' "ensures trap name"
assert_contains "$tmp/language-reference-failure.log" 'blood failure:' "uncaught failure report"
assert_contains "$tmp/language-reference-run-requires.log" 'blood trap: requires_violation' "blood run requires trap name"
assert_contains "$tmp/language-reference-run-failure.log" 'blood failure:' "blood run uncaught failure report"

printf 'hello from hello\n' > "$tmp/run.expected"
assert_exact "$tmp/getting-started.check" "$tmp/check.expected" "blood check"
assert_exact "$tmp/getting-started.lint" "$tmp/lint.expected" "blood lint"
assert_exact "$tmp/getting-started.test" "$tmp/test.expected" "blood test"
assert_exact "$tmp/getting-started.run" "$tmp/run.expected" "blood run"

assert_exact "$tmp/fizzbuzz.check" "$tmp/check.expected" "fizzbuzz blood check"
assert_exact "$tmp/fizzbuzz.lint" "$tmp/lint.expected" "fizzbuzz blood lint"
assert_exact "$tmp/fizzbuzz.test" "$tmp/test.expected" "fizzbuzz blood test"
cat > "$tmp/fizzbuzz-run.expected" <<'EOF'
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
EOF
assert_exact "$tmp/fizzbuzz.run" "$tmp/fizzbuzz-run.expected" "fizzbuzz blood run"

assert_exact "$tmp/numberlab.check" "$tmp/check.expected" "numberlab blood check"
assert_exact "$tmp/numberlab.lint" "$tmp/lint.expected" "numberlab blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/numberlab-test.expected"
assert_exact "$tmp/numberlab.test" "$tmp/numberlab-test.expected" "numberlab blood test"
printf '7 is odd\n' > "$tmp/numberlab-run.expected"
assert_exact "$tmp/numberlab.run" "$tmp/numberlab-run.expected" "numberlab blood run"

assert_exact "$tmp/parceldesk.check" "$tmp/check.expected" "parceldesk blood check"
assert_exact "$tmp/parceldesk.lint" "$tmp/lint.expected" "parceldesk blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/parceldesk-test.expected"
assert_exact "$tmp/parceldesk.test" "$tmp/parceldesk-test.expected" "parceldesk blood test"
cat > "$tmp/parceldesk-run.expected" <<'EOF'
1: waiting
2: long route 12
3: delivered on day 4
EOF
assert_exact "$tmp/parceldesk.run" "$tmp/parceldesk-run.expected" "parceldesk blood run"

assert_exact "$tmp/stockroom.check" "$tmp/check.expected" "stockroom blood check"
assert_exact "$tmp/stockroom.lint" "$tmp/lint.expected" "stockroom blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/stockroom-test.expected"
assert_exact "$tmp/stockroom.test" "$tmp/stockroom-test.expected" "stockroom blood test"
cat > "$tmp/stockroom-run.expected" <<'EOF'
4 weighings, 23 kg
heavy weights: 7 7
stock:
101: 4 kg
102: 8 kg
103: 5 kg
inspected: 102 101
adjusted total: 27 kg
EOF
assert_exact "$tmp/stockroom.run" "$tmp/stockroom-run.expected" "stockroom blood run"

assert_exact "$tmp/ferrydesk.check" "$tmp/check.expected" "ferrydesk blood check"
assert_exact "$tmp/ferrydesk.lint" "$tmp/lint.expected" "ferrydesk blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/ferrydesk-test.expected"
assert_exact "$tmp/ferrydesk.test" "$tmp/ferrydesk-test.expected" "ferrydesk blood test"
cat > "$tmp/ferrydesk-run.expected" <<'EOF'
deck 1: 2 passengers, 240 kg
overloaded: 650 kg (limit 500)
no passengers
too many passengers: 9
capacity estimate: 500 kg
EOF
assert_exact "$tmp/ferrydesk.run" "$tmp/ferrydesk-run.expected" "ferrydesk blood run"

assert_exact "$tmp/labelpress.check" "$tmp/check.expected" "labelpress blood check"
assert_exact "$tmp/labelpress.lint" "$tmp/lint.expected" "labelpress blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/labelpress-test.expected"
assert_exact "$tmp/labelpress.test" "$tmp/labelpress-test.expected" "labelpress blood test"
cat > "$tmp/labelpress-run.expected" <<'EOF'
Café: 5 bytes, 4 characters
é bytes: 195 169
tag payload: Ada
owned Vec copy: Café!; original: Café
copied from Bytes: TAG: Café
moved from Bytes: TAG: Café
invalid UTF-8 at byte 4
EOF
assert_exact "$tmp/labelpress.run" "$tmp/labelpress-run.expected" "labelpress blood run"

assert_exact "$tmp/readinglog.check" "$tmp/check.expected" "readinglog blood check"
assert_exact "$tmp/readinglog.lint" "$tmp/lint.expected" "readinglog blood lint"
printf 'ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0\n' > "$tmp/readinglog-test.expected"
assert_exact "$tmp/readinglog.test" "$tmp/readinglog-test.expected" "readinglog blood test"
cat > "$tmp/readinglog-run.expected" <<'EOF'
entries: 1
first: Read guide
tag: Read
saved copy: Read guide
archived: 3 entries
EOF
assert_exact "$tmp/readinglog.run" "$tmp/readinglog-run.expected" "readinglog blood run"

assert_exact "$tmp/styleguide.check" "$tmp/check.expected" "styleguide blood check"
assert_exact "$tmp/styleguide.lint" "$tmp/lint.expected" "styleguide blood lint"
printf 'ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0\n' > "$tmp/styleguide-test.expected"
assert_exact "$tmp/styleguide.test" "$tmp/styleguide-test.expected" "styleguide blood test"
cat > "$tmp/styleguide-run.expected" <<'EOF'
successful
guide, reference
end
EOF
assert_exact "$tmp/styleguide.run" "$tmp/styleguide-run.expected" "styleguide blood run"

styleguide_probe="$tmp/styleguide-inference"
mkdir "$styleguide_probe"
cp "$tmp/work/styleguide/package.blood" "$tmp/work/styleguide/main.blood" \
    "$tmp/work/styleguide/styleguide_tests.blood" "$styleguide_probe/"
sed 's/^    let values: Vec<u64> = \[1, 2, 3\]$/    let values = [1, 2, 3]/' \
    "$tmp/work/styleguide/styleguide_tests.blood" > "$styleguide_probe/styleguide_tests.blood"
status=0
(cd "$styleguide_probe" && blood check > "$tmp/styleguide-inference.log" 2>&1) || status=$?
assert_status "$status" 1 "styleguide unconstrained numeric literal"
assert_contains "$tmp/styleguide-inference.log" '[check] rejected untyped_literal' "styleguide inference diagnostic"
assert_contains "$tmp/styleguide-inference.log" 'let values = [1, 2, 3]' "styleguide inference source"

assert_exact "$tmp/namingguide.check" "$tmp/check.expected" "namingguide blood check"
assert_exact "$tmp/namingguide.lint" "$tmp/lint.expected" "namingguide blood lint"
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/namingguide-test.expected"
assert_exact "$tmp/namingguide.test" "$tmp/namingguide-test.expected" "namingguide blood test"
printf '' > "$tmp/namingguide-run.expected"
assert_exact "$tmp/namingguide.run" "$tmp/namingguide-run.expected" "namingguide blood run"
(
    cd "$tmp/work/namingguide"
    blood map --sig std.Map.get std.Map.get_view std.Map.get_cloned \
        std.bytes.Bytes.to_str std.bytes.Bytes.into_str > "$tmp/namingguide-api.map"
    blood show --docs std.Vec.remove std.Vec.swap_remove \
        std.json.encode_pretty_into std.text.trim > "$tmp/namingguide-api.show"
)
assert_contains "$tmp/namingguide-api.map" 'pub fn std.Map.get<K: std.Eq + std.Hash, V: std.Clone>(m: std.Map<K, V>, k: K) -> V fails { std.NotFound }' "naming Map.get signature"
assert_contains "$tmp/namingguide-api.map" 'pub fn std.Map.get_view<K: std.Eq + std.Hash, V>(m: std.Map<K, V>, k: K) -> std.Option<view V>' "naming Map.get_view signature"
assert_contains "$tmp/namingguide-api.map" 'pub fn std.Map.get_cloned<K: std.Eq + std.Hash, V: std.Clone>(m: std.Map<K, V>, k: K) -> std.Option<V>' "naming Map.get_cloned signature"
assert_contains "$tmp/namingguide-api.map" 'pub fn std.bytes.Bytes.to_str(b: std.bytes.Bytes) -> str fails { std.Malformed }' "naming Bytes.to_str signature"
assert_contains "$tmp/namingguide-api.map" 'pub fn std.bytes.Bytes.into_str(move b: std.bytes.Bytes) -> str fails { std.Malformed }' "naming Bytes.into_str signature"
assert_contains "$tmp/namingguide-api.show" 'pub fn std.Vec.remove<T: ?Discard>(mut v: std.Vec<T>, i: u64) -> T fails { std.NotFound }' "naming Vec.remove signature"
assert_contains "$tmp/namingguide-api.show" 'pub fn std.Vec.swap_remove<T: ?Discard>(mut v: std.Vec<T>, i: u64) -> T fails { std.NotFound }' "naming Vec.swap_remove signature"
assert_contains "$tmp/namingguide-api.show" 'pub fn std.json.encode_pretty_into<T: std.Json>(x: T, options: std.json.PrettyOptions, mut out: std.bytes.Bytes)' "naming JSON destination signature"
assert_contains "$tmp/namingguide-api.show" 'pub fn std.text.trim(s: str) -> str' "naming owned trim signature"

namingguide_probe="$tmp/namingguide-lexicon"
mkdir "$namingguide_probe"
cp "$tmp/work/namingguide/package.blood" "$tmp/work/namingguide/blood-lint.json" \
    "$tmp/work/namingguide/main.blood" "$tmp/work/namingguide/namingguide_tests.blood" \
    "$namingguide_probe/"
sed 's/RequestOptions/RequestOpts/g' "$tmp/work/namingguide/main.blood" \
    > "$namingguide_probe/main.blood"
status=0
(cd "$namingguide_probe" && blood lint > "$tmp/namingguide-lexicon.log" 2>&1) || status=$?
assert_status "$status" 0 "namingguide lexicon advice status"
cat > "$tmp/namingguide-lexicon.expected" <<'EOF'
main.blood:3:1: advice lint[banned_knob_name] (namingguide.RequestOpts): public struct `namingguide.RequestOpts` ends with `Opts`; spell out `Options` | fix: rename `namingguide.RequestOpts` to end with `Options` instead of `Opts`
EOF
assert_exact "$tmp/namingguide-lexicon.log" "$tmp/namingguide-lexicon.expected" "namingguide lexicon lint finding"

assert_exact "$tmp/scorecard.check" "$tmp/check.expected" "scorecard blood check"
assert_exact "$tmp/scorecard.lint" "$tmp/lint.expected" "scorecard blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/scorecard-test.expected"
assert_exact "$tmp/scorecard.test" "$tmp/scorecard-test.expected" "scorecard blood test"
cat > "$tmp/scorecard-run.expected" <<'EOF'
90: distinction
42: retry
EOF
assert_exact "$tmp/scorecard.run" "$tmp/scorecard-run.expected" "scorecard blood run"

assert_exact "$tmp/notedesk.check" "$tmp/check.expected" "notedesk blood check"
assert_exact "$tmp/notedesk.lint" "$tmp/lint.expected" "notedesk blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/notedesk-test.expected"
assert_exact "$tmp/notedesk.test" "$tmp/notedesk-test.expected" "notedesk blood test"
sed -E 's/^[0-9]+:/<live timestamp>:/' "$tmp/notedesk.run" > "$tmp/notedesk-run.normalized"
printf '<live timestamp>:Read the guide\n' > "$tmp/notedesk-run.expected"
assert_exact "$tmp/notedesk-run.normalized" "$tmp/notedesk-run.expected" "notedesk live blood run"

assert_exact "$tmp/qualitydesk.check" "$tmp/check.expected" "qualitydesk blood check"
assert_exact "$tmp/qualitydesk.lint" "$tmp/lint.expected" "qualitydesk blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/qualitydesk-test.expected"
assert_exact "$tmp/qualitydesk.test" "$tmp/qualitydesk-test.expected" "qualitydesk blood test"
cat > "$tmp/qualitydesk-run.expected" <<'EOF'
winner: 85
accepted: 1 of 2
1: review at 59
1: pass at 60
1: invalid percentage 120
pending: no reading
EOF
assert_exact "$tmp/qualitydesk.run" "$tmp/qualitydesk-run.expected" "qualitydesk blood run"

assert_exact "$tmp/profilecard.check" "$tmp/check.expected" "profilecard blood check"
assert_exact "$tmp/profilecard.lint" "$tmp/lint.expected" "profilecard blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/profilecard-test.expected"
assert_exact "$tmp/profilecard.test" "$tmp/profilecard-test.expected" "profilecard blood test"
cat > "$tmp/profilecard-run.expected" <<'EOF'
encoded: {"id":7,"displayName":"Ada"}
decoded: Ada
round trip: true
shown: Profile { id: 7, name: Ada, bio: , tags: [] }
malformed: at 35, field tags: expected a list, found Token.Str
EOF
assert_exact "$tmp/profilecard.run" "$tmp/profilecard-run.expected" "profilecard blood run"

assert_exact "$tmp/taskleaf.check" "$tmp/check.expected" "taskleaf blood check"
assert_exact "$tmp/taskleaf.lint" "$tmp/lint.expected" "taskleaf blood lint"
printf 'ok listed=0 picked=10 executed=10 passed=10 failed=0 skipped=0 refused=0\n' > "$tmp/taskleaf-test.expected"
assert_exact "$tmp/taskleaf.test" "$tmp/taskleaf-test.expected" "taskleaf blood test"
printf 'usage: taskleaf add TITLE | list | done ID | summary\n' > "$tmp/taskleaf-run.expected"
assert_exact "$tmp/taskleaf.run" "$tmp/taskleaf-run.expected" "taskleaf blood run"

assert_exact "$tmp/wordworks.check" "$tmp/check.expected" "wordworks blood check"
assert_exact "$tmp/wordworks.lint" "$tmp/lint.expected" "wordworks blood lint"
printf 'ok listed=0 picked=11 executed=11 passed=11 failed=0 skipped=0 refused=0\n' > "$tmp/wordworks-test.expected"
assert_exact "$tmp/wordworks.test" "$tmp/wordworks-test.expected" "wordworks mixed blood test"
cat > "$tmp/wordworks-run.expected" <<'EOF'
line counts: 2 5 1
scoped total: 7
channel total: 8
EOF
assert_exact "$tmp/wordworks.run" "$tmp/wordworks-run.expected" "wordworks blood run"

assert_exact "$tmp/airlock.check" "$tmp/check.expected" "airlock blood check"
assert_exact "$tmp/airlock.lint" "$tmp/lint.expected" "airlock focused blood lint"
printf 'ok listed=0 picked=6 executed=6 passed=6 failed=0 skipped=0 refused=0\n' > "$tmp/airlock-test.expected"
assert_exact "$tmp/airlock.test" "$tmp/airlock-test.expected" "airlock blood test"
printf 'pkg: 1 verified dependencies\n' > "$tmp/airlock-fetch.expected"
assert_exact "$tmp/airlock.fetch" "$tmp/airlock-fetch.expected" "airlock fresh-cache dependency fetch"
assert_exact "$tmp/airlock-template-lock.actual" "$tmp/airlock-fetch.expected" "airlock generated dependency lock"
cat > "$tmp/airlock-run.expected" <<'EOF'
0 + 2: 2
2 + 1: rejected
EOF
assert_exact "$tmp/airlock.run" "$tmp/airlock-run.expected" "airlock blood run"
assert_contains "$tmp/work/airlock/package.lock" 'ref: "refs/tags/v0.0.30"' "airlock dependency tag lock"
assert_contains "$tmp/work/airlock/package.lock" 'commit: "c28f09053cb2fdabfd3bd6ee6aa8222ad3614309"' "airlock dependency commit lock"
assert_contains "$tmp/work/airlock/package.lock" 'hash: "blake3:1d51e4a7b07146efa5da59b147a654fb5365c3b8f05d533f193259522ed531b1"' "airlock dependency content lock"

assert_exact "$tmp/chapterdesk.check" "$tmp/check.expected" "chapterdesk blood check"
assert_exact "$tmp/chapterdesk.lint" "$tmp/lint.expected" "chapterdesk blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/chapterdesk-test.expected"
assert_exact "$tmp/chapterdesk.test" "$tmp/chapterdesk-test.expected" "chapterdesk headless UI tests"
assert_not_contains "$tmp/work/chapterdesk/main.blood" 'test "greets"' "generated chapterdesk greets test"
cat > "$tmp/chapterdesk-fetch.expected" <<'EOF'
pkg: 6 verified dependencies
  terminal: ffi (0 c_sources, 0 libs)
  tui: ffi (0 c_sources, 0 libs)
EOF
assert_exact "$tmp/chapterdesk.fetch" "$tmp/chapterdesk-fetch.expected" "chapterdesk fresh-cache dependency fetch"
assert_exact "$tmp/chapterdesk-template-lock.actual" "$tmp/chapterdesk-fetch.expected" "chapterdesk generated dependency lock"
assert_contains "$tmp/work/chapterdesk/package.lock" 'ref: "refs/tags/v0.0.30"' "chapterdesk dependency tag lock"
assert_contains "$tmp/work/chapterdesk/package.lock" 'commit: "c28f09053cb2fdabfd3bd6ee6aa8222ad3614309"' "chapterdesk dependency commit lock"
assert_contains "$tmp/work/chapterdesk/package.lock" 'hash: "blake3:91828283fe58f8bd39113e99139fde31fc95496202729cff73b7289c25ff2907"' "chapterdesk tui content lock"

assert_exact "$tmp/targetprobe.check" "$tmp/check.expected" "targetprobe blood check"
assert_exact "$tmp/targetprobe.lint" "$tmp/lint.expected" "targetprobe blood lint"
assert_exact "$tmp/targetprobe.test" "$tmp/test.expected" "targetprobe blood test"
printf 'task width: 2\n20 + 22 = 42\n' > "$tmp/targetprobe-run.expected"
assert_exact "$tmp/targetprobe.run" "$tmp/targetprobe-run.expected" "targetprobe native run"

(
    cd "$tmp/work/targetprobe"
    BLOOD_CPU=generic blood build targetprobe.main --target wasm32-wasip1 \
        -o "$tmp/targetprobe-wasi.wasm" > "$tmp/targetprobe-wasi.build"
    BLOOD_CPU=generic blood build targetprobe.add --target wasm32-unknown-unknown --emit cdylib \
        -o "$tmp/targetprobe-unknown.wasm" > "$tmp/targetprobe-unknown.build"
    blood show --docs std.tasks.PoolTasks > "$tmp/targetprobe-pool-tasks.show"
)
assert_contains "$tmp/targetprobe-wasi.build" 'ok: built targetprobe.main -> ' "targetprobe WASI build"
assert_contains "$tmp/targetprobe-unknown.build" 'ok: built targetprobe -> ' "targetprobe freestanding Wasm build"
file "$tmp/targetprobe-wasi.wasm" > "$tmp/targetprobe-wasi-file.actual"
file "$tmp/targetprobe-unknown.wasm" > "$tmp/targetprobe-unknown-file.actual"
assert_contains "$tmp/targetprobe-wasi-file.actual" 'targetprobe-wasi.wasm: WebAssembly (wasm) binary' "WASI artifact format"
assert_contains "$tmp/targetprobe-unknown-file.actual" 'targetprobe-unknown.wasm: WebAssembly (wasm) binary' "freestanding Wasm artifact format"
for artifact in "$tmp/targetprobe-wasi.wasm" "$tmp/targetprobe-unknown.wasm"; do
    [[ -s "$artifact" ]] || { printf 'empty Wasm artifact: %s\n' "$artifact" >&2; exit 1; }
    magic=$(od -An -tx1 -N8 "$artifact" | tr -d ' \n')
    [[ "$magic" == 0061736d01000000 ]] || { printf 'bad Wasm magic: %s\n' "$magic" >&2; exit 1; }
done
strings "$tmp/targetprobe-wasi.wasm" > "$tmp/targetprobe-wasi.strings"
strings "$tmp/targetprobe-unknown.wasm" > "$tmp/targetprobe-unknown.strings"
assert_contains "$tmp/targetprobe-wasi.strings" 'wasi_snapshot_preview1' "WASI import module"
assert_contains "$tmp/targetprobe-wasi.strings" 'fd_write' "WASI standard-output import"
assert_contains "$tmp/targetprobe-wasi.strings" 'proc_exit' "WASI process-exit import"
assert_contains "$tmp/targetprobe-unknown.strings" 'targetprobe_add' "freestanding exported function"
assert_contains "$tmp/targetprobe-unknown.strings" 'memory' "freestanding exported memory"
assert_not_contains "$tmp/targetprobe-unknown.strings" 'wasi_snapshot_preview1' "freestanding WASI import"
assert_contains "$tmp/targetprobe-pool-tasks.show" 'On single-threaded `wasm32`' "PoolTasks Wasm documentation"
assert_contains "$tmp/targetprobe-pool-tasks.show" 'it runs inline with `width() == 1`' "PoolTasks single-threaded Wasm behavior"

# Memory and Data Layout: check target-specific representations and the inline-text clone boundary.
assert_exact "$tmp/memory-and-layout.check" "$tmp/check.expected" "memory-and-layout blood check"
assert_exact "$tmp/memory-and-layout.lint" "$tmp/lint.expected" "memory-and-layout blood lint"
printf 'ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0\n' > "$tmp/memory-and-layout-test.expected"
assert_exact "$tmp/memory-and-layout.test" "$tmp/memory-and-layout-test.expected" "memory-and-layout blood test"
printf '' > "$tmp/memory-and-layout-run.expected"
assert_exact "$tmp/memory-and-layout.run" "$tmp/memory-and-layout-run.expected" "memory-and-layout empty blood run output"
status=0
(cd "$tmp/work/memory-and-layout" && blood run layoutlab.long_clone_main \
    > "$tmp/memory-and-layout-long-clone.log" 2>&1) || status=$?
assert_status "$status" 101 "memory-and-layout intentional heap-budget trap"
sed -n '/^blood trap:/p' "$tmp/memory-and-layout-long-clone.log" > "$tmp/memory-and-layout-trap.actual"
printf 'blood trap: heap_budget_exceeded in <std.rt> (expr 0)\n' > "$tmp/memory-and-layout-trap.expected"
assert_exact "$tmp/memory-and-layout-trap.actual" "$tmp/memory-and-layout-trap.expected" "memory-and-layout complete trap line"

# Linear Resources and Cleanup: observe release order, cleanup failures, and ownership refusals.
assert_exact "$tmp/linear-resources.check" "$tmp/check.expected" "linear-resources blood check"
assert_exact "$tmp/linear-resources.lint" "$tmp/lint.expected" "linear-resources blood lint"
printf 'ok listed=0 picked=9 executed=9 passed=9 failed=0 skipped=0 refused=0\n' > "$tmp/linear-resources-test.expected"
assert_exact "$tmp/linear-resources.test" "$tmp/linear-resources-test.expected" "linear-resources blood test"
printf 'acquire:1, work, release:1\n' > "$tmp/linear-resources-run.expected"
assert_exact "$tmp/linear-resources.run" "$tmp/linear-resources-run.expected" "linear-resources deterministic cleanup output"
(
    cd "$tmp/work/linear-resources"
    blood map --sig std.sync.Shared std.os.Fd std.os.close \
        std.sys.Fs.close_quiet > "$tmp/linear-handles.map"
    blood show --docs std.mem.take std.mem.replace std.Vec.take std.Vec.replace \
        std.Vec.drain_with std.sync.Shared.release_mutex_with > "$tmp/linear-apis.show"
)
assert_contains "$tmp/linear-handles.map" 'pub linear struct std.sync.Shared<T>' "Shared is linear"
assert_contains "$tmp/linear-handles.map" 'pub linear struct std.os.Fd' "Fd is linear"
assert_contains "$tmp/linear-handles.map" 'pub fn std.sync.Shared.release_mutex_with<T: ?Discard + std.Portable>(move s: Shared<Mutex<T>>, drop_value: |move T| -> () from { drop_value })' "Shared linear payload release signature"
assert_contains "$tmp/linear-handles.map" 'pub fn std.os.close(move fd: std.os.Fd) needs { std.os.Libc } fails { std.os.Errno }' "Fd consuming close signature"
assert_contains "$tmp/linear-handles.map" 'pub fn std.sys.Fs.close_quiet(move fd: std.os.Fd) needs { std.sys.Fs }' "Fd quiet cleanup signature"
assert_contains "$tmp/linear-apis.show" 'Move out an owned value and leave its default' "mem.take default replacement documentation"
assert_contains "$tmp/linear-apis.show" 'return its previous contents, even for a linear value' "mem.replace linear documentation"
assert_contains "$tmp/linear-apis.show" 'linear slots with a default (such as `Option<T>`) work too' "Vec.take linear option documentation"
assert_contains "$tmp/linear-apis.show" 'for `linear` elements (`?Discard`), call `std.mem.replace(mut v[i], move x)`' "direct linear Vec replacement documentation"
assert_contains "$tmp/linear-apis.show" 'passing each item by `move` to `f` in order so linear items are disposed' "Vec.drain_with order and disposal documentation"
assert_contains "$tmp/linear-apis.show" 'passes `move val` to `drop_value` so linear' "Shared release payload documentation"

linear="$tmp/linear-sequence"
mkdir "$linear"
cp "$tmp/work/linear-resources/package.blood" "$tmp/work/linear-resources/main.blood" "$linear/"
cat >> "$linear/main.blood" <<'EOF'

test "a forgotten ticket" {
    let events: Vec<str> = []
    let ticket = Ticket.acquire(mut events, 70)
    events.push("work")
}
EOF
status=0
(cd "$linear" && blood check > "$tmp/linear-unconsumed.log" 2>&1) || status=$?
assert_status "$status" 1 "linear-resources intentional unconsumed ticket"
assert_contains "$tmp/linear-unconsumed.log" '[access] rejected linear_not_consumed: linear value `ticket` must be consumed before scope exit' "linear-resources unconsumed diagnostic"
assert_contains "$tmp/linear-unconsumed.log" 'let ticket = Ticket.acquire(mut events, 70)' "linear-resources unconsumed source"
assert_contains "$tmp/linear-unconsumed.log" 'hint: consume `ticket` on every exit path' "linear-resources unconsumed hint"
cp "$tmp/work/linear-resources/main.blood" "$linear/main.blood"
(
    cd "$linear"
    blood check > "$tmp/linear-after-unconsumed.check"
)
assert_exact "$tmp/linear-after-unconsumed.check" "$tmp/check.expected" "linear-resources restored after unconsumed probe"
cat >> "$linear/main.blood" <<'EOF'

priv fn jump_out_of_cleanup() -> u64 {
    defer { return 1 }
    0
}
EOF
status=0
(cd "$linear" && blood check > "$tmp/linear-jump.log" 2>&1) || status=$?
assert_status "$status" 1 "linear-resources intentional deferred jump"
assert_contains "$tmp/linear-jump.log" '[check] rejected jump_out_of_defer: `return` cannot leave a `defer` action' "linear-resources deferred jump diagnostic"
assert_contains "$tmp/linear-jump.log" 'defer { return 1 }' "linear-resources deferred jump source"
cp "$tmp/work/linear-resources/main.blood" "$linear/main.blood"
(
    cd "$linear"
    blood check > "$tmp/linear-after-jump.check"
)
assert_exact "$tmp/linear-after-jump.check" "$tmp/check.expected" "linear-resources restored after deferred jump probe"
cat >> "$linear/main.blood" <<'EOF'

priv fn make_ticket_with_fallible_cleanup(mut events: Vec<str>) -> Ticket fails { ReleaseFailed } {
    let first = Ticket.acquire(mut events, 1)
    defer Ticket.release_checked(move first, mut events)?
    Ticket.acquire(mut events, 2)
}
EOF
status=0
(cd "$linear" && blood check > "$tmp/linear-return-cleanup.log" 2>&1) || status=$?
assert_status "$status" 1 "linear-resources fallible cleanup cancels linear return"
assert_contains "$tmp/linear-return-cleanup.log" '[access] rejected linear_not_consumed: linear value must be consumed before scope exit' "linear-resources cancelled return diagnostic"
assert_contains "$tmp/linear-return-cleanup.log" 'defer Ticket.release_checked(move first, mut events)?' "linear-resources fallible cleanup source"
assert_contains "$tmp/linear-return-cleanup.log" 'Ticket.acquire(mut events, 2)' "linear-resources cancelled return source"
cp "$tmp/work/linear-resources/main.blood" "$linear/main.blood"
cat >> "$linear/main.blood" <<'EOF'

priv fn pop_then_drain(mut events: Vec<str>) fails { std.NotFound } {
    let tickets = Vec.new_linear<Ticket>()
    tickets.push_linear(Ticket.acquire(mut events, 1))
    let last = tickets.pop_linear()?
    Ticket.release(move last, mut events)
    Vec.drain_with(move tickets, { move ticket => Ticket.release(move ticket, mut events) })
}
EOF
status=0
(cd "$linear" && blood check > "$tmp/linear-pop-early-exit.log" 2>&1) || status=$?
assert_status "$status" 1 "linear-resources pop early exit abandons vector"
assert_contains "$tmp/linear-pop-early-exit.log" '[access] rejected linear_not_consumed: linear value `tickets` must be consumed before scope exit' "linear-resources pop early-exit diagnostic"
assert_contains "$tmp/linear-pop-early-exit.log" 'let last = tickets.pop_linear()?' "linear-resources pop early-exit source"
cp "$tmp/work/linear-resources/main.blood" "$linear/main.blood"
(
    cd "$linear"
    blood check > "$tmp/linear-restored.check"
    BLOOD_NO_VERDICT_CACHE=1 blood test > "$tmp/linear-restored.test"
)
assert_exact "$tmp/linear-restored.check" "$tmp/check.expected" "linear-resources final restored blood check"
assert_exact "$tmp/linear-restored.test" "$tmp/linear-resources-test.expected" "linear-resources final restored tests"

# Contracts and Totality: observe contract traps, a static precondition refusal, and a non-total specialization.
assert_exact "$tmp/contracts-and-totality.check" "$tmp/check.expected" "contracts-and-totality blood check"
assert_exact "$tmp/contracts-and-totality.lint" "$tmp/lint.expected" "contracts-and-totality blood lint"
printf 'ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0\n' > "$tmp/contracts-and-totality-test.expected"
assert_exact "$tmp/contracts-and-totality.test" "$tmp/contracts-and-totality-test.expected" "contracts-and-totality blood test"
cat > "$tmp/contracts-and-totality-run.expected" <<'EOF'
next slot: 2
matching keys: 1
slot 3: rejected
EOF
assert_exact "$tmp/contracts-and-totality.run" "$tmp/contracts-and-totality-run.expected" "contracts-and-totality program output"

contracts="$tmp/contracts-sequence"
mkdir "$contracts"
cp "$tmp/work/contracts-and-totality/package.blood" \
    "$tmp/work/contracts-and-totality/main.blood" "$contracts/"
status=0
(cd "$contracts" && blood run contractlab.requires_main > "$tmp/contracts-requires.log" 2>&1) || status=$?
assert_status "$status" 101 "contracts requires violation"
assert_contains "$tmp/contracts-requires.log" 'blood blame: caller contractlab:contractlab.requires_main (expr 6)' "contracts requires blame"
assert_contains "$tmp/contracts-requires.log" 'blood trap: requires_violation in contractlab:contractlab.next_slot at main.blood:5' "contracts requires diagnostic"

status=0
(cd "$contracts" && blood run contractlab.ensures_main > "$tmp/contracts-ensures.log" 2>&1) || status=$?
assert_status "$status" 101 "contracts ensures violation"
assert_contains "$tmp/contracts-ensures.log" 'blood blame: callee contractlab:contractlab.skipped_slot (expr 0)' "contracts ensures blame"
assert_contains "$tmp/contracts-ensures.log" 'blood trap: ensures_violation in contractlab:contractlab.skipped_slot at main.blood:10' "contracts ensures diagnostic"

status=0
(cd "$contracts" && blood run contractlab.totality_main > "$tmp/contracts-totality.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts non-total specialization refusal"
assert_contains "$tmp/contracts-totality.log" '[access] rejected totality_violation: a `requires`, `ensures` or `where` rule may only call functions the compiler can show always return' "contracts totality diagnostic"
assert_contains "$tmp/contracts-totality.log" '(contractlab:contractlab.matching_key)' "contracts totality contract location"
assert_contains "$tmp/contracts-totality.log" '14 | pub fn matching_key<K: Eq>(a: K, b: K) -> u64 requires a == b ensures { r => r == 1 } {' "contracts totality source line"

status=0
(cd "$contracts" && blood build contractlab.totality_main -o "$contracts/totality" > "$tmp/contracts-totality-build.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts non-total specialized build refusal"
assert_contains "$tmp/contracts-totality-build.log" '[access] rejected totality_violation' "contracts specialized build diagnostic"

cat >> "$contracts/main.blood" <<'EOF'

test "literal precondition" {
    let _ = next_slot(3)
}
EOF
status=0
(cd "$contracts" && blood check > "$tmp/contracts-literal.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts literal precondition refusal"
assert_contains "$tmp/contracts-literal.log" '[check] rejected contract_violation_static: the arguments here always break a `requires` of the function called' "contracts static precondition diagnostic"
assert_contains "$tmp/contracts-literal.log" 'let _ = next_slot(3)' "contracts static precondition source"

contracts_helpers="$tmp/contracts-helpers"
mkdir "$contracts_helpers"
cp "$tmp/work/contracts-and-totality/package.blood" \
    "$tmp/work/contracts-and-totality/main.blood" "$contracts_helpers/"
cat >> "$contracts_helpers/main.blood" <<'EOF'

priv fn allowed_slots() -> bool {
    let allowed: Vec<u64> = [0, 1]
    allowed.contains(1)
}

pub fn guarded_slot(slot: u64) -> u64 requires allowed_slots() {
    slot
}
EOF
status=0
(cd "$contracts_helpers" && blood check > "$tmp/contracts-helper.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts helper totality refusal"
assert_contains "$tmp/contracts-helper.log" '[check] rejected totality_violation: a `requires`, `ensures` or `where` rule may only call functions the compiler can show always return' "contracts helper totality diagnostic"
assert_contains "$tmp/contracts-helper.log" 'pub fn guarded_slot(slot: u64) -> u64 requires allowed_slots()' "contracts helper totality source"

contracts_pure="$tmp/contracts-pure"
mkdir "$contracts_pure"
cp "$tmp/work/contracts-and-totality/package.blood" \
    "$tmp/work/contracts-and-totality/main.blood" "$contracts_pure/"
cat >> "$contracts_pure/main.blood" <<'EOF'

pub fn mutated_rule(x: u64) -> u64 requires ({ let y = x; y = y + 1; y > 0 }) {
    x
}
EOF
status=0
(cd "$contracts_pure" && blood check > "$tmp/contracts-pure.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts read-only clause refusal"
assert_contains "$tmp/contracts-pure.log" '[check] unsupported construct: requires: a `requires` or `ensures` rule only reads' "contracts read-only clause diagnostic"
assert_contains "$tmp/contracts-pure.log" 'requires ({ let y = x; y = y + 1; y > 0 })' "contracts read-only clause source"

contracts_ord="$tmp/contracts-ordering"
mkdir "$contracts_ord"
cp "$tmp/work/contracts-and-totality/package.blood" \
    "$tmp/work/contracts-and-totality/main.blood" "$contracts_ord/"
cat >> "$contracts_ord/main.blood" <<'EOF'

@derive(Copy)
priv struct BadOrder {
    id: u64,
}

impl Ord for BadOrder {
    fn cmp(a: BadOrder, b: BadOrder) -> Ordering {
        Ordering.Equal
    }

    fn unordered(v: BadOrder) -> bool {
        BadOrder.unordered(v)
    }
}

priv fn ordered_rule<T: Ord>(a: T, b: T) -> bool requires a < b {
    true
}

pub fn ord_main() {
    let _ = ordered_rule(BadOrder { id: 1 }, BadOrder { id: 2 })
}
EOF
(
    cd "$contracts_ord"
    blood check > "$tmp/contracts-ord-check.log"
)
assert_exact "$tmp/contracts-ord-check.log" "$tmp/check.expected" "contracts ordering generic check"
status=0
(cd "$contracts_ord" && blood run contractlab.ord_main > "$tmp/contracts-ord.log" 2>&1) || status=$?
assert_status "$status" 1 "contracts ordering specialization refusal"
assert_contains "$tmp/contracts-ord.log" '[access] rejected totality_violation: a `requires`, `ensures` or `where` rule may only call functions the compiler can show always return' "contracts ordering totality diagnostic"
assert_contains "$tmp/contracts-ord.log" '(contractlab:contractlab.ordered_rule)' "contracts ordering contract location"

# Foreign Function Interface: call C, export to a generated header, and refuse undeclared native access.
assert_exact "$tmp/ffi-lab.check" "$tmp/check.expected" "ffi-lab blood check"
assert_exact "$tmp/ffi-lab.lint" "$tmp/lint.expected" "ffi-lab blood lint"
printf 'ok listed=0 picked=5 executed=5 passed=5 failed=0 skipped=0 refused=0\n' > "$tmp/ffi-lab-test.expected"
assert_exact "$tmp/ffi-lab.test" "$tmp/ffi-lab-test.expected" "ffi-lab blood test"
cat > "$tmp/ffi-lab-run.expected" <<'EOF'
sum 198 across 3 bytes
label length 5
folded 594
EOF
assert_exact "$tmp/ffi-lab.run" "$tmp/ffi-lab-run.expected" "ffi-lab program output"

ffi_build="$tmp/ffi-lab-build"
mkdir "$ffi_build"
status=0
(cd "$tmp/work/ffi-lab" && blood build ffilab --emit staticlib \
    --emit-header "$ffi_build/ffilab.h" -o "$ffi_build/libffilab.a" \
    > "$tmp/ffi-static.log" 2>&1) || status=$?
assert_status "$status" 0 "ffi-lab static library build"
assert_contains "$tmp/ffi-static.log" 'ok: built ffilab -> ' "ffi-lab static library output"
assert_contains "$ffi_build/ffilab.h" 'extern uint64_t ffilab_fold(const uint8_t *bytes_ptr, size_t bytes_len, uint32_t factor);' "ffi-lab generated C prototype"
assert_contains "$ffi_build/ffilab.h" 'extern uint8_t ffilab_checked_u8(uint8_t value);' "ffi-lab generated narrow C prototype"
assert_contains "$ffi_build/ffilab.h" 'extern int32_t blood_last_trap_code(void);' "ffi-lab generated trap helper"
assert_contains "$ffi_build/ffilab.h" 'extern const char *blood_last_trap_msg(void);' "ffi-lab generated trap message helper"
status=0
(cd "$tmp/work/ffi-lab" && cc -I"$ffi_build" host.c "$ffi_build/libffilab.a" \
    -pthread -ldl -o "$ffi_build/ffilab-host" > "$tmp/ffi-cc.log" 2>&1) || status=$?
assert_status "$status" 0 "ffi-lab C host compile"
status=0
("$ffi_build/ffilab-host" > "$tmp/ffi-host.out" 2>&1) || status=$?
assert_status "$status" 0 "ffi-lab C host execution"
printf '594\n5\n0 1 1\n' > "$tmp/ffi-host.expected"
assert_exact "$tmp/ffi-host.out" "$tmp/ffi-host.expected" "ffi-lab exported function results and trap report"

ffi_missing="$tmp/ffi-missing"
mkdir "$ffi_missing"
cp "$tmp/work/ffi-lab/package.blood" "$tmp/work/ffi-lab/main.blood" \
    "$tmp/work/ffi-lab/native.c" "$ffi_missing/"
sed -i.bak '/^    ffi: Ffi {$/,/^    }$/d' "$ffi_missing/package.blood"
rm "$ffi_missing/package.blood.bak"
status=0
(cd "$ffi_missing" && blood check > "$tmp/ffi-missing.log" 2>&1) || status=$?
assert_status "$status" 1 "ffi-lab missing ffi declaration refusal"
assert_contains "$tmp/ffi-missing.log" '[check] rejected service_wiring: cannot provide `ffilab.Native`: package does not declare capability `.Ffi`' "ffi-lab missing ffi declaration diagnostic"
assert_contains "$tmp/ffi-missing.log" 'hint: declare `ffi: .Some { value: Ffi { symbols: ["..."] } }` in `package.blood`' "ffi-lab missing ffi declaration hint"

# WebAssembly: build a freestanding module and run the Node.js host against its imports and exports.
assert_exact "$tmp/wasm-lab.check" "$tmp/check.expected" "wasm-lab blood check"
assert_exact "$tmp/wasm-lab.lint" "$tmp/lint.expected" "wasm-lab blood lint"
status=0
(cd "$tmp/work/wasm-lab" && BLOOD_CPU=generic blood build wasmlab.sum \
    --target wasm32-unknown-unknown --emit cdylib -o "$tmp/wasm-lab.wasm" \
    > "$tmp/wasm-lab-build.log" 2>&1) || status=$?
assert_status "$status" 0 "wasm-lab freestanding build"
assert_contains "$tmp/wasm-lab-build.log" 'ok: built wasmlab -> ' "wasm-lab freestanding build output"
status=0
node "$tmp/work/wasm-lab/host.mjs" "$tmp/wasm-lab.wasm" \
    > "$tmp/wasm-lab-host.log" 2>&1 || status=$?
assert_status "$status" 0 "wasm-lab JavaScript host"
cat > "$tmp/wasm-lab-host.expected" <<'EOF'
sum 198
fill 4 [10, 11, 12, 13]
logs [42]
grow 1 1
divide 3 1
EOF
assert_exact "$tmp/wasm-lab-host.log" "$tmp/wasm-lab-host.expected" "wasm-lab JavaScript host output"

# Safe SIMD: compare scalar/vector tails, observe bounds and checked-lane traps, and inspect proofs.
assert_exact "$tmp/simd-lab.check" "$tmp/check.expected" "simd-lab blood check"
assert_exact "$tmp/simd-lab.lint" "$tmp/lint.expected" "simd-lab blood lint"
printf 'ok listed=0 picked=4 executed=4 passed=4 failed=0 skipped=0 refused=0\n' > "$tmp/simd-lab-test.expected"
assert_exact "$tmp/simd-lab.test" "$tmp/simd-lab-test.expected" "simd-lab blood test"
printf 'simd 13, scalar 13\n' > "$tmp/simd-lab-run.expected"
assert_exact "$tmp/simd-lab.run" "$tmp/simd-lab-run.expected" "simd-lab program output"
status=0
(cd "$tmp/work/simd-lab" && blood run simdlab.oob_main > "$tmp/simd-oob.log" 2>&1) || status=$?
assert_status "$status" 101 "simd-lab out-of-bounds load trap"
assert_contains "$tmp/simd-oob.log" 'blood trap: bounds_check in simdlab:simdlab.oob_main at main.blood:28' "simd-lab out-of-bounds trap line"
status=0
(cd "$tmp/work/simd-lab" && blood run simdlab.overflow_main > "$tmp/simd-overflow.log" 2>&1) || status=$?
assert_status "$status" 101 "simd-lab checked lane overflow trap"
assert_contains "$tmp/simd-overflow.log" 'blood trap: integer_overflow in simdlab:simdlab.overflow_main at main.blood:64' "simd-lab overflow trap line"
status=0
(cd "$tmp/work/simd-lab" && blood run simdlab.lane_oob_main > "$tmp/simd-lane-oob.log" 2>&1) || status=$?
assert_status "$status" 101 "simd-lab out-of-bounds lane trap"
assert_contains "$tmp/simd-lane-oob.log" 'blood trap: bounds_check in simdlab:simdlab.lane_oob_main at main.blood:93: index 16 out of bounds for len 16' "simd-lab lane trap line"
status=0
(cd "$tmp/work/simd-lab" && blood profile simdlab.count_lower --prove > "$tmp/simd-prove.log" 2>&1) || status=$?
assert_status "$status" 0 "simd-lab prove inspection"
assert_contains "$tmp/simd-prove.log" 'prove simdlab.count_lower' "simd-lab prove entry"
assert_contains "$tmp/simd-prove.log" '[LOOP] PROVED  int_add  main.blood:19:9' "simd-lab prove count line"
assert_contains "$tmp/simd-prove.log" '[LOOP] PROVED  int_add  main.blood:20:9' "simd-lab prove increment line"
assert_contains "$tmp/simd-prove.log" '2 proved, 0 checked (100.0% loop-proved)' "simd-lab prove summary"
(cd "$tmp/work/simd-lab" && blood map --sig std/simd.blood > "$tmp/simd-api.map")
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.load(bytes: [u8], at: u64) -> simd<u8, 16>' "simd u8x16 load signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x32.load(bytes: [u8], at: u64) -> simd<u8, 32>' "simd u8x32 load signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x64.load(bytes: [u8], at: u64) -> simd<u8, 64>' "simd u8x64 load signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.i8x16.splat(x: i8) -> simd<i8, 16>' "simd i8 shape signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.f32x4.splat(x: f32) -> simd<f32, 4>' "simd float shape signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.load_slice(bytes: [u8], at: u64) -> simd<u8, 16>' "simd u8x16 load_slice signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.store(v: simd<u8, 16>, mut dst: [u8], at: u64)' "simd u8x16 store signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.store_slice(v: simd<u8, 16>, mut dst: [u8], at: u64)' "simd u8x16 store_slice signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.lane(v: simd<u8, 16>, i: u64) -> u8' "simd u8x16 lane signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.load_tail(bytes: [u8], at: u64, pad: u8) -> simd<u8, 16> requires at <= bytes.len' "simd u8x16 load_tail signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.sat_add(a: simd<u8, 16>, b: simd<u8, 16>) -> simd<u8, 16>' "simd u8x16 sat_add signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.sat_sub(a: simd<u8, 16>, b: simd<u8, 16>) -> simd<u8, 16>' "simd u8x16 sat_sub signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.select(m: simd<bool, 16>, t: simd<u8, 16>, f: simd<u8, 16>) -> simd<u8, 16>' "simd u8x16 select signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.u8x16.in_range(v: simd<u8, 16>, lo: u8, hi: u8) -> simd<bool, 16> requires lo <= hi' "simd u8x16 in_range signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.boolx16.bitmask(m: simd<bool, 16>) -> u32' "simd boolx16 bitmask signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.boolx32.bitmask(m: simd<bool, 32>) -> u32' "simd boolx32 bitmask signature"
assert_contains "$tmp/simd-api.map" 'pub fn std.simd.boolx64.bitmask(m: simd<bool, 64>) -> u64' "simd boolx64 bitmask signature"

# Performance workbench: deterministic counters, allocation profiles, and benchmarks.
assert_exact "$tmp/perf-lab.check" "$tmp/check.expected" "perf-lab blood check"
assert_exact "$tmp/perf-lab.lint" "$tmp/lint.expected" "perf-lab blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/perf-lab-test.expected"
assert_exact "$tmp/perf-lab.test" "$tmp/perf-lab-test.expected" "perf-lab blood test"
printf 'split 1360 allocs 2; stream 1360 allocs 0\n' > "$tmp/perf-lab-run.expected"
assert_exact "$tmp/perf-lab.run" "$tmp/perf-lab-run.expected" "perf-lab program output"
status=0
(cd "$tmp/work/perf-lab" && blood profile perflab.baseline_main --alloc \
    > "$tmp/perf-baseline.prof" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab baseline allocation profile"
assert_contains "$tmp/perf-baseline.prof" 'ALLOC: allocs 2  bytes 592B (296.0 B/alloc)  buf-copies 0  runtime-sites=2  static-relocs=15' "perf-lab baseline allocation counts"
assert_contains "$tmp/perf-baseline.prof" '392B  1x  elem=24B  std.split_single_byte' "perf-lab baseline first allocation site"
assert_contains "$tmp/perf-baseline.prof" '200B  1x  elem=24B  std.split_single_byte' "perf-lab baseline second allocation site"
assert_contains "$tmp/perf-baseline.prof" '[via perflab.sum_split]' "perf-lab baseline allocation site"
status=0
(cd "$tmp/work/perf-lab" && blood profile perflab.streaming_main --alloc \
    > "$tmp/perf-streaming.prof" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab streaming allocation profile"
assert_contains "$tmp/perf-streaming.prof" 'ALLOC: allocs 0  bytes 0B  buf-copies 0  runtime-sites=0  static-relocs=15' "perf-lab streaming allocation counts"
status=0
(cd "$tmp/work/perf-lab" && blood bench --samples 3 > "$tmp/perf-bench.log" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab benchmark run"
assert_contains "$tmp/perf-bench.log" 'perflab.bench_sum_split' "perf-lab split benchmark listed"
assert_contains "$tmp/perf-bench.log" 'perflab.bench_sum_streaming' "perf-lab streaming benchmark listed"
assert_contains "$tmp/perf-bench.log" 'bench: 2 benchmarks (-O3)' "perf-lab benchmark summary"
status=0
(cd "$tmp/work/perf-lab" && blood bench --samples 3 --save perf-base \
    > "$tmp/perf-bench-save.log" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab benchmark save"
assert_contains "$tmp/perf-bench-save.log" '.blood/bench/perf-base.jsonl' "perf-lab benchmark save path"
status=0
(cd "$tmp/work/perf-lab" && blood bench --samples 3 --compare perf-base \
    > "$tmp/perf-bench-compare.log" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab benchmark compare"
assert_contains "$tmp/perf-bench-compare.log" 'bench: 2 benchmarks (-O3)' "perf-lab benchmark compare output"
status=0
(cd "$tmp/work/perf-lab" && blood profile perflab.streaming_main --alloc --save perf-prof \
    > "$tmp/perf-prof-save.log" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab profile save"
assert_contains "$tmp/perf-prof-save.log" 'SAVED: ' "perf-lab profile save status"
assert_contains "$tmp/perf-prof-save.log" '.blood/profile/perf-prof.jsonl' "perf-lab profile save path"
status=0
(cd "$tmp/work/perf-lab" && blood profile perflab.streaming_main --alloc --compare perf-prof \
    > "$tmp/perf-prof-compare.log" 2>&1) || status=$?
assert_status "$status" 0 "perf-lab profile compare"
assert_contains "$tmp/perf-prof-compare.log" 'COMPARE (perf-prof)' "perf-lab profile compare output"
blood bench -h > "$tmp/perf-bench-help.actual"
assert_contains "$tmp/perf-bench-help.actual" '--samples=VAL' "perf bench help samples"
assert_contains "$tmp/perf-bench-help.actual" '--save=VAL' "perf bench help save"
assert_contains "$tmp/perf-bench-help.actual" '--compare=VAL' "perf bench help compare"
blood profile -h > "$tmp/perf-profile-help.actual"
assert_contains "$tmp/perf-profile-help.actual" '--lines' "perf profile help lines"
assert_contains "$tmp/perf-profile-help.actual" '--callers=VAL' "perf profile help callers"
assert_contains "$tmp/perf-profile-help.actual" '--heap-live' "perf profile help heap-live"
assert_contains "$tmp/perf-profile-help.actual" '--against=VAL' "perf profile help against"
assert_contains "$tmp/perf-profile-help.actual" '--static' "perf profile help static"
assert_contains "$tmp/perf-profile-help.actual" '--no-checksum' "perf profile help checksum"
assert_contains "$tmp/perf-profile-help.actual" '--sampler=VAL' "perf profile help sampler"
assert_contains "$tmp/perf-profile-help.actual" '--fn=VAL' "perf profile help fn"
assert_contains "$tmp/perf-profile-help.actual" '--asm' "perf profile help asm"
assert_contains "$tmp/perf-profile-help.actual" '--save=VAL' "perf profile help save"
assert_contains "$tmp/perf-profile-help.actual" '--compare=VAL' "perf profile help compare"

chapterdesk="$tmp/chapterdesk-sequence"
mkdir "$chapterdesk"
cp "$tmp/work/chapterdesk/package.blood" "$tmp/work/chapterdesk/package.lock" "$chapterdesk/"
cp "$tmp/work/chapterdesk/app.blood" "$tmp/work/chapterdesk/main.blood" "$tmp/work/chapterdesk/app_tests.blood" "$chapterdesk/"
sed 's/state.read = 0/state.read = 1/' "$tmp/work/chapterdesk/app.blood" > "$chapterdesk/app.blood"
status=0
(cd "$chapterdesk" && BLOOD_NO_VERDICT_CACHE=1 BLOOD_PKG_CACHE="$tmp/chapterdesk-pkg-cache" \
    blood test 'chapterdesk.reset clears progress and redraws' \
    > "$tmp/chapterdesk-reset-bug.log" 2>&1) || status=$?
assert_status "$status" 1 "chapterdesk intentional UI-state failure"
assert_contains "$tmp/chapterdesk-reset-bug.log" '1 != 0' "chapterdesk reset state comparison"
assert_contains "$tmp/chapterdesk-reset-bug.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "chapterdesk reset failure summary"
cp "$tmp/work/chapterdesk/app.blood" "$chapterdesk/app.blood"
(
    cd "$chapterdesk"
    BLOOD_NO_VERDICT_CACHE=1 BLOOD_PKG_CACHE="$tmp/chapterdesk-pkg-cache" blood test > "$tmp/chapterdesk-restored.test"
    BLOOD_PKG_CACHE="$tmp/chapterdesk-pkg-cache" blood check > "$tmp/chapterdesk-restored.check"
)
assert_exact "$tmp/chapterdesk-restored.test" "$tmp/chapterdesk-test.expected" "chapterdesk restored headless UI tests"
assert_exact "$tmp/chapterdesk-restored.check" "$tmp/check.expected" "chapterdesk restored blood check"

(
    cd "$tmp/work/wordworks"
    BLOOD_NO_VERDICT_CACHE=1 blood test --engine native --timeout 10 'wordworks.par_map counts every line in input order' > "$tmp/wordworks-par-map.test"
    BLOOD_NO_VERDICT_CACHE=1 blood test --engine native native_tests.blood --timeout 10 > "$tmp/wordworks-native.test"
    BLOOD_NO_VERDICT_CACHE=1 blood test --engine vm main_tests.blood --timeout 10 > "$tmp/wordworks-vm.test"
    blood test --list > "$tmp/wordworks-test-list.actual"
    blood map --sig std.tasks.par_map > "$tmp/tasks-par-map.actual"
    blood show --docs std.tasks.par_map > "$tmp/tasks-par-map-docs.actual"
    blood show --docs std.tasks.Tasks.Deterministic > "$tmp/tasks-deterministic.actual"
    blood show --docs std.tasks.Timeout > "$tmp/tasks-timeout.actual"
    blood map --sig std.sync.Channel > "$tmp/sync-channel.actual"
)
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/wordworks-par-map-test.expected"
assert_exact "$tmp/wordworks-par-map.test" "$tmp/wordworks-par-map-test.expected" "wordworks focused par_map test"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/wordworks-native-test.expected"
assert_exact "$tmp/wordworks-native.test" "$tmp/wordworks-native-test.expected" "wordworks explicit native tests"
printf 'ok listed=0 picked=8 executed=8 passed=8 failed=0 skipped=0 refused=0\n' > "$tmp/wordworks-vm-test.expected"
assert_exact "$tmp/wordworks-vm.test" "$tmp/wordworks-vm-test.expected" "wordworks explicit VM tests"
assert_contains "$tmp/wordworks-test-list.actual" 'wordworks.par_map counts every line in input order (depth 0, Direct)' "wordworks native test listing"
assert_contains "$tmp/wordworks-test-list.actual" 'wordworks.virtual time lets a later arm win (depth 0, Direct)' "wordworks VM test listing"
assert_contains "$tmp/tasks-par-map.actual" 'pub fn std.tasks.par_map<T: ?Discard, U>(items: [T], f: |T| -> U from {}) -> Vec<U> needs { Tasks }' "par_map signature"
assert_not_contains "$tmp/tasks-par-map.actual" 'Portable' "par_map signature has no Portable bound"
assert_not_contains "$tmp/tasks-par-map.actual" 'Shareable' "par_map signature has no Shareable bound"
assert_contains "$tmp/tasks-par-map-docs.actual" '`f` runs on any thread at once, so it captures only what every thread may read' "par_map documented capture rule"
assert_contains "$tmp/tasks-par-map-docs.actual" 'only a `shareable` service' "par_map documented service rule"
assert_contains "$tmp/tasks-deterministic.actual" 'Pure deterministic seeded scheduler layer' "deterministic Tasks layer"
assert_contains "$tmp/tasks-deterministic.actual" 'Natively, forks run inline on the calling thread' "native deterministic Tasks behavior"
assert_contains "$tmp/tasks-timeout.actual" 'when `d <= 0` (immediately, without running the body)' "immediate timeout behavior"
assert_contains "$tmp/tasks-timeout.actual" 'deadline cancellation requires a concurrent `Tasks` layer' "timeout scheduler requirement"
assert_contains "$tmp/sync-channel.actual" 'pub fn std.sync.Channel.close<T: ?Discard + std.Portable>(ch: Channel<T>)' "channel close signature"
assert_contains "$tmp/sync-channel.actual" 'pub fn std.sync.Channel.recv<T: ?Discard + std.Portable>(ch: Channel<T>) -> T fails { ChannelClosed }' "channel receive signature"

shelfspace="$tmp/work/shelfspace"
mkdir -p "$shelfspace"
cp -R examples/shelfspace/. "$shelfspace/"
chmod -R u+w "$shelfspace"
rm -rf "$shelfspace/.blood" "$shelfspace"/*/.blood
(
    cd "$shelfspace"
    blood check > "$tmp/shelfspace.check"
    blood lint > "$tmp/shelfspace.lint"
    blood test > "$tmp/shelfspace.test"
    blood test shelfmath > "$tmp/shelfspace-shelfmath.test"
    blood check shelfmath > "$tmp/shelfspace-shelfmath.check"
    blood build shelfdesk.main -o "$tmp/shelfdesk-workspace" > "$tmp/shelfspace.build"
    blood run shelfdesk.main > "$tmp/shelfspace.run"
    (
        cd shelfdesk
        blood run > "$tmp/shelfspace-default.run"
        blood pkg remove shelfmath --dry-run > "$tmp/shelfspace-remove.actual"
        status=0
        blood pkg update shelfmath --dry-run --offline > "$tmp/shelfspace-update-member.actual" 2>&1 || status=$?
        assert_status "$status" 1 "shelfmath local dependency update refusal"
    )
    blood map --sig > "$tmp/shelfspace-map.actual"
    blood show --sig shelfmath.describe > "$tmp/shelfspace-show.actual"
    blood pkg why shelfmath > "$tmp/shelfspace-why.actual"
    blood pkg info shelfmath > "$tmp/shelfspace-info.actual"
    blood pkg update --dry-run --offline > "$tmp/shelfspace-update.actual"
    blood pkg lock --offline > "$tmp/shelfspace-lock.actual"
    blood pkg fetch --offline > "$tmp/shelfspace-fetch.actual"
)
assert_exact "$tmp/shelfspace.check" "$tmp/check.expected" "shelfspace blood check"
assert_exact "$tmp/shelfspace.lint" "$tmp/lint.expected" "shelfspace blood lint"
printf 'ok listed=0 picked=3 executed=3 passed=3 failed=0 skipped=0 refused=0\n' > "$tmp/shelfspace-test.expected"
assert_exact "$tmp/shelfspace.test" "$tmp/shelfspace-test.expected" "shelfspace blood test"
cat > "$tmp/shelfspace-shelfmath-test.expected" <<'EOF'
query-v2 test scope=local omitted=1 (use --all-reaching)
ok listed=0 picked=2 executed=0 passed=2 failed=0 skipped=0 refused=0 cached=2
EOF
assert_exact "$tmp/shelfspace-shelfmath.test" "$tmp/shelfspace-shelfmath-test.expected" "shelfmath member tests"
assert_exact "$tmp/shelfspace-shelfmath.check" "$tmp/check.expected" "shelfmath member check"
assert_contains "$tmp/shelfspace.build" 'ok: built shelfdesk.main -> ' "shelfspace named build"
printf 'inventory: 3 shelves\n' > "$tmp/shelfspace-run.expected"
assert_exact "$tmp/shelfspace.run" "$tmp/shelfspace-run.expected" "shelfspace named blood run"
assert_exact "$tmp/shelfspace-default.run" "$tmp/shelfspace-run.expected" "shelfdesk default blood run"
status=0
(cd "$shelfspace" && blood run > "$tmp/shelfspace-root-run.log" 2>&1) || status=$?
assert_status "$status" 2 "bare workspace-root blood run"
printf 'error: workspace.blood is a workspace root without a package.blood; run `blood run` inside a member package or pass an entry (`blood run <entry>`)\n' > "$tmp/shelfspace-root-run.expected"
assert_exact "$tmp/shelfspace-root-run.log" "$tmp/shelfspace-root-run.expected" "bare workspace-root run diagnostic"
cat > "$tmp/shelfspace-map.expected" <<'EOF'
shelfdesk/main.blood:
  pub fn shelfdesk.main() needs { std.sys.Stdio } fails { std.sys.IoError }
shelfdesk/report.blood:
  pub fn shelfdesk.report(book_count: u64, books_per_shelf: u64) -> str
shelfmath/lib.blood:
  pub fn shelfmath.describe(book_count: u64, books_per_shelf: u64) -> str
  pub fn shelfmath.shelves_needed(book_count: u64, books_per_shelf: u64) -> Option<u64>
EOF
assert_exact "$tmp/shelfspace-map.actual" "$tmp/shelfspace-map.expected" "shelfspace public map"
printf 'pub fn shelfmath.describe(book_count: u64, books_per_shelf: u64) -> str\n' > "$tmp/shelfspace-show.expected"
assert_exact "$tmp/shelfspace-show.actual" "$tmp/shelfspace-show.expected" "shelfmath describe signature"
cat > "$tmp/shelfspace-why.expected" <<'EOF'
shelfmath 0.1.0
  source: workspace (shelfmath)
  caps: []
  allow_ffi: false
  chains:
    shelfdesk -> shelfmath
    shelfmath
EOF
assert_exact "$tmp/shelfspace-why.actual" "$tmp/shelfspace-why.expected" "shelfmath dependency chains"
cat > "$tmp/shelfspace-info.expected" <<'EOF'
shelfmath 0.1.0
  source: workspace (shelfmath)
  deps: []
  caps: []
  allow_ffi: false
EOF
assert_exact "$tmp/shelfspace-info.actual" "$tmp/shelfspace-info.expected" "shelfmath package information"
printf 'pkg (dry-run): would remove shelfmath\n' > "$tmp/shelfspace-remove.expected"
assert_exact "$tmp/shelfspace-remove.actual" "$tmp/shelfspace-remove.expected" "shelfmath dry-run removal"
printf "pkg: cannot update local dependency 'shelfmath' (not tracked in package.lock)\n" > "$tmp/shelfspace-update-member.expected"
assert_exact "$tmp/shelfspace-update-member.actual" "$tmp/shelfspace-update-member.expected" "shelfmath dry-run member update refusal"
assert_exact "$shelfspace/shelfdesk/package.blood" examples/shelfspace/shelfdesk/package.blood "dry-run package commands preserve the manifest"
printf 'pkg (dry-run): update: unchanged\n' > "$tmp/shelfspace-update.expected"
assert_exact "$tmp/shelfspace-update.actual" "$tmp/shelfspace-update.expected" "shelfspace dry-run update"
printf 'pkg: 0 verified dependencies\n' > "$tmp/shelfspace-lock.expected"
assert_exact "$tmp/shelfspace-lock.actual" "$tmp/shelfspace-lock.expected" "shelfspace local lock"
assert_exact "$tmp/shelfspace-fetch.actual" "$tmp/shelfspace-lock.expected" "shelfspace offline fetch"
printf 'Lock {\n  deps: []\n}\n' > "$tmp/shelfspace-lockfile.expected"
assert_exact "$shelfspace/package.lock" "$tmp/shelfspace-lockfile.expected" "workspace-only lockfile"

cat >> "$shelfspace/shelfmath/lib.blood" <<'EOF'

test "live output exceeds the library ceiling" {
    provide { std.sys.SystemStdio } {
        std.sys.Stdio.write_out("not pure")?
    }
}
EOF
status=0
(cd "$shelfspace" && blood check > "$tmp/shelfspace-capability.log" 2>&1) || status=$?
assert_status "$status" 1 "shelfmath live provider capability"
cat > "$tmp/shelfspace-capability.expected" <<'EOF'
[access] rejected service_wiring: cannot provide `std.sys.SystemStdio`: package does not declare capability `.Stdio` (shelfmath:shelfmath.live output exceeds the library ceiling) at shelfmath/lib.blood:36:5 (expr 0)
  --> shelfmath/lib.blood:36:5
   |
36 |     provide { std.sys.SystemStdio } {
37 |         std.sys.Stdio.write_out("not pure")?
38 |     }
  hint: add the missing capability to `caps` or `test_caps` in `package.blood`, or provide only the needed layers
error: 1 definition(s) refused
EOF
assert_exact "$tmp/shelfspace-capability.log" "$tmp/shelfspace-capability.expected" "shelfmath capability diagnostic"
cp examples/shelfspace/shelfmath/lib.blood "$shelfspace/shelfmath/lib.blood"
(
    cd "$shelfspace"
    blood check > "$tmp/shelfspace-restored.check"
    blood test > "$tmp/shelfspace-restored.test"
    blood run shelfdesk.main > "$tmp/shelfspace-restored.run"
)
assert_exact "$tmp/shelfspace-restored.check" "$tmp/check.expected" "restored shelfspace blood check"
printf 'ok listed=0 picked=3 executed=0 passed=3 failed=0 skipped=0 refused=0 cached=3\n' > "$tmp/shelfspace-restored-test.expected"
assert_exact "$tmp/shelfspace-restored.test" "$tmp/shelfspace-restored-test.expected" "restored shelfspace blood test"
assert_exact "$tmp/shelfspace-restored.run" "$tmp/shelfspace-run.expected" "restored shelfspace blood run"

cat >> "$shelfspace/shelfmath/words.blood" <<'EOF'

pub fn announce(message: str) needs { std.sys.Stdio } fails { std.sys.IoError } {
    std.sys.Stdio.write_out(message)?
}
EOF
sed 's/^    std\.sys\.Stdio\.write_out.*$/    shelfmath.announce("caller supplied Stdio\\n")?/' \
    examples/shelfspace/shelfdesk/main.blood > "$shelfspace/shelfdesk/main.blood"
(
    cd "$shelfspace"
    blood check > "$tmp/shelfspace-passed-capability.check"
    blood run shelfdesk.main > "$tmp/shelfspace-passed-capability.run"
)
assert_exact "$tmp/shelfspace-passed-capability.check" "$tmp/check.expected" "caller-passed local workspace capability"
printf 'caller supplied Stdio\n' > "$tmp/shelfspace-passed-capability.expected"
assert_exact "$tmp/shelfspace-passed-capability.run" "$tmp/shelfspace-passed-capability.expected" "caller-passed local workspace output"
cp examples/shelfspace/shelfmath/words.blood "$shelfspace/shelfmath/words.blood"
cp examples/shelfspace/shelfdesk/main.blood "$shelfspace/shelfdesk/main.blood"
(
    cd "$shelfspace"
    blood check > "$tmp/shelfspace-final.check"
    blood test > "$tmp/shelfspace-final.test"
)
assert_exact "$tmp/shelfspace-final.check" "$tmp/check.expected" "final restored shelfspace blood check"
assert_exact "$tmp/shelfspace-final.test" "$tmp/shelfspace-restored-test.expected" "final restored shelfspace blood test"

notedesk="$tmp/notedesk-sequence"
mkdir "$notedesk"
cp "$tmp/work/notedesk/package.blood" "$notedesk/package.blood"
cp "$tmp/work/notedesk/main.blood" "$notedesk/main.blood"
sed 's/needs { std.sys.Fs, std.sys.Clock } fails/needs { std.sys.Fs } fails/' \
    "$tmp/work/notedesk/main.blood" > "$notedesk/main.blood"
status=0
(cd "$notedesk" && blood check > "$tmp/notedesk-undeclared.log" 2>&1) || status=$?
assert_status "$status" 1 "notedesk undeclared clock authority"
assert_contains "$tmp/notedesk-undeclared.log" '[check] rejected service_wiring: this call needs `std.sys.Clock`' "notedesk undeclared clock diagnostic"
assert_contains "$tmp/notedesk-undeclared.log" '(notedesk.save_note) at main.blood:4:20 (expr 1)' "notedesk undeclared clock location"
assert_contains "$tmp/notedesk-undeclared.log" 'let saved_at = std.time.wall_ns()' "notedesk undeclared clock source"
cp "$tmp/work/notedesk/main.blood" "$notedesk/main.blood"
awk '
    !replaced && index($0, "provide { std.sys.MemFs, std.sys.Clock.Fixed }") {
        sub(/, std.sys.Clock.Fixed/, "")
        replaced = 1
    }
    { print }
' "$tmp/work/notedesk/main.blood" > "$notedesk/main.blood"
status=0
(cd "$notedesk" && blood check > "$tmp/notedesk-unprovided.log" 2>&1) || status=$?
assert_status "$status" 1 "notedesk unprovided test clock"
assert_contains "$tmp/notedesk-unprovided.log" '[check] rejected service_wiring: this call needs `std.sys.Clock`' "notedesk unprovided clock diagnostic"
assert_contains "$tmp/notedesk-unprovided.log" '(notedesk.a saved note round trips with a fixed timestamp) at main.blood:22:9 (expr 4)' "notedesk unprovided clock location"
assert_contains "$tmp/notedesk-unprovided.log" 'save_note("/note.txt", "Read the guide")?' "notedesk unprovided clock source"
cp "$tmp/work/notedesk/main.blood" "$notedesk/main.blood"
(
    cd "$notedesk"
    blood check > "$tmp/notedesk-restored.check"
    blood test > "$tmp/notedesk-restored.test"
    blood load . > /dev/null
    blood show std.sys.Clock > "$tmp/notedesk-clock.show"
    blood show std.sys.Clock.Fixed > "$tmp/notedesk-fixed-clock.show"
    blood show --docs std.sys.Fs > /dev/null
    blood show std.sys.MemFs > /dev/null
)
assert_exact "$tmp/notedesk-restored.check" "$tmp/check.expected" "restored notedesk blood check"
assert_exact "$tmp/notedesk-restored.test" "$tmp/notedesk-test.expected" "restored notedesk blood test"
assert_contains "$tmp/notedesk-clock.show" 'pub shareable service std.sys.Clock default std.sys.Clock.Live {' "clock service declaration"
assert_contains "$tmp/notedesk-clock.show" 'fn wall() -> std.time.Timestamp;' "clock wall operation"
assert_contains "$tmp/notedesk-fixed-clock.show" 'pub layer std.sys.Clock.Fixed: std.sys.Clock {' "fixed clock layer declaration"
assert_contains "$tmp/notedesk-fixed-clock.show" 'std.time.Timestamp { ns: 0 }' "fixed clock zero timestamp"

qualitydesk="$tmp/qualitydesk-sequence"
mkdir "$qualitydesk"
cp "$tmp/work/qualitydesk/package.blood" "$qualitydesk/package.blood"
sed 's/^    let raw_explicit = no_reading<u64>()$/    let raw_explicit = no_reading()/' \
    "$tmp/work/qualitydesk/main.blood" > "$qualitydesk/main.blood"
status=0
(cd "$qualitydesk" && blood check > "$tmp/qualitydesk-inference.log" 2>&1) || status=$?
assert_status "$status" 1 "qualitydesk unconstrained empty reading"
cat > "$tmp/qualitydesk-inference.expected" <<'EOF'
[check] rejected type_mismatch: found `std.Option<qualitydesk.Reading<?0>>`; type variable ?0 is still open here; its type came from the slot type: annotate that type (qualitydesk.return context or explicit arguments resolve empty readings) at main.blood:139:24 (expr 7)
   --> main.blood:139:24
    |
139 |     let raw_explicit = no_reading()
error: 1 definition(s) refused
EOF
assert_exact "$tmp/qualitydesk-inference.log" "$tmp/qualitydesk-inference.expected" "qualitydesk inference diagnostic"

sed 's/^pub fn larger<T: Ord>/pub fn larger<T>/' \
    "$tmp/work/qualitydesk/main.blood" > "$qualitydesk/main.blood"
status=0
(cd "$qualitydesk" && blood check > "$tmp/qualitydesk-bound.log" 2>&1) || status=$?
assert_status "$status" 1 "qualitydesk missing ordering bound"
cat > "$tmp/qualitydesk-bound.expected" <<'EOF'
[check] rejected trait_impl: no impl of `std.Ord` for `T` (qualitydesk.larger) at main.blood:48:8 (expr 1)
  --> main.blood:48:8
   |
48 |     if a >= b {
  hint: add a `T: std.Ord` bound on the type parameter
error: 1 definition(s) refused
EOF
assert_exact "$tmp/qualitydesk-bound.log" "$tmp/qualitydesk-bound.expected" "qualitydesk trait-bound diagnostic"

cp "$tmp/work/qualitydesk/main.blood" "$qualitydesk/main.blood"
cat >> "$qualitydesk/main.blood" <<'EOF'

test "invalid literal" {
    let invalid: Percent = 101
    assert invalid.to_u64() == 101
}
EOF
status=0
(cd "$qualitydesk" && blood check > "$tmp/qualitydesk-literal.log" 2>&1) || status=$?
assert_status "$status" 1 "qualitydesk invalid refined literal"
cat > "$tmp/qualitydesk-literal.expected" <<'EOF'
[check] rejected contract_violation_static: this value is always above 100, and the type's `where` rule allows nothing above that: pass a smaller value, or change the rule (qualitydesk.invalid literal) at main.blood:159:28 (expr 1)
   --> main.blood:159:28
    |
159 |     let invalid: Percent = 101
error: 1 definition(s) refused
EOF
assert_exact "$tmp/qualitydesk-literal.log" "$tmp/qualitydesk-literal.expected" "qualitydesk invalid-literal diagnostic"

cp "$tmp/work/qualitydesk/main.blood" "$qualitydesk/main.blood"
(
    cd "$qualitydesk"
    blood check > "$tmp/qualitydesk-restored.check"
    blood lint > "$tmp/qualitydesk-restored.lint"
    blood test > "$tmp/qualitydesk-restored.test"
    blood run > "$tmp/qualitydesk-restored.run"
)
assert_exact "$tmp/qualitydesk-restored.check" "$tmp/check.expected" "restored qualitydesk blood check"
assert_exact "$tmp/qualitydesk-restored.lint" "$tmp/lint.expected" "restored qualitydesk blood lint"
assert_exact "$tmp/qualitydesk-restored.test" "$tmp/qualitydesk-test.expected" "restored qualitydesk blood test"
assert_exact "$tmp/qualitydesk-restored.run" "$tmp/qualitydesk-run.expected" "restored qualitydesk blood run"

mkdir "$tmp/fizzbuzz-wrong"
cp "$tmp/work/fizzbuzz/package.blood" "$tmp/fizzbuzz-wrong/package.blood"
awk '
    /^pub fn label\(n: i64\) -> str \{$/ {
        print
        print "    if n % 3 == 0 {"
        print "        \"Fizz\""
        print "    } else if n % 5 == 0 {"
        print "        \"Buzz\""
        print "    } else if n % 15 == 0 {"
        print "        \"FizzBuzz\""
        print "    } else {"
        print "        \"$n\""
        in_label = 1
        next
    }
    in_label && /^}$/ {
        print "    }"
        print
        in_label = 0
        next
    }
    !in_label { print }
' "$tmp/work/fizzbuzz/main.blood" > "$tmp/fizzbuzz-wrong/main.blood"
if (cd "$tmp/fizzbuzz-wrong" && blood test >"$tmp/fizzbuzz-failing.log" 2>&1); then
    echo "expected the reordered FizzBuzz branches to fail their test" >&2
    exit 1
fi
assert_contains "$tmp/fizzbuzz-failing.log" '"Fizz" != "FizzBuzz"' "reordered-branch diagnostic"
assert_contains "$tmp/fizzbuzz-failing.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "reordered-branch summary"

mkdir "$tmp/numberlab-invalid"
cp "$tmp/work/numberlab/package.blood" "$tmp/numberlab-invalid/package.blood"
sed 's/^    let remaining: u64 = limit$/    let mut remaining: u64 = limit/' \
    "$tmp/work/numberlab/main.blood" > "$tmp/numberlab-invalid/main.blood"
if (cd "$tmp/numberlab-invalid" && blood check >"$tmp/numberlab-invalid.log" 2>&1); then
    echo "expected local let mut to be rejected" >&2
    exit 1
fi
cat > "$tmp/numberlab-invalid.expected" <<'EOF'
[load] rejected old_syntax: `let mut` was removed; write `let` instead (locals are mutable until borrowed) (main.blood) at main.blood:25:9
  --> main.blood:25:9
   |
25 |     let mut remaining: u64 = limit
EOF
assert_exact "$tmp/numberlab-invalid.log" "$tmp/numberlab-invalid.expected" "local let mut diagnostic"

mkdir "$tmp/parceldesk-nonexhaustive"
cp "$tmp/work/parceldesk/package.blood" "$tmp/parceldesk-nonexhaustive/package.blood"
sed '/^        \.Waiting => "waiting",$/d' \
    "$tmp/work/parceldesk/main.blood" > "$tmp/parceldesk-nonexhaustive/main.blood"
if (cd "$tmp/parceldesk-nonexhaustive" && blood check >"$tmp/parceldesk-nonexhaustive.log" 2>&1); then
    echo "expected the incomplete delivery match to be rejected" >&2
    exit 1
fi
cat > "$tmp/parceldesk-nonexhaustive.expected" <<'EOF'
[check] rejected non_exhaustive_match: no arm matches `Waiting`; add an arm for each, or a `_ =>` arm (parceldesk.Delivery.describe) at main.blood:30:5 (expr 0)
  --> main.blood:30:5
   |
30 |     match delivery {
31 |         .Routed(route) if route >= 10 => "long route $route",
32 |         .Routed(route) => "route $route",
33 |         .Delivered { day } => "delivered on day $day",
34 |     }
error: 1 definition(s) refused
EOF
assert_exact "$tmp/parceldesk-nonexhaustive.log" "$tmp/parceldesk-nonexhaustive.expected" "non-exhaustive delivery match diagnostic"

mkdir "$tmp/stockroom-reordered"
cp "$tmp/work/stockroom/package.blood" "$tmp/stockroom-reordered/package.blood"
sed 's/^    assert stock\.shift_remove(101) == \.Some(4)$/    assert stock.remove(101) == .Some(4)/' \
    "$tmp/work/stockroom/main.blood" > "$tmp/stockroom-reordered/main.blood"
if (cd "$tmp/stockroom-reordered" && blood test >"$tmp/stockroom-reordered.log" 2>&1); then
    echo "expected ordinary map removal to change the remaining key order" >&2
    exit 1
fi
assert_contains "$tmp/stockroom-reordered.log" '103 != 102' "map-removal order diagnostic"
assert_contains "$tmp/stockroom-reordered.log" 'listed=0 picked=4 executed=4 passed=3 failed=1 skipped=0 refused=0' "map-removal test summary"

mkdir "$tmp/ferrydesk-unhandled"
cp "$tmp/work/ferrydesk/package.blood" "$tmp/ferrydesk-unhandled/package.blood"
sed 's/-> Booking fails { Overloaded, BookingError }/-> Booking fails { BookingError }/' \
    "$tmp/work/ferrydesk/main.blood" > "$tmp/ferrydesk-unhandled/main.blood"
if (cd "$tmp/ferrydesk-unhandled" && blood check >"$tmp/ferrydesk-unhandled.log" 2>&1); then
    echo "expected an undeclared propagated load failure to be rejected" >&2
    exit 1
fi
assert_contains "$tmp/ferrydesk-unhandled.log" '[check] rejected unhandled_failure: `ferrydesk.Overloaded` is not handled here' "undeclared propagated failure"
assert_contains "$tmp/ferrydesk-unhandled.log" "add \`ferrydesk.Overloaded\` to this function's \`fails { ... }\` clause" "undeclared propagated failure fix"
assert_contains "$tmp/ferrydesk-unhandled.log" 'kilograms: checked_load(kilograms)?,' "undeclared propagated failure location"
assert_contains "$tmp/ferrydesk-unhandled.log" '[check] rejected unreachable_catch_arm: `ferrydesk.Overloaded` is not known to reach this `catch`' "newly unreachable overload handlers"

mkdir "$tmp/labelpress-wrong-offset"
cp "$tmp/work/labelpress/package.blood" "$tmp/labelpress-wrong-offset/package.blood"
sed 's/std.Malformed { at: invalid_at } => assert invalid_at == 4,/std.Malformed { at: invalid_at } => assert invalid_at == 3,/' \
    "$tmp/work/labelpress/main.blood" > "$tmp/labelpress-wrong-offset/main.blood"
if (cd "$tmp/labelpress-wrong-offset" && blood test >"$tmp/labelpress-wrong-offset.log" 2>&1); then
    echo "expected the mistaken malformed UTF-8 offset to fail its test" >&2
    exit 1
fi
assert_contains "$tmp/labelpress-wrong-offset.log" '4 != 3' "malformed UTF-8 offset diagnostic"
assert_contains "$tmp/labelpress-wrong-offset.log" 'listed=0 picked=4 executed=4 passed=3 failed=1 skipped=0 refused=0' "malformed UTF-8 offset test summary"

mkdir "$tmp/labelpress-bad-boundary"
cp "$tmp/work/labelpress/package.blood" "$tmp/labelpress-bad-boundary/package.blood"
cp "$tmp/work/labelpress/main.blood" "$tmp/labelpress-bad-boundary/main.blood"
cat >> "$tmp/labelpress-bad-boundary/main.blood" <<'EOF'

test "invalid UTF-8 boundary" {
    let name = "Café"
    let mistaken: view str = name[0..4]
    assert mistaken == "Caf"
}
EOF
if (cd "$tmp/labelpress-bad-boundary" && blood test 'labelpress.invalid UTF-8 boundary' >"$tmp/labelpress-bad-boundary.log" 2>&1); then
    echo "expected slicing through a UTF-8 scalar value to trap" >&2
    exit 1
fi
assert_contains "$tmp/labelpress-bad-boundary.log" 'blood trap: utf8_boundary' "UTF-8 boundary trap"
assert_contains "$tmp/labelpress-bad-boundary.log" 'hint: slice at a character boundary' "UTF-8 boundary trap hint"
assert_contains "$tmp/labelpress-bad-boundary.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "UTF-8 boundary test summary"

mkdir "$tmp/readinglog-use-after-move"
cp "$tmp/work/readinglog/package.blood" "$tmp/readinglog-use-after-move/package.blood"
awk '
    { print }
    /^    assert archive_entries\(move entries\) == 2$/ {
        print "    assert entries.len() == 0"
    }
' "$tmp/work/readinglog/main.blood" > "$tmp/readinglog-use-after-move/main.blood"
if (cd "$tmp/readinglog-use-after-move" && blood check >"$tmp/readinglog-use-after-move.log" 2>&1); then
    echo "expected using an archived vector to be rejected" >&2
    exit 1
fi
assert_contains "$tmp/readinglog-use-after-move.log" '[access] rejected use_after_move: use of moved value `entries`' "use-after-move diagnostic"
assert_contains "$tmp/readinglog-use-after-move.log" '`.clone()` `entries` before moving it' "use-after-move clone hint"
assert_contains "$tmp/readinglog-use-after-move.log" 'assert entries.len() == 0' "use-after-move source"
assert_contains "$tmp/readinglog-use-after-move.log" 'assert archive_entries(move entries) == 2' "use-after-move origin"

mkdir "$tmp/readinglog-live-view"
cp "$tmp/work/readinglog/package.blood" "$tmp/readinglog-live-view/package.blood"
awk '
    /^    entries.push\("Move values"\)$/ { next }
    { print }
    /^    assert selected.len\(\) == 2$/ {
        print "    entries.push(\"Move values\")"
    }
' "$tmp/work/readinglog/main.blood" > "$tmp/readinglog-live-view/main.blood"
if (cd "$tmp/readinglog-live-view" && blood check >"$tmp/readinglog-live-view.log" 2>&1); then
    echo "expected mutation before the final selected view use to be rejected" >&2
    exit 1
fi
assert_contains "$tmp/readinglog-live-view.log" '[access] rejected live_view: cannot mutate or move `entries` while view `first` borrows it' "live-view diagnostic"
assert_contains "$tmp/readinglog-live-view.log" 'finish using `first` first or `.clone()` it' "live-view hint"
assert_contains "$tmp/readinglog-live-view.log" 'entries.push("Move values")' "live-view source"

mkdir "$tmp/readinglog-view-escapes"
cp "$tmp/work/readinglog/package.blood" "$tmp/readinglog-view-escapes/package.blood"
cp "$tmp/work/readinglog/main.blood" "$tmp/readinglog-view-escapes/main.blood"
cat >> "$tmp/readinglog-view-escapes/main.blood" <<'EOF'

pub fn local_tag() -> view str {
    let entry = "Local entry"
    entry_tag(entry)
}
EOF
if (cd "$tmp/readinglog-view-escapes" && blood check >"$tmp/readinglog-view-escapes.log" 2>&1); then
    echo "expected a view of a local owner escaping to be rejected" >&2
    exit 1
fi
assert_contains "$tmp/readinglog-view-escapes.log" '[access] rejected view_escapes: borrowed view' "escaping-view diagnostic"
assert_contains "$tmp/readinglog-view-escapes.log" 'entry_tag(entry)' "escaping-view source"
assert_contains "$tmp/readinglog-view-escapes.log" 'hint: the view borrows local `entry` past its scope' "escaping-view hint"

mkdir "$tmp/readinglog-owned-local-fix"
cp "$tmp/work/readinglog/package.blood" "$tmp/readinglog-owned-local-fix/package.blood"
cp "$tmp/work/readinglog/main.blood" "$tmp/readinglog-owned-local-fix/main.blood"
cat >> "$tmp/readinglog-owned-local-fix/main.blood" <<'EOF'

pub fn local_tag() -> str {
    let entry = "Local entry"
    entry[0..4].clone()
}
EOF
(
    cd "$tmp/readinglog-owned-local-fix"
    blood check > "$tmp/readinglog-owned-local-fix.log"
)
assert_exact "$tmp/readinglog-owned-local-fix.log" "$tmp/check.expected" "owned local slice fix"

mkdir "$tmp/readinglog-missing-mut"
cp "$tmp/work/readinglog/package.blood" "$tmp/readinglog-missing-mut/package.blood"
awk '
    /^test "read borrows and explicit call-site modes preserve their contracts" \{$/ {
        in_read_test = 1
    }
    in_read_test {
        sub(/add_entry\(mut entries, move draft\)/, "add_entry(entries, move draft)")
    }
    { print }
' "$tmp/work/readinglog/main.blood" > "$tmp/readinglog-missing-mut/main.blood"
if (cd "$tmp/readinglog-missing-mut" && blood check >"$tmp/readinglog-missing-mut.log" 2>&1); then
    echo "expected a free-function mut argument without call-site mut to be rejected" >&2
    exit 1
fi
assert_contains "$tmp/readinglog-missing-mut.log" '[check] rejected convention_mismatch: `readinglog.add_entry` takes argument 1 by `mut`' "missing call-site mut diagnostic"
assert_contains "$tmp/readinglog-missing-mut.log" 'hint: write `mut <arg>` at the call site' "missing call-site mut hint"

scorecard="$tmp/scorecard-sequence"
mkdir "$scorecard"
cp "$tmp/work/scorecard/package.blood" "$scorecard/package.blood"
cp "$tmp/work/scorecard/main.blood" "$scorecard/main.blood"
(
    cd "$scorecard"
    blood test > "$tmp/scorecard-inline.test"
)
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/scorecard-inline.expected"
assert_exact "$tmp/scorecard-inline.test" "$tmp/scorecard-inline.expected" "inline-only scorecard test"

sed 's/if score >= 90/if score >= 91/' \
    "$tmp/work/scorecard/main.blood" > "$scorecard/main.blood"
status=0
(cd "$scorecard" && blood test 'scorecard.band boundaries' > "$tmp/scorecard-wrong-boundary.log" 2>&1) || status=$?
assert_status "$status" 1 "scorecard intentional assertion failure"
assert_contains "$tmp/scorecard-wrong-boundary.log" '"pass" != "distinction"' "scorecard boundary comparison"
assert_contains "$tmp/scorecard-wrong-boundary.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "scorecard boundary failure summary"
cp "$tmp/work/scorecard/main.blood" "$scorecard/main.blood"
cp "$tmp/work/scorecard/main_tests.blood" "$scorecard/main_tests.blood"

(
    cd "$scorecard"
    blood test -k dbg --show-output > "$tmp/scorecard-dbg.actual"
    blood check > "$tmp/scorecard-sequence.check"
    blood lint > "$tmp/scorecard-sequence.lint"
    blood test > "$tmp/scorecard-sequence.test"
    blood run > "$tmp/scorecard-sequence.run"
    blood test --list > "$tmp/scorecard-list.actual"
    blood test -k band --list > "$tmp/scorecard-filter-list.actual"
    blood test -k 'scorecard.band boundaries' --exact > "$tmp/scorecard-exact.actual"
    blood test 'scorecard.band boundaries' > "$tmp/scorecard-named.actual"
    blood test main.blood --list > "$tmp/scorecard-main-list.actual"
    blood test main_tests.blood --list > "$tmp/scorecard-sibling-list.actual"
)
assert_contains "$tmp/scorecard-dbg.actual" 'main_tests.blood:9: 85' "scorecard dbg output"
assert_contains "$tmp/scorecard-dbg.actual" 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0' "scorecard dbg test summary"
assert_exact "$tmp/scorecard-sequence.check" "$tmp/check.expected" "sequential scorecard blood check"
assert_exact "$tmp/scorecard-sequence.lint" "$tmp/lint.expected" "sequential scorecard blood lint"
printf 'ok listed=0 picked=3 executed=2 passed=3 failed=0 skipped=0 refused=0 cached=1\n' > "$tmp/scorecard-sequence.expected"
assert_exact "$tmp/scorecard-sequence.test" "$tmp/scorecard-sequence.expected" "sequential scorecard full test"
assert_exact "$tmp/scorecard-sequence.run" "$tmp/scorecard-run.expected" "sequential scorecard blood run"
cat > "$tmp/scorecard-list.expected" <<'EOF'
query-v2 test scope=workspace
scorecard.band boundaries (depth 0, Direct)
scorecard.dbg returns the parsed score (depth 0, Direct)
scorecard.valid scores propagate through the test (depth 0, Direct)
ok listed=3 picked=3 executed=0 passed=0 failed=0 skipped=0 refused=0
EOF
assert_exact "$tmp/scorecard-list.actual" "$tmp/scorecard-list.expected" "scorecard test listing"
cat > "$tmp/scorecard-filter-list.expected" <<'EOF'
query-v2 test scope=workspace
scorecard.band boundaries (depth 0, Direct)
ok listed=1 picked=1 executed=0 passed=0 failed=0 skipped=0 refused=0
EOF
assert_exact "$tmp/scorecard-filter-list.actual" "$tmp/scorecard-filter-list.expected" "scorecard name filtering"
printf 'ok listed=0 picked=1 executed=0 passed=1 failed=0 skipped=0 refused=0 cached=1\n' > "$tmp/scorecard-cached.expected"
assert_exact "$tmp/scorecard-exact.actual" "$tmp/scorecard-cached.expected" "scorecard exact name filtering"
assert_exact "$tmp/scorecard-named.actual" "$tmp/scorecard-cached.expected" "scorecard named test rerun"
cat > "$tmp/scorecard-main-list.expected" <<'EOF'
query-v2 test scope=local
scorecard.band boundaries (depth 0, Direct)
scorecard.dbg returns the parsed score (depth 1, TransitiveDef)
scorecard.valid scores propagate through the test (depth 1, TransitiveDef)
ok listed=3 picked=3 executed=0 passed=0 failed=0 skipped=0 refused=0
EOF
assert_exact "$tmp/scorecard-main-list.actual" "$tmp/scorecard-main-list.expected" "scorecard source-file selection"
cat > "$tmp/scorecard-sibling-list.expected" <<'EOF'
query-v2 test scope=reaching
scorecard.dbg returns the parsed score (depth 0, Direct)
scorecard.valid scores propagate through the test (depth 0, Direct)
ok listed=2 picked=2 executed=0 passed=0 failed=0 skipped=0 refused=0
EOF
assert_exact "$tmp/scorecard-sibling-list.actual" "$tmp/scorecard-sibling-list.expected" "scorecard sibling-file selection"

status=0
(cd "$scorecard" && blood test -k absent > "$tmp/scorecard-no-match.actual" 2>&1) || status=$?
assert_status "$status" 2 "scorecard no-match test"
cat > "$tmp/scorecard-no-match.expected" <<'EOF'
query-v2 test scope=workspace
refused absent: no matching tests
listed=0 picked=0 executed=0 passed=0 failed=0 skipped=0 refused=1
EOF
assert_exact "$tmp/scorecard-no-match.actual" "$tmp/scorecard-no-match.expected" "scorecard no-match diagnostic"

cat >> "$scorecard/main.blood" <<'EOF'

pub fn unvalidated_helper() -> u64 {
    std.num.parse_u64("not a number")?
}
EOF
(
    cd "$scorecard"
    blood test 'scorecard.band boundaries' > "$tmp/scorecard-unchecked.test"
)
assert_exact "$tmp/scorecard-unchecked.test" "$tmp/scorecard-cached.expected" "sequential focused test with unchecked definition"
status=0
(cd "$scorecard" && blood check > "$tmp/scorecard-unchecked.log" 2>&1) || status=$?
assert_status "$status" 1 "scorecard whole-package check"
assert_contains "$tmp/scorecard-unchecked.log" '[check] rejected unhandled_failure: `std.Overflow` is not handled here' "unchecked helper diagnostic"
assert_contains "$tmp/scorecard-unchecked.log" 'std.num.parse_u64("not a number")?' "unchecked helper source"
cp "$tmp/work/scorecard/main.blood" "$scorecard/main.blood"
(
    cd "$scorecard"
    blood check > "$tmp/scorecard-restored.check"
    blood test > "$tmp/scorecard-restored.test"
)
assert_exact "$tmp/scorecard-restored.check" "$tmp/check.expected" "restored sequential scorecard check"
printf 'ok listed=0 picked=3 executed=1 passed=3 failed=0 skipped=0 refused=0 cached=2\n' > "$tmp/scorecard-restored.expected"
assert_exact "$tmp/scorecard-restored.test" "$tmp/scorecard-restored.expected" "restored sequential scorecard tests"

mkdir "$tmp/scorecard-incremental"
cp "$tmp/work/scorecard/package.blood" "$tmp/scorecard-incremental/package.blood"
cp "$tmp/work/scorecard/main.blood" "$tmp/scorecard-incremental/main.blood"
cp "$tmp/work/scorecard/main_tests.blood" "$tmp/scorecard-incremental/main_tests.blood"
(
    cd "$tmp/scorecard-incremental"
    blood test -k band > "$tmp/scorecard-incremental-first.test"
    blood test -k band > "$tmp/scorecard-incremental-second.test"
)
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/scorecard-incremental-first.expected"
assert_exact "$tmp/scorecard-incremental-first.test" "$tmp/scorecard-incremental-first.expected" "first focused scorecard test"
assert_exact "$tmp/scorecard-incremental-second.test" "$tmp/scorecard-cached.expected" "cached focused scorecard test"

airlock="$tmp/airlock-sequence"
mkdir "$airlock"
cp "$tmp/work/airlock/package.blood" "$tmp/work/airlock/package.lock" \
    "$tmp/work/airlock/main.blood" "$tmp/work/airlock/main_tests.blood" "$airlock/"
sed 's/total <= CAPACITY/total < CAPACITY/' \
    "$tmp/work/airlock/main.blood" > "$airlock/main.blood"
sed -e 's/seed: 38/seed: 37/' \
    -e '/regress: \["bt1_17_airlock.admission_5389422738910306235_1_1"\],/d' \
    "$tmp/work/airlock/main_tests.blood" > "$airlock/main_tests.blood"
status=0
(cd "$airlock" && BLOOD_NO_VERDICT_CACHE=1 BLOOD_PKG_CACHE="$tmp/airlock-pkg-cache" \
    blood test --engine native --timeout 10 'airlock.admission accepts every exact fit' \
    > "$tmp/airlock-property-bug.log" 2>&1) || status=$?
assert_status "$status" 1 "airlock intentional property failure"
assert_contains "$tmp/airlock-property-bug.log" 'draws [1, 1] (2 draws, 7 shrink replays)' "airlock shrunk property witness"
assert_contains "$tmp/airlock-property-bug.log" 'trace: occupied=1, arriving=1' "airlock traced property input"
assert_contains "$tmp/airlock-property-bug.log" 'seed 37; replay bt1_17_airlock.admission_5389422738910306235_1_1 (trial_seed 5389422738910306235, campaign_seed 37)' "airlock property seeds and token"
assert_contains "$tmp/airlock-property-bug.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "airlock property failure summary"

sed 's/regress: \["bt1_17_airlock.admission_5389422738910306235_1_1"\]/replay: "bt1_17_airlock.admission_5389422738910306235_1_1"/' \
    "$tmp/work/airlock/main_tests.blood" > "$airlock/main_tests.blood"
status=0
(cd "$airlock" && BLOOD_NO_VERDICT_CACHE=1 BLOOD_PKG_CACHE="$tmp/airlock-pkg-cache" \
    blood test --engine native --timeout 10 'airlock.admission accepts every exact fit' \
    > "$tmp/airlock-property-replay.log" 2>&1) || status=$?
assert_status "$status" 1 "airlock strict failing replay"
assert_contains "$tmp/airlock-property-replay.log" 'trace: occupied=1, arriving=1' "airlock strict replay input"
assert_contains "$tmp/airlock-property-replay.log" 'replay bt1_17_airlock.admission_5389422738910306235_1_1' "airlock strict replay token"

cp "$tmp/work/airlock/main.blood" "$airlock/main.blood"
cp "$tmp/work/airlock/main_tests.blood" "$airlock/main_tests.blood"
(
    cd "$airlock"
    export BLOOD_NO_VERDICT_CACHE=1
    export BLOOD_PKG_CACHE="$tmp/airlock-pkg-cache"
    blood test --engine native 'airlock.a broken interlock has a two-action counterexample' --show-output > "$tmp/airlock-model-path.test"
    blood map --sig verify.Model verify.Spec.try_explore verify.check > "$tmp/airlock-verify.map"
    blood show --docs verify.Proof > "$tmp/airlock-proof.show"
)
assert_contains "$tmp/airlock-model-path.test" 'airlock.bug breaks doors custom:both_open after 2 steps' "airlock model violation detail"
assert_contains "$tmp/airlock-model-path.test" '[Action.OpenOuter, Action.OpenInner]' "airlock shortest model witness"
assert_contains "$tmp/airlock-model-path.test" 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0' "airlock model negative-control summary"
assert_contains "$tmp/airlock-verify.map" 'pub trait verify.Model<S, A>' "airlock Model inspection"
assert_contains "$tmp/airlock-verify.map" 'pub fn verify.Spec.try_explore' "airlock try_explore inspection"
assert_contains "$tmp/airlock-verify.map" 'pub fn verify.check(' "airlock property inspection"
assert_contains "$tmp/airlock-proof.show" 'Sampled { accepted: u64, rejected: u64, masked: u64 }' "airlock sampled verdict docs"
assert_contains "$tmp/airlock-proof.show" 'Unknown { reason: UnknownReason, detail: str }' "airlock unknown verdict docs"

cat >> "$airlock/main_tests.blood" <<'EOF'

test "intentional broken interlock proof" {
    let _space = door_spec(false).explore(.{ name: "airlock.bug" })
}
EOF
status=0
(cd "$airlock" && BLOOD_NO_VERDICT_CACHE=1 BLOOD_PKG_CACHE="$tmp/airlock-pkg-cache" \
    blood test --engine native --timeout 10 'airlock.intentional broken interlock proof' \
    > "$tmp/airlock-model-bug.log" 2>&1) || status=$?
assert_status "$status" 1 "airlock intentional model failure"
assert_contains "$tmp/airlock-model-bug.log" 'expected proved, got violated airlock.bug doors custom:both_open: airlock.bug breaks doors custom:both_open after 2 steps' "airlock model violation"
assert_contains "$tmp/airlock-model-bug.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "airlock model failure summary"

cp "$tmp/work/airlock/main_tests.blood" "$airlock/main_tests.blood"
(
    cd "$airlock"
    export BLOOD_NO_VERDICT_CACHE=1
    export BLOOD_PKG_CACHE="$tmp/airlock-pkg-cache"
    blood test --engine native --timeout 10 > "$tmp/airlock-final.test"
    blood pkg fetch --offline > "$tmp/airlock-offline.fetch"
)
assert_exact "$tmp/airlock-final.test" "$tmp/airlock-test.expected" "airlock restored complete tests"
assert_exact "$tmp/airlock-offline.fetch" "$tmp/airlock-fetch.expected" "airlock offline locked fetch"

profilecard="$tmp/profilecard-sequence"
mkdir "$profilecard"
cp "$tmp/work/profilecard/package.blood" "$tmp/work/profilecard/main.blood" "$profilecard/"
(
    cd "$profilecard"
    blood load . > /dev/null
    blood show --expanded profilecard.Profile > "$tmp/profilecard-expanded.actual"
    blood show std.Json > "$tmp/profilecard-json-trait.actual"
    blood show --sig std.meta.derive_json > "$tmp/profilecard-deriver.actual"
)
assert_contains "$tmp/profilecard-expanded.actual" 'impl std.Eq for Profile {' "expanded Profile equality implementation"
assert_contains "$tmp/profilecard-expanded.actual" 'std.Eq.eq(v0.id, v1.id) && std.Eq.eq(v0.name, v1.name) && (std.Eq.eq(v0.bio, v1.bio) && std.Eq.eq(v0.tags, v1.tags))' "expanded field-by-field equality"
assert_contains "$tmp/profilecard-expanded.actual" 'impl std.Json for Profile {' "expanded Profile JSON implementation"
assert_contains "$tmp/profilecard-expanded.actual" 'std.json.put(mut v1, mut v2, ",\"displayName\":")' "expanded renamed JSON key"
assert_contains "$tmp/profilecard-expanded.actual" 'if v0.bio != "" {' "expanded empty-string omission"
assert_contains "$tmp/profilecard-expanded.actual" 'if std.buf.len(v0.tags.items) > 0 {' "expanded empty-vector omission"
assert_contains "$tmp/profilecard-expanded.actual" 'impl std.Show for Profile {' "expanded Profile Show implementation"
assert_contains "$tmp/profilecard-json-trait.actual" '@deriver(' "JSON deriver registration"
assert_contains "$tmp/profilecard-json-trait.actual" 'std.meta.derive_json,' "JSON deriver function"
assert_contains "$tmp/profilecard-json-trait.actual" 'attrs: std.json.Attrs,' "JSON deriver attributes"
assert_contains "$tmp/profilecard-json-trait.actual" 'uses: [' "JSON deriver dependencies"
printf 'pub fn std.meta.derive_json(s: std.meta.Schema) -> std.meta.DerivePlan\n' > "$tmp/profilecard-deriver.expected"
assert_exact "$tmp/profilecard-deriver.actual" "$tmp/profilecard-deriver.expected" "JSON deriver signature"

sed 's/== "at 35, field tags:/== "at 34, field tags:/' \
    "$tmp/work/profilecard/main.blood" > "$profilecard/main.blood"
status=0
(cd "$profilecard" && BLOOD_NO_VERDICT_CACHE=1 \
    blood test 'profilecard.wrong JSON types produce a located failure' \
    > "$tmp/profilecard-wrong-offset.log" 2>&1) || status=$?
assert_status "$status" 1 "profilecard intentional malformed-input expectation mismatch"
assert_contains "$tmp/profilecard-wrong-offset.log" '"at 35, field tags: expected a list, found Token.Str" != "at 34, field tags: expected a list, found Token.Str"' "profilecard malformed-input offset mismatch"
assert_contains "$tmp/profilecard-wrong-offset.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "profilecard malformed-input mismatch summary"
cp "$tmp/work/profilecard/main.blood" "$profilecard/main.blood"
(
    cd "$profilecard"
    blood check > "$tmp/profilecard-restored.check"
    BLOOD_NO_VERDICT_CACHE=1 blood test > "$tmp/profilecard-restored.test"
)
assert_exact "$tmp/profilecard-restored.check" "$tmp/check.expected" "profilecard restored blood check"
assert_exact "$tmp/profilecard-restored.test" "$tmp/profilecard-test.expected" "profilecard restored complete tests"

mkdir "$tmp/taskleaf-live"
(
    cd "$tmp/taskleaf-live"
    export TASKLEAF_FILE="$PWD/tasks.json"
    "$tmp/taskleaf" add Write the book > "$tmp/taskleaf-add-first.actual" 2> "$tmp/taskleaf-add-first.err"
    "$tmp/taskleaf" add Review > "$tmp/taskleaf-add-second.actual" 2> "$tmp/taskleaf-add-second.err"
    "$tmp/taskleaf" list > "$tmp/taskleaf-list-open.actual" 2> "$tmp/taskleaf-list-open.err"
    "$tmp/taskleaf" done 1 > "$tmp/taskleaf-done.actual" 2> "$tmp/taskleaf-done.err"
    "$tmp/taskleaf" summary > "$tmp/taskleaf-summary.actual" 2> "$tmp/taskleaf-summary.err"
    "$tmp/taskleaf" list > "$tmp/taskleaf-list-done.actual" 2> "$tmp/taskleaf-list-done.err"
    cp tasks.json "$tmp/taskleaf-before-error.json"

    status=0
    "$tmp/taskleaf" done nope > "$tmp/taskleaf-invalid-id.actual" 2> "$tmp/taskleaf-invalid-id.err" || status=$?
    assert_status "$status" 2 "taskleaf invalid identifier"
    assert_exact tasks.json "$tmp/taskleaf-before-error.json" "taskleaf invalid command preserves the store"
)
printf 'added 1: Write the book\n' > "$tmp/taskleaf-add-first.expected"
assert_exact "$tmp/taskleaf-add-first.actual" "$tmp/taskleaf-add-first.expected" "taskleaf first add"
assert_exact "$tmp/taskleaf-add-first.err" /dev/null "taskleaf first add stderr"
printf 'added 2: Review\n' > "$tmp/taskleaf-add-second.expected"
assert_exact "$tmp/taskleaf-add-second.actual" "$tmp/taskleaf-add-second.expected" "taskleaf second add"
assert_exact "$tmp/taskleaf-add-second.err" /dev/null "taskleaf second add stderr"
cat > "$tmp/taskleaf-list-open.expected" <<'EOF'
1 [ ] Write the book
2 [ ] Review
EOF
assert_exact "$tmp/taskleaf-list-open.actual" "$tmp/taskleaf-list-open.expected" "taskleaf open list"
assert_exact "$tmp/taskleaf-list-open.err" /dev/null "taskleaf open list stderr"
printf 'done 1: Write the book\n' > "$tmp/taskleaf-done.expected"
assert_exact "$tmp/taskleaf-done.actual" "$tmp/taskleaf-done.expected" "taskleaf completion"
assert_exact "$tmp/taskleaf-done.err" /dev/null "taskleaf completion stderr"
printf 'summary: 2 total, 1 done, 1 open\n' > "$tmp/taskleaf-summary.expected"
assert_exact "$tmp/taskleaf-summary.actual" "$tmp/taskleaf-summary.expected" "taskleaf summary"
assert_exact "$tmp/taskleaf-summary.err" /dev/null "taskleaf summary stderr"
cat > "$tmp/taskleaf-list-done.expected" <<'EOF'
1 [x] Write the book
2 [ ] Review
EOF
assert_exact "$tmp/taskleaf-list-done.actual" "$tmp/taskleaf-list-done.expected" "taskleaf completed list"
assert_exact "$tmp/taskleaf-list-done.err" /dev/null "taskleaf completed list stderr"
printf 'taskleaf: invalid task ID: nope\n' > "$tmp/taskleaf-invalid-id.expected"
assert_exact "$tmp/taskleaf-invalid-id.actual" /dev/null "taskleaf invalid identifier stdout"
assert_exact "$tmp/taskleaf-invalid-id.err" "$tmp/taskleaf-invalid-id.expected" "taskleaf invalid identifier stderr"
printf '[{"id":1,"title":"Write the book","done":true},{"id":2,"title":"Review","done":false}]' > "$tmp/taskleaf-store.expected"
assert_exact "$tmp/taskleaf-live/tasks.json" "$tmp/taskleaf-store.expected" "taskleaf JSON workflow store"

taskleaf="$tmp/taskleaf-sequence"
mkdir "$taskleaf"
cp "$tmp/work/taskleaf/"*.blood "$taskleaf/"
sed 's/if task.done {/if !task.done {/' \
    "$tmp/work/taskleaf/domain.blood" > "$taskleaf/domain.blood"
status=0
(cd "$taskleaf" && BLOOD_NO_VERDICT_CACHE=1 \
    blood test 'taskleaf.summary partitions every four-task completion state' \
    > "$tmp/taskleaf-summary-bug.log" 2>&1) || status=$?
assert_status "$status" 1 "taskleaf intentional summary failure"
assert_contains "$tmp/taskleaf-summary-bug.log" '4 != 0' "taskleaf reversed summary diagnostic"
assert_contains "$tmp/taskleaf-summary-bug.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "taskleaf summary failure summary"

cp "$tmp/work/taskleaf/"*.blood "$taskleaf/"
(
    cd "$taskleaf"
    BLOOD_NO_VERDICT_CACHE=1 blood test > "$tmp/taskleaf-restored.test"
    blood check > "$tmp/taskleaf-restored.check"
    "$tmp/taskleaf" > "$tmp/taskleaf-restored.run" 2> "$tmp/taskleaf-restored.err"
    TASKLEAF_FILE="$tmp/taskleaf-live/restored.json" "$tmp/taskleaf" add After fix > "$tmp/taskleaf-restored-add.actual" 2> "$tmp/taskleaf-restored-add.err"
)
assert_exact "$tmp/taskleaf-restored.test" "$tmp/taskleaf-test.expected" "taskleaf restored complete tests"
assert_exact "$tmp/taskleaf-restored.check" "$tmp/check.expected" "taskleaf restored blood check"
assert_exact "$tmp/taskleaf-restored.run" "$tmp/taskleaf-run.expected" "taskleaf restored live usage"
assert_exact "$tmp/taskleaf-restored.err" /dev/null "taskleaf restored usage stderr"
printf 'added 1: After fix\n' > "$tmp/taskleaf-restored-add.expected"
assert_exact "$tmp/taskleaf-restored-add.actual" "$tmp/taskleaf-restored-add.expected" "taskleaf sequential add after restoration"
assert_exact "$tmp/taskleaf-restored-add.err" /dev/null "taskleaf sequential add stderr"

wordworks="$tmp/wordworks-sequence"
mkdir "$wordworks"
cp "$tmp/work/wordworks/package.blood" "$wordworks/package.blood"
cp "$tmp/work/wordworks/main.blood" "$wordworks/main.blood"
cp "$tmp/work/wordworks/main_tests.blood" "$wordworks/main_tests.blood"
cp "$tmp/work/wordworks/native_tests.blood" "$wordworks/native_tests.blood"
cat >> "$wordworks/native_tests.blood" <<'EOF'

test "a task handle must be consumed" {
    provide { std.tasks.PoolTasks } {
        scope {
            let task = fork { words_in("one two") }
        }
    }
}
EOF
status=0
(cd "$wordworks" && blood check > "$tmp/wordworks-linear.log" 2>&1) || status=$?
assert_status "$status" 1 "wordworks unconsumed task diagnostic"
assert_contains "$tmp/wordworks-linear.log" '[access] rejected linear_not_consumed: linear value `task` must be consumed before scope exit' "wordworks linear task refusal"
assert_contains "$tmp/wordworks-linear.log" 'let task = fork { words_in("one two") }' "wordworks unconsumed task source"
cp "$tmp/work/wordworks/native_tests.blood" "$wordworks/native_tests.blood"
(
    cd "$wordworks"
    blood check > "$tmp/wordworks-restored.check"
    BLOOD_NO_VERDICT_CACHE=1 blood test --engine native native_tests.blood --timeout 10 > "$tmp/wordworks-restored-native.test"
)
assert_exact "$tmp/wordworks-restored.check" "$tmp/check.expected" "restored wordworks blood check"
assert_exact "$tmp/wordworks-restored-native.test" "$tmp/wordworks-native-test.expected" "restored wordworks native tests"

example="$tmp/work/getting-started"
(
    cd "$example"
    blood load . > /dev/null
    blood map --sig > "$tmp/map.actual"
    blood show --docs hello.main > "$tmp/show.actual"
)
cat > "$tmp/map.expected" <<'EOF'
main.blood:
  pub fn hello.greet() -> str
  pub fn hello.main() needs { std.sys.Stdio } fails { std.sys.IoError }
EOF
printf 'pub fn hello.main() needs { std.sys.Stdio } fails { std.sys.IoError }\n' > "$tmp/show.expected"
assert_exact "$tmp/map.actual" "$tmp/map.expected" "blood map"
assert_exact "$tmp/show.actual" "$tmp/show.expected" "blood show"

# Command-Line Tools: exercise store selection, frozen snapshots, and JSON in an existing package.
(
    cd "$example"
    blood --frozen check > "$tmp/cli-frozen.check"
    blood map --sig --json > "$tmp/cli-map-json.actual"
    blood map --sig --format=json > "$tmp/cli-map-format-json.actual"
    blood test --json > "$tmp/cli-test-json.actual"
    blood guide list --json > "$tmp/cli-guide-json.actual"
    blood show --callers hello.greet > "$tmp/cli-callers.actual"
    blood --db "$tmp/cli-reference-store" --store-branch review load . > "$tmp/cli-branch-load.actual"
    blood --db "$tmp/cli-reference-store" --store-branch review check > "$tmp/cli-branch-check.actual"

    status=0
    blood --db "$tmp/cli-reference-store" --store-branch other check \
        > "$tmp/cli-branch-mismatch.log" 2>&1 || status=$?
    assert_status "$status" 2 "mismatched store branch"
    status=0
    blood --db "$tmp/cli-reference-store" --store-branch review test \
        > "$tmp/cli-branch-test.log" 2>&1 || status=$?
    assert_status "$status" 2 "explicit test store branch"

    cp main.blood "$tmp/cli-reference-main.backup"
    sed 's/hello from hello/hello from CLI/g' "$tmp/cli-reference-main.backup" > main.blood
    status=0
    blood --frozen test > "$tmp/cli-frozen-changed.log" 2>&1 || status=$?
    assert_status "$status" 0 "frozen changed checkout"
    assert_contains "$tmp/cli-frozen-changed.log" 'passed=1' "frozen accepted snapshot test"
    cp "$tmp/cli-reference-main.backup" main.blood
)
assert_exact "$tmp/cli-frozen.check" "$tmp/check.expected" "unchanged frozen check"
assert_exact "$tmp/cli-map-json.actual" "$tmp/cli-map-format-json.actual" "JSON format aliases"
jq -e '.sigs | any(.name == "hello.main" and .file == "main.blood" and .kind == "fn")' \
    "$tmp/cli-map-json.actual" > /dev/null
jq -e '.exit_code == 0 and .ok == true and .picked == 1 and .failed == 0' \
    "$tmp/cli-test-json.actual" > /dev/null
jq -e '(.topics | any(.id == "std")) and (.topics | any(.id == "testing"))' \
    "$tmp/cli-guide-json.actual" > /dev/null
assert_contains "$tmp/cli-callers.actual" 'hello.main' "show callers definition"
printf 'ok: load\n' > "$tmp/cli-load.expected"
assert_exact "$tmp/cli-branch-load.actual" "$tmp/cli-load.expected" "explicit store branch load"
assert_exact "$tmp/cli-branch-check.actual" "$tmp/check.expected" "explicit store branch check"
assert_contains "$tmp/cli-branch-mismatch.log" 'error: this store belongs to another branch' "store branch ownership"
assert_contains "$tmp/cli-branch-test.log" 'test: --store-branch cannot be used with `test` because it tests a captured checkout on the default `main` store branch' "test store-branch limitation"
assert_contains "$tmp/cli-frozen-changed.log" 'ok listed=0' "frozen checkout consistency"

mkdir "$tmp/changed"
cp "$example/package.blood" "$tmp/changed/package.blood"
sed '/pub fn greet/,/^}/ s/hello from hello/hello from Blood/' \
    "$example/main.blood" > "$tmp/changed/main.blood"

if (cd "$tmp/changed" && blood test >"$tmp/failing.log" 2>&1); then
    echo "expected the changed greeting to fail its test" >&2
    exit 1
fi
assert_contains "$tmp/failing.log" '"hello from Blood' "changed-greeting diagnostic"
assert_contains "$tmp/failing.log" '" != "hello from hello' "original-expectation diagnostic"
assert_contains "$tmp/failing.log" 'listed=0 picked=1 executed=1 passed=0 failed=1 skipped=0 refused=0' "failed-test summary"

sed '/test "greets"/,/^}/ s/hello from hello/hello from Blood/' \
    "$tmp/changed/main.blood" > "$tmp/changed/main.fixed"
mv "$tmp/changed/main.fixed" "$tmp/changed/main.blood"
(
    cd "$tmp/changed"
    blood check > /dev/null
    blood lint > /dev/null
    blood test > "$tmp/changed.test"
    blood run > "$tmp/changed.run"
)
printf 'hello from Blood\n' > "$tmp/changed-run.expected"
assert_exact "$tmp/changed.test" "$tmp/test.expected" "fixed blood test"
assert_exact "$tmp/changed.run" "$tmp/changed-run.expected" "fixed blood run"

# Common Traps and Current Gaps: probe diagnostics and runtime behavior not covered above.
traps="$tmp/common-traps"
blood new "$traps" --name trap_probe > /dev/null
(
    cd "$traps"
    blood toolchain use 0.0.30 > /dev/null
)

trap_refusal() {
    local label=$1 expected=$2 status=0
    cat > "$traps/main.blood"
    (cd "$traps" && BLOOD_NO_VERDICT_CACHE=1 blood check > "$tmp/trap-$label.log" 2>&1) || status=$?
    assert_status "$status" 1 "trap probe $label refusal"
    assert_contains "$tmp/trap-$label.log" "$expected" "trap probe $label diagnostic"
}

trap_test() {
    local label=$1 expected_status=$2 expected=$3 status=0
    cat > "$traps/main.blood"
    (cd "$traps" && BLOOD_NO_VERDICT_CACHE=1 blood test --engine native -k probe \
        > "$tmp/trap-$label.log" 2>&1) || status=$?
    assert_status "$status" "$expected_status" "trap probe $label test"
    assert_contains "$tmp/trap-$label.log" "$expected" "trap probe $label output"
}

trap_refusal unbound-variant 'unbound_name: Some' <<'EOF'
namespace trap_probe
pub fn probe() {
    let value = Some(1)
}
EOF

trap_refusal block-comment '[load] rejected syntax_error: Blood has no `/*` block comments' <<'EOF'
namespace trap_probe
/* no block comments */
pub fn probe() {}
EOF

trap_refusal trailing-closure '[load] rejected syntax_error: trailing brace closure cannot be written unparenthesized in a condition' <<'EOF'
namespace trap_probe
pub fn probe() -> u64 {
    let values: Vec<u64> = [1]
    if values.filter { x => x > 0 }.len() > 0 {
        return 1
    }
    0
}
EOF

trap_refusal loop-arity 'loop_arity_mismatch' <<'EOF'
namespace trap_probe
pub fn probe() -> u64 {
    loop (i: u64 = 0, acc: u64 = 0) {
        if i > 2 { break acc }
        continue(i + 1)
    }
}
EOF

trap_refusal infinite-loop '[check] rejected infinite_loop_without_type' <<'EOF'
namespace trap_probe
pub fn probe() -> u64 {
    loop (i: u64 = 0) {
        continue(i + 1)
    }
}
EOF

trap_refusal moved-read-param 'moved_read_param: cannot move out of read parameter `s`' <<'EOF'
namespace trap_probe
pub fn probe(s: str) -> str {
    s
}
EOF

trap_refusal move-from-index '[check] rejected move_from_index' <<'EOF'
namespace trap_probe
pub fn probe() -> str {
    let values: Vec<str> = ["x"]
    move values[0]
}
EOF

trap_refusal region-escape 'region_escape_return: a slice or view leaves the `Arena` block' <<'EOF'
namespace trap_probe
pub fn probe() -> [u64] {
    provide { std.mem.Arena } {
        std.slice.new<u64>(2, 0)
    }
}
EOF

trap_refusal stored-closure '[check] unsupported closure: a closure or function can be stored or returned only as a `fn(T) -> R`, and only if it captures nothing' <<'EOF'
namespace trap_probe
pub fn probe() {
    let f = { (x: u64) -> u64 => x + 1 }
}
EOF

trap_refusal imports 'Blood has no `import`' <<'EOF'
namespace trap_probe
import std.text
pub fn probe() {}
EOF

trap_refusal as-cast 'Blood has no `as` cast operator' <<'EOF'
namespace trap_probe
pub fn probe() {
    let n = 1u64 as u8
}
EOF

trap_refusal vec-iter '[check] rejected dot_call: no method `.iter` on `std.Vec<u64>`' <<'EOF'
namespace trap_probe
pub fn probe(values: Vec<u64>) {
    values.iter()
}
EOF

trap_refusal map-iter '[check] rejected dot_call: no method `.iter` on `std.Map<u64, u64>`' <<'EOF'
namespace trap_probe
pub fn probe(values: Map<u64, u64>) {
    values.iter()
}
EOF

trap_refusal string-type '`String` is `str`' <<'EOF'
namespace trap_probe
pub fn probe(s: String) {}
EOF

trap_refusal substring-type 'unsupported word in this position: Substring' <<'EOF'
namespace trap_probe
pub fn probe(s: Substring) {}
EOF

trap_test integer-overflow 1 'blood trap: integer_overflow' <<'EOF'
namespace trap_probe
test "probe" {
    let n = std.num.parse_u64("18446744073709551615") ?? 0
    let _ = n + 1
}
EOF

trap_test signed-division-overflow 1 'blood trap: integer_overflow' <<'EOF'
namespace trap_probe
test "probe" {
    let min = std.num.parse_i64("-9223372036854775808") ?? 0
    let neg = std.num.parse_i64("-1") ?? 0
    let _ = min / neg
}
EOF

trap_test division-zero 1 'blood trap: division_by_zero' <<'EOF'
namespace trap_probe
test "probe" {
    let n = std.num.parse_u64("0") ?? 1
    let _ = 10u64 / n
}
EOF

trap_test shift-out-of-bounds 1 'blood trap: shift_out_of_bounds' <<'EOF'
namespace trap_probe
test "probe" {
    let n = std.num.parse_u64("64") ?? 0
    let _ = 1u64 << n
}
EOF

trap_test bounds 1 'blood trap: bounds_check' <<'EOF'
namespace trap_probe
test "probe" {
    let values: Vec<u64> = []
    let i = std.num.parse_u64("0") ?? 1
    let _ = values[i]
}
EOF

trap_test assertion 1 'blood failure: assert failed' <<'EOF'
namespace trap_probe
test "probe" {
    assert false
}
EOF

trap_test conversions 0 'passed=1 failed=0' <<'EOF'
namespace trap_probe
test "probe" {
    let signed: i64 = -4
    assert signed.to_u64() == 18446744073709551612
    let large = 1.0e300f64
    assert large.to_u64() == std.u64.MAX
    assert std.f64.NAN.to_u64() == 0
    let positive_fraction = 1.9f64
    assert positive_fraction.to_i64() == 1
    let negative_fraction = -1.9f64
    assert negative_fraction.to_i64() == -1
    let negative_large = -1.0e300f64
    assert negative_large.to_i64() == std.i64.MIN
    assert negative_large.to_u64() == 0
}
EOF

trap_test heap-budget 1 'blood trap: heap_budget_exceeded' <<'EOF'
namespace trap_probe
@budget(max_heap_allocs: 0)
fn allocate() {
    let values: Vec<u64> = [1]
    assert values.len() == 1
}
test "probe" {
    allocate()
}
EOF

cat > "$traps/main.blood" <<'EOF'
namespace trap_probe

pub struct Bad {}

impl Ord for Bad {
    fn cmp(a: Bad, b: Bad) -> Ordering {
        Bad.cmp(a, b)
    }
    fn unordered(v: Bad) -> bool {
        false
    }
}

pub fn constrained<T: Ord>(a: T, b: T) -> bool requires a < b {
    true
}
EOF
(
    cd "$traps"
    BLOOD_NO_VERDICT_CACHE=1 blood check > "$tmp/trap-totality-generic.log" 2>&1
)
assert_exact "$tmp/trap-totality-generic.log" "$tmp/check.expected" "generic totality check"
cat >> "$traps/main.blood" <<'EOF'

test "probe" {
    assert constrained(Bad {}, Bad {})
}
EOF
status=0
(cd "$traps" && BLOOD_NO_VERDICT_CACHE=1 blood test --engine native -k probe \
    > "$tmp/trap-totality-specialized.log" 2>&1) || status=$?
assert_status "$status" 2 "specialized totality refusal"
assert_contains "$tmp/trap-totality-specialized.log" 'totality_violation' "specialized totality diagnostic"

cat > "$traps/main.blood" <<'EOF'
namespace trap_probe

pub fn main() needs { std.sys.Stdio } {
    defer std.sys.Stdio.eprintln("deferred cleanup ran")
    errdefer std.sys.Stdio.eprintln("errdefer cleanup ran")
    let values: Vec<u64> = []
    let i = std.num.parse_u64("0") ?? 1
    let _ = values[i]
}
EOF
status=0
(cd "$traps" && BLOOD_NO_VERDICT_CACHE=1 blood run > "$tmp/trap-defer.log" 2>&1) || status=$?
assert_status "$status" 101 "trap skips defer process status"
assert_contains "$tmp/trap-defer.log" 'blood trap: bounds_check' "trap skips defer trap"
assert_not_contains "$tmp/trap-defer.log" 'deferred cleanup ran' "trap skips deferred cleanup"
assert_not_contains "$tmp/trap-defer.log" 'errdefer cleanup ran' "trap skips errdefer cleanup"

assert_contains "$tmp/guide-perf.actual" 'step_budget_exceeded' "step budget trap name"
assert_contains "$tmp/guide-perf.actual" 'buffer_copy_budget_exceeded' "buffer-copy budget trap name"
assert_contains "$tmp/guide-traps.actual" 'No guaranteed tail calls' "tail-call guarantee gap"

mdbook build
if grep -R -F --include='*.html' '../../examples/' book > "$tmp/generated-example-links.actual"; then
    cat "$tmp/generated-example-links.actual" >&2
    printf 'generated HTML contains relative example links outside the book output\n' >&2
    exit 1
fi
lychee --offline --no-progress 'src/**/*.md' README.md PLAN.md CONTRIBUTING.md

echo "all Blood Book checks passed"
