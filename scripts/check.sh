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
    if ! grep -Fq "$text" "$actual"; then
        cat "$actual" >&2
        printf 'missing expected %s text: %s\n' "$label" "$text" >&2
        exit 1
    fi
}

mkdir "$tmp/fresh"
blood new "$tmp/fresh/hello" > /dev/null
(
    cd "$tmp/fresh/hello"
    blood toolchain use 0.0.22 > /dev/null
)
assert_exact "$tmp/fresh/hello/package.blood" examples/getting-started/package.blood "generated package.blood"
assert_exact "$tmp/fresh/hello/main.blood" examples/getting-started/main.blood "generated main.blood"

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
        blood check > "$tmp/$name.check"
        blood lint > "$tmp/$name.lint"
        blood test > "$tmp/$name.test"
        blood build -o "$tmp/$name"
        blood run > "$tmp/$name.run"
    )
done

printf 'ok: check\n' > "$tmp/check.expected"
printf 'ok: 0 lint findings\n' > "$tmp/lint.expected"
printf 'ok listed=0 picked=1 executed=1 passed=1 failed=0 skipped=0 refused=0\n' > "$tmp/test.expected"
printf 'hello from hello\n' > "$tmp/run.expected"
assert_exact "$tmp/getting-started.check" "$tmp/check.expected" "blood check"
assert_exact "$tmp/getting-started.lint" "$tmp/lint.expected" "blood lint"
assert_exact "$tmp/getting-started.test" "$tmp/test.expected" "blood test"
assert_exact "$tmp/getting-started.run" "$tmp/run.expected" "blood run"

example="$tmp/work/getting-started"
(
    cd "$example"
    blood load . > /dev/null
    blood map --sig > "$tmp/map.actual"
    blood show --docs hello.main > "$tmp/show.actual"
)
cat > "$tmp/map.expected" <<'EOF'
main.blood:
  pub fn greet() -> str
  pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError }
EOF
printf 'pub fn main() needs { std.sys.Stdio } fails { std.sys.IoError }\n' > "$tmp/show.expected"
assert_exact "$tmp/map.actual" "$tmp/map.expected" "blood map"
assert_exact "$tmp/show.actual" "$tmp/show.expected" "blood show"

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

mdbook build
lychee --offline --no-progress 'src/**/*.md' README.md PLAN.md CONTRIBUTING.md

echo "all Blood Book checks passed"
