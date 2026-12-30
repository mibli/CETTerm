# CETTerm Usage

## Using the editor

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
You can scroll back freely until more output arrives. Select a range
and press Ctrl+C or use **Copy output** for all retained lines. **Clear output** keeps the draft intact. Closing the overlay
retains both panes. Reloading mods restores output and discards the draft.
A fresh game launch starts with empty output.

CET uses the same shutdown event for reload and exit. CETTerm saves one
plain-text snapshot in its mod database at shutdown. It can remain on disk
until the next load. CET 1.39.2 and 1.40.0 expose `Game` at mod load only
on reload, so CETTerm restores the snapshot only then and deletes the row
on either load path. Clear output before exiting to skip saving it.

## Delaying part of a command

Put `--@sleep` and a number of seconds on their own line between complete
Lua chunks. Fractional seconds work. Use `--@sleep 0` to wait until the
next CET update. A directive cannot split a loop, function or other Lua block.

```lua
cettermCount = 3
print("Starting", cettermCount)
--@sleep 0.5
cettermCount = cettermCount + 1
print("Resumed", cettermCount)
--@sleep 1
return cettermCount
```

Each section runs as a separate Lua chunk. **Locals go out
of scope at each `--@sleep`.** Use globals to share values across sections.
Globals also persist across commands, so set them to `nil` when done.
Each section displays its prints and return values when it finishes.
Return values do not become arguments to the next section.

CETTerm checks all sections for syntax errors before starting. A runtime
error stops the remaining sections. History keeps the whole command.
While **Sleeping**, you can edit the next draft. Wait for completion or
click **Stop** before submitting it. Stop cancels future sections and
leaves earlier changes in place. Closing the overlay lets execution
continue on CET updates. Reloading mods cancels the command.

## Configuration and logging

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

With `autoFocus` enabled (the default), CETTerm focuses the input once each
time the overlay opens. Set it to `false` to keep focus with another window.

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

With a single-line or empty draft, Up recalls older commands and Down moves
forward. Ctrl+Up and Ctrl+Down work with any draft. Once the input spans
multiple lines, plain arrows move the caret, even on the first or last line.
Moving past the newest entry restores the unfinished draft. Recall
only fills the editor. Press Enter to run a recalled command.

Press Ctrl+R in CETTerm to search newest first. Type a literal, case-sensitive
substring in the bottom field to filter the preview above it. Tab inserts a
literal tab into the query. Ctrl+R again finds an older match. Enter
loads the match for editing without running it. Escape returns to the draft.

Consecutive identical submissions execute every time but share one history
entry. Whitespace and line breaks count. Repeating a command after another
command adds a new entry. By default CETTerm keeps the latest 1,000 entries,
including errors, as plain text in the mod's own `db.sqlite3` database.
Avoid entering secrets. The archive never includes the database. CET opens
and closes it, and CETTerm leaves the original console history untouched.
If storage fails, recall continues in memory and the status reports that
history was not saved. Unfinished drafts do not survive reloads.
