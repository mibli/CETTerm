-- Exercise in-memory recall without CET or a database.
package.loaded.config = { historyCommands = 3 }
local history = dofile("bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/history.lua")
local command = "local n = 1\nreturn n"
local indented = "local n = 1\n    return n"

history.record(command)
history.record(command)
assert(history.recall(-1, "draft") == command)
assert(history.recall(-1, command) == nil)

-- Submitting a recalled duplicate must reset navigation and discard the old draft.
history.record(command)
assert(history.recall(-1, "new draft") == command)
assert(history.recall(1, command) == "new draft")

history.record(indented)
history.record(command)
assert(history.recall(-1, "") == command)
assert(history.recall(-1, command) == indented)
assert(history.recall(-1, indented) == command)
assert(history.recall(-1, command) == nil)
local literal = 'print("[100%]")'
history.record(literal)
assert(history.search("") == 3)
assert(history.search(command, 2) == nil)
local newest, text = history.search("")
assert(text == literal)
assert(history.search("[100%]") == newest)
assert(history.search("missing") == nil)
assert(history.search("RETURN") == nil)

local index, match = history.search("return n")
assert(match == command)
local older, previous = history.search("return n", index)
assert(previous == indented)
assert(history.search("return n", 1) == nil)
assert(history.selectEntry(older, "original") == indented)
assert(history.search("print") == newest)
assert(history.recall(1, indented) == command)
assert(history.recall(1, command) == literal)
assert(history.recall(1, literal) == "original")
print("Command history tests passed")
