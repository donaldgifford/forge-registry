#!/usr/bin/env bash
#
# Fail when a Blood workspace package uses another package that the allowlist
# does not permit.
#
# Blood refuses a call into a package the manifest does not declare. It does
# not know which dependencies the design allows. This script does: it reads
# the real dependencies from `blood map --deps` and refuses any pair the
# allowlist lacks.
#
# Usage: depcheck.sh WORKSPACE_DIR ALLOWLIST [BLOOD_DB_DIR]
#   ALLOWLIST holds one "from to" pair per line, each named by the last
#   component of the package's directory. Blank lines and # comments are
#   ignored.
#
# Needs `blood` and `jq`.

set -euo pipefail

# Prints the workspace members, one directory per line. A member written with
# a single `*` is expanded. `**` is not supported.
members_of() {
  local workspace="$1" pattern dir
  [[ -f "${workspace}/workspace.blood" ]] || return 0
  sed -n '/members:/,/\]/p' "${workspace}/workspace.blood" |
    grep -oE '"[^"]+"' | tr -d '"' |
    while IFS= read -r pattern; do
      if [[ "${pattern}" == *'*'* ]]; then
        for dir in "${workspace}"/${pattern}/; do
          [[ -f "${dir}package.blood" ]] || continue
          dir="${dir#"${workspace}"/}"
          printf '%s\n' "${dir%/}"
        done
      else
        printf '%s\n' "${pattern}"
      fi
    done
}

# Prints the package that holds PATH: the last component of the longest
# workspace member that PATH lies in, or PATH itself when none does.
member_of() {
  local path="$1"
  shift
  local best="" member
  for member in "$@"; do
    if [[ "${path}" == "${member}" || "${path}" == "${member}/"* ]] && [[ "${#member}" -gt "${#best}" ]]; then
      best="${member}"
    fi
  done
  if [[ -n "${best}" ]]; then
    basename "${best}"
  else
    printf '%s' "${path}"
  fi
}

main() {
  if [[ $# -lt 2 ]]; then
    echo "usage: depcheck.sh WORKSPACE_DIR ALLOWLIST [BLOOD_DB_DIR]" >&2
    return 2
  fi
  local workspace="$1"
  local allowlist="$2"
  local db="${3:-}"
  local -a blood=(blood)
  if [[ -n "${db}" ]]; then
    blood+=(--db "${db}")
  fi

  # The map names directories. A member such as pkg/foo may be reported as
  # pkg/foo/bar, so each side is cut back to the workspace member that holds
  # it and named by that member's directory.
  local -a members=()
  local member
  while IFS= read -r member; do
    [[ -n "${member}" ]] && members+=("${member}")
  done < <(members_of "${workspace}")

  local raw from to
  raw="$(cd "${workspace}" && "${blood[@]}" --json map --deps |
    jq -r '.deps[] | "\(.from) \(.to)"')"
  local actual=""
  while read -r from to; do
    [[ -z "${from}" ]] && continue
    from="$(member_of "${from}" ${members[@]+"${members[@]}"})"
    to="$(member_of "${to}" ${members[@]+"${members[@]}"})"
    [[ "${from}" == "${to}" ]] && continue
    actual+="${from} ${to}"$'\n'
  done <<<"${raw}"
  actual="$(sort -u <<<"${actual}")"

  local status=0
  local pair
  while IFS= read -r pair; do
    [[ -z "${pair}" ]] && continue
    if ! grep -qxF -- "${pair}" < <(grep -vE '^[[:space:]]*(#|$)' "${allowlist}"); then
      echo "depcheck: forbidden dependency: ${pair}" >&2
      status=1
    fi
  done <<<"${actual}"

  if [[ "${status}" -eq 0 ]]; then
    echo "depcheck: ok"
  fi
  return "${status}"
}

main "$@"
