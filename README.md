# Filer

A free, small Mac menu bar app that files new downloads into folders by your rules. Everything runs on this Mac: no account, no limits, no network use.

## What it does

- Files downloads by name, type, age or the text inside them
- Reads scans and photos, using Apple's text recognition
- Rechecks file age every 30 minutes ("move screenshots after 7 days")
- Watches any number of folders, with no monthly limit
- Moves exact copies to `Filed/Duplicates`
- Finds a document by the words inside it

## Install

Needs macOS 14 or later and Apple's command line tools (`xcode-select --install`).

```sh
git clone https://github.com/sinisk3r/filer.git
cd filer
./build.sh
mkdir -p ~/Applications && cp -R build/Filer.app ~/Applications/
open ~/Applications/Filer.app
```

Filer starts paused, with starter rules in `~/.config/filer/rules.json`. Edit them, run `preview`, then choose **Start filing** in the menu and allow access to the folders. To open it at login, add it in System Settings > General > Login Items.

Don't run it on the same folders as another file sorter such as Hazel or Forel.

## Use

Menu bar icon: start or pause, find a document, see recent files, undo the last one, edit rules. It starts paused.

Command line: `build/Filer.app/Contents/MacOS/Filer` with `preview` (shows what would move, moves nothing), `run`, `undo`, `find car policy` or `check` (tests the rules file).

## Rules

`~/.config/filer/rules.json`. The first matching rule wins, so order matters. Changes apply on the next run.

| Key | Meaning |
|---|---|
| `watch` | Folders to look in (top level only) |
| `ext` | Allowed file types |
| `nameMatches` | Pattern in the file name, without its extension |
| `textMatches` | Pattern in the text inside |
| `nameOrTextMatches` | Pattern in either |
| `olderThanDays` | Wait this long. Until then, no later rule can take the file |
| `moveTo` | Destination; `{year}` and `{month}` come from the file's creation date |

All conditions in a rule must be true. A misspelt key or bad pattern stops all filing and shows a warning, so a mistake can't move the wrong files.

## Safety

It never deletes or overwrites. Every move is recorded and can be undone, and an undone file is left alone afterwards. Folders, hidden files and unfinished downloads are not touched.

History and the text used for search are in `~/Library/Application Support/Filer`, readable only by you. That includes text from bank and insurance documents.

## Limits

- Password-protected PDFs are matched by name only
- Spreadsheets are matched by name only
- Scanned PDFs: the first 3 pages are read
- After a rebuild, macOS may ask again for folder access, because the app has no Apple developer signature

## License

MIT

## Build and test

`./build.sh`, then `tests/run.sh` and `tests/live.sh` (both use throwaway folders).
