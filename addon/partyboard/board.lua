-- Keeps one listing per player, oldest first. No Ashita dependencies.
local board = {}
board.__index = board

local MAX_ENTRIES = 200
local SHADE_SECONDS = 300

function board.new()
    return setmetatable({ entries = {} }, board)
end

function board:put(sender, zone, raw, ad, now)
    local kept = {}
    for _, entry in ipairs(self.entries) do
        if entry.sender ~= sender then kept[#kept + 1] = entry end
    end
    if not (ad.size and ad.have == ad.size) then
        local entry = {}
        for k, v in pairs(ad) do entry[k] = v end
        entry.sender, entry.zone, entry.raw, entry.at = sender, zone, raw, now
        kept[#kept + 1] = entry
        if #kept > MAX_ENTRIES then table.remove(kept, 1) end
    end
    self.entries = kept
end

-- What the row shows counts too: "whm" also finds a yell that says "white mage".
local function has_text(entry, text)
    local shown = table.concat({ entry.raw, entry.sender, entry.content or '', table.concat(entry.jobs or {}, ' ') }, '\n')
    return shown:lower():find(text:lower(), 1, true) ~= nil
end

local function matches(entry, filter)
    local level, text = filter.level, filter.text
    return (not filter.category or entry.category == filter.category)
        and (not level or not entry.lvMin or (level >= entry.lvMin and level <= (entry.lvMax or level)))
        and (not text or has_text(entry, text))
end

function board:list(kind, filter, now, ttl)
    local out = {}
    for i = #self.entries, 1, -1 do
        local entry = self.entries[i]
        -- The PC clock went back: without this the entry would outlive its ttl.
        if entry.at > now then entry.at = now end
        if entry.kind == kind and now - entry.at < ttl and matches(entry, filter) then
            out[#out + 1] = entry
        end
    end
    return out
end

function board.shade(age, ttl)
    local last = math.ceil(ttl / SHADE_SECONDS) - 1
    if last < 1 then return 0 end
    return math.max(0, math.min(1, math.floor(age / SHADE_SECONDS) / last))
end

return board
