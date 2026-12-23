local stub = require('ashita_stub')
local YELL, LFM = 26, '[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK'

-- `ui` stands in for the window: it keeps the state and says that a setting changed when the test asks for it.
local function start()
    local ui = {}
    ui.load_fonts = function() ui.fonts_loaded = (ui.fonts_loaded or 0) + 1 end
    ui.render = function(state)
        ui.state = state
        if ui.fail then error('boom') end
        local changed = ui.changed
        ui.changed = nil
        return changed
    end
    local game = stub.load(ui)
    game.fire('command', { command = '/pb' })
    game.fire('d3d_present')
    return game, ui
end

local function groups(game, ui) return ui.state.board:list('LFM', {}, game.time, 1200) end
local function players(game, ui) return ui.state.board:list('LFG', {}, game.time, 1200) end

do
    local game, ui = start()
    game.fire('packet_in', stub.incoming(YELL, 246, 'Ann', LFM .. '\0'))
    local entry = groups(game, ui)[1]
    eq({ entry.sender, entry.zone, entry.raw, entry.at }, { 'Ann', 'Port Jeuno', LFM, 1000 }, 'incoming yell is listed')

    game.fire('packet_in', stub.incoming(1, 246, 'Bob', LFM .. '\0'))
    game.fire('packet_in', stub.incoming(0, 246, 'Cid', LFM .. '\0'))
    eq(#groups(game, ui), 1, 'shout and say are not listed')

    -- The server drops the terminator when the text ends on a 4 byte boundary.
    game.fire('packet_in', stub.incoming(YELL, 246, 'Dee', LFM))
    eq(groups(game, ui)[1].raw, LFM, 'text without a terminator is read to the end of the packet')

    game.fire('packet_in', { id = 0x017, data = '\23\0\0\0\26\0', size = 6 })
    game.fire('packet_in', { id = 0x017, data = '', size = 0 })
    game.fire('packet_in', stub.incoming(YELL, 246, '', LFM .. '\0'))
    game.fire('packet_in', stub.incoming(YELL, 246, 'Ev /yell', LFM .. '\0'))
    game.fire('packet_in', stub.incoming(YELL, 246, 'Fay', '\0'))
    eq(#groups(game, ui), 2, 'broken packets are ignored')

    game.fire('packet_in', stub.incoming(YELL, 999, 'Gus', '\30\2[LFM] XP |\n Quf\7im | Lv22\0junk'))
    eq({ groups(game, ui)[1].raw, groups(game, ui)[1].zone }, { '[LFM] XP | Qufim | Lv22' }, 'colours, control bytes and unknown zones')

    game.fire('packet_in', stub.incoming(YELL, 246, 'Hal', '[LFG] XP | \253\2\2\1\1\253 | Lv22\0'))
    eq({ players(game, ui)[1].raw, players(game, ui)[1].content }, { '[LFG] XP | {Looking for Party} | Lv22', 'Looking for Party' }, 'auto-translate')
    game.fire('packet_in', stub.incoming(YELL, 246, 'Ian', '[LFG] XP | Qufim \253\2\2\124\99\253| Lv22\0'))
    eq(players(game, ui)[1].raw, '[LFG] XP | Qufim | Lv22', 'unknown auto-translate phrases are dropped')
end

do
    local game, ui = start()
    eq(ui.fonts_loaded, 1, 'fonts are loaded once, with the addon')
    local events = {}
    for name in pairs(game.events) do events[#events + 1] = name end
    table.sort(events)
    eq(events, { 'command', 'd3d_present', 'load', 'packet_in', 'unload' }, 'only these events are used')
    local incoming = stub.incoming(YELL, 246, 'Ann', LFM .. '\0')
    local before = incoming.data
    game.fire('packet_in', incoming)
    eq({ incoming.data == before, incoming.blocked, incoming.data_modified }, { true }, 'packets are not changed or blocked')
end

-- The addon must not be able to talk: none of Ashita's ways to send commands, packets or text, no clipboard and no network.
local modules, pending = {}, { 'partyboard' }
while #pending > 0 do
    local name = table.remove(pending)
    local handle = not modules[name] and io.open('addon/partyboard/' .. name .. '.lua')
    if handle then
        modules[name] = handle:read('*a'):lower()
        handle:close()
        for required in modules[name]:gmatch("require%('(%a+)'%)") do pending[#pending + 1] = required end
    end
end
for _, name in ipairs({ 'partyboard', 'ui', 'board', 'message', 'keywords', 'themes' }) do ok(modules[name], name .. '.lua is checked') end
for name, code in pairs(modules) do
    for _, word in ipairs({ 'queuecommand', 'executescript', 'queuepacket', 'addoutgoing', 'addincoming', 'packet_out', 'text_out', 'clipboard',
        'setinputtext', 'socket', 'ffi', '/yell', '/tell', '/shout', 'popen', 'os.execute', 'loadstring', 'data_modified' }) do
        eq(code:find(word, 1, true), nil, name .. '.lua does not use ' .. word)
    end
end

do
    local game, ui = start()
    eq(game.fire('command', { command = '/pb' }).blocked, true, '/pb is handled')
    ui.state = nil
    game.fire('d3d_present')
    eq(ui.state, nil, 'closed window is not drawn')
    eq(game.fire('command', { command = '/PartyBoard' }).blocked, true, '/partyboard is handled')
    game.fire('d3d_present')
    eq(ui.state.open[1], true, 'and opens it again')
    eq(game.fire('command', { command = '/pbx' }).blocked, nil, '/pbx is not ours')
    eq(game.fire('command', { command = '' }).blocked, nil, 'empty command')
end

do
    local game, ui = start()
    game.fire('packet_in', stub.incoming(YELL, 246, 'Ann', LFM .. '\0'))
    game.switch_settings({ ttl_minutes = 999, opacity = 0, theme = 'gone', font_size = 'x' })
    game.fire('d3d_present')
    eq(#groups(game, ui), 1, 'another character keeps the board')
    eq(ui.state.settings, { ttl_minutes = 60, opacity = 0.3, theme = 'Classic blue', font = 'Default', font_size = 16 }, 'settings from disk are checked')
end

do
    local game, ui = start()
    eq(game.saves, 0, 'drawing alone saves nothing')
    ui.changed = true
    game.fire('d3d_present')
    eq(game.saves, 1, 'a changed setting is saved')
    ui.fail = true
    for _ = 1, 100 do game.fire('d3d_present') end
    eq(#game.printed, 1, 'a window error is reported once')
    ok(game.printed[1]:find('boom', 1, true), 'with its cause')
end
