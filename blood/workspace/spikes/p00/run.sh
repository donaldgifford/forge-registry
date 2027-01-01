#!/usr/bin/env bash
#
# P00: toolchain baseline. See README.md.
#
# Builds the two-member workspace from two clean compiler databases, runs it
# in both profiles, and checks four negative controls. Prints an environment
# report and one RESULT line. Exits non-zero unless every expectation holds.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HERE
ROOT="$(cd "${HERE}/../.." && pwd)"
readonly ROOT
readonly EXPECT_OUT="hello from helper"
readonly EXPECT_TESTS="executed=2 passed=2 failed=0"

WORK="$(mktemp -d)"
readonly WORK
trap 'rm -rf "${WORK}"' EXIT

failures=0

note() { printf '%s\n' "$*"; }

expect() {
  # expect DESCRIPTION WANT GOT
  if [[ "$2" == "$3" ]]; then
    note "  ok    $1"
  else
    note "  FAIL  $1: want '$2' got '$3'"
    failures=$((failures + 1))
  fi
}

# Edits FILE with a sed expression. `sed -i` takes different arguments on
# Linux and macOS, so this writes a copy and moves it back.
edit() {
  sed -e "$2" "$1" >"$1.new"
  mv "$1.new" "$1"
}

# SHA-256 of a file, with whichever tool the machine has.
digest() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum <"$1" | cut -d' ' -f1
  else
    shasum -a 256 <"$1" | cut -d' ' -f1
  fi
}

# Prints nonzero or zero for an exit status.
outcome() {
  if [[ "$1" -ne 0 ]]; then echo nonzero; else echo zero; fi
}

report_environment() {
  note "== environment"
  note "  machine: $(uname -sm)"
  note "  kernel:  $(uname -r)"
  note "  blood:   $(cd "${HERE}/ws" && blood --version)"
  note "  cc:      $(cc --version | head -n 1)"
}

# Run the full positive path against one fresh database.
build_once() {
  local n="$1"
  local db="${WORK}/db${n}"
  local ws="${WORK}/ws${n}"
  local out rc=0
  cp -R "${HERE}/ws" "${ws}"
  note "== clean build ${n}"

  (cd "${ws}" && blood --db "${db}" check >/dev/null) || rc=$?
  expect "check" "0" "${rc}"

  out="$(cd "${ws}" && blood --db "${db}" test 2>&1 | tail -n 1)"
  expect "test dev counts" "${EXPECT_TESTS}" \
    "$(grep -oE 'executed=[0-9]+ passed=[0-9]+ failed=[0-9]+' <<<"${out}")"

  out="$(cd "${ws}" && blood --db "${db}" test --release 2>&1 | tail -n 1)"
  expect "test release counts" "${EXPECT_TESTS}" \
    "$(grep -oE 'executed=[0-9]+ passed=[0-9]+ failed=[0-9]+' <<<"${out}")"

  expect "run dev" "${EXPECT_OUT}" \
    "$(cd "${ws}/app" && blood --db "${db}" run 2>/dev/null)"
  expect "run release" "${EXPECT_OUT}" \
    "$(cd "${ws}/app" && blood --db "${db}" run --release 2>/dev/null)"

  # Both builds write a file named `app`. On macOS the linker signs a binary
  # with an identifier taken from its file name, so two names give two hashes.
  mkdir -p "${WORK}/out${n}"
  (cd "${ws}" && blood --db "${db}" build app.main -o "${WORK}/out${n}/app" >/dev/null)
  expect "built binary" "${EXPECT_OUT}" "$("${WORK}/out${n}/app")"

  expect "depcheck" "depcheck: ok" \
    "$(bash "${ROOT}/tools/depcheck/depcheck.sh" "${ws}" "${ws}/allowed-deps.txt" "${db}" 2>&1)"
}

# Each negative control must be rejected by the named step.
negative_controls() {
  note "== negative controls"
  local ws rc

  ws="${WORK}/neg-missing"
  cp -R "${HERE}/ws" "${ws}"
  edit "${ws}/app/package.blood" 's/Dep { name: "helper" }/Dep { name: "missing" }/'
  rc=0
  (cd "${ws}" && blood --db "${WORK}/dbn1" check >/dev/null 2>&1) || rc=$?
  expect "missing dependency fails check" "nonzero" "$(outcome "${rc}")"

  ws="${WORK}/neg-assert"
  cp -R "${HERE}/ws" "${ws}"
  edit "${ws}/helper/lib.blood" 's/assert greet() == /assert greet() != /'
  rc=0
  (cd "${ws}" && blood --db "${WORK}/dbn2" test >/dev/null 2>&1) || rc=$?
  expect "failing assertion fails test" "nonzero" "$(outcome "${rc}")"

  # An undeclared use of a workspace member. The compiler refuses it, and
  # depcheck refuses it too once nothing is allowed.
  ws="${WORK}/neg-undeclared"
  cp -R "${HERE}/ws" "${ws}"
  edit "${ws}/app/package.blood" '/deps: \[Dep { name: "helper" }\]/d'
  : >"${ws}/allowed-deps.txt"
  rc=0
  (cd "${ws}" && blood --db "${WORK}/dbn3" check >/dev/null 2>&1) || rc=$?
  expect "undeclared dependency fails check" "nonzero" "$(outcome "${rc}")"
  rc=0
  bash "${ROOT}/tools/depcheck/depcheck.sh" "${ws}" "${ws}/allowed-deps.txt" "${WORK}/dbn3" >/dev/null 2>&1 || rc=$?
  expect "undeclared dependency fails depcheck" "nonzero" "$(outcome "${rc}")"

  # A package outside any workspace cannot reach a sibling at all.
  ws="${WORK}/neg-solo"
  cp -R "${HERE}/ws/app" "${ws}"
  edit "${ws}/package.blood" '/deps: \[Dep { name: "helper" }\]/d'
  rc=0
  (cd "${ws}" && blood --db "${WORK}/dbn4" check >/dev/null 2>&1) || rc=$?
  expect "standalone package cannot reach helper" "nonzero" "$(outcome "${rc}")"
}

main() {
  report_environment
  build_once 1
  build_once 2
  expect "both binaries identical" "$(digest "${WORK}/out1/app")" "$(digest "${WORK}/out2/app")"
  negative_controls
  if [[ "${failures}" -eq 0 ]]; then
    note "RESULT P00 PASS"
  else
    note "RESULT P00 FAIL (${failures})"
    return 1
  fi
}

main "$@"
