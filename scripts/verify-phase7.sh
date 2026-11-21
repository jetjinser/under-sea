#!/usr/bin/env bash
# Phase 7 unified functional verification matrix for the under-sea Guix tree.
#
# Resolves each component's store output with the pinned channel and runs
# focused CLI and functional smoke checks.
# Prints a PASS/FAIL/SKIP table; exits non-zero if any check fails.
# Set VERIFY_SUBSTITUTE_URLS to
# override the configured substitute servers for this matrix.  Set
# VERIFY_PHASE7_SKIP_AGENT_BROWSER=1 to skip the agent-browser matrix.
set -u
set -o pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
cd "$ROOT"
. "$ROOT/scripts/verify-common.sh"

GVX=(guix time-machine -C channels.scm --)
SUBSTITUTE_FLAGS=()
if [ -n "${VERIFY_SUBSTITUTE_URLS:-}" ]; then
  SUBSTITUTE_FLAGS=(--substitute-urls="$VERIFY_SUBSTITUTE_URLS")
fi
pass=0; fail=0; skip=0
declare -a rows
VERIFY_TMP="$(mktemp -d "${TMPDIR:-/tmp}/verify-phase7.XXXXXX")"
trap 'rm -rf -- "$VERIFY_TMP"' EXIT

resolve() {
  local expression="$1" output path
  printf 'RESOLVE %s\n' "$expression" >&2
  if ! output=$("${GVX[@]}" build "${SUBSTITUTE_FLAGS[@]}" \
      -L "$ROOT/modules" -e "$expression" 2> >(tee /dev/stderr)); then
    printf 'FAIL    resolve %s\n' "$expression" >&2
    return 1
  fi
  if ! path="$(printf '%s\n' "$output" | verify_store_path_from_output)"; then
    printf 'FAIL    resolve %s (could not identify store output path)\n' "$expression" >&2
    printf '%s\n' "$output" >&2
    return 1
  fi
  printf 'READY   %s\n' "$path" >&2
  printf '%s\n' "$path"
}

check() { # name cmd...
  local name="$1"; shift
  printf 'CHECK   %s\n' "$name" >&2
  if "$@" >"$VERIFY_TMP/check.out" 2>&1; then
    rows+=("PASS|$name"); pass=$((pass+1))
    printf 'PASS    %s\n' "$name" >&2
  else
    rows+=("FAIL|$name: $(tail -1 "$VERIFY_TMP/check.out")"); fail=$((fail+1))
    printf 'FAIL    %s\n' "$name" >&2
    tail -n 30 "$VERIFY_TMP/check.out" >&2
  fi
}

skip() { rows+=("SKIP|$1: $2"); skip=$((skip+1)); }

# --- agent-browser ---
if [ "${VERIFY_PHASE7_SKIP_AGENT_BROWSER:-0}" = 1 ]; then
  skip "agent-browser matrix" "VERIFY_PHASE7_SKIP_AGENT_BROWSER=1"
else
  AB="$(resolve '(@ (under-sea packages agent-browser) agent-browser)')"
  if [ -n "$AB" ]; then
    check "agent-browser version" "$AB/bin/agent-browser" --version
  fi
fi

# --- sing-box ---
SB="$(resolve '(@ (under-sea packages sing-box) sing-box)')"
if [ -n "$SB" ]; then
  printf '{"endpoints":[{"type":"tailscale","tag":"t","state_directory":"/tmp/ts"}]}' > "$VERIFY_TMP/phase7-ts.json"
  check "sing-box tailscale check" "$SB/bin/sing-box" check -c "$VERIFY_TMP/phase7-ts.json"
fi

# --- dae ---
DAE="$(resolve '(@ (under-sea packages dae) dae)')"
[ -n "$DAE" ] && check "dae version" "$DAE/bin/dae" --version

# --- codex ---
CX="$(resolve '(@ (under-sea packages codex) codex)')"
[ -n "$CX" ] && check "codex version" "$CX/bin/codex" --version

# --- seafile ---
SF="$(resolve '(@ (under-sea packages seafile) seafile)')"
[ -n "$SF" ] && check "seafile cli" "$SF/bin/seaf-cli" --help

# --- seafile-server ---
SFS="$(resolve '(@ (under-sea packages seafile-server) seafile-server)')"
[ -n "$SFS" ] && check "seafile-server" test -x "$SFS/bin/seaf-server"

