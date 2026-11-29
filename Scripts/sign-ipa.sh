#!/usr/bin/env bash
# Sign the unsigned Rooted Echoes IPA locally with your own Apple certificate.
# No certificate or profile is stored in this repository.
set -euo pipefail

IPA_IN="${1:-Builds/RootedEchoes-unsigned.ipa}"
CERT_NAME="${2:-}"
PROFILE="${3:-}"
OUT="${4:-Builds/RootedEchoes-signed.ipa}"

if [ -z "$CERT_NAME" ]; then
  echo "Usage: ./Scripts/sign-ipa.sh <unsigned.ipa> \"iPhone Distribution: Your Name\" [profile.mobileprovision] [output.ipa]" >&2
  exit 1
fi

if [ ! -f "$IPA_IN" ]; then
  echo "Cannot find $IPA_IN" >&2
  exit 1
fi

WORK=$(mktemp -d)
trap 'rm -rf "$WORK"' EXIT

unzip -q "$IPA_IN" -d "$WORK"
APP="$WORK/Payload/RootedEchoes.app"

if [ ! -d "$APP" ]; then
  echo "IPA does not contain Payload/RootedEchoes.app" >&2
  exit 1
fi

SIGN_ARGS=(--force --sign "$CERT_NAME")

if [ -n "$PROFILE" ]; then
  cp "$PROFILE" "$APP/embedded.mobileprovision"
  security cms -D -i "$PROFILE" > "$WORK/profile.plist"
  plutil -extract Entitlements xml1 -o "$WORK/entitlements.plist" "$WORK/profile.plist"
  SIGN_ARGS+=(--entitlements "$WORK/entitlements.plist")
fi

codesign "${SIGN_ARGS[@]}" "$APP"
codesign --verify --verbose=2 "$APP"

rm -f "$OUT"
mkdir -p "$(dirname "$OUT")"
(cd "$WORK" && zip -qry "$OUT" Payload)

echo "Signed IPA saved to: $OUT"
