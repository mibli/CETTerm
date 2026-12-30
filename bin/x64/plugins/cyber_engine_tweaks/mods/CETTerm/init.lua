local execution = require("execution")
local history = require("history")
local historySaved = true
local focusInput = false
local focusOnOpen = false
local search
local inputId = "##source"
local visible = false
local source = ""
local pending
local waiting
local status = "Ready"
local output = ""
local outputLines = 0
local scrollToBottom = false
local config = require("config")
local maxLines = config.scrollbackLines
local maxInputRows = 10

-- CET resizes a byte buffer on each draw. Reserve one byte for the terminator.
local capacity = 65536
local refocus = false

-- Commands share this mod's sandbox. Leave an existing help function alone.
if help == nil then
    function help()
        print([[CETTerm
Enter                 Run and clear the whole draft
Shift/Ctrl+Enter      Insert a newline
Tab                   Insert a tab in the draft or search query
Ctrl+R                Search history, repeat for older matches
                      Enter loads for editing, Esc cancels
Up / Down             Older / newer command on a single line
Ctrl+Up / Ctrl+Down   Browse history on any line
Ctrl+A                Select all in the focused pane
Ctrl+C                Copy selection
Ctrl+X / Ctrl+V       Cut / paste in the input
Ctrl+A, Backspace     Clear input
Ctrl+Z / Ctrl+Y       Undo / redo
--@sleep 0.5          Delay the next section. Only globals carry over.]])
        print("Input limit: " .. (capacity - 1) .. " bytes. Oversized pastes may be rejected.")
        print("Scrollback: " .. maxLines .. " lines. Clear output keeps your draft.")
        print(
            "History: " .. config.historyCommands .. " commands. Edit config.json and reload mods."
        )
    end
end

local function appendOutput(text)
    if text == "" then
        return
    end

    -- Count only the new lines. A trailing newline already separates results.
    local _, breaks = text:gsub("\n", "")
    outputLines = outputLines + breaks + (text:sub(-1) == "\n" and 0 or 1)
    local separator = output ~= "" and output:sub(-1) ~= "\n" and "\n" or ""
    output = output .. separator .. text:gsub("%z", "\\0")
    scrollToBottom = true

    if outputLines > maxLines then
        local first = 1
        for _ = 1, outputLines - maxLines do
            first = output:find("\n", first, true) + 1
        end
        output = output:sub(first)
        outputLines = maxLines
    end
end

-- CET 1.39.2 and 1.40.0 first load mods before exposing Game. Reloads
-- recreate the sandbox after Game is available. Check here, before onInit.
local database = db
local function takeScrollback()
    assert(
        database:exec(
            "CREATE TABLE IF NOT EXISTS cetterm_scrollback (id INTEGER PRIMARY KEY, content TEXT NOT NULL)"
        ) == sqlite3.OK
    )
    local text
    if Game ~= nil then
        for row in database:nrows("SELECT content FROM cetterm_scrollback WHERE id = 1") do
            text = row.content
        end
    end
    assert(database:exec("DELETE FROM cetterm_scrollback") == sqlite3.OK)
    if text then
        appendOutput(text)
    end
end

local function saveScrollback()
    if output == "" then
        return
    end
    local statement =
        assert(database:prepare("INSERT OR REPLACE INTO cetterm_scrollback VALUES (1, ?)"))
    local saved = statement:bind(1, output) == sqlite3.OK and statement:step() == sqlite3.DONE
    statement:finalize()
    assert(saved)
end

local restoreSucceeded = pcall(takeScrollback)
if not restoreSucceeded then
    spdlog.warning("Scrollback will not survive reload.")
end
registerForEvent("onShutdown", function()
    pending, waiting = nil, nil
    if restoreSucceeded and not pcall(saveScrollback) then
        spdlog.warning("Could not save scrollback for reload.")
    end
end)

