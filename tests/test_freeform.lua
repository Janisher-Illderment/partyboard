local m = require('message')

local function pick(text, ...)
    local ad = m.parse(text)
    if not ad then return nil end
    local out = {}
    for _, key in ipairs({ ... }) do out[key] = ad[key] end
    return out
end

eq(pick('mnk 22 lfg qufim', 'kind', 'category', 'content', 'lvMin'), { kind = 'LFG', category = 'XP', content = 'Qufim', lvMin = 22 }, 'solo player')
eq(pick('BST Burn PT Do you need it? @2 64+', 'kind', 'category', 'have', 'size', 'lvMin'),
    { kind = 'LFM', category = 'XP', have = 4, size = 6, lvMin = 64 }, '@2 means two open slots')
eq(pick('Nyzul Isle floor 1-5 interest? 5/6', 'kind', 'category', 'content', 'have', 'size', 'lvMin'),
    { kind = 'LFM', category = 'Endgame', content = 'Nyzul Isle', have = 5, size = 6 }, 'floors are not levels')
eq(pick('Level Sync 55 Party Looking for members. Healing Magic + DD /tell', 'kind', 'category', 'lvMin'),
    { kind = 'LFM', category = 'XP', lvMin = 55 }, 'auto-translated phrase')
eq(pick('53WAR/NIN Looking for Party Level Sync OK', 'kind', 'lvMin'), { kind = 'LFG', lvMin = 53 }, 'job stuck to level')
eq(pick('Anyone for Khimaira 13 missions fight at Navukgo Execution Chamber?', 'kind', 'category', 'lvMin'),
    { kind = 'LFM', category = 'Missions' }, 'mission number is not a level')
for _, text in ipairs({ 'WTB 100 Byne Bill / 1 Byne Bill /tell', 'Teleport-Dem 2k',
    'WTS Spagyric Nails | Pigeon Blood Ruby x12 | Velocity Bow +1',
    'WTB shells 8.5k / Lungos 860k; WTB bynes 5.4k / Hundos 550k', 'lf teleport dem', 'hello', '%s%n%d' }) do
    eq(m.parse(text), nil, text)
end

-- Real yells, labelled by hand before the rules were written. Kind and category must both match.
for _, name in ipairs({ 'dev', 'holdout' }) do
    local hits, total = 0, 0
    for line in io.lines('tests/corpus/' .. name .. '.tsv') do
        local kind, category, text = line:match('^(%S+)\t(%S+)\t([^\r]+)')
        local ad = m.parse(text) or { kind = 'NONE', category = '-' }
        total = total + 1
        if ad.kind == kind and ad.category == category then
            hits = hits + 1
        elseif name == 'dev' then
            print(string.format('  dev miss: %s %s, read as %s %s: %s', kind, category, ad.kind, ad.category, text))
        end
    end
    print(string.format('%s: %d of %d real yells (%.0f%%)', name, hits, total, 100 * hits / total))
    -- The misses of holdout stay hidden on purpose: the rules must not be fitted to them.
    local goal = name == 'dev' and 1 or 0.9
    ok(hits / total >= goal, string.format('%s reaches %d%%', name, goal * 100))
end

eq(pick('LFM Dynamis, WTB relic too', 'kind', 'category'), { kind = 'LFM', category = 'Endgame' }, 'a group that also trades is still a group')
eq(m.parse('LFM'), nil, 'a tag alone says nothing')
eq(pick('LF1M promy holla 5/6 need WHM', 'kind', 'category', 'content', 'have', 'jobs'),
    { kind = 'LFM', category = 'Missions', content = 'Promyvion', have = 5, jobs = { 'WHM' } }, 'LF1M')
