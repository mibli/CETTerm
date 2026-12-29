-- CET's loadstring binds compiled chunks to this mod's persistent sandbox.
-- No separate VM, sandbox-0 hooks, or changes to the shared CET logger.
local compile = loadstring
local protectedCall = pcall
local toString = tostring
local concat = table.concat
local selectValue = select

local function pack(...)
    return { n = selectValue("#", ...), ... }
end

local function display(value)
    local ok, text = protectedCall(toString, value)
    return ok and text or "<tostring failed>"
end

local function formatValues(...)
    local values = {}
    for i = 1, selectValue("#", ...) do
        values[i] = display(selectValue(i, ...))
    end
    return concat(values, "\t")
end

local function execute(source)
    local chunk, compileError = compile(source, "=CETTerm")
    if not chunk then
        return { status = 1, output = "", values = "", error = display(compileError) }
    end

    local lines = {}
    local previousPrint = print
    -- CET serializes Lua callbacks. Override only this mod's sandbox print
    -- during synchronous evaluation, and restore it even if the chunk errors.
    print = function(...)
        lines[#lines + 1] = formatValues(...) .. "\n"
    end
    local outcome = pack(protectedCall(chunk))
    print = previousPrint

    local result = { status = 0, output = concat(lines), values = "", error = "" }
    if outcome[1] then
        local values = {}
        for i = 2, outcome.n do
            values[#values + 1] = display(outcome[i])
        end
        result.values = concat(values, "\t")
    else
        result.status = 2
        result.error = display(outcome[2])
    end
    return result
end

return { execute = execute }