local function inputFlags()
    -- ImGui 1.91 treats focus requests as tab navigation, which AllowTabInput
    -- rejects. Omit that flag only on the draw that receives focus.
    local flags = ImGuiInputTextFlags.EnterReturnsTrue
    if not refocus then
        flags = flags + ImGuiInputTextFlags.AllowTabInput
    end

    -- ImGui switches between Enter and Ctrl+Enter for newlines. Use plain
    -- newline mode for Shift unless Ctrl is also down.
    local down = ImGui.IsKeyDown
    if down(ImGuiKey.LeftCtrl) or down(ImGuiKey.RightCtrl) then
        return flags + ImGuiInputTextFlags.CtrlEnterForNewLine
    end
    if down(ImGuiKey.LeftShift) or down(ImGuiKey.RightShift) then
        return flags
    end
    return flags + ImGuiInputTextFlags.CtrlEnterForNewLine
end

registerForEvent("onOverlayOpen", function()
    visible = true
    focusOnOpen = config.autoFocus
end)

registerForEvent("onOverlayClose", function()
    visible = false
    focusOnOpen, focusInput = false, false
    search = nil
    refocus = false
end)

registerForEvent("onUpdate", function(delta)
    local result
    local prefix = ""
    if waiting then
        result = execution.update(waiting, delta)
        if not result then
            return
        end
    elseif pending then
        local command = pending
        pending = nil
        historySaved = history.record(command)
        prefix = "> " .. command .. "\n"
        result = execution.execute(command)
    else
        return
    end

    waiting = result.waiting
    status = waiting and "Sleeping"
        or ({ [0] = "Success", "Compile error", "Runtime error" })[result.status]
    local text = prefix .. result.output .. result.values .. result.error
    if text == "" then
        return
    end
    appendOutput(text)
    if config.logCommands then
        local log = result.status == 0 and spdlog.info or spdlog.error
        log(text)
    end
end)

local function handleSearchKeys()
    if not ImGui.IsWindowFocused(ImGuiFocusedFlags.RootAndChildWindows) then
        return
    end
    if search and ImGui.IsKeyPressed(ImGuiKey.Escape, false) then
        search = nil
        focusInput = true
        return
    end
    if
        not (ImGui.IsKeyDown(ImGuiKey.LeftCtrl) or ImGui.IsKeyDown(ImGuiKey.RightCtrl))
        or not ImGui.IsKeyPressed(ImGuiKey.R, false)
    then
        return
    end
    if not search then
        search = { query = "", focus = true }
        search.index, search.text = history.search("")
    elseif search.index then
        local index, text = history.search(search.query, search.index)
        if index then
            search.index, search.text = index, text
        else
            search.exhausted = true
        end
    end
end

local function drawSearch(height)
    local preview = search.text or ""
    ImGui.PushStyleColor(ImGuiCol.FrameBg, 0.18, 0.18, 0.18, 1)
    ImGui.InputTextMultiline(
        "##preview",
        preview,
        #preview + 1,
        -1,
        height,
        ImGuiInputTextFlags.ReadOnly
    )
    ImGui.PopStyleColor()

    local hint = search.exhausted and "Oldest match" or "Ctrl+R older"
    ImGui.TextUnformatted(
        search.index and (hint .. "   Enter edit   Esc cancel") or "No match   Esc cancel"
    )

    if search.focus then
        ImGui.SetKeyboardFocusHere()
        search.focus = false
    end
    ImGui.SetNextItemWidth(-1)
    local query, accept = ImGui.InputTextWithHint(
        "##search",
        "Search history",
        search.query,
        capacity,
        ImGuiInputTextFlags.EnterReturnsTrue + ImGuiInputTextFlags.AllowTabInput
    )
    if query ~= search.query then
        search.query = query
        search.index, search.text = history.search(query)
        search.exhausted = false
    end
    if accept then
        if search.index then
            source = history.selectEntry(search.index, source) or source
            search = nil
            focusInput = true
        else
            ImGui.SetKeyboardFocusHere(-1)
        end
    end
end

local function historyDirection(rows)
    local down = ImGui.IsKeyDown
    if
        down(ImGuiKey.LeftShift)
        or down(ImGuiKey.RightShift)
        or down(ImGuiKey.LeftAlt)
        or down(ImGuiKey.RightAlt)
        or down(ImGuiKey.LeftSuper)
        or down(ImGuiKey.RightSuper)
    then
        return nil
    end
    -- CET's multiline binding does not expose the caret row.
    if rows > 1 and not (down(ImGuiKey.LeftCtrl) or down(ImGuiKey.RightCtrl)) then
        return nil
    end
    return ImGui.IsKeyPressed(ImGuiKey.UpArrow, false) and -1
        or ImGui.IsKeyPressed(ImGuiKey.DownArrow, false) and 1
