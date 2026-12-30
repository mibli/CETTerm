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

result = execution.execute([=[
local sectionLocal = 41
sharedCount = sectionLocal
print("start")
return 7, nil
--@sleep 0.5
sharedCount = sharedCount + 1
print(sectionLocal, select("#", ...))
--@sleep 0
return sharedCount
]=])
assert(result.output == "start\n" and result.values == "7\tnil" and print == originalPrint)
assert(execution.update(result.waiting, 0.25) == nil)
result = execution.update(result.waiting, 0.25)
assert(result.output == "nil\t0\n")
assert(result.waiting and print == originalPrint)
result = execution.update(result.waiting, 0)
assert(not result.waiting and result.values == "42")

for _, bad in ipairs({
    "--@sleep",
    "--@sleep -1",
    "--@sleep 1e999",
    "--@sleep later",
    "--@sleep 1\nlocal =",
}) do
    result = execution.execute("cetterm_global = 1\n" .. bad)
    assert(result.status == 1 and cetterm_global == 73)
end
result = execution.execute("--@sleep 1\nprint(123); error('stop')\n--@sleep 1\ncetterm_global = 1")
result = execution.update(result.waiting, 2)
assert(result.status == 2 and result.output == "123\n" and not result.waiting)
assert(print == originalPrint and cetterm_global == 73)

result = execution.execute([==[
--[=[
--@sleep 1
]=]
local s = [[
--@sleep 2
]]
local quoted = "a\
--@sleep 3\
b"
return s, quoted --@sleep 4
]==])
assert(result.values == "--@sleep 2\n\ta\n--@sleep 3\nb", result.error)
result = execution.execute("return 1\r\n  --@sleep 0  \r\nreturn 1")
assert(execution.update(result.waiting, 0).values == "1")
print("Lua execution tests passed")
