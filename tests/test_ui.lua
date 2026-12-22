local new_gui = require('imgui_stub').new
local board = require('board')
local message = require('message')
local FULL = '[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK'

local function new_state()
    return { open = { true }, board = board.new(), now = 1000, cooldownLeft = 0, name = 'Me', job = 'WHM', level = 22,
        settings = { ttl_minutes = 20, cooldown_seconds = 300, opacity = 0.9, theme = 'Classic blue', font = 'Default', font_size = 16 } }
end

local function put(state, sender, text, at)
    state.board:put(sender, 'Port Jeuno', text, message.parse(text), at or state.now)
end

local function fill_form(gui)
    gui.tab = 'Post'
    gui.typed = { ['Content'] = 'Qufim', ['Min level'] = 22, ['Max level'] = 24, ['Members'] = 4, ['Jobs'] = 'whm, tank' }
end

local function idle_in_every_tab(gui, state, label)
    for _, tab in ipairs({ 'Groups', 'Players', 'Post', 'Settings' }) do
        gui.tab = tab
        eq(gui.render(state), nil, label .. ': nothing happens in ' .. tab)
        eq(gui.unbalanced, false, label .. ': balanced in ' .. tab)
    end
end

do
    local gui, state = new_gui(), new_state()
    idle_in_every_tab(gui, state, 'empty board')
    gui.tab = 'Groups'; gui.render(state)
    eq(gui.drawn('No listings yet. Yells only arrive while you are in a city.'), { 'TextUnformatted' }, 'empty board explains itself')

    put(state, 'Ann', FULL)
    put(state, 'Bob', '[LFG] XP | Qufim | Lv22 | MNK/WAR')
    gui.hover = true
    idle_in_every_tab(gui, state, 'with listings')
    for _, name in ipairs({ 'Begin', 'BeginTabBar', 'BeginTable', 'BeginTooltip' }) do
        gui.closed = name
        idle_in_every_tab(gui, state, name .. ' returns false')
    end
end

do
    local gui, state = new_gui(), new_state()
    put(state, 'Ann', FULL, 1000 - 7 * 60)
    put(state, 'Bob', '[LFG] XP | Qufim | Lv22 | MNK/WAR')
    gui.render(state)
    for _, text in ipairs({ 'Qufim', '22-24', '4/6', 'WHM, TANK', 'Ann', 'Port Jeuno', '7 min' }) do
        eq(gui.drawn(text), { 'TextUnformatted' }, 'group column shows ' .. text)
    end
    eq(gui.drawn('Bob'), {}, 'players are not in the groups tab')
    local colour
    local themed, child, widths = false, nil, {}
    for _, call in ipairs(gui.calls) do
        if call[1] == 'PushStyleColor' and call[2] == 'ChildBg' then child = call[3][4] end
        if call[1] == 'TableSetupColumn' then widths[call[2]] = { call[3], call[4] } end
    end
    eq(child, 0, 'the table shows the window colour behind it')
    eq({ widths.Age[1], widths.Zone[1] }, { 'fixed', 0 }, 'short columns keep their width and long ones share the rest')
    ok(widths.Zone[2] > widths.Player[2], 'zones get more room than names')
    for _, call in ipairs(gui.calls) do
        if call[1] == 'PushStyleColor' and call[2] == 'WindowBg' then themed = true end
        if call[1] == 'Begin' then break end
    end
    ok(themed, 'the game colours are set before the window opens')
    for _, call in ipairs(gui.calls) do
        if call[1] == 'PushStyleColor' and call[2] == 'Text' then colour = call[3] end
    end
    ok(colour[1] < 1 and colour[1] > 0.5 and colour[4] == 1, 'a 7 minute old row is light grey')
    state.settings.theme = 'Parchment'
    gui.render(state)
    for _, call in ipairs(gui.calls) do
        if call[1] == 'PushStyleColor' and call[2] == 'Text' then colour = call[3] end
    end
    ok(colour[1] < 0.5, 'a light style uses dark text')

    gui.tab = 'Players'
    gui.render(state)
    eq(gui.drawn('MNK/WAR'), { 'TextUnformatted' }, 'player row')
    eq(gui.drawn('Slots'), {}, 'players have no slots column')
end

