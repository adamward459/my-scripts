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

# Each test runs in a fresh subshell so mocked functions/state never leak.
run_test() {
  local desc="$1" body="$2"
  local out
  out="$(zsh -c "
    CALL_LOG=\$(mktemp)
    log_call() { print \"\$*\" >> \"\$CALL_LOG\"; }

    # --- mocks for the nvm ecosystem, defined before sourcing the target ---
    nvm_find_nvmrc() { echo \"\$MOCK_NVMRC_PATH\"; }
    nvm() {
      log_call \"nvm \$*\"
      case \"\$1\" in
        version)
          if [ \"\$2\" = default ]; then
            echo \"\$MOCK_DEFAULT_VERSION\"
          elif [ -n \"\${2:-}\" ]; then
            echo \"\$MOCK_RESOLVED_VERSION\"
          else
            echo \"\$MOCK_CURRENT_VERSION\"
          fi
          ;;
        install|use) : ;;
      esac
    }

    $body

    source '$TARGET' >/dev/null 2>&1
    : > \"\$CALL_LOG\"  # discard the source-time auto-invocation, count only this explicit call
    load-nvmrc

    unfunction cat 2>/dev/null
    echo \"---CALLS---\"
    command cat \"\$CALL_LOG\"
    rm -f \"\$CALL_LOG\"
  " 2>&1)"
  echo "$out"
}

# 1. .nvmrc present, resolved version not installed -> should install
out=$(run_test "install when version missing" "
  MOCK_NVMRC_PATH=/tmp/fake/.nvmrc
  MOCK_RESOLVED_VERSION=N/A
  MOCK_CURRENT_VERSION=v18.0.0
  echo 18 > /tmp/fake_nvmrc_content 2>/dev/null
  cat() { echo 18; }
")
assert_eq "install invoked" "1" "$(echo "$out" | grep -c 'nvm install')"
assert_eq "use not invoked" "0" "$(echo "$out" | grep -c 'nvm use$')"

# 2. .nvmrc present, resolved version differs from current -> should use
out=$(run_test "switch when version differs" "
  MOCK_NVMRC_PATH=/tmp/fake/.nvmrc
  MOCK_RESOLVED_VERSION=v20.0.0
  MOCK_CURRENT_VERSION=v18.0.0
  cat() { echo 20; }
")
assert_eq "use invoked" "1" "$(echo "$out" | grep -c 'nvm use$')"
assert_eq "install not invoked" "0" "$(echo "$out" | grep -c 'nvm install')"

# 3. .nvmrc present, resolved version matches current -> no-op
out=$(run_test "no-op when version already active" "
  MOCK_NVMRC_PATH=/tmp/fake/.nvmrc
  MOCK_RESOLVED_VERSION=v18.0.0
  MOCK_CURRENT_VERSION=v18.0.0
  cat() { echo 18; }
")
assert_eq "use not invoked" "0" "$(echo "$out" | grep -c 'nvm use$')"
assert_eq "install not invoked" "0" "$(echo "$out" | grep -c 'nvm install')"

# 4. No .nvmrc here, but OLDPWD had one and current != default -> revert to default
out=$(run_test "revert to default leaving nvmrc dir" "
  MOCK_NVMRC_PATH=
  MOCK_CURRENT_VERSION=v20.0.0
  MOCK_DEFAULT_VERSION=v18.0.0
  nvm_find_nvmrc() {
    if [ \"\$PWD\" = \"\$OLDPWD\" ]; then echo /tmp/fake/.nvmrc; else echo ''; fi
  }
  export OLDPWD=/tmp/fake
")
assert_eq "reverts to default" "1" "$(echo "$out" | grep -c 'nvm use default')"

# 5. No .nvmrc anywhere -> no-op
out=$(run_test "no-op with no nvmrc anywhere" "
  MOCK_NVMRC_PATH=
  MOCK_CURRENT_VERSION=v20.0.0
  MOCK_DEFAULT_VERSION=v20.0.0
  export OLDPWD=/tmp/nowhere
")
assert_eq "no nvm use/install calls" "0" "$(echo "$out" | grep -cE 'nvm (use|install)')"

print "\n$pass_count passed, $fail_count failed"
[ "$fail_count" -eq 0 ]
