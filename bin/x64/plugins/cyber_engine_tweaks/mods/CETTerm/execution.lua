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

local toNumber = tonumber

-- Track only literals and comments that can hide a directive on another line.
local function scanLine(line, closing)
    local i = 1
    while i <= #line do
        if closing == '"' or closing == "'" then
            local c = line:sub(i, i)
            if c == "\\" then
                i = i + 2
            else
                if c == closing then
                    closing = nil
                end
                i = i + 1
            end
        elseif closing then
            local _, last = line:find(closing, i, true)
            if not last then
                return closing
            end
            closing = nil
            i = last + 1
        else
            local start = line:find("[\"'%[%-]", i)
            if not start then
                break
            end
            local c = line:sub(start, start)
            local comment = line:sub(start, start + 1) == "--"
            i = comment and start + 2 or start
            local equals = line:match("^%[(=*)%[", i)
            if equals then
                closing = "]" .. equals .. "]"
                i = i + #equals + 2
            elseif comment then
                break
            else
                if c == '"' or c == "'" then
                    closing = c
                end
                i = i + 1
            end
        end
    end
    return closing
end

local function prepare(source)
    local sections = {}
    local first = 1
    local function add(last, delay)
        local chunk, err = compile(source:sub(first, last), "=CETTerm")
        if not chunk then
            return display(err)
        end
        sections[#sections + 1] = { chunk = chunk, delay = delay }
    end

    if source:find("--@sleep", 1, true) then
        source = source:gsub("\r\n", "\n"):gsub("\r", "\n")
        local closing
        for start, line in (source .. "\n"):gmatch("()([^\n]*)\n") do
            local arg = not closing and line:match("^%s*%-%-@sleep%s+(.*)$")
            if arg or (not closing and line:match("^%s*%-%-@sleep$")) then
                local delay = arg and toNumber(arg)
                if not delay or not (delay >= 0 and delay < math.huge) then
                    return nil, "--@sleep expects a finite, non-negative number of seconds"
                end
                local err = add(start - 1, delay)
                if err then
                    return nil, err
                end
                first = start + #line + 1
            else
                closing = scanLine(line, closing)
            end
        end
    end
    local err = add(#source)
    if err then
        return nil, err
    end
    return { sections = sections, index = 1 }
end

local function run(job)
    local section = job.sections[job.index]
    local lines = {}
    local previousPrint = print
    -- Restore the sandbox print between sections, including while sleeping.
    print = function(...)
        lines[#lines + 1] = formatValues(...) .. "\n"
    end
    local outcome = pack(protectedCall(section.chunk))
    print = previousPrint

    local result = { status = 0, output = concat(lines), values = "", error = "" }
    if not outcome[1] then
        result.status = 2
        result.error = display(outcome[2])
    else
        local values = {}
        for i = 2, outcome.n do
            values[#values + 1] = display(outcome[i])
        end
        result.values = concat(values, "\t")
        if section.delay then
            job.index = job.index + 1
            job.remaining = section.delay
            result.waiting = job
        end
    end
    return result
end

local function execute(source)
    local job, err = prepare(source)
    if not job then
        return { status = 1, output = "", values = "", error = err }
    end
    return run(job)
end

-- Called once per subsequent CET update, even for a zero-second delay.
local function update(job, delta)
    job.remaining = job.remaining - delta
    if job.remaining <= 0 then
        return run(job)
    end
end

return { execute = execute, update = update }
