# Filer

A macOS menu bar app that files downloads by rules. See README.md for behaviour and rule keys.

- Build with `./build.sh`, then run `tests/run.sh` and `tests/live.sh`. All must pass before replacing the installed app.
- `rules.json` is the starting copy. The live rules are `~/.config/filer/rules.json`; run `preview` after changing them.
- This repo is public: keep personal rules, names and documents out of it.
- Never delete or overwrite a user's file. Never let a bad rules file fall back to a looser match.
- Do not copy code from Forel (GPL).
- `FILER_HOME` and `FILER_DAYS_AHEAD` exist for tests only.
