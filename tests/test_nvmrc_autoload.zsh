#!/usr/bin/env zsh
# Tests for zsh/nvmrc-autoload.zsh
# Run with: zsh tests/test_nvmrc_autoload.zsh

set -u
SCRIPT_DIR="${0:A:h}"
TARGET="$SCRIPT_DIR/../zsh/nvmrc-autoload.zsh"

pass_count=0
fail_count=0

assert_eq() {
  local desc="$1" expected="$2" actual="$3"
  if [ "$expected" = "$actual" ]; then
    pass_count=$((pass_count + 1))
    print "ok - $desc"
  else
    fail_count=$((fail_count + 1))
    print "not ok - $desc (expected: '$expected', got: '$actual')"
  fi
}

# Each test runs in a fresh subshell with a throwaway NVM_DIR on disk, so no
# mocking is needed: the script only reads .nvmrc, $NVM_DIR/alias/default and
# the version dirs. $versions is a space-separated list of installed versions.
# $body runs in $root/work before the script is sourced.
run_test() {
  local versions="$1" body="$2"
  local f=$(mktemp)
  cat > $f <<EOF
set -u
root=\$(mktemp -d)
export NVM_DIR=\$root/nvm
mkdir -p \$NVM_DIR/alias
for v in $versions; do mkdir -p \$NVM_DIR/versions/node/\$v/bin; done
mkdir -p \$root/work/sub
cd \$root/work
EOF
  print -r -- "$body" >> $f
  cat >> $f <<'EOF'
source TARGET_PATH
print ---STATE---
# Only the version names matter; the temp root differs on every run.
print "NVM_BIN=${NVM_BIN:+${NVM_BIN:h:t}}"
print "PATH1=${path[1]:h:t}"
nodebins=(${(M)path:#$NVM_DIR/versions/node/*/bin})
print "NODEBINS=${#nodebins}"
rm -rf $root
EOF
  sed -i '' "s|TARGET_PATH|'$TARGET'|" $f
  zsh $f 2>&1
  rm -f $f
}

field() { print -r -- "$1" | grep "^$2=" | cut -d= -f2- }

# 1. .nvmrc in the current dir picks that version and puts it first on PATH.
out=$(run_test "v18.20.0 v20.1.0" 'echo 18 > .nvmrc')
assert_eq "resolves major to installed version" "v18.20.0" "$(field "$out" PATH1)"
assert_eq "exports NVM_BIN" "v18.20.0" "$(field "$out" NVM_BIN)"

# 2. A major with several installs picks the newest, like nvm does.
out=$(run_test "v18.1.0 v18.9.0 v18.20.0" 'echo 18 > .nvmrc')
assert_eq "picks newest patch for a major" "v18.20.0" "$(field "$out" PATH1)"

# 3. .nvmrc is found by walking up from the current dir.
out=$(run_test "v18.20.0" 'echo 18 > .nvmrc; cd sub')
assert_eq "finds .nvmrc in a parent dir" "v18.20.0" "$(field "$out" PATH1)"

# 4. No .nvmrc anywhere -> fall back to the nvm default alias.
out=$(run_test "v18.20.0 v20.1.0" 'echo 20 > $NVM_DIR/alias/default')
assert_eq "falls back to default alias" "v20.1.0" "$(field "$out" PATH1)"

# 5. An exact version in .nvmrc is used as-is.
out=$(run_test "v18.20.0 v20.1.0" 'echo v20.1.0 > .nvmrc')
assert_eq "accepts an exact version" "v20.1.0" "$(field "$out" PATH1)"

# 6. Requested version not installed -> warn and leave PATH alone.
out=$(run_test "v18.20.0" 'echo 22 > .nvmrc')
assert_eq "warns about the missing version" "1" "$(print -r -- "$out" | grep -c 'nvm: 22 not installed')"
assert_eq "leaves PATH untouched" "0" "$(field "$out" NODEBINS)"

# 7. Switching versions replaces the old bin instead of stacking entries.
out=$(run_test "v18.20.0 v20.1.0" '
echo 18 > .nvmrc
path=($NVM_DIR/versions/node/v20.1.0/bin $path)')
assert_eq "switches to the new version" "v18.20.0" "$(field "$out" PATH1)"
assert_eq "no stale bin left on PATH" "1" "$(field "$out" NODEBINS)"

print "\n$pass_count passed, $fail_count failed"
[ "$fail_count" -eq 0 ]