# --- rea ---
REA="$(resolve '(@ (under-sea packages rea) rea)')"
[ -n "$REA" ] && check "rea version" "$REA/bin/rea" --version

# --- seaweedfs ---
SW="$(resolve '(@ (under-sea packages seaweedfs) seaweedfs)')"
[ -n "$SW" ] && check "seaweedfs version" "$SW/bin/weed" version
SWR="$(resolve '(@ (under-sea packages seaweedfs) seaweedfs-rocksdb)')"
[ -n "$SWR" ] && check "seaweedfs rocksdb store" \
  bash -c "\"$SWR/bin/weed\" filer --help 2>&1 | grep -q rocksdb"
SWF="$(resolve '(@ (under-sea packages seaweedfs) seaweedfs-full)')"
[ -n "$SWF" ] && check "seaweedfs full stores" \
  bash -c "for s in rocksdb sqlite tikv ydb tarantool; do \"$SWF/bin/weed\" filer --help 2>&1 | grep -q \"\$s\" || exit 1; done"

# --- marimo ---
MAR="$(resolve '(@ (under-sea packages marimo) marimo)')"
[ -n "$MAR" ] && check "marimo help" "$MAR/bin/marimo" --help
MARX="$(resolve '(@ (under-sea packages marimo) marimo-with-extras)')"
[ -n "$MARX" ] && check "marimo extras help" "$MARX/bin/marimo" --help

# --- opencode ---
OC1="$(resolve '(@ (under-sea packages opencode-v1) opencode-v1)')"
[ -n "$OC1" ] && check "opencode v1 version" "$OC1/bin/opencode-v1" --version
OC2="$(resolve '(@ (under-sea packages opencode-v2) opencode-v2)')"
[ -n "$OC2" ] && check "opencode v2 version" "$OC2/bin/opencode-v2" --version

# --- pi + standalone ---
PI="$(resolve '(@ (under-sea packages pi) pi)')"
[ -n "$PI" ] && check "pi version" "$PI/bin/pi" --version
PIS="$(resolve '(@ (under-sea packages pi) pi-standalone)')"
[ -n "$PIS" ] && check "pi-standalone version" "$PIS/bin/pi" --version

# --- kilocode ---
KC="$(resolve '(@ (under-sea packages kilocode) kilocode)')"
if [ -n "$KC" ]; then
  check "kilocode version" "$KC/bin/kilo" --version
  check "kilocode completion" "$KC/bin/kilo" completion bash
fi

# --- ghidra ---
GH="$(resolve '(@ (under-sea packages ghidra) ghidra)')"
if [ -n "$GH" ]; then
  check "ghidra headless" sh -c "'$GH/bin/analyzeHeadless' 2>&1 | grep -q 'Headless Analyzer Usage'"
fi

# --- strata ---
ST="$(resolve '(@ (under-sea packages strata) strata)')"
if [ -n "$ST" ]; then
  check "strata device help" "$ST/bin/strata-device" --help
fi

# --- strata-cuda ---
STC="$(resolve '(@ (under-sea packages strata) strata-cuda)')"
if [ -n "$STC" ]; then
  check "strata-cuda device help" "$STC/bin/strata-device" --help
fi

# --- qwenimage-ncnn-vulkan ---
QIV="$(resolve '(@ (under-sea packages qwenimage-ncnn-vulkan) qwenimage-ncnn-vulkan)')"
if [ -n "$QIV" ]; then
  check "qwenimage vulkan-loader wrapper" grep -q "vulkan-loader" "$QIV/bin/qwenimage-ncnn-vulkan"
  check "qwenimage CLI help" "$QIV/bin/qwenimage-ncnn-vulkan" -h
# --- bun ---
BUN="$(resolve '(@ (under-sea packages bun) bun-bootstrap)')"
[ -n "$BUN" ] && check "bun version" "$BUN/bin/bun" --version

# --- ivy ---
IVY="$(resolve '(@ (under-sea packages ivy) python-ms-ivy)')"
if [ -n "$IVY" ]; then
  FIXTURE="$ROOT/scripts/fixtures/ivy-array.ivy"
  check "ivy_check passes upstream array example" \
    sh -c "'$IVY/bin/ivy_check' '$FIXTURE' 2>&1 | grep -q '^OK'"
fi

echo "=== Phase 7 verification ==="
for r in "${rows[@]}"; do printf '%-6s %s\n' "${r%%|*}" "${r#*|}"; done
echo "--- pass=$pass fail=$fail skip=$skip ---"
exit $((fail != 0))
