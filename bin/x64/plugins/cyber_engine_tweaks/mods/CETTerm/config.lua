local defaults = [[{
    "scrollbackLines": 10000,
    "historyCommands": 1000,
    "autoFocus": true,
    "logCommands": true
}
]]

local function readConfig()
    local file = io.open("config.json", "rb")
    if not file then
        -- Never truncate an existing file if the read failed for another reason.
        file = assert(io.open("config.json", "ab"))
        local empty = file:seek("end") == 0
        local written = empty and file:write(defaults)
        local closed = file:close()
        assert(written and closed, "Cannot create config.json")
        return defaults
    end
    local text = file:read("*a")
    file:close()
    return assert(text)
end

local function loadConfig()
    local config = json.decode(readConfig())
    assert(type(config) == "table", "Expected a JSON object")
    local result = json.decode(defaults)
    for key, default in pairs(result) do
        local value = config[key]
        if value ~= nil then
            assert(type(value) == type(default), "Invalid type for " .. key)
            if type(default) == "number" then
                assert(
                    value >= 1 and value <= 2147483647 and value % 1 == 0,
                    "Invalid limit for " .. key
                )
            end
            result[key] = value
        end
    end
    return result
end

local ok, config = pcall(loadConfig)
if ok then
    return config
end

spdlog.warning("Cannot load config.json: " .. tostring(config))
-- An invalid limit must not prune saved commands or turn logging back on.
local fallback = json.decode(defaults)
fallback.logCommands = false
fallback.invalid = true
return fallback