eq(pick('PLD/WAR 40 lfp dunes', 'kind', 'lvMin', 'jobs'), { kind = 'LFG', lvMin = 40, jobs = { 'PLD/WAR' } }, 'a player shows job and subjob')
eq(pick('exp pt 12-16 dunes need white mage and tank', 'lvMin', 'lvMax', 'jobs'), { lvMin = 12, lvMax = 16, jobs = { 'WHM', 'TANK' } }, 'level range and full job names')
eq(pick('Limbus need BRD (12/18 wWHM)', 'have', 'size', 'jobs'), { have = 12, size = 18, jobs = { 'BRD' } }, 'jobs already in the group are not needed')
eq(pick('exp party 99/99 lv 200', 'have', 'lvMin'), {}, 'impossible numbers stay empty')
eq(pick('exp pt need 2xDPS', 'jobs'), { jobs = { 'DD' } }, 'a number stuck to a role')

-- Numbers that are not levels.
for _, text in ipairs({ 'exp pt need 2 DD', 'LFM Dynamis need 1 tank 1 healer', 'exp pt need whm 5/6', 'Dynamis need brd 10/18',
    'Nyzul Isle floor 20-25 5/6 need WHM', 'Nyzul 41-45 anyone? need 2', 'Dynamis starting in 10-15 min need brd', 'exp pt need 1+ healer' }) do
    eq(pick(text, 'kind', 'lvMin'), { kind = 'LFM' }, 'no level in: ' .. text)
