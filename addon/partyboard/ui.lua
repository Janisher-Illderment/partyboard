-- Draws the window and returns what the player clicked. Sends nothing itself.
local imgui = require('imgui')
local message = require('message')
local board = require('board')
local themes = require('themes')

local ui = {}

local FILTERS = { 'All' }
for _, name in ipairs(message.categories) do FILTERS[#FILTERS + 1] = name end
local TYPES = { 'Group looking for members', 'Player looking for a party' }
local KINDS = { [TYPES[1]] = 'LFM', [TYPES[2]] = 'LFG' }
local COLUMNS = {
    LFM = { 'Category', 'Content', 'Level', 'Slots', 'Jobs', 'Player', 'Zone', 'Age' },
    LFG = { 'Category', 'Content', 'Level', 'Jobs', 'Player', 'Zone', 'Age' },
}
-- Short columns: width in font sizes. The others share the room that is left.
local FIXED = { Category = 5.2, Level = 3.6, Slots = 3.6, Age = 4.2 }
local SHARES = { Content = 2.4, Jobs = 1.3, Player = 1.2, Zone = 2.6 }
local MAX_TELL = 100
local NOT_PLAIN = 'Use plain English characters.'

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

-- ImGui fields write into one-element tables. In number fields 0 means not set.
local filter = { category = 'All', level = { 0 }, text = { '' } }
local form = {
    type = TYPES[1], category = 'XP', content = { '' }, low = { 0 }, high = { 0 }, have = { 0 }, size = { 6 }, jobs = { '' },
}
local tell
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

local function set(value)
    return value[1] > 0 and value[1] or nil
end

local function level_text(entry)
    if not entry.lvMin then return '' end
    if not entry.lvMax then return entry.lvMin .. '+' end
    return entry.lvMin == entry.lvMax and tostring(entry.lvMin) or entry.lvMin .. '-' .. entry.lvMax
end

local function first_tell(state, entry)
    if entry.kind == 'LFG' then return 'Hi! Would you like to join us?' end
    return string.format('Hi! Is there still room for a Lv%d %s?', state.level, state.job)
end

local function draw_row(state, entry, ttl)
    local age = state.now - entry.at
    local selected = tell ~= nil and tell.to == entry.sender
    -- The grey of old rows cannot be read on the colour of the selected one.
    local shade, colour = selected and 0 or board.shade(age, ttl), { 0, 0, 0, 1 }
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
    if imgui.Selectable(entry.category, selected, ImGuiSelectableFlags_SpanAllColumns)
        and not selected and entry.sender ~= state.name then
        tell = { to = entry.sender, text = { first_tell(state, entry) } }
    end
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

local function draw_tell()
    local action
    text('Tell to ' .. tell.to)
    imgui.SetNextItemWidth(-1)
    imgui.InputText('##tell', tell.text, MAX_TELL + 1)
    local plain = message.is_plain(tell.text[1])
    imgui.BeginDisabled(not plain)
    local clicked = imgui.Button('Send tell')
    imgui.EndDisabled()
    if clicked and plain and tell.text[1]:find('%S') then
        action = { type = 'tell', to = tell.to, text = tell.text[1] }
    end
    imgui.SameLine()
    if imgui.Button('Cancel') or action then tell = nil end
    if not plain then
        imgui.SameLine()
        text(NOT_PLAIN)
    end
    return action
end

local function draw_list(state, kind)
    draw_filters()
    local ttl = state.settings.ttl_minutes * 60
    local entries = state.board:list(kind, {
        category = filter.category ~= 'All' and filter.category or nil,
        level = set(filter.level),
        text = filter.text[1],
    }, state.now, ttl)

    -- A negative height leaves that much room below the table.
    local below = (tell and 3 or 0) + (#entries == 0 and 1 or 0)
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
    if tell then return draw_tell() end
end

local function form_ad()
    local group, jobs = KINDS[form.type] == 'LFM', {}
    for job in form.jobs[1]:gmatch('[^,]+') do
        job = job:gsub('^%s+', ''):gsub('%s+$', '')
        if job ~= '' then jobs[#jobs + 1] = job end
    end
    local have = group and set(form.have) or nil
    return {
        kind = KINDS[form.type], category = form.category, content = form.content[1],
        lvMin = set(form.low) or set(form.high), lvMax = set(form.high) or set(form.low),
        have = have, size = have and form.size[1], jobs = jobs,
    }
end

-- Why the yell cannot be sent, or nil when it can.
local function blocked_reason(state, err, length)
    if not form.content[1]:find('%S') then return 'Fill in the content, for example Qufim.' end
    if not message.is_plain(form.content[1] .. form.jobs[1]) then return NOT_PLAIN end
    if err == 'too_long' then return (length - message.MAX_BYTES) .. ' bytes too long' end
    if err then return 'Check levels (1-75), members and size (2-18). Do not use | { } in the text.' end
    if state.cooldownLeft > 0 then
        return string.format('Wait %d:%02d before your next yell.', math.floor(state.cooldownLeft / 60), state.cooldownLeft % 60)
    end
end

local function draw_post(state)
    form.type = choose('Type', form.type, TYPES)
    form.category = choose('Category', form.category, message.categories)
    imgui.InputText('Content', form.content, 64)
    imgui.InputInt('Min level', form.low)
    imgui.InputInt('Max level', form.high)
    if KINDS[form.type] == 'LFM' then
        imgui.InputInt('Members', form.have)
        imgui.InputInt('Size', form.size)
    end
    imgui.InputText('Jobs', form.jobs, 64)
    text('Use 0 for anything you want to leave out. Separate jobs with commas.')
    imgui.Separator()

    local yell, err, length = message.compose(form_ad())
    local reason = blocked_reason(state, err, length)
    if yell then
        imgui.PushTextWrapPos(0)
        text(yell)
        imgui.PopTextWrapPos()
        text((message.MAX_BYTES - #yell) .. ' bytes left')
    end
    imgui.BeginDisabled(reason ~= nil)
    local clicked = imgui.Button('Send yell')
    imgui.EndDisabled()
    if reason then
        imgui.SameLine()
        text(reason)
    end
    if clicked and not reason then return { type = 'yell', text = yell } end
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
    slider(imgui.SliderInt, 'Wait between yells (seconds)', 'cooldown_seconds', 30, 900, '%d')
    slider(imgui.SliderFloat, 'Window opacity', 'opacity', 0.3, 1, '%.2f')
    slider(imgui.SliderInt, 'Font size', 'font_size', 12, 24, '%d')
    for _, combo in ipairs({ { 'Style', 'theme', themes.names }, { 'Font', 'font', themes.font_names } }) do
        local key = combo[2]
        local choice = choose(combo[1], state.settings[key], combo[3])
        changed = changed or choice ~= state.settings[key]
        state.settings[key] = choice
    end
    if changed then return { type = 'save' } end
end

local TABS = {
    { 'Groups', function(state) return draw_list(state, 'LFM') end },
    { 'Players', function(state) return draw_list(state, 'LFG') end },
    { 'Post', draw_post },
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
    local action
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
                action = tab[2](state) or action
                imgui.EndTabItem()
            end
        end
        imgui.EndTabBar()
    end
    imgui.End()
    imgui.PopFont()
    imgui.PopStyleVar(#SHAPE)
    imgui.PopStyleColor(#colours)
    return action
end

return ui
