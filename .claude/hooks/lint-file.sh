#!/bin/sh
# After an agent edits a Swift file: format it (SwiftFormat) and send back what SwiftLint finds, so the agent fixes it
# now rather than at `pnpm check`.
file=$(sed -n 's/.*"file_path"[[:space:]]*:[[:space:]]*"\([^"]*\)".*/\1/p' | head -1)
case "$file" in
  *.swift) ;;
  *) exit 0 ;;
esac
case "$file" in
  */.build/* | */build/* | */DerivedData/*) exit 0 ;;
esac
[ -f "$file" ] || exit 0
cd "$CLAUDE_PROJECT_DIR" || exit 0
ios=apps/ios
"$("$ios/scripts/tool.sh" swiftformat)" --quiet --config "$ios/.swiftformat" "$file" 2>/dev/null
if ! report=$("$("$ios/scripts/tool.sh" swiftlint)" lint --quiet --strict --config "$ios/.swiftlint.yml" "$file" 2>&1); then
  echo "$report" >&2
  exit 2
fi
