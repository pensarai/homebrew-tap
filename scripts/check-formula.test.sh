#!/usr/bin/env bash
# Runs scripts/check-formula.sh against broken copies of Formula/apex.rb and
# fails unless it rejects each one. Uses a local release fixture to test hashes
# and checksum attestations.
set -euo pipefail

here=$(cd "$(dirname "$0")" && pwd)
check="$here/check-formula.sh"
formula="$here/../Formula/apex.rb"
work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT
failures=0

version=$(sed -nE 's/^[[:space:]]*version[[:space:]]+"([^"]*)"[[:space:]]*$/\1/p' "$formula")
first_sha=$(sed -nE 's/^[[:space:]]*sha256[[:space:]]+"([0-9a-f]{64})"[[:space:]]*$/\1/p' "$formula" | head -n 1)
first_url=$(sed -nE 's/^[[:space:]]*url[[:space:]]+"([^"]*)"[[:space:]]*$/\1/p' "$formula" | head -n 1)
asset="${first_url##*/}"

# expect_reject <case name> <expected message> <command> [args...]
# The command reads the formula on stdin and writes the broken copy.
expect_reject() {
  local name="$1" expected="$2"
  shift 2
  local mutated="$work/$name.rb" out="$work/$name.out"
  "$@" <"$formula" >"$mutated"
  if cmp -s "$formula" "$mutated"; then
    echo "BROKEN TEST $name: the mutation changed nothing" >&2
    failures=$((failures + 1))
    return
  fi
  if "$check" "$mutated" >"$out" 2>&1; then
    echo "NOT REJECTED $name" >&2
    cat "$out" >&2
    failures=$((failures + 1))
  elif ! grep -qF -- "$expected" "$out"; then
    echo "WRONG REASON $name: expected '$expected'" >&2
    cat "$out" >&2
    failures=$((failures + 1))
  else
    echo "rejected $name"
  fi
}

# Replaces the first occurrence of $1 with $2, literally.
replace_first() {
  awk -v from="$1" -v to="$2" \
    '!done && (i = index($0, from)) { $0 = substr($0, 1, i - 1) to substr($0, i + length(from)); done = 1 } { print }'
}

expect_reject non-apex-host "url must be" \
  replace_first "https://github.com/pensarai/apex/" "https://github.com/someone-else/apex/"
expect_reject other-domain "url must be" \
  replace_first "https://github.com/pensarai/apex/releases/" "https://example.com/pensarai/apex/releases/"
expect_reject other-version "url must be" \
  replace_first "/v${version}/" "/v0.0.1/"
expect_reject path-traversal "url must be" \
  replace_first "/v${version}/${asset}" "/v${version}/../v0.0.1/${asset}"
expect_reject http "url must be" \
  replace_first "https://github.com/pensarai/apex/releases/" "http://github.com/pensarai/apex/releases/"
expect_reject url-options "with no options" \
  replace_first "${asset}\"" "${asset}\", using: :nounzip"
expect_reject sha-not-hex "must be its sha256" \
  replace_first "$first_sha" "${first_sha:0:63}Z"
expect_reject missing-sha "must be its sha256" \
  awk '/^[[:space:]]*sha256[[:space:]]/ && !done { done = 1; next } { print }'
expect_reject url-in-install "no URL outside" \
  awk '{ print } /^[[:space:]]*def install/ { print "    system \"curl\", \"-o\", \"x\", \"https://example.com/x\"" }'
expect_reject resource "downloads only its url assets" \
  awk '{ print } /^[[:space:]]*license[[:space:]]/ { print "  resource \"x\" do"; print "  end" }'
expect_reject two-versions "expected one version line" \
  awk '{ print } /^[[:space:]]*version[[:space:]]/ { print "  version \"0.0.1\"" }'

mkdir "$work/bin"
cat >"$work/bin/gh" <<'EOF'
#!/usr/bin/env bash
if [[ "$*" == 'release view v1.2.3 --repo pensarai/apex --json assets --jq .assets[].name' ]]; then
  printf '%s\n' fixture.tar.gz
  if [[ "${CHECKSUMS_MODE:-absent}" != absent ]]; then
    printf '%s\n' checksums.txt
  fi
elif [[ "$1 $2" == 'attestation verify' && "${CHECKSUMS_MODE:-absent}" != absent ]]; then
  case "${3##*/}" in
    fixture.tar.gz) [[ "${XDG_CACHE_HOME##*/}" == cache ]] ;;
    checksums.txt)
      [[ "${XDG_CACHE_HOME##*/}" == checksums-cache ]] || exit 1
      if [[ "$CHECKSUMS_MODE" == failing ]]; then
        echo 'fixture attestation error' >&2
        exit 42
      fi
      ;;
    *) exit 1 ;;
  esac
else
  exit 1
fi
EOF
cat >"$work/bin/curl" <<'EOF'
#!/usr/bin/env bash
[[ "$#" -ge 3 && "${@: -3:1}" == --output ]] || exit 1
case "${@: -1}" in
  https://github.com/pensarai/apex/releases/download/v1.2.3/fixture.tar.gz)
    printf 'fixture asset\n' >"${@: -2:1}" ;;
  https://github.com/pensarai/apex/releases/download/v1.2.3/checksums.txt)
    printf '%s  fixture.tar.gz\n' "$FIXTURE_SHA" >"${@: -2:1}" ;;
  *) exit 1 ;;
esac
EOF
chmod +x "$work/bin/gh" "$work/bin/curl"

formula="$work/fixture.rb"
fixture_sha=f0dad327e22e8cddc2e8057cf16d9b16ea6e36e87d31f46ee4d5943c69609c4f
wrong_sha=$(printf '0%.0s' {1..64})
cat >"$formula" <<EOF
class Apex < Formula
  version "1.2.3"
  url "https://github.com/pensarai/apex/releases/download/v1.2.3/fixture.tar.gz"
  sha256 "$fixture_sha"
end
EOF
PATH="$work/bin:$PATH" expect_reject wrong-sha256 \
  "fixture.tar.gz: formula sha256 $wrong_sha, downloaded file $fixture_sha" \
  replace_first "$fixture_sha" "$wrong_sha"

for mode in absent present failing; do
  status=0
  PATH="$work/bin:$PATH" CHECKSUMS_MODE="$mode" FIXTURE_SHA="$fixture_sha" \
    "$check" "$formula" >"$work/$mode.out" 2>&1 || status=$?
  case "$mode" in
    absent) expected_status=0; expected_message='checksums.txt: not in the release' ;;
    present) expected_status=0; expected_message='OK   checksums.txt attestation' ;;
    failing) expected_status=1; expected_message='FAIL: checksums.txt: gh attestation verify failed' ;;
  esac
  if [[ "$status" -eq "$expected_status" ]] && grep -qF -- "$expected_message" "$work/$mode.out"; then
    echo "checked checksums attestation ($mode)"
  else
    echo "WRONG RESULT checksums attestation ($mode): expected status $expected_status and '$expected_message', got status $status" >&2
    cat "$work/$mode.out" >&2
    failures=$((failures + 1))
  fi
done

if [[ "$failures" -gt 0 ]]; then
  echo "$failures case(s) failed" >&2
  exit 1
fi
echo "all cases rejected"
