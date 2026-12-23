-- Draws the window. Returns true when a setting changed.
local imgui = require('imgui')
local message = require('message')
local board = require('board')
local themes = require('themes')

local ui = {}

local FILTERS = { 'All' }
for _, name in ipairs(message.categories) do FILTERS[#FILTERS + 1] = name end
local COLUMNS = {
    LFM = { 'Category', 'Content', 'Level', 'Slots', 'Jobs', 'Player', 'Zone', 'Age' },
    LFG = { 'Category', 'Content', 'Level', 'Jobs', 'Player', 'Zone', 'Age' },
}
-- Short columns: width in font sizes. The others share the room that is left.
local FIXED = { Category = 5.2, Level = 3.6, Slots = 3.6, Age = 4.2 }
local SHARES = { Content = 2.4, Jobs = 1.3, Player = 1.2, Zone = 2.6 }

local function theme_colours(t)
    local line = { t.edge[1], t.edge[2], t.edge[3], 0.35 }
    return {
        { ImGuiCol_Text, t.text }, { ImGuiCol_WindowBg, t.panel }, { ImGuiCol_ChildBg, { 0, 0, 0, 0 } }, { ImGuiCol_PopupBg, t.panel },
        { ImGuiCol_Border, t.edge }, { ImGuiCol_TableBorderStrong, t.edge }, { ImGuiCol_TableBorderLight, line },
        { ImGuiCol_TitleBg, t.bar }, { ImGuiCol_TitleBgCollapsed, t.bar }, { ImGuiCol_TitleBgActive, t.button },
        { ImGuiCol_Tab, t.bar }, { ImGuiCol_TabHovered, t.active }, { ImGuiCol_TabSelected, t.selected },
        { ImGuiCol_TabSelectedOverline, t.edge },
        -- The window is not focused while the player is playing.
        { ImGuiCol_TabDimmed, t.bar }, { ImGuiCol_TabDimmedSelected, t.selected }, { ImGuiCol_TabDimmedSelectedOverline, t.edge },
        { ImGuiCol_FrameBg, t.field }, { ImGuiCol_FrameBgHovered, t.bar }, { ImGuiCol_FrameBgActive, t.button }, { ImGuiCol_InputTextCursor, t.text },
        { ImGuiCol_Button, t.button }, { ImGuiCol_ButtonHovered, t.selected }, { ImGuiCol_ButtonActive, t.active },
        { ImGuiCol_Header, t.selected }, { ImGuiCol_HeaderHovered, t.field }, { ImGuiCol_HeaderActive, t.field },
        { ImGuiCol_TableHeaderBg, t.button }, { ImGuiCol_TableRowBgAlt, { 0.5, 0.5, 0.5, 0.08 } },
        { ImGuiCol_SliderGrab, t.selected }, { ImGuiCol_SliderGrabActive, t.active },
        { ImGuiCol_ResizeGrip, t.button }, { ImGuiCol_ResizeGripHovered, t.selected }, { ImGuiCol_ResizeGripActive, t.active },
    }
end

local SHAPE = {
    { ImGuiStyleVar_WindowRounding, 5 }, { ImGuiStyleVar_WindowBorderSize, 1 },
    { ImGuiStyleVar_FrameRounding, 3 }, { ImGuiStyleVar_FrameBorderSize, 1 },
}

-- ImGui fields write into one-element tables. Level 0 means any level.
local filter = { category = 'All', level = { 0 }, text = { '' } }
local fonts = {}
local palette

-- Yells and names come from other players: only TextUnformatted leaves '%' alone.
local text = imgui.TextUnformatted

local function choose(label, current, options)
    if imgui.BeginCombo(label, current) then
        for _, option in ipairs(options) do
            if imgui.Selectable(option, option == current) then current = option end
        end
        imgui.EndCombo()
    end
    return current
end

local function level_text(entry)
    if not entry.lvMin then return '' end
    if not entry.lvMax then return entry.lvMin .. '+' end
    return entry.lvMin == entry.lvMax and tostring(entry.lvMin) or entry.lvMin .. '-' .. entry.lvMax
end

local function draw_row(state, entry, ttl)
    local age = state.now - entry.at
    local shade, colour = board.shade(age, ttl), { 0, 0, 0, 1 }
    for i = 1, 3 do colour[i] = palette.text[i] + (palette.faded[i] - palette.text[i]) * shade end
    local cells = {
        Content = entry.content, Level = level_text(entry), Slots = entry.size and entry.have .. '/' .. entry.size,
        Jobs = table.concat(entry.jobs or {}, ', '), Player = entry.sender, Zone = entry.zone,
        Age = math.floor(age / 60) .. ' min',
    }
    imgui.PushID(entry.sender)
    imgui.PushStyleColor(ImGuiCol_Text, colour)
    imgui.TableNextRow()
    imgui.TableNextColumn()
    -- Selectable only makes the whole row react to the mouse. A click does nothing.
    imgui.Selectable(entry.category, false, ImGuiSelectableFlags_SpanAllColumns)
    if imgui.IsItemHovered() and imgui.BeginTooltip() then
        imgui.PushTextWrapPos(400)
        text(entry.raw)
        imgui.PopTextWrapPos()
        imgui.EndTooltip()
    end
    for i = 2, #COLUMNS[entry.kind] do
        imgui.TableNextColumn()
        text(cells[COLUMNS[entry.kind][i]] or '')
    end
    imgui.PopStyleColor()
    imgui.PopID()
end

local function draw_filters()
    local size = imgui.GetFontSize()
    imgui.SetNextItemWidth(size * 7)
    filter.category = choose('##category', filter.category, FILTERS)
    imgui.SameLine()
    imgui.SetNextItemWidth(size * 6)
    imgui.InputInt('Level', filter.level)
    imgui.SameLine()
    imgui.SetNextItemWidth(size * 10)
    imgui.InputText('Search', filter.text, 64)
end

local function draw_list(state, kind)
    draw_filters()
    local ttl = state.settings.ttl_minutes * 60
    local entries = state.board:list(kind, {
        category = filter.category ~= 'All' and filter.category or nil,
        level = filter.level[1] > 0 and filter.level[1] or nil,
        text = filter.text[1],
    }, state.now, ttl)

    -- A negative height leaves that much room below the table.
    local below = #entries == 0 and 1 or 0
    local flags = ImGuiTableFlags_RowBg + ImGuiTableFlags_BordersInnerH + ImGuiTableFlags_Resizable
        + ImGuiTableFlags_ScrollY + ImGuiTableFlags_SizingStretchProp
    if imgui.BeginTable('##list' .. kind, #COLUMNS[kind], flags, { 0, -below * imgui.GetFrameHeightWithSpacing() }) then
        for _, column in ipairs(COLUMNS[kind]) do
            if FIXED[column] then
                imgui.TableSetupColumn(column, ImGuiTableColumnFlags_WidthFixed, FIXED[column] * imgui.GetFontSize())
            else
                imgui.TableSetupColumn(column, ImGuiTableColumnFlags_WidthStretch, SHARES[column])
            end
        end
        imgui.TableSetupScrollFreeze(0, 1)
        imgui.PushStyleColor(ImGuiCol_Text, palette.accent)
        imgui.TableHeadersRow()
        imgui.PopStyleColor()
        for _, entry in ipairs(entries) do draw_row(state, entry, ttl) end
        imgui.EndTable()
    end
    if #entries == 0 then
        local hidden = #state.board:list(kind, {}, state.now, ttl) > 0
        text(hidden and 'No listings match the filters.' or 'No listings yet. Yells only arrive while you are in a city.')
    end
end

local function draw_settings(state)
    local changed = false
    local function slider(draw, label, key, low, high, format)
        local value = { state.settings[key] }
        if draw(label, value, low, high, format, ImGuiSliderFlags_AlwaysClamp) then state.settings[key] = value[1] end
        -- Saves once when the slider is released, not on every frame of the drag.
        changed = imgui.IsItemDeactivatedAfterEdit() or changed
    end
    slider(imgui.SliderInt, 'Listing duration (minutes)', 'ttl_minutes', 5, 60, '%d')
    slider(imgui.SliderFloat, 'Window opacity', 'opacity', 0.3, 1, '%.2f')
    slider(imgui.SliderInt, 'Font size', 'font_size', 12, 24, '%d')
    for _, combo in ipairs({ { 'Style', 'theme', themes.names }, { 'Font', 'font', themes.font_names } }) do
        local key = combo[2]
        local choice = choose(combo[1], state.settings[key], combo[3])
        changed = changed or choice ~= state.settings[key]
        state.settings[key] = choice
    end
    return changed
end

local TABS = {
    { 'Groups', function(state) draw_list(state, 'LFM') end },
    { 'Players', function(state) draw_list(state, 'LFG') end },
    { 'Settings', draw_settings },
}

-- Call it once, when the addon loads: adding a font while a frame is being drawn can crash the game.
function ui.load_fonts()
    for name, file in pairs(themes.font_files) do
        local path = (os.getenv('WINDIR') or 'C:\\Windows') .. '\\Fonts\\' .. file
        local found = io.open(path, 'rb')
        if found then
            found:close()
            fonts[name] = imgui.AddFontFromFileTTF(path, 16)
        end
    end
end

function ui.render(state)
    local changed = false
    palette = themes.palettes[state.settings.theme]
    local colours = theme_colours(palette)
    for _, colour in ipairs(colours) do imgui.PushStyleColor(colour[1], colour[2]) end
    for _, var in ipairs(SHAPE) do imgui.PushStyleVar(var[1], var[2]) end
    -- Without a loaded font, nil keeps the current one.
    imgui.PushFont(fonts[state.settings.font], state.settings.font_size)
    imgui.SetNextWindowSize({ 860, 420 }, ImGuiCond_FirstUseEver)
    imgui.SetNextWindowBgAlpha(state.settings.opacity)
    if imgui.Begin('partyboard', state.open) and imgui.BeginTabBar('##tabs') then
        for _, tab in ipairs(TABS) do
            if imgui.BeginTabItem(tab[1]) then
                changed = tab[2](state) or changed
                imgui.EndTabItem()
            end
        end
        imgui.EndTabBar()
    end
    imgui.End()
    imgui.PopFont()
    imgui.PopStyleVar(#SHAPE)
    imgui.PopStyleColor(#colours)
    return changed
end

return ui
