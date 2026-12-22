-- Records every call and lets a test press buttons and fill in fields by label.
local CLOSES = {
    Begin = 'End', BeginChild = 'EndChild', BeginTabBar = 'EndTabBar', BeginTabItem = 'EndTabItem',
    BeginTable = 'EndTable', BeginCombo = 'EndCombo', BeginTooltip = 'EndTooltip', BeginDisabled = 'EndDisabled',
    PushID = 'PopID', PushStyleColor = 'PopStyleColor', PushStyleVar = 'PopStyleVar', PushTextWrapPos = 'PopTextWrapPos', PushFont = 'PopFont',
}
-- These need their End call even when Begin returned false.
local ALWAYS = { Begin = true, BeginChild = true }

-- Checked against the libraries of Ashita 4.3.1.2: a name missing here fails the test.
for name in ([[Border ChildBg Button ButtonActive ButtonHovered FrameBg FrameBgActive FrameBgHovered Header HeaderActive
    HeaderHovered InputTextCursor PopupBg ResizeGrip ResizeGripActive ResizeGripHovered SliderGrab SliderGrabActive Tab TabHovered
    TabSelected TabSelectedOverline TabDimmed TabDimmedSelected TabDimmedSelectedOverline TableBorderLight TableBorderStrong TableHeaderBg TableRowBgAlt Text TitleBg TitleBgActive TitleBgCollapsed
    WindowBg]]):gmatch('%S+') do _G['ImGuiCol_' .. name] = name end
for _, name in ipairs({ 'TableColumnFlags_WidthStretch', 'TableColumnFlags_WidthFixed', 'SliderFlags_AlwaysClamp', 'StyleVar_FrameBorderSize', 'StyleVar_FrameRounding', 'StyleVar_WindowBorderSize', 'StyleVar_WindowRounding', 'Cond_FirstUseEver', 'SelectableFlags_SpanAllColumns', 'TableFlags_RowBg',
    'TableFlags_BordersInnerH', 'TableFlags_Resizable', 'TableFlags_ScrollY', 'TableFlags_SizingStretchProp' }) do
    _G['ImGui' .. name] = 0
end
ImGuiTableColumnFlags_WidthFixed, ImGuiSliderFlags_AlwaysClamp = 'fixed', 'clamp'
local PLAIN = {}
for name in ([[End EndTabBar EndTabItem EndTable EndCombo EndTooltip EndDisabled PopID PopStyleColor PopTextWrapPos
    BeginDisabled PopFont PopStyleVar PushID PushStyleColor PushStyleVar PushTextWrapPos SameLine Separator SetNextItemWidth SetNextWindowBgAlpha
    SetNextWindowSize TableHeadersRow TableNextColumn TableNextRow TableSetupColumn TableSetupScrollFreeze
    TextUnformatted]]):gmatch('%S+') do PLAIN[name] = true end

local stub = {}

function stub.new()
    local gui = { tab = 'Groups', typed = {}, calls = {}, stack = {}, unbalanced = false, disabled = {} }
    local special = {}

    local function closed(name) return function() return gui.closed ~= name end end
    special.Begin = closed('Begin')
    special.BeginTabBar = closed('BeginTabBar')
    special.BeginTable = closed('BeginTable')
    special.BeginTooltip = closed('BeginTooltip')
    special.BeginTabItem = function(label) return label == gui.tab end
    special.BeginCombo = function(label) return label == gui.combo end
    special.IsItemHovered = function() return gui.hover or false end
    special.IsItemDeactivatedAfterEdit = function() return gui.edited or false end
    special.GetFrameHeightWithSpacing = function() return 20 end
    special.PushFont = function() end
    special.GetFontSize = function() return 16 end
    special.AddFontFromFileTTF = function(path) gui.loaded = (gui.loaded or 0) + 1; return 'font:' .. path:match('[^\\]+$') end
    local function press(label)
        if gui.is_disabled then gui.disabled[label] = true; return false end
        return gui.press == label
    end
    special.Button, special.Selectable = press, press
    local function field(label, value)
        gui.edited = gui.typed[label] ~= nil
        if gui.edited then value[1], gui.typed[label] = gui.typed[label], nil end
        return gui.edited
    end
    special.InputText = function(label, value, size)
        field(label, value)
        value[1] = value[1]:sub(1, size - 1)
        return gui.edited
    end
    special.InputInt, special.SliderInt, special.SliderFloat = field, field, field

    gui.imgui = setmetatable({}, { __index = function(_, name)
        if not special[name] and not PLAIN[name] then return nil end
        return function(...)
            gui.calls[#gui.calls + 1] = { name, ... }
            local result = special[name] and special[name](...)
            if name == 'BeginDisabled' then gui.is_disabled = (...) ~= false end
            if name == 'EndDisabled' then gui.is_disabled = false end
            local close = CLOSES[name]
            if close and (result ~= false or ALWAYS[name]) then gui.stack[#gui.stack + 1] = close end
            if name:find('^End') or name:find('^Pop') then
                for _ = 1, tonumber((...)) or 1 do
                    if table.remove(gui.stack) ~= name then gui.unbalanced = true end
                end
            end
            return result
        end
    end })

    -- Loads a fresh window and draws it once per call.
    package.loaded.imgui, package.loaded.ui = gui.imgui, nil
    local ui = require('ui')
    gui.load_fonts = ui.load_fonts
    function gui.render(state)
        gui.calls, gui.disabled = {}, {}
        local action = ui.render(state)
        gui.press, gui.combo = nil, nil
        if #gui.stack > 0 then gui.unbalanced = true end
        return action
    end

    -- Every drawing call that received exactly this text.
    function gui.drawn(text)
        local names = {}
        for _, call in ipairs(gui.calls) do
            for i = 2, #call do if call[i] == text and call[1] ~= 'PushID' then names[#names + 1] = call[1] end end
        end
        return names
    end
    return gui
end

return stub
