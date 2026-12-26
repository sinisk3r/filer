# Filer: guide for AI agents

Filer is a macOS menu bar app that moves files into folders by rules. You are probably here for one of two jobs: **setting up someone's rules**, or **changing the code**.

## Setting up rules

Read `docs/RULES.md` first: it has every key and how matching works. Installing is in `docs/SETUP.md`.

The live rules are `~/.config/filer/rules.json`. The `rules.json` in this repo is only the starter copy; don't put someone's personal rules there.

`F=~/Applications/Filer.app/Contents/MacOS/Filer` (or `build/Filer.app/Contents/MacOS/Filer` before installing).

1. **Look at names first.** List the file names in the folders the person wants sorted. Names alone are often enough.
2. **Ask before opening documents.** They may be bank, medical or identity papers, and what you read is sent to your provider. `$F preview` reads them locally and shows you only names and destinations, so prefer it.
3. **Propose categories in plain words**, with example files for each and what will stay put. Ask about folders they already use. Agree before writing.
4. **Back up, then write.** Copy the current rules file to `rules.json.bak`, then edit it. Keep rules the person didn't ask to change.
5. **Test.** Run `$F check`, then `$F preview`. Look for files caught by the wrong rule, and fix the order or the pattern.
6. **Show the preview and let the person start it.** Don't run `$F run`, or choose Start filing, until they agree. If Filer is already running, saved rules apply on its next run, so ask them to pause it first.

Common mistakes:

- A general rule above a specific one. The first match wins
- One common word in `textMatches`, such as "policy" or "account"
- Forgetting that `nameMatches` doesn't see the extension. Use `ext`
- Single backslashes in JSON. Write `\\s`, not `\s`
- Expecting subfolders to be watched. List each folder in `watch`

If a file was sorted wrongly, `$F undo` puts back the most recent one. It then leaves that file alone.

## Changing the code

| File | Holds |
|---|---|
| `Sources/Rules.swift` | Reading and checking the rules file |
| `Sources/Engine.swift` | Matching, moving, undo, search |
| `Sources/TextReader.swift` | Text from PDFs, scans, photos and documents |
| `Sources/Store.swift` | History, paused state, search text |
| `Sources/App.swift` | Menu bar icon and its window |
| `Sources/UI/Theme.swift` | All colours, spacing and motion |
| `Sources/UI/Components.swift` | Buttons, file rows, the orb |
| `Sources/UI/Model.swift` | Folder watching and the state the screens show |
| `Sources/UI/Screens.swift` | The screens. To add one, add a case to `Screen` and its view in `RootView.page` |
| `tools/` | Draws the logo and pictures of every screen |
| `Sources/main.swift` | Command line |

- Run `./build.sh`, then `tests/run.sh` and `tests/live.sh`. All must pass. They use throwaway folders and can run at the same time.
- `FILER_HOME` and `FILER_DAYS_AHEAD` exist for the tests only.
- Never delete or overwrite a user's file.
- Never let a bad rules file fall back to a looser match: stop and report it.
- The interface is calm: violet accent, soft springs and fades. Take colours and motion from `Theme.swift`, honour Reduce Motion, and check light and dark with `tools/snapshots.sh <folder>`.
- Never do file work on the main thread. Opening a folder can wait on a macOS permission question.
- No network use and no outside packages.
- This repo is public. Keep personal rules, names and documents out of it.
- When behaviour changes, update `README.md` and `docs/`.
