#!/bin/zsh
# Tests the running menu bar app in a throwaway home folder.
cd "$(dirname "$0")/.." || exit 1
B=$PWD/build/Filer.app/Contents/MacOS/Filer
export FILER_HOME=$(mktemp -d); H=$FILER_HOME; D=$H/Downloads; I=$H/Documents/Filed/Invoices/$(date +%Y); P=
trap '[ -n "$P" ] && kill $P 2>/dev/null; rm -rf "$FILER_HOME"' EXIT
mkdir -p $D $H/Desktop $H/.config/filer; cp rules.json $H/.config/filer/
bad=0; ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi }
until_there() { for i in {1..50}; do [ -e "$1" ] && return; sleep 0.4; done; return 1 }
echo z > "$D/early bill.pdf"; $B & P=$!; sleep 6
ok "app starts paused" 'kill -0 $P && [ -e "$D/early bill.pdf" ]'
kill $P; wait $P 2>/dev/null
mkdir -p "$H/Library/Application Support/Filer"; touch "$H/Library/Application Support/Filer/active"; $B & P=$!
ok "app files what is already there" 'until_there "$I/early bill.pdf"'
sleep 1; echo z2 > "$D/live receipt.pdf"
ok "app files a new download by itself" 'until_there "$I/live receipt.pdf"'
exit $bad
