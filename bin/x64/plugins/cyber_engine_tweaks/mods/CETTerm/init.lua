local execution = require("execution")
local visible = false
local source = ""
local pending
local status = "Ready"
local output = ""
local outputLines = 0
local maxLines = 10000
local maxInputRows = 10

-- CET resizes a byte buffer on each draw. Reserve one byte for the terminator.
local capacity = 65536
local refocus = false

-- Commands share this mod's sandbox. Leave an existing help function alone.
if help == nil then
    function help()
        print([[CETTerm
Enter                 Run and clear the whole draft
Shift/Ctrl/Alt+Enter  Insert a newline
Tab                   Insert a tab
Ctrl+A                Select all in the focused pane
Ctrl+C                Copy selection
Ctrl+X / Ctrl+V       Cut / paste in the input
Ctrl+A, Backspace     Clear input
Ctrl+Z / Ctrl+Y       Undo / redo]])
        print("Input limit: " .. (capacity - 1) .. " bytes. Oversized pastes may be rejected.")
        print("Scrollback: " .. maxLines .. " lines. Clear output keeps your draft.")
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

    if outputLines > maxLines then
        local first = 1
        for _ = 1, outputLines - maxLines do
            first = output:find("\n", first, true) + 1
        end
        output = output:sub(first)
        outputLines = maxLines
    end
end

local function inputFlags()
    -- ImGui 1.91 treats focus requests as tab navigation, which AllowTabInput
    -- rejects. Omit that flag only on the draw that receives focus.
    local flags = ImGuiInputTextFlags.EnterReturnsTrue
    if not refocus then
        flags = flags + ImGuiInputTextFlags.AllowTabInput
    end

    -- ImGui switches between Enter and Ctrl+Enter for newlines. Use plain
    -- newline mode for Shift/Alt unless Ctrl is also down.
    local down = ImGui.IsKeyDown
    if down(ImGuiKey.LeftCtrl) or down(ImGuiKey.RightCtrl) then
        return flags + ImGuiInputTextFlags.CtrlEnterForNewLine
    end
    if
        down(ImGuiKey.LeftShift)
        or down(ImGuiKey.RightShift)
        or down(ImGuiKey.LeftAlt)
        or down(ImGuiKey.RightAlt)
    then
        return flags
    end
    return flags + ImGuiInputTextFlags.CtrlEnterForNewLine
end

registerForEvent("onOverlayOpen", function()
    visible = true
end)

registerForEvent("onOverlayClose", function()
    visible = false
    refocus = false
end)

registerForEvent("onUpdate", function()
    if not pending then
        return
    end

    local command = pending
    pending = nil
    local result = execution.execute(command)
    status = ({ [0] = "Success", "Compile error", "Runtime error" })[result.status]
    appendOutput(result.output .. result.values .. result.error)
end)

local function drawEditor()
    if ImGui.Button("Clear output") then
        output = ""
        outputLines = 0
        status = "Ready"
    end
    ImGui.SameLine()
    if ImGui.Button("Copy output") and output ~= "" then
        ImGui.SetClipboardText(output)
    end
    ImGui.SameLine()
    ImGui.TextUnformatted(pending and "Queued" or status)

    local _, height = ImGui.GetContentRegionAvail()
    local frame = ImGui.GetFrameHeight()
    local spacing = ImGui.GetFrameHeightWithSpacing() - frame
    local panes = height - spacing
    local rows = 1
    for _ in source:gmatch("\n") do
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

    local submitted
    source, submitted =
        ImGui.InputTextMultiline("##source", source, capacity, -1, inputHeight, inputFlags())

    refocus = submitted
    if submitted then
        ImGui.SetKeyboardFocusHere(-1)
        local pressed = ImGui.IsKeyPressed
        if
            not pending
            and (pressed(ImGuiKey.Enter, false) or pressed(ImGuiKey.KeypadEnter, false))
            and source:find("%S")
        then
            pending = source
            source = ""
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
    end
    ImGui.End()
end)