do
    local gui, state = new_gui(), new_state()
    fill_form(gui)
    eq(gui.render(state), nil, 'filling in the form sends nothing')
    eq(gui.render(state), nil, 'nor does looking at it')
    eq(gui.drawn(FULL), { 'TextUnformatted' }, 'preview')
    eq(gui.drawn((120 - #FULL) .. ' bytes left'), { 'TextUnformatted' }, 'bytes left')
    gui.press = 'Send yell'
    eq(gui.render(state), { type = 'yell', text = FULL }, 'send yell')

    state.cooldownLeft = 200
    gui.press = 'Send yell'
    eq(gui.render(state), nil, 'cooldown blocks the button')
    eq(gui.disabled['Send yell'], true, 'and shows it disabled')
    eq(gui.drawn('Wait 3:20 before your next yell.'), { 'TextUnformatted' }, 'and says why')

    state.cooldownLeft = 0
    gui.typed = { Content = ('x'):rep(63), Jobs = ('x'):rep(50) }
    gui.render(state)
    gui.press = 'Send yell'
    eq(gui.render(state), nil, 'long text blocks the button')
    eq({ gui.disabled['Send yell'], #gui.drawn('28 bytes too long') }, { true, 1 }, 'and says by how much')
end

do
    local gui, state = new_gui(), new_state()
    gui.tab = 'Post'
    gui.press = 'Send yell'
    eq(gui.render(state), nil, 'an empty form cannot be sent')
    eq(#gui.drawn('Fill in the content, for example Qufim.'), 1, 'and asks for the content')
    gui.typed, gui.press = { Content = 'Caf\195\169' }, 'Send yell'
    eq(gui.render(state), nil, 'accents cannot be sent')
    eq(#gui.drawn('Use plain English characters.'), 1, 'and the form says why')
    fill_form(gui)
    gui.typed['Min level'] = 40
    gui.press = 'Send yell'
    eq(gui.render(state), nil, 'levels upside down cannot be sent')
    eq(gui.unbalanced, false, 'form stays balanced')

    fill_form(gui)
    gui.typed['Min level'], gui.typed['Max level'], gui.typed['Members'] = 0, 24, -1
    gui.render(state)
    eq(gui.drawn('[LFM] XP | Qufim | Lv24 | need WHM, TANK'), { 'TextUnformatted' }, 'one level is enough and negatives count as empty')
end

do
    local gui, state = new_gui(), new_state()
    gui.tab, gui.combo, gui.press = 'Post', 'Type', 'Player looking for a party'
    gui.render(state)
    gui.combo, gui.press = 'Category', 'BCNM'
    gui.render(state)
    gui.typed = { Content = 'KSNM', ['Min level'] = 75, Jobs = 'mnk/war' }
    gui.render(state)
    gui.press = 'Send yell'
    eq(gui.render(state), { type = 'yell', text = '[LFG] BCNM | KSNM | Lv75 | MNK/WAR' }, 'player form')
end

do
    local gui, state = new_gui(), new_state()
    put(state, 'Ann', FULL)
    gui.press = 'XP'
    eq(gui.render(state), nil, 'clicking a row sends nothing')
    gui.typed, gui.press = { ['##tell'] = 'se\195\177or' }, 'Send tell'
    eq(gui.render(state), nil, 'the game cannot show accents, so that tell is not sent')
    eq(#gui.drawn('Use plain English characters.'), 1, 'and the box says why')
    gui.typed = { ['##tell'] = 'hello there' }
    eq(gui.render(state), nil, 'editing the tell sends nothing')
    gui.press = 'Send tell'
    eq(gui.render(state), { type = 'tell', to = 'Ann', text = 'hello there' }, 'send tell')
    gui.render(state)
    eq(gui.drawn('Send tell'), {}, 'the box closes after sending')

    gui.press = 'XP'
    gui.render(state)
    gui.press = 'Send tell'
    eq(gui.render(state).text, 'Hi! Is there still room for a Lv22 WHM?', 'default tell to a group')
    gui.press = 'XP'
    gui.render(state)
    gui.press = 'Cancel'
    eq(gui.render(state), nil, 'cancel sends nothing')
    gui.render(state)
    eq(gui.drawn('Send tell'), {}, 'cancel closes the box')

    gui.press = 'XP'
    gui.render(state)
    gui.typed, gui.press = { ['##tell'] = '  ' }, 'Send tell'
    eq(gui.render(state), nil, 'a blank tell is not sent')
    eq(#gui.drawn('Cancel'), 1, 'and its box stays open')
    gui.press = 'Cancel'
    gui.render(state)

    put(state, 'Bob', '[LFG] XP | Qufim')
    gui.tab, gui.press = 'Players', 'XP'
    gui.render(state)
    gui.press = 'Send tell'
    eq(gui.render(state), { type = 'tell', to = 'Bob', text = 'Hi! Would you like to join us?' }, 'default tell to a player')
end

do
    local gui, state = new_gui(), new_state()
    put(state, 'Ann', FULL)
    gui.press = 'XP'
    gui.render(state)
    gui.typed = { ['##tell'] = 'my text' }
    gui.render(state)
    gui.press = 'XP'
    gui.render(state)
    gui.press = 'Send tell'
    eq(gui.render(state).text, 'my text', 'clicking the same row again keeps the text')

    gui, state = new_gui(), new_state()
    put(state, 'Me', FULL)
    gui.press = 'XP'
    gui.render(state)
    gui.render(state)
    eq(gui.drawn('Send tell'), {}, 'your own listing opens no tell')
end

do
    local gui, state = new_gui(), new_state()
    put(state, 'Ann', FULL, 1000 - 19 * 60)
    gui.press = 'XP'
    gui.render(state)
    gui.render(state)
    local colours = {}
    for _, call in ipairs(gui.calls) do if call[1] == 'PushStyleColor' then colours[call[2]] = call[3] end end
    eq(colours.Text[1], 1, 'the selected row is bright even when it is old')
    local field = require('themes').palettes['Classic blue'].field
    eq({ colours.HeaderHovered, colours.HeaderActive }, { field, field }, 'an old row stays readable under the mouse')

    gui.tab = 'Settings'
    gui.render(state)
    local clamped = 0
    for _, call in ipairs(gui.calls) do if call[1]:find('^Slider') and call[7] == 'clamp' then clamped = clamped + 1 end end
    eq(clamped, 4, 'typed values stay inside the slider limits')
end

do
    local gui, state = new_gui(), new_state()
    local text = '[LFM] Other | %s%n | need %d'
    put(state, 'Ann', text)
    gui.hover = true
    gui.render(state)
    for _, foreign in ipairs({ text, '%s%n', '%D' }) do
        eq(gui.drawn(foreign), { 'TextUnformatted' }, 'foreign text is never a format: ' .. foreign)
    end
end

do
    local gui, state = new_gui(), new_state()
    put(state, 'Ann', FULL)
    put(state, 'Bob', '[LFM] BCNM | Under Observation | Lv40')
    gui.combo, gui.press = '##category', 'BCNM'
    gui.render(state)
    gui.render(state)
    eq({ #gui.drawn('Ann'), #gui.drawn('Bob') }, { 0, 1 }, 'category filter')
    gui.combo, gui.press = '##category', 'All'
    gui.render(state)
    gui.typed = { Level = 23 }
    gui.render(state)
    gui.render(state)
    eq({ #gui.drawn('Ann'), #gui.drawn('Bob') }, { 1, 0 }, 'level filter')
    gui.typed = { Level = -1 }
    gui.render(state)
    gui.render(state)
    eq({ #gui.drawn('Ann'), #gui.drawn('Bob') }, { 1, 1 }, 'a negative level filters nothing')
    gui.typed = { Level = 0, Search = 'nothing like this' }
    gui.render(state)
    gui.render(state)
    eq(#gui.drawn('No listings match the filters.'), 1, 'filters that hide everything say so')
end

do
    local gui, state = new_gui(), new_state()
    gui.tab = 'Settings'
    gui.typed = { ['Listing duration (minutes)'] = 10 }
    eq(gui.render(state), { type = 'save' }, 'changing a setting saves it')
    eq(state.settings.ttl_minutes, 10, 'with the new value')
    gui.typed = { ['Wait between yells (seconds)'] = 60 }
    eq(gui.render(state), { type = 'save' }, 'wait')
    gui.typed = { ['Window opacity'] = 0.5 }
    eq(gui.render(state), { type = 'save' }, 'opacity')
    gui.typed = { ['Font size'] = 20 }
    eq(gui.render(state), { type = 'save' }, 'font size')
    gui.combo, gui.press = 'Style', 'Parchment'
    eq(gui.render(state), { type = 'save' }, 'style')
    gui.combo, gui.press = 'Font', 'Georgia'
    eq(gui.render(state), { type = 'save' }, 'font')
    eq(gui.unbalanced, false, 'changing style and font keeps the window balanced')
    eq(state.settings, { ttl_minutes = 10, cooldown_seconds = 60, opacity = 0.5, theme = 'Parchment', font = 'Georgia', font_size = 20 }, 'all settings')
    eq(gui.render(state), nil, 'and nothing more is saved')

    eq(gui.loaded, nil, 'drawing never loads a font')
    gui.load_fonts()
    gui.render(state)
    eq(gui.drawn('font:georgia.ttf'), { 'PushFont' }, 'the chosen font is used')
end
