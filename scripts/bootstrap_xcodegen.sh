#!/usr/bin/env bash
# Downloads only XcodeGen 2.43.0 after the caller supplies an approved release-asset SHA-256.
set -euo pipefail

readonly XCODEGEN_VERSION="2.43.0"
readonly XCODEGEN_URL="https://github.com/yonaskolb/XcodeGen/releases/download/${XCODEGEN_VERSION}/xcodegen.zip"
readonly XCODEGEN_SHA256="${XCODEGEN_SHA256:-}"
readonly DESTINATION="${1:-.tools/xcodegen-${XCODEGEN_VERSION}}"

if [[ ! "$XCODEGEN_SHA256" =~ ^[[:xdigit:]]{64}$ ]]; then
  echo "XCODEGEN_SHA256 must be an approved 64-character SHA-256 for XcodeGen ${XCODEGEN_VERSION}; refusing an unverified download." >&2
  exit 64
fi

if [[ -e "$DESTINATION" ]]; then
  echo "Destination already exists: $DESTINATION; refusing to overwrite it." >&2
  exit 66
fi
archive="$(mktemp "${TMPDIR:-/tmp}/xcodegen-${XCODEGEN_VERSION}.XXXXXX.zip")"
trap 'rm -f "$archive"' EXIT
curl --fail --location --proto '=https' --tlsv1.2 --silent --show-error "$XCODEGEN_URL" --output "$archive"
actual="$(shasum -a 256 "$archive" | awk '{print $1}')"
if [[ "$actual" != "$XCODEGEN_SHA256" ]]; then
  echo "XcodeGen SHA-256 mismatch for ${XCODEGEN_VERSION}; refusing to unpack." >&2
  exit 65
fi
mkdir -p "$DESTINATION"
unzip -q "$archive" -d "$DESTINATION"
test -x "$DESTINATION/xcodegen/bin/xcodegen" || test -x "$DESTINATION/xcodegen"
echo "$DESTINATION"
