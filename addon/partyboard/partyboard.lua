addon.name    = 'partyboard'
addon.author  = 'Illderment'
addon.version = '1.0'
addon.desc    = 'Lists party yells as a board and helps you write your own.'

require('common')
local chat = require('chat')
local settings = require('settings')
local message = require('message')
local board = require('board')
local ui = require('ui')
local themes = require('themes')

local YELL = 26
local MAX_TEXT = 255
local COMMANDS = { ['/pb'] = true, ['/partyboard'] = true }

local DEFAULTS = T{
    ttl_minutes = 20, cooldown_seconds = 300, opacity = 0.9, theme = themes.names[1], font = themes.font_names[1], font_size = 16,
}
local LIMITS = { ttl_minutes = { 5, 60 }, cooldown_seconds = { 30, 900 }, opacity = { 0.3, 1 }, font_size = { 12, 24 } }

local state = { open = { false }, board = board.new(), cooldownLeft = 0 }
local last_yell

-- Changes the table in place: the settings library saves that same table.
local function use_settings(loaded)
    for key, limit in pairs(LIMITS) do
        local value = tonumber(loaded[key]) or DEFAULTS[key]
        loaded[key] = math.max(limit[1], math.min(limit[2], value))
    end
    if not themes.palettes[loaded.theme] then loaded.theme = DEFAULTS.theme end
    if not themes.font_files[loaded.font] then loaded.font = DEFAULTS.font end
    state.settings = loaded
end

local function refresh()
    state.now = os.time()
    local name = AshitaCore:GetMemoryManager():GetParty():GetMemberName(0)
    if name and name ~= '' and name ~= state.name then
        state.name = name
        last_yell = nil
    end
    -- The PC clock went back: count again from now instead of waiting for it to catch up.
    if last_yell and last_yell > state.now then last_yell = state.now end
    state.cooldownLeft = last_yell and math.max(0, last_yell + state.settings.cooldown_seconds - state.now) or 0
end

local function read_text(data, first)
    local text = data:sub(first)
    local stop = text:find('\0', 1, true)
    return stop and text:sub(1, stop - 1) or text
end

local function clean(text)
    text = AshitaCore:GetChatManager():ParseAutoTranslate(text, true)
    -- Phrases the client could not resolve are left as 6 raw bytes.
    text = text:gsub('\253....\253', '')
    text = text:strip_colors():strip_translate(true):gsub('%c', '')
    return text:sub(1, MAX_TEXT)
end

local function list_yell(sender, zone, text)
    text = clean(text)
    local ad = message.parse(text)
    if ad then state.board:put(sender, zone, text, ad, state.now) end
end

local function send_yell(text)
    if state.cooldownLeft > 0 or text == '' or #text > message.MAX_BYTES or text:find('%c') or not message.is_plain(text) then return end
    last_yell = state.now
    AshitaCore:GetChatManager():QueueCommand(1, '/yell ' .. text)
end

local function send_tell(to, text)
    text = text:gsub('%c+', ' '):gsub('^%s+', ''):gsub('%s+$', '')
    if not to:find('^%a+$') or text == '' or not message.is_plain(text) then return end
    AshitaCore:GetChatManager():QueueCommand(1, '/tell ' .. to .. ' ' .. text)
end

ashita.events.register('load', 'load_cb', function()
    use_settings(settings.load(DEFAULTS))
    settings.register('settings', 'settings_update', use_settings)
    ui.load_fonts()
    refresh()
end)

ashita.events.register('unload', 'unload_cb', function()
    settings.save()
end)

ashita.events.register('command', 'command_cb', function(e)
    local word = e.command:match('^%S+')
    if not word or not COMMANDS[word:lower()] then return end
    e.blocked = true
    state.open[1] = not state.open[1]
end)

ashita.events.register('packet_in', 'packet_in_cb', function(e)
    if e.id ~= 0x017 or e.data:byte(5) ~= YELL or #e.data < 24 then return end
    local sender = read_text(e.data:sub(1, 23), 9)
    if not sender:find('^%a+$') then return end
    local zone_id = e.data:byte(7) + e.data:byte(8) * 256
    refresh()
    list_yell(sender, AshitaCore:GetResourceManager():GetString('zones.names', zone_id), read_text(e.data, 24))
end)

-- The server never sends your own yell back, so it is read on its way out.
ashita.events.register('packet_out', 'packet_out_cb', function(e)
    if e.id ~= 0x0B5 or e.data:byte(5) ~= YELL or #e.data < 7 then return end
    refresh()
    last_yell = state.now
    if state.name then list_yell(state.name, nil, read_text(e.data, 7)) end
end)

ashita.events.register('d3d_present', 'present_cb', function()
    if not state.open[1] then return end
    refresh()
    local player = AshitaCore:GetMemoryManager():GetPlayer()
    state.job = AshitaCore:GetResourceManager():GetString('jobs.names_abbr', player:GetMainJob())
    state.level = player:GetMainJobLevel()

    local fine, action = pcall(ui.render, state)
    if not fine then
        -- Closing the window stops the error from repeating on every frame.
        state.open[1] = false
        print(chat.header(addon.name) .. chat.error('The window was closed after an error: ' .. tostring(action)))
    elseif not action then
        return
    elseif action.type == 'yell' then
        send_yell(action.text)
    elseif action.type == 'tell' then
        send_tell(action.to, action.text)
    elseif action.type == 'save' then
        use_settings(state.settings)
        settings.save()
    end
end)
