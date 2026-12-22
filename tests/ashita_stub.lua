-- Minimal stand-in for the parts of Ashita the addon touches.
local stub = {}

string.strip_colors = function(s) return (s:gsub('[\30\31\127].', '')) end
string.strip_translate = function(s) return (s:gsub('\239[\39]', '{'):gsub('\239[\40]', '}')) end

function T(t) return t end

-- Loads a fresh copy of the addon. `ui` replaces the window.
function stub.load(ui)
    local game = { events = {}, sent = {}, printed = {}, saves = 0, name = 'Me', time = 1000, job = 3, level = 22 }

    addon = {}
    ashita = { events = { register = function(name, _, callback) game.events[name] = callback end } }
    AshitaCore = {
        GetChatManager = function() return {
            QueueCommand = function(_, mode, command) game.sent[#game.sent + 1] = { mode, command } end,
            -- The real one resolves a phrase id; here one fixed phrase is enough.
            ParseAutoTranslate = function(_, text) return (text:gsub('\253\2\2\1\1\253', '\239\39Looking for Party\239\40')) end,
        } end,
        GetResourceManager = function() return {
            GetString = function(_, tbl, id)
                return ({ ['zones.names'] = { [246] = 'Port Jeuno' }, ['jobs.names_abbr'] = { [3] = 'WHM' } })[tbl][id]
            end,
        } end,
        GetMemoryManager = function() return {
            GetParty = function() return { GetMemberName = function() return game.name end } end,
            GetPlayer = function() return {
                GetMainJob = function() return game.job end,
                GetMainJobLevel = function() return game.level end,
            } end,
        } end,
    }

    package.loaded.common = true
    package.loaded.chat = {
        header = function(s) return s .. ' ' end,
        error = function(s) return s end,
    }
    package.loaded.settings = {
        load = function(defaults)
            game.settings = {}
            for k, v in pairs(defaults) do game.settings[k] = v end
            return game.settings
        end,
        save = function() game.saves = game.saves + 1 end,
        register = function(_, _, callback) game.switch_settings = callback end,
    }
    package.loaded.ui = ui

    local real_print, real_time = print, os.time
    function game.fire(name, e)
        print = function(s) game.printed[#game.printed + 1] = s end
        os.time = function() return game.time end
        local fine, err = pcall(game.events[name], e)
        print, os.time = real_print, real_time
        if not fine then error(err, 2) end
        return e
    end

    dofile('addon/partyboard/partyboard.lua')
    if game.events.load then game.fire('load') end
    return game
end

local function pad(s, size) return s .. ('\0'):rep(size - #s) end

function stub.incoming(kind, zone, sender, text)
    local data = '\23\0\0\0' .. string.char(kind, 0, zone % 256, math.floor(zone / 256)) .. pad(sender, 15) .. text
    return { id = 0x017, data = data, size = #data }
end

function stub.outgoing(kind, text)
    local data = '\181\0\0\0' .. string.char(kind, 0) .. text
    return { id = 0x0B5, data = data, size = #data }
end

return stub
