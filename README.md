<p align="center"><img src="assets/logo.png" width="128" alt="Filer logo: a sheet settling into a tray"></p>
<h1 align="center">Filer</h1>

A free, small Mac menu bar app that files your downloads into folders by your rules. Everything runs on your Mac: no account, no limits, no network use.

- Files by name, type, age or the text inside
- Reads scans and photos, using Apple's text recognition
- Finds a document later by the words inside it
- Moves exact copies to a Duplicates folder
- Never deletes or overwrites, and every move can be undone

<p align="center">
<img src="assets/home-light.png" width="300" alt="Home screen in light mode, showing recently filed documents">
<img src="assets/home-dark.png" width="300" alt="Home screen in dark mode">
</p>

## Quick start

Needs macOS 14 or later and Apple's command line tools (`xcode-select --install`).

```sh
git clone https://github.com/sinisk3r/filer.git
cd filer
./build.sh
mkdir -p ~/Applications && cp -R build/Filer.app ~/Applications/
open ~/Applications/Filer.app
```

Filer starts paused, with starter rules in `~/.config/filer/rules.json`. See what would move, without moving anything:

```sh
~/Applications/Filer.app/Contents/MacOS/Filer preview
```

When it looks right, click the tray icon in the menu bar and choose **Start filing**.

## Guides

- [Setup](docs/SETUP.md): install, start, update, remove, fix problems
- [Writing rules](docs/RULES.md): every option, with examples
- [CLAUDE.md](CLAUDE.md): for AI agents. Open this folder in Claude Code or a similar tool and ask it to suggest rules for you

## Commands

| Command | Does |
|---|---|
| `preview` | Shows what would move. Moves nothing |
| `run` | Files everything that matches now, even if the app is paused |
| `undo` | Puts the last file back |
| `find car policy` | Lists documents containing all those words |
| `check` | Checks the rules file |

## Privacy

History and the text used for search are kept in `~/Library/Application Support/Filer`, readable only by your account. That includes text from the documents you file.

## License

[MIT](LICENSE): free to use, change and share.
