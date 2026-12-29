-- [Temporary] Drive the native RTTI probe from CET's verified onUpdate event.
local execution = require("execution")
local session = nil
local failed = false

local function stop()
    if session then
        local ok, err = pcall(function()
            Game.CETTermEndSession(session)
        end)
        if not ok then
            print("[CETTerm RTTI] EndSession failed: " .. tostring(err))
        end
        session = nil
    end
end

local function update()
    if failed then
        return
    end

    local ok, err = pcall(function()
        if not session then
            local token = Game.CETTermBeginSession()
            assert(type(token) == "number" and token > 0, "native session unavailable")
            session = token
            print("[CETTerm RTTI] session=" .. session)
            -- Defer the first request until the next onUpdate.
            return
        end

        local available, id, source = Game.CETTermTakeRequest(session)
        assert(type(available) == "boolean", "unexpected request availability")
        if not available then
            return
        end
        assert(type(id) == "number" and id > 0, "invalid out id")
        assert(type(source) == "string", "invalid out source")
        print("[CETTerm RTTI] received id=" .. id .. "; source bytes=" .. #source)

        local executed, result = pcall(execution.execute, source)
        if not executed then
            result = { status = 2, output = "", values = "", error = tostring(result) }
        end
        assert(
            Game.CETTermComplete(
                session,
                id,
                result.status,
                result.output,
                result.values,
                result.error
            ),
            "native completion rejected"
        )
        print("[CETTerm RTTI] completion accepted; id=" .. id .. "; status=" .. result.status)
    end)
    if not ok then
        failed = true
        print("[CETTerm RTTI] probe stopped: " .. tostring(err))
        stop()
    end
end

return { update = update, stop = stop }
