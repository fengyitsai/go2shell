#!/usr/bin/env bash
# End-to-end checks of the packaged binary via --dry-run (no Apple Events sent).
set -uo pipefail
cd "$(dirname "$0")/.."
B=build/Go2Shell.app/Contents/MacOS/Go2Shell
H=build/Go2Shell.app/Contents/MacOS/Go2ShellHelper.app/Contents/MacOS/Go2ShellHelper
[ -x "$B" ] && [ -x "$H" ] || { echo "Build first: scripts/build-app.sh"; exit 1; }
fail=0
check() { if grep -qF -- "$2" <<<"$1"; then echo "PASS: $3"; else echo "FAIL: $3"; echo "$1"; fail=1; fi; }

o=$("$B" --dry-run "/tmp/a b" --terminal com.apple.Terminal --command 'cd %PATH%; clear; pwd' --window)
check "$o" "cd '/tmp/a b'; clear; pwd" "default template quoting"
check "$o" 'do script "cd' "Terminal new window"
o=$("$B" --dry-run "/tmp/it's" --terminal com.apple.Terminal --command 'cd %PATH%')
check "$o" "command: cd '/tmp/it'\\''s'" "single quote escaping"
o=$("$B" --dry-run /tmp --terminal com.apple.Terminal --tab)
check "$o" 'keystroke "t" using command down' "Terminal new tab"
o=$("$B" --dry-run /tmp --terminal com.googlecode.iterm2 --tab --command 'ls')
check "$o" "write text \"cd '/tmp'; ls\"" "template without placeholder"
check "$o" "create tab with default profile" "iTerm2 new tab"
o=$("$B" --dry-run /Users/me/Projects/ --terminal com.mitchellh.ghostty)
check "$o" "strategy: openDirectory" "directory-open terminal"
check "$o" "path: /Users/me/Projects" "trailing slash normalisation"
"$B" --dry-run /tmp --terminal bogus >/dev/null 2>&1
[ $? -eq 2 ] && echo "PASS: unknown terminal rejected" || { echo "FAIL: unknown terminal"; fail=1; }
archs=$(lipo -archs "$B"); check "$archs" "arm64" "universal binary ($archs)"
h_out=$("$H" --dry-run "/tmp/helper test" --terminal com.apple.Terminal)
check "$h_out" "cd '/tmp/helper test'; clear; pwd" "helper binary dry-run"
codesign --verify --strict --deep build/Go2Shell.app && echo "PASS: codesign verify (deep)" || fail=1
exit $fail
