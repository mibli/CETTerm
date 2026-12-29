local mod = "bin/x64/plugins/cyber_engine_tweaks/mods/CETTerm/"
package.path = mod .. "?.lua;" .. package.path
loadstring = loadstring or load
Game = io.stdout
local originalPrint = print
local execution = require("execution")
local source = [=[local number = 40
print("CETTerm RTTI", type(Game))
return number + 2, "first\n    second", nil]=]
local result = execution.execute(source)
assert(result.status == 0)
assert(result.output == "CETTerm RTTI\tuserdata\n", result.output)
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
-- Exercise bridge logic with only fake boundary values, not the engine.
local started, taken, completed, ended = 0, 0, 0, 0
local functions = {
    CETTermBeginSession = function()
        started = started + 1
        return started
    end,
    CETTermTakeRequest = function(session)
        assert(session == started)
        taken = taken + 1
        if taken == 1 then
            return true, 9, 'print("hello"); return 42'
        end
        return false, 0, ""
    end,
    CETTermComplete = function(session, id, status, output, values, err)
        assert(session == started and id == 9 and status == 0)
        assert(output == "hello\n" and values == "42" and err == "")
        completed = completed + 1
        return true
    end,
    CETTermEndSession = function(session)
        assert(session == started)
        ended = ended + 1
    end,
}
Game = setmetatable({}, { __index = functions })
local bridge = require("bridge")
for session = 1, 2 do
    taken = 0
    bridge.update()
    assert(started == session and taken == 0)
    bridge.update()
    assert(taken == 1 and completed == session)
    bridge.update()
    bridge.update()
    assert(taken == 3 and completed == session)
    bridge.stop()
    bridge.stop()
    assert(ended == session)
end
print("Lua execution and bridge tests passed")