end
for _, text in ipairs({ '75 BRD LF merit PT', 'WHM 30 looking for exp party', 'LF party dunes 15 war', 'RDM75 seeking merit party /tell',
    '75WHM LF pt', 'RDM 40 LFPT dunes', 'war37 lfxp', 'BLM looking for group exp' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'player: ' .. text)
end
for _, text in ipairs({ 'Merit PT Looking for members. WHM with teleport preferred', 'exp pt looking for members, we have teleport',
    'BCNM30 need 2 more, orb price split', 'exp looking for party members', 'LF WHM pt dunes 4/6' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'group: ' .. text)
end
for _, text in ipairs({ 'GM online 24/7 lol', 'Merry Christmas everyone 12/25', 'Tele-Holla 5k /tell for party invite' }) do
    eq(m.parse(text), nil, 'neither: ' .. text)
end
eq(pick('exp pt 4/6 have WHM, BRD need DD', 'jobs'), { jobs = { 'DD' } }, 'only the jobs after need')
eq(pick('exp pt 5/6 have WHM BRD', 'jobs'), {}, 'jobs the group already has')
eq(pick('exp pt DD Can I have it?', 'jobs'), { jobs = { 'DD' } }, 'the phrase "Can I have it?" lists nothing')

for _, text in ipairs({ 'Need 2 more party members', 'LF 2 more party members /tell', 'Looking for a party member', 'LF mage pt', 'LF support pt 4/6',
    'LF more pt', 'looking for pt members for Dynamis', 'exp pt 5/6 need WHM, free tele-holla', 'Merit PT need BRD, have Tele-Mea' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'group: ' .. text)
end
for _, text in ipairs({ '75 BRD LF a merit PT', 'WHM 30 looking for an exp party' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'player: ' .. text)
end
for _, text in ipairs({ 'Need a teleport to dunes? 2k', 'Teleport Holla 2k join my dunes run' }) do
    eq(m.parse(text), nil, 'neither: ' .. text)
end
eq(pick('exp pt 5/6 have WHM, LF BRD', 'jobs'), { jobs = { 'BRD' } }, 'jobs after "have X, LF"')
eq(pick('exp pt have tank and white mage, looking for healer', 'jobs'), { jobs = { 'HEALER' } }, 'several jobs after have')
eq(pick('merit pt have room for DD and BRD', 'jobs'), { jobs = { 'DD', 'BRD' } }, '"have room for" asks for them')

for text, job in pairs({ ['exp pt have a WHM, need BRD'] = 'BRD', ['exp pt have 2 DD, need tank'] = 'TANK',
    ['merit pt we have a BRD and a RDM need DD'] = 'DD', ['exp pt have good tank need healer'] = 'HEALER', ['exp pt have a WHM, LF BRD'] = 'BRD' }) do
    eq(pick(text, 'jobs'), { jobs = { job } }, 'needed job: ' .. text)
end
for _, text in ipairs({ 'Dynamis need BRD, teleport available', 'BCNM40 need a WHM, teleport provided', 'Limbus need 2 DD, have tele-holla' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'group: ' .. text)
end

-- Found in the final review.
for text, level in pairs({ ['LFM Dunes lv12+ 3/6 need WHM'] = 12, ['merit pt lvl75+'] = 75, ['exp pt Lv30 sync'] = 30, ['exp pt lv30+'] = 30, ['exp pt level 8+'] = 8 }) do
    eq(pick(text, 'lvMin', 'lvMax'), { lvMin = level }, 'and higher: ' .. text)
end
eq(pick('exp pt lvl 8-10', 'lvMin', 'lvMax'), { lvMin = 8, lvMax = 10 }, 'one-digit range after lvl')
for _, text in ipairs({ 'dunes pt full, ty all', 'Party is full, thanks everyone!', 'pt is full' }) do
    eq(pick(text, 'kind', 'have', 'size'), { kind = 'LFM', have = 6, size = 6 }, 'full: ' .. text)
end
eq(pick('LFM second alliance pt, first pt full', 'have'), {}, 'LFM wins over full')
eq(pick('pt full, 40 WHM lfp again', 'kind', 'have'), { kind = 'LFG' }, 'a player whose party got full')
for _, text in ipairs({ 'LF heals pt qufim 5/6', 'LF puller party 5/6', 'LF nuker pt 75 merits 5/6', 'Kazham party looking for group members 4/6',
    'Looking for WHM for promy', 'Seeking WHM for Limbus', 'Dynamis looking for BRD', 'Looking for 2 more Limbus', 'Looking for White Mage for promy' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'group: ' .. text)
end
for _, text in ipairs({ '75 WHM LFG 1/6', 'WHM looking for party', 'LF dunes party 14 WAR', 'BRD75 LF sky group' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'player: ' .. text)
end
eq(pick('Black Mage 45 Looking for Party', 'category', 'lvMin', 'jobs'), { category = 'XP', lvMin = 45, jobs = { 'BLM' } }, 'level after a long job name')
eq(pick('Eco Warrior Bastok LFM 2/6 need WHM', 'content', 'jobs'), { content = 'Eco-Warrior', jobs = { 'WHM' } }, 'Eco Warrior is not a job')
for _, text in ipairs({ 'LFM Dynamis @ 3 PM EST need BRD', 'LFM Dynamis @8:30 need BRD', 'LFM Dynamis @ 5 EST' }) do
    eq(pick(text, 'have', 'size'), {}, 'a time is not slots: ' .. text)
end
for _, text in ipairs({ 'LFM ToAU mission 35-38 need tank', 'LFM CoP 35-38 need tank' }) do eq(pick(text, 'lvMin'), {}, 'mission numbers: ' .. text) end
for _, text in ipairs({ 'S> Dynamis currency need gone today', 'B> Limbus chips need 5' }) do eq(m.parse(text), nil, text) end
eq(pick('LFM Dynamis, S> currency', 'kind'), { kind = 'LFM' }, 'trade after LFM')
for _, text in ipairs({ '75 WHM looking for a good party', 'BRD 40 LF decent pt', 'NIN 37 LF static party', 'BLM 55 LF Kazham party', 'MNK 40 seeking new group' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'player: ' .. text)
end
for text, have in pairs({ ['exp pt 5/6 need WHM then pt full'] = 5, ['EXP pt @1 pm me'] = 5, ['Dynamis @2: need BRD, WHM'] = 4 }) do
    eq(pick(text, 'have'), { have = have }, 'slots: ' .. text)
end
eq(pick('Dynamis first party full, need BRD and WHM', 'kind', 'have'), { kind = 'LFM' }, 'full, but still asking for jobs')
eq(pick('Limbus looking for group members', 'kind'), { kind = 'LFM' }, 'group members')
eq(pick('ISNM2k LFM: SMNs/BLMs 5/6', 'content', 'jobs'), { content = 'ISNM', jobs = { 'SMN', 'BLM' } }, 'entry fee stuck to the name, jobs in plural')

-- Found by a reviewer with invented yells.
for _, text in ipairs({ '75 SAM LF merits', 'BRD 75 lf merit', '75 SAM LF dynamis', '30 PLD LF exp', 'BLM 55 LF xp/merit pt', '75 mnk/war looking to join a merit party',
    '75 nin looking for any xp or merit party', '75 rdm looking for merits', 'PLD/WAR 30 seeking exp', '75WAR LFmerit pt' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'player: ' .. text)
end
for text, category in pairs({ ['anyone want to do garrison?'] = 'Other', ['anyone wanna do ENM later?'] = 'BCNM', ['anyone up for BCNM40?'] = 'BCNM',
    ['who wants to do maat fight'] = 'BCNM', ['anyone down for some salvage tonight'] = 'Endgame', ['LF tanks pt'] = 'Other', ['exp pt LF healers party'] = 'XP',
    ['LF heal pt'] = 'Other', ['WHM LF 2 more dunes'] = 'XP', ['BRD LF one more dynamis'] = 'Endgame', ['Dynamis Jeuno tonight, all welcome /tell'] = 'Endgame',
    ['Sky LS recruiting members'] = 'Endgame', ['BCNM Shooting Fish 2 spots open'] = 'BCNM', ['KS99 wyrm, lf SMNs, /tell'] = 'BCNM',
    ['Limbus looking for BRDs'] = 'Endgame' }) do
    eq(pick(text, 'kind', 'category'), { kind = 'LFM', category = category }, 'group: ' .. text)
end
for _, text in ipairs({ 'ty for pt', 'thanks for the party everyone', 'gz on your new pt!', 'how do I join a party?', 'anyone know a good party spot?',
    'how do I join dynamis?', 'what level do I need for Qufim?', 'anyone want to sell dynamis currency', '75 WHM LF teleport to dunes', '75 SAM LF sushi' }) do
    eq(m.parse(text), nil, 'neither: ' .. text)
end
eq(pick('ty all, dunes pt full', 'have', 'size'), { have = 6, size = 6 }, 'thanks and full')

-- A job that looks for more people is a group, even next to a known content.
for _, text in ipairs({ 'WHM LF any DD for merits', 'WHM LF good DD for merits', 'BRD LF another sam merits', 'PLD LF few more dunes',
    'WHM LF last dd dynamis', 'SAM LF salvage 3/6', 'SAM LF salvage @2' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'a group looking for more: ' .. text)
end
for _, text in ipairs({ '75 SAM LF merits', '75 SAM LF any merits', 'BRD 50 looking for shadow lord' }) do
    eq(pick(text, 'kind'), { kind = 'LFG' }, 'a player looking for a content: ' .. text)
end

-- "No longer need" is not asking.
for _, text in ipairs({ 'exp party full, no longer need a healer', 'dynamis pt full ty, no need dd', 'pt full, no longer looking for brd',
    "merit pt full now don't need more", 'pt is full thanks all who were looking for more' }) do
    eq(pick(text, 'have', 'size'), { have = 6, size = 6 }, 'full: ' .. text)
end

for _, text in ipairs({ 'TY all! BCNM40 need WHM', 'thanks for waiting, exp pt need healer', "What's up Jeuno! Dynamis need BRD",
    'How about dynamis? need BRD' }) do
    eq(pick(text, 'kind'), { kind = 'LFM' }, 'a group after a greeting: ' .. text)
end
