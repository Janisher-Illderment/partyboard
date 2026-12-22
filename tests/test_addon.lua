local stub = require('ashita_stub')
local YELL, LFM = 26, '[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK'

-- `ui` stands in for the window: it keeps the state and returns the action set by the test.
local function start()
    local ui = {}
    ui.load_fonts = function() ui.fonts_loaded = (ui.fonts_loaded or 0) + 1 end
    ui.render = function(state)
        ui.state = state
        if ui.fail then error('boom') end
        local action = ui.action
        ui.action = nil
        return action
    end
    local game = stub.load(ui)
    game.fire('command', { command = '/pb' })
    game.fire('d3d_present')
    return game, ui
end

local function groups(game, ui) return ui.state.board:list('LFM', {}, game.time, 1200) end
local function players(game, ui) return ui.state.board:list('LFG', {}, game.time, 1200) end

local function act(game, ui, action)
    ui.action = action
    game.fire('d3d_present')
end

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
    game.fire('packet_out', { id = 0x0B5, data = '\181\0\0\0\26', size = 5 })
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
    eq(ui.state.cooldownLeft, 0, 'no cooldown at first')
    eq(ui.fonts_loaded, 1, 'fonts are loaded once, with the addon')
    game.fire('packet_out', stub.outgoing(0, LFM .. '\0'))
    game.fire('d3d_present')
    eq({ #groups(game, ui), ui.state.cooldownLeft }, { 0, 0 }, 'outgoing say is ignored')
    game.fire('packet_out', stub.outgoing(YELL, LFM .. '\0'))
    game.fire('d3d_present')
    eq({ groups(game, ui)[1].sender, ui.state.cooldownLeft }, { 'Me', 300 }, 'own yell is listed and starts the cooldown')
    game.time = 1100
    game.fire('d3d_present')
    eq(ui.state.cooldownLeft, 200, 'cooldown counts down')
    game.time = 500
    game.fire('d3d_present')
    eq(ui.state.cooldownLeft, 300, 'clock going back never exceeds the cooldown')
    game.time = 800
    game.fire('d3d_present')
    eq(ui.state.cooldownLeft, 0, 'and it still ends')
    eq({ ui.state.name, ui.state.job, ui.state.level, ui.state.now }, { 'Me', 'WHM', 22, 800 }, 'player data reaches the window')
end

do
    local game, ui = start()
    game.fire('packet_out', stub.outgoing(YELL, 'hello\0'))
    game.fire('d3d_present')
    eq({ #groups(game, ui), ui.state.cooldownLeft }, { 0, 300 }, 'any own yell starts the cooldown')
end

do
    local game = start()
    for i = 1, 50 do game.fire('packet_in', stub.incoming(YELL, 246, 'P' .. ('x'):rep(i % 14), LFM .. '\0')) end
    for _ = 1, 100 do game.fire('d3d_present') end
    eq(#game.sent, 0, 'nothing is sent without a click')
end

do
    local game, ui = start()
    act(game, ui, { type = 'yell', text = ('x'):rep(121) })
    act(game, ui, { type = 'yell', text = 'a\n/shout b' })
    act(game, ui, { type = 'yell', text = '' })
    act(game, ui, { type = 'yell', text = 'Caf\195\169' })
    eq(#game.sent, 0, 'long, multi-line, empty and accented yells are refused')
    act(game, ui, { type = 'yell', text = LFM })
    act(game, ui, { type = 'yell', text = LFM })
    eq(game.sent, { { 1, '/yell ' .. LFM } }, 'one click, one yell, none during the cooldown')
end

do
    local game, ui = start()
    act(game, ui, { type = 'tell', to = 'Ann', text = 'hi' })
    eq(game.sent, { { 1, '/tell Ann hi' } }, 'tell is sent')
    for _, to in ipairs({ 'Ann /shout', '<t>', '', 'Ann\n' }) do act(game, ui, { type = 'tell', to = to, text = 'hi' }) end
    act(game, ui, { type = 'tell', to = 'Ann', text = ' \n ' })
    act(game, ui, { type = 'tell', to = 'Ann', text = 'se\195\177or' })
    eq(#game.sent, 1, 'bad names and empty tells are refused')
    act(game, ui, { type = 'tell', to = 'Ann', text = 'a\r\n/shout b' })
    eq(game.sent[2], { 1, '/tell Ann a /shout b' }, 'line breaks become a space')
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
    game.fire('packet_out', stub.outgoing(YELL, LFM .. '\0'))
    game.name = ''
    game.fire('d3d_present')
    game.name = 'Me'
    game.fire('d3d_present')
    eq(ui.state.cooldownLeft, 300, 'zoning or relogging the same character keeps the cooldown')
    game.name = 'Alt'
    game.switch_settings({ ttl_minutes = 999, cooldown_seconds = 'x', opacity = 0, theme = 'gone', font_size = 99 })
    game.fire('d3d_present')
    eq({ #groups(game, ui), ui.state.cooldownLeft }, { 1, 0 }, 'another character keeps the board and resets the cooldown')
    eq(ui.state.settings, { ttl_minutes = 60, cooldown_seconds = 300, opacity = 0.3, theme = 'Classic blue', font = 'Default', font_size = 24 }, 'settings from disk are checked')
end

do
    local game, ui = start()
    act(game, ui, { type = 'save' })
    eq(game.saves, 1, 'save action writes the settings')
    ui.fail = true
    for _ = 1, 100 do game.fire('d3d_present') end
    eq(#game.printed, 1, 'a window error is reported once')
    ok(game.printed[1]:find('boom', 1, true), 'with its cause')
end
