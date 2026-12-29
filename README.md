# CETTerm

CETTerm is a multiline Lua editor for an installed, unmodified Cyber Engine Tweaks.
The editor uses CET alone. The older RTTI experiment builds separately.

Target reference: CET v1.40.0 (`b96096cba5f31f6d941d7204c8a0fe02a5ab2660`).
Lua integration observed on CET v1.39.2 with game 2.51 (3.0.88.65183).
The native probe targets that game version via the pinned RED4ext SDK.
No CET source is bundled or patched.

## Lua editor

Build with Meson 1.3+, Ninja, Bash and zip.

```sh
meson setup build/host
meson compile -C build/host editor
```

Disable previous CETTerm probes in Amethyst before installing
`build/host/CETTerm-editor.zip`. They share the same CET mod path.
Open the CET overlay. The input grows from one to ten visible rows as you
type or paste. Longer drafts scroll within the field. Small windows reserve
space for output. Enter queues the whole draft, clears it and returns focus to
the input. Shift+Enter and Ctrl+Enter insert newlines. Tab inserts
a tab. Use Ctrl+A followed by Backspace to clear the draft. Type `help()`
in CETTerm to see the bindings. The input holds at most 65,535 bytes.
ImGui can reject oversized pastes, so review the draft before running it.

The next onUpdate executes the submitted snapshot in the mod sandbox.
By default, the upper pane retains the latest 10,000 lines of printed text, return values
and errors. New output and restored scrollback scroll to the bottom once.
You can scroll back freely until more output arrives. Select a range and press Ctrl+C or use **Copy output** for all
retained lines. **Clear output** keeps the draft intact. Closing the overlay
retains both panes. Reloading mods restores output and discards the draft.
A fresh game launch starts with empty output.

CET uses the same shutdown event for reload and exit. CETTerm saves one
plain-text snapshot in its mod database at shutdown. It can remain on disk
until the next load. CET 1.39.2 and 1.40.0 expose `Game` at mod load only
on reload, so CETTerm restores the snapshot only then and deletes the row
on either load path. Clear output before exiting to skip saving it.

### Configuration and logging

CETTerm creates `config.json` in `bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/`
on first load. Edit it and use **Reload All Mods** in CET. The ZIP omits
this file so it cannot overwrite an existing configuration.

```json
{
    "scrollbackLines": 10000,
    "historyCommands": 1000,
    "logCommands": true
}
```

Both limits are positive integers. Reducing a limit discards older entries
on load. Missing keys use defaults. An invalid setting leaves the file and
saved history untouched. New commands stay in memory and command logging
stops until you fix the file and reload.

CET's mod logger writes every submitted command and its output, return
values or error to `CETTerm.log` beside the configuration. This includes
repeated commands and text beyond the scrollback limit. Set `logCommands`
to `false` to stop future command logging. This does not disable SQLite
history, remove existing logs or suppress diagnostics. CETTerm does not
synchronize commands or results with CET's console.

### Command history

With the input focused, Ctrl+Up recalls older submissions and Ctrl+Down moves
forward. Moving past the newest entry restores the unfinished draft. Recall
only fills the editor. Press Enter to run a recalled command.

Press Ctrl+R in CETTerm to search newest first. Type a literal, case-sensitive
substring in the bottom field to filter the preview above it. Tab inserts a
literal tab into the query. Ctrl+R again finds an older match. Enter
loads the match for editing without running it. Escape returns to the draft.

Consecutive identical submissions execute every time but share one history
entry. Whitespace and line breaks count. Repeating a command after another
command adds a new entry. By default CETTerm keeps the latest 1,000 entries, including errors,
as plain text in the mod's own `db.sqlite3` (`cetterm_history` table).
Avoid entering secrets. The archive never includes the database. CET opens
and closes it, and CETTerm leaves the original console history untouched.
If storage fails, recall continues in memory and the status reports that
history was not saved. Unfinished drafts do not survive reloads.

## Probe builds

Requires Meson 1.3+, Ninja, Bash, Git, and zip. For the Windows native target
also provide clang-cl, lld-link, llvm-lib, and the xwin headers/libraries.
The cross files and SDK wrap reuse SkinShaker-C77's `feat-meson` approach.

```sh
meson setup build/windows \
  --cross-file meson/windows-msvc.ini \
  --cross-file meson/container-xwin.ini
meson compile -C build/windows package
```

The second cross file is optional; without it the first uses `.tools/xwin`.
With it, xwin must already be under `/opt/skinshaker-cache/xwin`. The output is
`build/windows/CETTerm-rtti-probe.zip`, including the DLL, CET Lua files,
DumbLuaParser and both dependency licenses. `meson compile -C build/windows native`
builds only the plugin. No build step modifies the game.

The Lua-only package is still available for the original compatibility probe:

```sh
meson setup build/host -Dbuild_tests=true
meson compile -C build/host package
meson test -C build/host --print-errorlogs
```

On Linux the native plugin is disabled in this configuration. The Lua-only
ZIP reports the missing RTTI bridge once and retains the original probe.

## Validation

```sh
meson compile -C build/host check
meson compile -C build/host lint
meson compile -C build/host format
lua tests/execution.lua
lua tests/history.lua
```

The first three targets require StyLua or lua-language-server. Formatting targets
only CETTerm's Lua, never the imported parser. The portable exchange tests use
only the standard library, and the Lua test uses no game objects.

## Native RTTI experiment

1. Extract the Windows RTTI probe ZIP into the Cyberpunk installation directory,
   with CET and RED4ext already installed. Restart the game.
2. Open the original CET console. The prior compatibility and parser probes still
   run. The first CET update opens a native session. The next retrieves one fixed
   multiline command:

   ```lua
   local number = 40
   print("CETTerm RTTI", type(Game))
   return number + 2, "first\n    second", nil
   ```

3. Look for `[CETTerm RTTI]` session, received request and completion messages in
   CET's console or scripting.log. The RED4ext plugin log should contain
   `[Temporary] RTTI round trip: PASS`, with ID, status, output and values.
   The native check compares the actual round-trip data, including the newline
   and trailing nil. A failure is useful evidence; do not assume the ABI is
   validated if these messages are missing.
4. Reload CET mods (or restart) and verify that the next session and request IDs
   within the same process increase. Close the overlay and reopen it to confirm
   the existing close/update probe still reports.

The probe does not install a terminal, accept external commands, modify game
state, read CET logs as a result transport, or edit history. Remove the CETTerm
mod and RED4ext plugin directories to uninstall.

See [Lua evidence](docs/ai/cet-lua-probe.md) and
[RTTI probe boundaries](docs/ai/cet-rtti-probe.md).

## Third-party code

DumbLuaParser 2.3.0 is copied unchanged under `external/DumbLuaParser/`; see its
UPSTREAM.md and MIT license. RED4ext.SDK is fetched via a Meson wrap pinned to
`f9b8e142ef2c151025190fa0ab8210f3d94429bc` (same pin as SkinShaker-C77).
Its license is included in the native ZIP. No license for CETTerm's own source
is selected by this scaffold.
