#!/bin/zsh
# Pictures of every screen, with made-up files: tools/snapshots.sh <folder>
cd "$(dirname "$0")/.." || exit 1
mkdir -p "$1"; O=$(cd "$1" && pwd); export FILER_HOME=$(mktemp -d); H=$FILER_HOME; trap 'rm -rf "$FILER_HOME"' EXIT
mkdir -p $H/Downloads $H/Desktop $H/.config/filer; cp rules.json $H/.config/filer/
for f in "Electricity bill.pdf" "Car insurance.pdf" "Flat agreement.docx" "Bank statement Nov.xls" "Phone invoice.pdf"; do echo "$f" > "$H/Downloads/$f"; done
build/Filer.app/Contents/MacOS/Filer run 2>/dev/null >/dev/null
for f in "Water bill.pdf" "Holiday.zip" "Payslip Nov.pdf" "Notes.txt"; do echo "$f" > "$H/Downloads/$f"; done
touch "$H/Library/Application Support/Filer/active"
swiftc -swift-version 5 -parse-as-library Sources/{App,Engine,Rules,Store,TextReader}.swift Sources/UI/*.swift tools/snapshots.swift -o $H/shots && $H/shots "$O"
