#!/usr/bin/env bash
#
# Package gate: everything `just test-pkg` checks for the packages under pkg/
# and the programs under examples/.
#
#   1. Every test passes in the development and release profiles.
#   2. No package uses a package that tests/allowed-deps.txt does not list.
#   3. Each misuse case under tests/refused/PACKAGE is rejected by the
#      compiler with the diagnostic its cases.txt names.
#   4. Each planted defect in tests/defects.txt makes the tests fail. A
#      defect the tests accept means the tests do not cover it.
#   5. Each example with an expected.txt prints it, in both profiles.
#
# Every step works on a copy of the workspace in a scratch directory, with its
# own compiler database, so nothing here touches the checkout or the user-wide
# cache. The toolchain pin is read from workspace.blood and never written
# here, so a Blood upgrade does not have to edit this file.
#
# A package under pkg/ is named by its directory: pkg/foo holds package foo.

set -euo pipefail

HERE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
readonly HERE
ROOT="$(cd "${HERE}/.." && pwd)"
readonly ROOT

# Seconds one test run may take, where `timeout` exists. A planted defect can
# make a test loop for ever.
readonly LIMIT=300

WORK="$(mktemp -d)"
readonly WORK
trap 'rm -rf "${WORK}"' EXIT

failures=0

note() { printf '%s\n' "$*"; }

ok() { note "  ok    $1"; }

bad() {
  note "  FAIL  $1"
  failures=$((failures + 1))
}

# Runs a command under LIMIT. Stock macOS has no `timeout`, so without one the
# command runs unlimited.
limited() {
  if command -v timeout >/dev/null 2>&1; then
    timeout "${LIMIT}" "$@"
  else
    "$@"
  fi
}

# The compiler version that workspace.blood pins.
pin() {
  sed -n 's/^ *toolchain: *"\([^"]*\)".*/\1/p' "${ROOT}/workspace.blood" | head -n 1
}

