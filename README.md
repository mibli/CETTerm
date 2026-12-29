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

Install CET first, then import `CETTerm.zip` into Your favourite Mod Manager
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
    "logCommands": true
}
```

## Usage

Type `help()` into CETTerm window for help :D
Or check [USAGE.md](USAGE.md) for more detailed instructions.

## Development

To build simply use:

```bash
make
```

Additional targets are:

```
make package    # packages the CETTerm.zip
make test       # runs the execution and history tests with LuaJIT.
#  Use `make test LUA=lua` to select another Lua interpreter.
make check      # also runs lua-language-server and StyLua checks.
make format     # formats the mod and tests with StyLua.
make clean      # removes the generated archive and its temporary file.
```
