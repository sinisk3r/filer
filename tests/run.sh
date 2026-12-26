#!/bin/zsh
# End-to-end tests in a throwaway home folder. Your real files are not used.
cd "$(dirname "$0")/.." || exit 1
B=$PWD/build/Filer.app/Contents/MacOS/Filer
export FILER_HOME=$(mktemp -d) ; H=$FILER_HOME; D=$H/Downloads; F=$H/Documents/Filed; Y=$(date +%Y)
trap 'rm -rf "$FILER_HOME"' EXIT
mkdir -p $D/folder.pdf $H/Desktop $H/.config/filer; cp rules.json $H/.config/filer/
swiftc -swift-version 5 tests/fixtures.swift -o $H/fx && $H/fx $D || exit 1
bad=0; ok() { if eval "$2"; then echo "ok    $1"; else echo "FAIL  $1"; bad=1; fi }
cp $D/OD123.pdf "$D/OD123-1.pdf"; echo x > $D/half.pdf.crdownload; echo x > $D/app.dmg; : > $D/invoice-empty.pdf
echo x > "$D/privacy policy.pdf"; mkdir -p $F/Work; echo old > $F/Work/proposal.csv; echo new > $D/proposal.csv
echo "a,b" > "$D/minutes.txt"
before=$(cd $H && find Downloads Desktop Documents -type f | sort); $B preview > $H/p.txt
ok "preview moves nothing" '[ -s $H/p.txt ] && [ "$(cd $H && find Downloads Desktop Documents -type f | sort)" = "$before" ]'
$B run > $H/run.txt || bad=1
ok "policy that also says tax invoice goes to insurance" '[ -e $F/Insurance/abc1.pdf ]'
ok "invoice by text" 'ls $F/Invoices/$Y/OD123*.pdf >/dev/null'
ok "identical copy goes to duplicates" '[ $(ls $F/Duplicates | wc -l) -eq 1 ]'
ok "scanned pdf is read" '[ -e $F/Invoices/$Y/scan001.pdf ]'
ok "photo is read" '[ -e $F/Medical/$Y/IMG_2001.png ]'
ok "locked pdf is filed by name" '[ -e "$F/Statements/$Y/E-Statement Nov.pdf" ]'
ok "locked pdf with no clue stays" '[ -e $D/locked.pdf ]'
ok "unrelated files stay" '[ -e $D/notes.pdf ] && [ -e "$D/privacy policy.pdf" ] && [ -e $D/minutes.txt ]'
ok "unfinished, empty and folders stay" '[ -e $D/half.pdf.crdownload ] && [ -e $D/invoice-empty.pdf ] && [ -d $D/folder.pdf ]'
ok "name clash keeps both files" '[ "$(cat $F/Work/proposal.csv)" = old ] && [ "$(cat "$F/Work/proposal 2.csv")" = new ]'
ok "new screenshot waits, not filed as invoice" 'ls $D/Screenshot* >/dev/null'
ok "new installer waits" '[ -e $D/app.dmg ]'
ok "find by text inside a scan" '[ "$($B find zebra 4471)" = "~/Documents/Filed/Invoices/$Y/scan001.pdf" ]'
FILER_DAYS_AHEAD=8 $B run >> $H/run.txt
ok "old screenshot and installer move later" '[ -e $D/Installers/app.dmg ] && ls $H/Pictures/Screenshots/*/Screenshot* >/dev/null'
u=$($B undo); n=${u#Put back \~}
ok "undo puts the file back" '[ -n "$n" ] && [ -e "$H$n" ]'
FILER_DAYS_AHEAD=8 $B run > /dev/null
ok "an undone file is left alone" '[ -e "$H$n" ]'
ok "private data is readable by you only" '[ "$(stat -f %Lp "$H/Library/Application Support/Filer/text.json")" = 600 ]'
echo z > "$D/late invoice.pdf"
for c in 's/"textMatches"/"textMatchs"/' 's/(credit/((credit/' 's/"moveTo"/"moveto"/'; do
  sed "$c" rules.json > $H/.config/filer/rules.json; $B run >/dev/null 2>$H/err; r=$?
  ok "broken rules stop everything ($(cut -c8-70 $H/err))" '[ $r -ne 0 ] && [ -e "$D/late invoice.pdf" ]'
done
rm $H/.config/filer/rules.json; $B check >/dev/null
ok "first run creates starter rules" 'cmp -s rules.json $H/.config/filer/rules.json'
exit $bad
