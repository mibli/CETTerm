local mod = "bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/"
package.path = mod .. "?.lua;" .. package.path
loadstring = loadstring or load
Game = io.stdout
local originalPrint = print
local execution = require("execution")
local source = [=[local number = 40
print("CETTerm", type(Game))
return number + 2, "first\n    second", nil]=]
local result = execution.execute(source)
assert(result.status == 0)
assert(result.output == "CETTerm\tuserdata\n", result.output)
assert(result.values == "42\tfirst\n    second\tnil", result.values)
assert(result.error == "")
assert(print == originalPrint)
result = execution.execute("local =")
assert(result.status == 1 and result.error ~= "")
result = execution.execute('print("before"); error("expected")')
assert(result.status == 2 and result.output == "before\n" and result.error:find("expected"))
assert(print == originalPrint)
assert(execution.execute("cetterm_global = 73").status == 0)
assert(execution.execute("return cetterm_global, nil, false").values == "73\tnil\tfalse")
print("Lua execution tests passed")
