-- CET owns the sandbox database and closes it on reload.
local database = db
local limit = 1000
local entries = {}
local position
local draft

local function loadHistory()
    assert(database:exec([[
        CREATE TABLE IF NOT EXISTS cetterm_history (
            id INTEGER PRIMARY KEY, source TEXT NOT NULL
        )
    ]]) == sqlite3.OK)
    for row in
        database:nrows([[
        SELECT source FROM (
            SELECT id, source FROM cetterm_history ORDER BY id DESC LIMIT ]] .. limit .. [[
        ) ORDER BY id
    ]])
    do
        entries[#entries + 1] = row.source
    end
end

local function save(source)
    local statement = assert(database:prepare("INSERT INTO cetterm_history(source) VALUES (?)"))
    local saved = statement:bind(1, source) == sqlite3.OK and statement:step() == sqlite3.DONE
    statement:finalize()
    assert(saved)
    assert(
        database:exec("DELETE FROM cetterm_history WHERE id <= last_insert_rowid() - " .. limit)
            == sqlite3.OK
    )
end

local persistent = pcall(loadHistory)

local function record(source)
    position, draft = nil, nil
    if entries[#entries] == source then
        return persistent
    end
    entries[#entries + 1] = source
    if #entries > limit then
        table.remove(entries, 1)
    end
    if persistent then
        persistent = pcall(save, source)
    end
    return persistent
end

local function recall(delta, current)
    local nextPosition = (position or #entries + 1) + delta
    if nextPosition < 1 or nextPosition > #entries + 1 then
        return nil
    end
    if not position then
        draft = current
    end
    if nextPosition == #entries + 1 then
        position = nil
        return draft
    end
    position = nextPosition
    return entries[position]
end

return { record = record, recall = recall }