end

local function drawEditor()
    if ImGui.Button("Clear output") then
        output = ""
        outputLines = 0
        scrollToBottom = false
        if not waiting then
            status = "Ready"
        end
    end
    ImGui.SameLine()
    if ImGui.Button("Copy output") and output ~= "" then
        ImGui.SetClipboardText(output)
    end
    ImGui.SameLine()
    if waiting then
        if ImGui.Button("Stop") then
            waiting = nil
            status = "Stopped"
        end
        ImGui.SameLine()
    end
    ImGui.TextUnformatted(
        (pending and "Queued" or status) .. (historySaved and "" or " (history not saved)")
    )

    handleSearchKeys()
    local _, height = ImGui.GetContentRegionAvail()
    local frame = ImGui.GetFrameHeight()
    local spacing = ImGui.GetFrameHeightWithSpacing() - frame
    local panes = height - spacing
    if search then
        panes = panes - ImGui.GetTextLineHeightWithSpacing() - ImGui.GetFrameHeightWithSpacing()
    end
    local text = search and (search.text or "") or source
    local rows = 1
    for _ in text:gmatch("\n") do
        rows = rows + 1
        if rows == maxInputRows then
            break
        end
    end
    -- Multiline text uses font height between rows, with frame padding only once.
    local desired = frame + (rows - 1) * ImGui.GetTextLineHeight()
    local inputHeight = math.max(frame, math.min(desired, panes - 2 * frame))
    -- Match CET's LogWindow background while retaining cross-line selection.
    ImGui.PushStyleColor(ImGuiCol.FrameBg, 0, 0, 0, 0.5)
    ImGui.InputTextMultiline(
        "##output",
        output,
        #output + 1,
        -1,
        math.max(2 * frame, panes - inputHeight),
        ImGuiInputTextFlags.ReadOnly
    )
    ImGui.PopStyleColor()
    if scrollToBottom then
        -- InputTextMultiline owns a child with the same ID. Re-enter it to
        -- target the new content end without scrolling the editor window.
        if ImGui.BeginChild("##output") then
            ImGui.SetScrollHereY(1)
            scrollToBottom = false
        end
        ImGui.EndChild()
    end

    if search then
        drawSearch(inputHeight)
        return
    end

    if focusInput then
        ImGui.SetKeyboardFocusHere()
    end
    local submitted
    source, submitted =
        ImGui.InputTextMultiline(inputId, source, capacity, -1, inputHeight, inputFlags())

    -- Leave Alt+Enter to the game without executing the draft or taking focus back.
    if submitted and (ImGui.IsKeyDown(ImGuiKey.LeftAlt) or ImGui.IsKeyDown(ImGuiKey.RightAlt)) then
        submitted = false
    end
    refocus = submitted or focusInput
    focusInput = false
    local pressed = ImGui.IsKeyPressed
    if submitted then
        ImGui.SetKeyboardFocusHere(-1)
        if
            not pending
            and not waiting
            and (pressed(ImGuiKey.Enter, false) or pressed(ImGuiKey.KeypadEnter, false))
            and source:find("%S")
        then
            pending = source
            source = ""
        end
    elseif ImGui.IsItemActive() then
        local delta = historyDirection(rows)
        local recalled = delta and history.recall(delta, source)
        if recalled then
            source = recalled
            -- An active ImGui field ignores replacement text until its ID changes.
            inputId = inputId == "##source" and "##recall" or "##source"
            focusInput = true
        end
    end
end

registerForEvent("onDraw", function()
    if not visible then
        return
    end

    ImGui.SetNextWindowSize(640, 440, ImGuiCond.FirstUseEver)
    if ImGui.Begin("CETTerm") then
        drawEditor()
        -- A later window appearing on the opening frame can cancel keyboard focus.
        if focusOnOpen then
            focusOnOpen = false
            focusInput = not search and not ImGui.IsItemActive()
        end
    end
    ImGui.End()
end)
