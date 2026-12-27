#!/usr/bin/env bash
# Checks that a Homebrew formula installs exactly what apex released.
#
#   scripts/check-formula.sh [Formula/apex.rb]
#
# Fails unless:
#   - the formula has one `version`, and every `url` is
#     https://github.com/pensarai/apex/releases/download/v<version>/<asset>,
#     each followed by its `sha256`;
#   - no other line names a URL or another download (mirror, resource, patch,
#     head, bottle);
#   - each asset, downloaded, has the formula's sha256.
# When the release has checksums.txt, each sha256 must also match its line in
# checksums.txt, and each asset and checksums.txt must carry a build provenance
# attestation from apex's release workflow (`gh attestation verify`).
#
# Needs bash, curl, gh (authenticated, or GH_TOKEN set) and sha256sum or shasum.
set -euo pipefail

readonly REPO="pensarai/apex"
readonly SIGNER_WORKFLOW="pensarai/apex/.github/workflows/release.yml"
readonly HOMEPAGE_LINE='homepage "https://github.com/pensarai/apex"'

formula="${1:-Formula/apex.rb}"
failures=0

fail() {
  echo "FAIL: $*" >&2
  failures=$((failures + 1))
}

trim() {
  local s="$1"
  s="${s#"${s%%[![:space:]]*}"}"
  s="${s%"${s##*[![:space:]]}"}"
  printf '%s' "$s"
}

sha256_of() {
  if command -v sha256sum >/dev/null 2>&1; then
    sha256sum -- "$1" | cut -d ' ' -f 1
  else
    shasum -a 256 -- "$1" | cut -d ' ' -f 1
  fi
}

download() {
  curl --fail --silent --show-error --location \
    --proto '=https' --proto-redir '=https' --tlsv1.2 \
    --retry 3 --retry-delay 2 --output "$2" "$1"
}

[[ -f "$formula" ]] || {
  echo "FAIL: $formula not found" >&2
  exit 1
}

# --- The formula's shape -----------------------------------------------------

version_lines=$(grep -cE '^[[:space:]]*version[[:space:]]' "$formula" || true)
if [[ "$version_lines" -ne 1 ]]; then
  echo "FAIL: expected one version line in $formula, found $version_lines" >&2
  exit 1
fi
version=$(sed -nE 's/^[[:space:]]*version[[:space:]]+"([^"]*)"[[:space:]]*$/\1/p' "$formula")
if ! [[ "$version" =~ ^[0-9]+\.[0-9]+\.[0-9]+(-[0-9A-Za-z.]+)?$ ]]; then
  echo "FAIL: version line must be version \"<semver>\", got '${version}'" >&2
  exit 1
fi

prefix="https://github.com/${REPO}/releases/download/v${version}/"
assets=()
shas=()
pending_url=""
line_no=0

while IFS= read -r raw || [[ -n "$raw" ]]; do
  line_no=$((line_no + 1))
  line=$(trim "$raw")
  [[ -z "$line" ]] && continue
  where="$formula:$line_no"

  if [[ -n "$pending_url" ]]; then
    if [[ "$line" =~ ^sha256\ \"([0-9a-f]{64})\"$ ]]; then
      shas+=("${BASH_REMATCH[1]}")
      pending_url=""
      continue
    fi
    fail "$where: the line after url \"$pending_url\" must be its sha256 \"<64 lowercase hex>\""
    pending_url=""
  fi

  if [[ "$line" =~ ^url[[:space:]] ]]; then
    if [[ "$line" =~ ^url\ \"([^\"]*)\"$ ]]; then
      url="${BASH_REMATCH[1]}"
      name="${url#"$prefix"}"
      if [[ "$url" != "$prefix"* ]] || ! [[ "$name" =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]]; then
        fail "$where: url must be ${prefix}<asset>, got $url"
      else
        assets+=("$name")
      fi
      pending_url="$url"
    else
      fail "$where: url line must be url \"<url>\" with no options: $line"
    fi
    continue
  fi

  if [[ "$line" =~ ^sha256[[:space:]] ]]; then
    fail "$where: sha256 must directly follow a url line"
    continue
  fi

  if [[ "$line" =~ ^(mirror|resource|patch|head|bottle)([[:space:]]|$) ]]; then
    fail "$where: the formula downloads only its url assets; remove: $line"
    continue
  fi

  if grep -qiE '[a-z][a-z0-9+.-]*://' <<<"$line" && [[ "$line" != "$HOMEPAGE_LINE" ]]; then
    fail "$where: no URL outside the url lines and $HOMEPAGE_LINE: $line"
  fi
done <"$formula"

[[ -n "$pending_url" ]] && fail "$formula: url \"$pending_url\" has no sha256 after it"
[[ ${#assets[@]} -eq 0 ]] && fail "$formula: no url line"

if [[ "$failures" -gt 0 ]]; then
  echo "$formula: $failures problem(s); nothing downloaded" >&2
  exit 1
fi

echo "Formula: apex $version, ${#assets[@]} asset(s) from $prefix"

# --- The release's assets ----------------------------------------------------

work=$(mktemp -d)
trap 'rm -rf "$work"' EXIT

release_assets=$(gh release view "v${version}" --repo "$REPO" --json assets --jq '.assets[].name')
has_checksums=false
grep -qxF checksums.txt <<<"$release_assets" && has_checksums=true

if $has_checksums; then
  download "${prefix}checksums.txt" "$work/checksums.txt"
  echo "checksums.txt: present"
else
  echo "checksums.txt: not in the release; checking sha256 only"
fi

verify_attestation() {
  local file="$1" cache_dir="$2"
  # Parallel gh processes must not refresh the same Sigstore cache.
  XDG_CACHE_HOME="$cache_dir" gh attestation verify "$file" \
    --repo "$REPO" --signer-workflow "$SIGNER_WORKFLOW" >/dev/null
}

check_asset() {
  local i="$1" name="$2" want="$3"
  local file="$work/asset-$i/$name" got listed failures=0
  mkdir "$work/asset-$i"

  if ! download "${prefix}${name}" "$file"; then
    fail "$name: download failed"
    return 1
  fi
  got=$(sha256_of "$file")
  if [[ "$got" != "$want" ]]; then
    fail "$name: formula sha256 $want, downloaded file $got"
  else
    echo "OK   $name sha256 $got"
  fi

  if $has_checksums; then
    listed=$(awk -v n="$name" '$2 == n || $2 == "*" n { print $1 }' "$work/checksums.txt")
    if [[ -z "$listed" ]]; then
      fail "$name: no line in checksums.txt"
    elif [[ "$(wc -l <<<"$listed")" -ne 1 ]]; then
      fail "$name: more than one line in checksums.txt"
    elif [[ "$listed" != "$want" ]]; then
      fail "$name: formula sha256 $want, checksums.txt $listed"
    else
      echo "OK   $name matches checksums.txt"
    fi

    if verify_attestation "$file" "$work/asset-$i/cache"; then
      echo "OK   $name attestation"
    else
      fail "$name: gh attestation verify failed"
    fi
  fi
  return "$failures"
}

asset_pids=()
for i in "${!assets[@]}"; do
  check_asset "$i" "${assets[$i]}" "${shas[$i]}" >"$work/asset-$i.log" 2>&1 &
  asset_pids+=("$!")
done

if $has_checksums; then
  verify_attestation "$work/checksums.txt" "$work/checksums-cache" 2>"$work/checksums.log" &
  checksums_pid=$!
fi

for i in "${!asset_pids[@]}"; do
  wait "${asset_pids[$i]}" || failures=$((failures + $?))
  cat "$work/asset-$i.log"
done

if $has_checksums; then
  checksums_status=0
  wait "$checksums_pid" || checksums_status=$?
  cat "$work/checksums.log" >&2
  if [[ "$checksums_status" -eq 0 ]]; then
    echo "OK   checksums.txt attestation"
  else
    fail "checksums.txt: gh attestation verify failed"
  fi
fi

if [[ "$failures" -gt 0 ]]; then
  echo "$formula: $failures problem(s)" >&2
  exit 1
fi
echo "$formula: OK"
