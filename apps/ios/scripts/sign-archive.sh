#!/bin/sh
# Signs an unsigned archive's app ad hoc, with its entitlements, so the export keeps them. The share
# extension first, with its own: codesign refuses a bundle whose nested code isn't signed.
# Usage: sign-archive.sh <archive> <app entitlements> <share extension entitlements>
set -eu
app="$1/Products/Applications/Glose.app"
share="$app/PlugIns/GloseShare.appex"
[ -d "$share" ] || {
  echo "the archived app has no share extension (PlugIns/GloseShare.appex)" >&2
  exit 1
}
for nested in $(find "$app" -depth \( -name '*.framework' -o -name '*.dylib' \)); do
  codesign --force --sign - "$nested"
done
codesign --force --sign - --entitlements "$3" --generate-entitlement-der "$share"
codesign --force --sign - --entitlements "$2" --generate-entitlement-der "$app"