# The package directories under pkg/, one per line.
packages() {
  local dir
  for dir in "${ROOT}"/pkg/*/; do
    [[ -f "${dir}package.blood" ]] || continue
    basename "${dir}"
  done
}

# Copies the workspace, without spikes or documents, into a fresh directory.
stage() {
  local dir="${WORK}/$1" part
  mkdir -p "${dir}/tests"
  cp "${ROOT}/workspace.blood" "${dir}/"
  for part in pkg examples tests/conformance; do
    if [[ -d "${ROOT}/${part}" ]]; then
      cp -R "${ROOT}/${part}" "${dir}/${part}"
    fi
  done
  printf '%s' "${dir}"
}

# Runs the tests in a directory and prints the summary line's counts.
counts() {
  local dir="$1"
  shift
  local out status=0
  out="$(cd "${dir}" && limited blood --db "${dir}.db" test "$@" 2>&1)" || status=$?
  if [[ "${status}" -eq 124 ]]; then
    printf 'hung'
    return
  fi
  grep -oE 'picked=[0-9]+ executed=[0-9]+ passed=[0-9]+ failed=[0-9]+ skipped=[0-9]+ refused=[0-9]+' <<<"${out}" | tail -n 1 || true
}

all_passed() {
  local picked executed passed
  picked="$(grep -oE 'picked=[0-9]+' <<<"$1" | cut -d= -f2)"
  executed="$(grep -oE 'executed=[0-9]+' <<<"$1" | cut -d= -f2)"
  passed="$(grep -oE 'passed=[0-9]+' <<<"$1" | cut -d= -f2)"
  [[ -n "${picked}" && "${picked}" -gt 0 && "${picked}" == "${executed}" && "${executed}" == "${passed}" ]]
}

run_tests() {
  local dir got profile
  note "== tests"
  dir="$(stage tests)"
  for profile in dev release; do
    if [[ "${profile}" == release ]]; then
      got="$(counts "${dir}" --release)"
    else
      got="$(counts "${dir}")"
    fi
    if all_passed "${got}"; then ok "${profile}: ${got}"; else bad "${profile}: ${got:-no summary}"; fi
  done
}

run_depcheck() {
  local dir
  note "== dependencies"
  dir="$(stage deps)"
  if bash "${ROOT}/tools/depcheck/depcheck.sh" "${dir}" "${HERE}/allowed-deps.txt" "${dir}.db"; then
    ok "every dependency is in tests/allowed-deps.txt"
  else
    bad "a dependency is not allowed"
    return
  fi
  # Control: with nothing allowed, the check has to fail. It can only do that
  # when the workspace has a dependency to refuse.
  if ! grep -qvE '^[[:space:]]*(#|$)' "${HERE}/allowed-deps.txt"; then
    note "  skip  control: tests/allowed-deps.txt allows nothing yet"
    return
  fi
  : >"${WORK}/no-deps.txt"
  if bash "${ROOT}/tools/depcheck/depcheck.sh" "${dir}" "${WORK}/no-deps.txt" "${dir}.db" >/dev/null 2>&1; then
    bad "with nothing allowed, the dependencies were still accepted"
  else
    ok "with nothing allowed, the dependencies are refused"
  fi
}

# One consumer package per case, in a workspace with every package under
# pkg/. A case passes when the compiler reports the named diagnostic, no
# other kind of diagnostic, and the text the case asks for.
run_refused() {
  local list group name want text dir out kinds pkg members="" deps="" dep version
  note "== refused at compile time"
  version="$(pin)"
  while IFS= read -r pkg; do
    [[ -z "${pkg}" ]] && continue
    members+="\"pkg/${pkg}\", "
    dep="Dep { name: \"${pkg}\" }"
    # A package that links C has to be allowed to by whoever depends on it.
    if grep -q '^ *ffi:' "${ROOT}/pkg/${pkg}/package.blood"; then
      dep="Dep { name: \"${pkg}\", allow_ffi: true }"
    fi
    deps+="${dep}, "
  done < <(packages)
  deps="${deps%, }"
  for list in "${HERE}"/refused/*/cases.txt; do
    if [[ ! -f "${list}" ]]; then
      note "  skip  no cases under tests/refused/"
      return
    fi
    group="$(basename "$(dirname "${list}")")"
    while read -r name want text; do
      [[ -z "${name}" || "${name}" == \#* ]] && continue
      dir="${WORK}/refused-${group}-${name}"
      mkdir -p "${dir}/case"
      cp -R "${ROOT}/pkg" "${dir}/pkg"
      printf 'Workspace {\n    members: [%s"case"]\n    toolchain: "%s"\n}\n' "${members}" "${version}" >"${dir}/workspace.blood"
      printf 'Package {\n    name: "consumer"\n    version: "0.1.0"\n    deps: [%s]\n}\n' "${deps}" >"${dir}/case/package.blood"
      cp "${HERE}/refused/${group}/${name}.blood" "${dir}/case/lib.blood"
      out="$(cd "${dir}" && blood --db "${dir}.db" check 2>&1 || true)"
      kinds="$(grep -oE 'rejected [a-z_]+' <<<"${out}" | cut -d' ' -f2 | sort -u | paste -sd, - || true)"
      if [[ "${want}" == ok ]]; then
        if grep -q '^ok: check' <<<"${out}"; then ok "${group}: ${name} is accepted"; else bad "${group}: ${name} should be accepted, got ${kinds:-no diagnostic}"; fi
      elif [[ "${kinds}" != "${want}" ]]; then
        bad "${group}: ${name}: want ${want}, got ${kinds:-accepted}"
      elif [[ -n "${text}" ]] && ! grep -qF -- "${text}" <<<"${out}"; then
        bad "${group}: ${name}: ${want} does not mention: ${text}"
      else
        ok "${group}: ${name} (${want})"
      fi
    done <"${list}"
  done
}

run_defects() {
  local what file expr dir got n=0
  note "== planted defects"
  while IFS='|' read -r what file expr; do
    [[ -z "${what}" || "${what}" == \#* ]] && continue
    n=$((n + 1))
    dir="$(stage "defect-${n}")"
    if [[ ! -f "${ROOT}/${file}" ]]; then
      bad "${what}: no such file: ${file}"
      continue
    fi
    sed -e "${expr}" "${ROOT}/${file}" >"${dir}/${file}"
    if cmp -s "${dir}/${file}" "${ROOT}/${file}"; then
      bad "${what}: the defect was not planted"
      continue
    fi
    got="$(counts "${dir}")"
    if [[ "${got}" == hung ]]; then
      ok "${what}: the tests hung and were stopped"
    elif [[ "${got}" != *"refused=0" ]]; then
      # A defect the compiler refuses was never put to a test, so it says
      # nothing about the tests. Plant one that compiles.
      bad "${what}: the defect does not compile (${got:-no summary})"
    elif ! all_passed "${got}"; then
      ok "${what}: ${got}"
    else
      bad "${what}: tests still pass (${got})"
    fi
  done <"${HERE}/defects.txt"
  if [[ "${n}" -eq 0 ]]; then note "  skip  tests/defects.txt lists none"; fi
}

# An example is a package under examples/ whose entry is NAME.main. One with
# an expected.txt has to print exactly that.
run_examples() {
  local dir want name profile bin
  note "== examples"
  dir="$(stage examples)"
  for want in "${ROOT}"/examples/*/expected.txt; do
    if [[ ! -f "${want}" ]]; then
      note "  skip  no example has an expected.txt"
      return
    fi
    name="$(basename "$(dirname "${want}")")"
    for profile in dev release; do
      bin="${WORK}/${name}-${profile}"
      if (cd "${dir}" && blood --db "${dir}.db" build "${name}.main" "--${profile}" -o "${bin}" >"${bin}.log" 2>&1); then
        if [[ "$(limited "${bin}" 2>&1 || true)" == "$(cat "${want}")" ]]; then
          ok "${name}, ${profile}: prints expected.txt"
        else
          bad "${name}, ${profile}: output differs from expected.txt"
        fi
      else
        bad "${name}, ${profile}: build failed"
        sed 's/^/        /' "${bin}.log" | head -n 20
      fi
    done
  done
}

main() {
  run_tests
  run_depcheck
  run_refused
  run_defects
  run_examples
  if [[ "${failures}" -eq 0 ]]; then
    note "RESULT PKG PASS"
  else
    note "RESULT PKG FAIL (${failures})"
    return 1
  fi
}

main "$@"
