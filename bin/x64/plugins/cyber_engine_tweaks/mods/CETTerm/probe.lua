-- [Temporary] CET compatibility and history serialization experiment.
-- Fixed harmless fixtures only; no external command endpoint or history writes.

local prefix = "[CETTerm probe] "

local function report(message)
    print(prefix .. message)
end

local function reportCapabilities()
    local capabilities = {
        { "Game", type(Game) },
        { "TweakDB", type(TweakDB) },
        { "GameOptions", type(GameOptions) },
        { "GetMod", type(GetMod) },
        { "NewObject", type(NewObject) },
        { "GetSingleton", type(GetSingleton) },
        { "Override", type(Override) },
        { "Observe", type(Observe) },
        { "ObserveBefore", type(ObserveBefore) },
        { "ObserveAfter", type(ObserveAfter) },
        { "ImGui", type(ImGui) },
        { "print", type(print) },
        { "loadstring", type(loadstring) },
    }
    local descriptions = {}

    for _, capability in ipairs(capabilities) do
        descriptions[#descriptions + 1] = capability[1] .. "=" .. capability[2]
    end

    local version = type(GetVersion) == "function" and tostring(GetVersion()) or "unknown"
    report("CET=" .. version .. "; Lua=" .. _VERSION)
    report("API: " .. table.concat(descriptions, ", "))
end

local fixtures = {
    {
        name = "line comment",
        source = [=[
local value = 40 -- ordinary comment
return value + 2
]=],
        expected = 42,
    },
    {
        name = "indented long string",
        source = [=[
local value = [==[
first
    second]==]
return value
]=],
        expected = "first\n    second",
    },
    {
        name = "escaped whitespace",
        source = [=[
return "first\n\tsecond"
]=],
        expected = "first\n\tsecond",
    },
}

local function evaluate(source)
    local chunk, compileError = loadstring(source)

    if not chunk then
        return false, compileError
    end

    return pcall(chunk)
end

local function probeFixture(parser, fixture)
    local originalOK, originalResult = evaluate(fixture.source)

    if not originalOK or originalResult ~= fixture.expected then
        report(fixture.name .. ": original fixture failed: " .. tostring(originalResult))
        return
    end

    local parseOK, ast, parseError = pcall(parser.parse, fixture.source)

    if not parseOK or not ast then
        report(fixture.name .. ": parser rejected input: " .. tostring(parseError or ast))
        return
    end

    local serializeOK, compact, serializeError = pcall(parser.toLua, ast, false)

    if not serializeOK or type(compact) ~= "string" then
        report(fixture.name .. ": serialization failed: " .. tostring(serializeError or compact))
        return
    end

    local compactOK, compactResult = evaluate(compact)
    local equivalent = compactOK and compactResult == originalResult
    local singleLine = not compact:find("[\r\n]")

    report(
        fixture.name
            .. ": semantic equivalence="
            .. tostring(equivalent)
            .. "; single line="
            .. tostring(singleLine)
            .. "; "
            .. (equivalent and singleLine and "export candidate" or "skip export")
    )
end

local function run()
    reportCapabilities()
    local loaded, parser, requireError = pcall(require, "dumbParser")

    if not loaded or type(parser) ~= "table" then
        report("DumbLuaParser unavailable: " .. tostring(requireError or parser))
        return
    end

    report("DumbLuaParser loaded")

    for _, fixture in ipairs(fixtures) do
        probeFixture(parser, fixture)
    end
end

local bridge = require("bridge")

local firstUpdate = true
local afterOverlayClose = false

registerForEvent("onInit", run)
registerForEvent("onUpdate", function()
    if firstUpdate then
        report("onUpdate observed")
        firstUpdate = false
    end

    bridge.update()

    if afterOverlayClose then
        report("onUpdate observed after overlay close")
        afterOverlayClose = false
    end
end)
registerForEvent("onOverlayClose", function()
    afterOverlayClose = true
end)

registerForEvent("onShutdown", bridge.stop)

return { run = run }
