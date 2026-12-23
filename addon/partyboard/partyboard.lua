addon.name    = 'partyboard'
addon.author  = 'Illderment'
addon.version = '1.1'
addon.desc    = 'Lists the party yells you receive as a board. It only reads: it never sends anything.'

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
    ttl_minutes = 20, opacity = 0.9, theme = themes.names[1], font = themes.font_names[1], font_size = 16,
}
local LIMITS = { ttl_minutes = { 5, 60 }, opacity = { 0.3, 1 }, font_size = { 12, 24 } }

local state = { open = { false }, board = board.new() }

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

ashita.events.register('load', 'load_cb', function()
    use_settings(settings.load(DEFAULTS))
    settings.register('settings', 'settings_update', use_settings)
    ui.load_fonts()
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
    local text = clean(read_text(e.data, 24))
    local ad = message.parse(text)
    if not ad then return end
    state.board:put(sender, AshitaCore:GetResourceManager():GetString('zones.names', zone_id), text, ad, os.time())
end)

ashita.events.register('d3d_present', 'present_cb', function()
    if not state.open[1] then return end
    state.now = os.time()
    local fine, changed = pcall(ui.render, state)
    if not fine then
        -- Closing the window stops the error from repeating on every frame.
        state.open[1] = false
        print(chat.header(addon.name) .. chat.error('The window was closed after an error: ' .. tostring(changed)))
    elseif changed then
        settings.save()
    end
end)
