#!/usr/bin/env bash
# Reproduces both findings from scratch. Usage: bash run.sh
# Needs Linux, git, a C compiler and Rust (https://rustup.rs). Lean is not needed.
# Everything goes into work/: delete that folder to clean up.
set -euo pipefail
cd "$(dirname "$0")"

FORMAL_MATH=6bb031d7ecd6f25331359cd20e5d4333f389da9b   # anthropics/formal-math, 2 December 2026
NANODA_OLD=68d5ca9db226849b41a6fff59d796ff19d0a8840    # 4 March 2026, the default in formal-math's CI
NANODA_NEW=0da9f98feadd3a0a2ef4b3dbcf52a298a6fef929    # 7 November 2026
ARENA=df9e3c72f95ce3c13b226d4839d717681f586987         # leanprover/lean-kernel-arena

for tool in git cargo cc; do
  command -v "$tool" >/dev/null || { echo "missing: $tool" >&2; exit 1; }
done
mkdir -p work
cd work

fetch() {  # url directory commit
  [ -d "$2" ] || git clone --quiet --filter=blob:none --no-checkout "$1" "$2"
}

echo "== 1. zeta23's landrun wrapper"
fetch https://github.com/anthropics/formal-math formal-math
git -C formal-math sparse-checkout set zeta23/scripts zeta23/test
git -C formal-math checkout --quiet "$FORMAL_MATH"
{
  echo '$ landrun-wrapper.sh --best-effort --ro / -- true'
  PALOMAR_LANDRUN_BIN=/bin/echo bash formal-math/zeta23/scripts/landrun-wrapper.sh --best-effort --ro / -- true 2>&1 \
    && echo "exit 0" || echo "exit $?"
  echo '$ landrun_wrapper_test.sh'
  bash formal-math/zeta23/test/landrun_wrapper_test.sh 2>&1 && echo "exit 0" || echo "exit $?"
} | tee wrapper.txt

echo
echo "== 2. NanoDa on the static exports that a checker must reject"
build() {  # url directory commit
  [ -x "nanoda-$2" ] && return
  fetch "$1" "src-$2"
  git -C "src-$2" checkout --quiet "$3"
  cargo build --release --locked --quiet --manifest-path "src-$2/Cargo.toml"
  cp "src-$2/target/release/nanoda_bin" "nanoda-$2"
  rm -rf "src-$2/target"   # about 65 MB per version
}
build https://github.com/robsimmons/nanoda_lib old "$NANODA_OLD"
build https://github.com/ammkrn/nanoda_lib new "$NANODA_NEW"
fetch https://github.com/leanprover/lean-kernel-arena arena
git -C arena checkout --quiet "$ARENA"

# The configuration that Comparator 75c730e writes for NanoDa.
cat > config.json <<'EOF'
{"use_stdin": true,
 "permitted_axioms": ["propext", "Quot.sound", "Classical.choice"],
 "unpermitted_axiom_hard_error": true,
 "nat_extension": true, "string_extension": true}
EOF

grep -rl '^outcome: reject' arena/tests --include='*.yaml' | LC_ALL=C sort | while read -r card; do
  file=$(sed -n 's/^file: *//p' "$card")
  [ -n "$file" ] || continue          # tests without a static export need Lean to build
  for version in old new; do
    if "./nanoda-$version" config.json < "arena/$file" >/dev/null 2>&1; then verdict=ACCEPTS; else verdict=rejects; fi
    echo "$version $verdict $file"
  done
done > nanoda.txt
grep ACCEPTS nanoda.txt || true
for version in old new; do
  echo "$version: $(grep -c "^$version ACCEPTS" nanoda.txt || true) of $(grep -c "^$version " nanoda.txt) wrongly accepted"
done

echo
if diff -q wrapper.txt ../expected/wrapper.txt >/dev/null && diff -q nanoda.txt ../expected/nanoda.txt >/dev/null; then
  echo "Same results as in expected/."
else
  echo "Results differ from expected/: compare with  diff -r work expected"
  exit 1
fi
