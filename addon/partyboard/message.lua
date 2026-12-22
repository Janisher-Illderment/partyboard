-- Turns a yell into a listing and a listing into a yell. No Ashita dependencies.
local keywords = require('keywords')

local message = { MAX_BYTES = 120, categories = { 'XP', 'Missions', 'BCNM', 'Endgame', 'Other' } }

local MAX_LEVEL = 75
local CATEGORIES = {}
for _, name in ipairs(message.categories) do CATEGORIES[name:lower()] = name end

local function trim(s)
    return (s:gsub('^%s+', ''):gsub('%s+$', ''))
end

local function split(s, separator)
    local out = {}
    for part in (s .. separator):gmatch('([^' .. separator .. ']*)' .. separator) do
        part = trim(part)
        if part ~= '' then out[#out + 1] = part end
    end
    return out
end

-- Both setters leave the fields empty when the numbers make no sense.
local function set_levels(ad, low, high)
    low, high = tonumber(low), tonumber(high)
    if low >= 1 and low <= high and high <= MAX_LEVEL then ad.lvMin, ad.lvMax = low, high end
end

local function set_slots(ad, have, size)
    have, size = tonumber(have), tonumber(size)
    if size >= 2 and size <= 18 and have <= size then ad.have, ad.size = have, size end
end

-- ImGui works in UTF-8 and the game in Shift-JIS: only ASCII is the same in both.
function message.is_plain(text)
    return not text:find('[\128-\255]')
end

local function read_field(ad, field, first)
    local lower = field:lower()
    local low, high = lower:match('^lv(%d+)%-(%d+)$')
    low = low or lower:match('^lv(%d+)$')
    local have, size = lower:match('^(%d+)/(%d+)$')
    if low then
        set_levels(ad, low, high or low)
    elseif have then
        set_slots(ad, have, size)
    elseif lower:find('^need ') then
        ad.jobs = split(field:sub(6):upper(), ',')
    elseif first then
        ad.content = field
    elseif ad.kind == 'LFG' and not ad.jobs then
        ad.jobs = split(field:upper(), ',')
    end
end

local function parse_format(text)
    local tag, rest = text:match('^%s*%[(%a+)%](.*)$')
    local kind = tag and tag:upper()
    if kind ~= 'LFM' and kind ~= 'LFG' then return nil end
    local fields = split(rest, '|')
    local category = fields[1] and CATEGORIES[fields[1]:lower()]
    if not category then return nil end
    local ad = { kind = kind, category = category }
    for i = 2, #fields do read_field(ad, fields[i], i == 2) end
    return ad
end

-- Position of a whole word. An open end also finds it stuck to the next word.
local function find_word(text, pattern, open_end)
    return text:find('%f[%w]' .. pattern .. (open_end and '' or '%f[%W]'))
end

local function has_any(text, patterns, open_end)
    for _, pattern in ipairs(patterns) do
        if find_word(text, pattern, open_end) then return true end
    end
    return false
end

-- Category of the first known content, and the first name that belongs to it.
local function find_content(text)
    local category, name, first, named
    for _, entry in ipairs(keywords.contents) do
        local at = find_word(text, entry[1])
        if at and (not first or at < first) then category, first = entry[3], at end
    end
    for _, entry in ipairs(keywords.contents) do
        local at = entry[2] and entry[3] == category and find_word(text, entry[1])
        if at and (not named or at < named) then name, named = entry[2], at end
    end
    return category, name
end

-- Also in plural: "tanks", "SMNs".
local function job_of(word)
    return keywords.jobs[word] or keywords.jobs[word:match('^(.*)s$') or word]
end

-- "LF pt", "looking for a good party". With a job or a role in the middle it is a group: "LF WHM pt", "LF puller pt".
local function seeks_party(text)
    if has_any(text, keywords.player) then return true end
    text = text:gsub('%a+ members?%f[%W]', 'members'):gsub('%f[%a]an? ', '')
    for _, start in ipairs({ 'lf', 'looking for', 'seeking' }) do
        for _, target in ipairs({ 'pt', 'party', 'group' }) do
            local middle = text:match('%f[%w]' .. start .. ' (%a* ?)' .. target .. '%f[%W]')
            middle = middle and trim(middle)
            if middle and not job_of(middle) and not keywords.wanted[middle] then return true end
        end
    end
    return false
end

local function starts_with_content(text)
    for _, entry in ipairs(keywords.contents) do
        if text:find('^' .. entry[1] .. '%f[%W]') then return true end
    end
    return false
end

-- "75 SAM LF merits": a job that looks for a known content. With slots, or with anything else in between, it is a group.
local function offers_job(text, category)
    local job, rest = text:gsub('%f[%a]an? ', ''):match('^%d*%s*(%a+)[%a/]*%s*%d*%s+(.*)$')
    if not category or not job or not keywords.jobs[job] or text:find('%d/%d') or text:find('@ ?%d') then return false end
    for _, start in ipairs({ 'lf', 'looking for', 'looking to join', 'seeking' }) do
        local target = rest:match('^' .. start .. ' (.+)$')
        if target then return starts_with_content((target:gsub('^any ', ''))) end
    end
    return false
end

-- "need 2 DD", "looking for WHM", "seeking 2 more", but not "need a teleport" or "no longer need WHM".
local function asks_for_job(text)
    for _, negated in ipairs(keywords.negated) do text = text:gsub('%f[%a]' .. negated .. '%f[%A]', ' ') end
    text = text:gsub('%f[%a]an? ', '')
    for _, start in ipairs({ 'need', 'looking for', 'seeking' }) do
        local word = text:match('%f[%a]' .. start .. '[%s%d]+(%a+)')
        if word and (job_of(word) or word == 'more') then return true end
    end
    return false
end

local function find_kind(text, category, has_slots)
    -- "Paladin Do you need it? level 58": a job that offers itself, with no content or party.
    local job = text:match('^(%a+) do you need it')
    if job and keywords.jobs[job] and not category then return 'LFG' end
    if has_slots or has_any(text, keywords.members) or has_any(text, keywords.group) then return 'LFM' end
    if category and (has_any(text, keywords.request) or asks_for_job(text)) then return 'LFM' end
end

-- Only numbers that say they are a level: "lv22", "22-24", "38+", "63 sync", "mnk 22", "53war".
-- One digit next to a job is a head count: "need 2 DD".
local function find_levels(ad, text)
    text = text:gsub('%d+/%d+', ' '):gsub('%d+%-%d+ ?min', ' ')
    for _, word in ipairs(keywords.numbered) do text = text:gsub('%f[%a]' .. word .. ' ?%d+[%d%-]*', ' ') end
    text = text:gsub('%f[%a]lvl?%.? ?(%d)', 'lv %1'):gsub('%f[%a]level ?(%d)', 'lv %1')
    local low, high = text:match('%f[%a]lv (%d+) ?%- ?(%d+)')
    -- In Nyzul Isle a range means floors.
    if not low and not has_any(text, { 'floors?', 'nyzul' }) then low, high = text:match('%f[%w](%d%d)%-(%d%d)%f[%W]') end
    if low then return set_levels(ad, low, high) end
    local exact = text:match('%f[%a]lv (%d%d?)%f[%W]')
    -- With "+" or a level sync, higher levels can join too.
    low = text:match('%f[%a]lv (%d%d?)%+') or text:match('%f[%a]sync ?(%d%d?)%f[%W]') or text:match('%f[%w](%d%d?) sync%f[%W]')
        or not exact and text:match('%f[%w](%d%d)%+')
    if low then
        set_levels(ad, low, low)
        ad.lvMax = nil
        return
    end
    if exact then return set_levels(ad, exact, exact) end
    for job, level in text:gmatch('(%a+) ?(%d%d)%f[%W]') do
        if keywords.jobs[job] then return set_levels(ad, level, level) end
    end
    for level, job in text:gmatch('%f[%w](%d%d) ?(%a+)') do
        if keywords.jobs[job] then return set_levels(ad, level, level) end
    end
end

local function find_slots(ad, text)
    local have, size = text:match('%f[%w](%d%d?)/(%d%d?)%f[%W]')
    if have then return set_slots(ad, have, size) end
    -- "@ 3 pm" and "@8:30" are times. "@1 pm me" is not.
    text = text:gsub('pm me%f[%W]', '')
    for _, zone in ipairs(keywords.clock) do text = text:gsub('@ ?%d+ ?' .. zone, ' ') end
    local open = tonumber(text:match('@ ?(%d)%f[%W]'))
    if open and open >= 1 and open <= 5 then set_slots(ad, 6 - open, 6) end
end

-- What the group already has is not needed: "have WHM, BRD need DD".
local function drop_held_jobs(text)
    text = text:gsub('%f[%a]have .-%f[%a]need', 'need')
    local before, rest = text:match('^(.-)%f[%a]have (.*)$')
    if not before then return text end
    local word, after = rest:match('^[%s,&/+]*(%a+)(.*)$')
    while word and (keywords.jobs[word] or word == 'and' or word == 'a') do
        rest = after
        word, after = rest:match('^[%s,&/+]*(%a+)(.*)$')
    end
    return before .. ' ' .. rest
end

local function find_jobs(ad, text)
    local jobs, seen = {}, {}
    local function add(job)
        if not seen[job] then jobs[#jobs + 1], seen[job] = job, true end
    end
    if ad.kind == 'LFM' then text = drop_held_jobs(text) end
    for word in text:gsub('%d+x?', ' '):gmatch('[%a/]+') do
        local known = {}
        for part in word:gmatch('%a+') do known[#known + 1] = job_of(part) end
        if ad.kind == 'LFG' and #known > 0 then
            add(table.concat(known, '/'))
        else
            for _, job in ipairs(known) do add(job) end
        end
    end
    if #jobs > 0 then ad.jobs = jobs end
end

local function is_chatter(text)
    for _, start in ipairs(keywords.chatter) do
        if text:find('^' .. start .. '%f[%W]') then return true end
    end
    return false
end

-- Whatever is not found stays empty.
local function parse_free(text)
    text = text:lower():gsub('%s+', ' '):gsub('^ ', '')
    if not text:find('%w+[^%w]+%w') then return nil end
    for phrase, short in pairs(keywords.phrases) do text = text:gsub(phrase, short) end
    local category, content = find_content(text)
    local is_player, wants_members = seeks_party(text) or offers_job(text, category), has_any(text, keywords.members)
    local says_kind = is_player or wants_members
    if not says_kind and has_any(text, keywords.trade, true) then return nil end
    local ad = { content = content }
    find_slots(ad, text)
    if not says_kind and has_any(text, keywords.teleport, true)
        and not (category and (ad.size or asks_for_job(text) or has_any(text, keywords.group))) then return nil end
    -- A full group leaves the board.
    if not says_kind and not ad.size and not asks_for_job(text) and has_any(text, keywords.full) then set_slots(ad, 6, 6) end
    if not says_kind and not ad.size and is_chatter(text) and not asks_for_job(text) then return nil end
    ad.kind = is_player and 'LFG' or find_kind(text, category, ad.size ~= nil)
    if not ad.kind then return nil end
    find_levels(ad, text)
    find_jobs(ad, text)
    ad.category = category or (ad.kind == 'LFG' and ad.lvMin and 'XP') or 'Other'
    return ad
end

function message.parse(text)
    -- Auto-translated phrases arrive wrapped in braces.
    text = text:gsub('[{}]', ' ')
    return parse_format(text) or parse_free(text)
end

function message.compose(ad)
    local content = trim(ad.content or '')
    local jobs = table.concat(ad.jobs or {}, ', '):upper()
    local fields = { string.format('[%s] %s', tostring(ad.kind), tostring(ad.category)), content }
    if ad.lvMin or ad.lvMax then
        local low, high = tostring(ad.lvMin), tostring(ad.lvMax)
        fields[#fields + 1] = 'Lv' .. (low == high and low or low .. '-' .. high)
    end
    if ad.have or ad.size then
        fields[#fields + 1] = tostring(ad.have) .. '/' .. tostring(ad.size)
    end
    if jobs ~= '' then fields[#fields + 1] = (ad.kind == 'LFM' and 'need ' or '') .. jobs end

    local text = table.concat(fields, ' | ')
    if content == '' or text:find('[%c{}]') or not message.is_plain(text) then return nil, 'invalid' end
    -- Reading it back catches bad numbers, separators and fields that look like another one.
    local back = parse_format(text)
    if not back or back.kind ~= ad.kind or back.category ~= ad.category or back.content ~= content
        or back.lvMin ~= ad.lvMin or back.lvMax ~= ad.lvMax or back.have ~= ad.have or back.size ~= ad.size
        or table.concat(back.jobs or {}, ', ') ~= jobs or #(back.jobs or {}) ~= #(ad.jobs or {}) then
        return nil, 'invalid'
    end
    if #text > message.MAX_BYTES then return nil, 'too_long', #text end
    return text
end

return message
