# CETTerm

CETTerm comes in rescue to all of users that struggle with CET Console's
limitations. CETTerm is intentionally small - it adds a terminal-like
console with features You missed!

![CETTerm Window](CETTerm.png)

## Features:

- Multi-line selection in log window!
- Multi-line edit field (it resizes automagically!)
- Command history (now with de-duplication of last-commands!)
- Ctrl+R command history search! (every terminal user's favorite feature)
- Logging to `bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/CETTerm.log`
- Persistent history (with configurable length)
- Configurable scroll-back length!
- Session-persistent log!
- Automatic log scrolling!

## Installation

Install CET first, then import the CETTerm ZIP into Your favourite Mod Manager
and enable it. Disable older CETTerm packages that use the same mod path.
CETTerm needs only CET. It was tested with CET v1.39.2 and game 2.51
(3.0.88.65183).

## Configuration

CETTerm creates `config.json` in `bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/`
on first load. Edit it and use **Reload All Mods** in CET (or restart the game).

```json
{
    "scrollbackLines": 10000,
    "historyCommands": 1000,
    "autoFocus": true,
    "logCommands": true
}
```

Set `autoFocus` to `false` to leave keyboard focus alone when the overlay opens.

## Usage

Type `help()` into CETTerm window for help :D
Or check [USAGE.md](USAGE.md) for more detailed instructions.

## Development

Run `make` from a clean Git checkout at a release tag. Packaging requires
Git, Bash, GNU Make and Info-ZIP. Include tags when cloning.

For example, `v1.0.0` produces `dist/1.0.0/CETTerm.zip`. Upload that ZIP
to [CETTerm on Nexus Mods](https://www.nexusmods.com/cyberpunk2077/mods/42821)
and enter `1.0.0` as the file version. The ZIP contains the four Lua files
and the MIT license. Mod managers handle download and install metadata.

Packaging stops if HEAD has zero or multiple matching
`vMAJOR.MINOR.PATCH` tags, or Git reports staged, modified or untracked files.

Tests and checks work without a release tag.

```bash
make package    # same as make
make test       # run the execution and history tests with LuaJIT
make test LUA=lua
make check      # run tests, lua-language-server and StyLua checks
make format     # format the mod and tests with StyLua
make clean      # remove packaged CETTerm releases from dist/
```
