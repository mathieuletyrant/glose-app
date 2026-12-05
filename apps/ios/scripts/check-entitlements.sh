#!/bin/sh
# Fails unless the exported app and its share extension are both signed with the App Group and the app's
# Keychain group: without them the extension reads neither the settings nor the API key.
# Usage: check-entitlements.sh <ipa>
set -eu
work="$(mktemp -d)"
unzip -q "$1" -d "$work"
for bundle in Glose.app Glose.app/PlugIns/GloseShare.appex; do
  entitlements="$(codesign -d --entitlements - "$work/Payload/$bundle" 2>/dev/null || true)"
  echo "$entitlements"
  # One line: codesign prints them as XML or as [Key]/[Value] lines, depending on the macOS.
  flat="$(echo "$entitlements" | tr -d '\n')"
  echo "$flat" | grep -Eq 'application-groups.{0,120}group\.com\.mathieuletyrant\.glose' || {
    echo "$bundle is not signed with the App Group" >&2
    exit 1
  }
  echo "$flat" | grep -Eq 'keychain-access-groups.{0,120}FFGWB5G2PN\.com\.mathieuletyrant\.glose' || {
    echo "$bundle doesn't share the app's Keychain (keychain-access-groups)" >&2
    exit 1
  }
done
rm -rf "$work"
