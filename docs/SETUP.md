# Setup

## 1. Install

You need macOS 14 or later and Apple's command line tools. If `swiftc --version` fails in Terminal, run `xcode-select --install` first.

```sh
git clone https://github.com/sinisk3r/filer.git
cd filer
./build.sh
mkdir -p ~/Applications && cp -R build/Filer.app ~/Applications/
open ~/Applications/Filer.app
```

A tray icon appears in the menu bar. Filer starts paused, so nothing moves yet.

For shorter commands in the rest of this guide:

```sh
alias filer="$HOME/Applications/Filer.app/Contents/MacOS/Filer"
```

## 2. Choose your rules

The first run creates starter rules in `~/.config/filer/rules.json`. They cover screenshots, statements, insurance, tax and salary, medical, invoices, agreements, work and installers.

Edit them by hand with [RULES.md](RULES.md), or ask an AI agent. For example, open Claude Code in this folder and say:

> Read CLAUDE.md, look at the file names in my Downloads, and suggest Filer rules for me.

An agent sends what it reads to its provider. Filer itself sends nothing.

## 3. Preview

```sh
filer check      # is the rules file valid?
filer preview    # what would move, and where? Moves nothing
```

## 4. Start

Click the tray icon and choose **Start filing**. **Up next** shows the same preview as the command. macOS asks for access to the folders your rules use; allow them. Files already in those folders are sorted too, not only new ones.

To open Filer at login, add it in System Settings > General > Login Items.

Don't run Filer on the same folders as another file sorter, such as Hazel or Forel.

Filer follows the system's light or dark mode. To fix one, use the **…** menu.

## Update

Quit Filer from its **…** menu, then:

```sh
git pull && ./build.sh
rm -rf ~/Applications/Filer.app && cp -R build/Filer.app ~/Applications/
open ~/Applications/Filer.app
```

Your rules and history are kept. macOS may ask for folder access again.

## Remove

Quit Filer, then delete `~/Applications/Filer.app`, `~/.config/filer` and `~/Library/Application Support/Filer`. Your sorted files stay where they are.

## Problems

| What you see | What to do |
|---|---|
| Warning triangle in the menu bar | Click it to read the problem. Usually the rules file; run `filer check` |
| Nothing moves | Check that it isn't paused, then run `filer preview` |
| `preview` works but the app moves nothing | Allow Filer under System Settings > Privacy & Security > Files and Folders |
| A file went to the wrong place | On the Home screen, use **Put back** (the curved arrow) next to the file. That file is then left alone |
| A password-protected PDF stays put | It can only be matched by name |
