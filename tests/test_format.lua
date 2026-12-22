local m = require('message')
local full = { kind='LFM', category='XP', content='Qufim', lvMin=22, lvMax=24, have=4, size=6, jobs={'WHM','TANK'} }
eq(m.compose(full), '[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK', 'compose LFM')
eq(m.parse('[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK'), full, 'parse LFM')

local solo = { kind='LFG', category='XP', content='Qufim', lvMin=22, lvMax=22, jobs={'MNK/WAR'} }
eq(m.compose(solo), '[LFG] XP | Qufim | Lv22 | MNK/WAR', 'compose LFG')
eq(m.parse('[LFG] XP | Qufim | Lv22 | MNK/WAR'), solo, 'parse LFG')

local short = { kind='LFM', category='Other', content='Garrison' }
eq(m.parse(m.compose(short)), short, 'optional fields may be missing')

eq(m.parse('[lfm]  xp|Qufim|LV22-24|4/6|NEED whm,tank'), full, 'case and spacing do not matter')
eq(select(2, m.compose({ kind='LFM', category='XP', content=('x'):rep(130) })), 'too_long', 'length limit')
eq(select(2, m.compose({ kind='LFM', category='XP', content='a | b' })), 'invalid', 'separator inside a field')
eq(select(2, m.compose({ kind='LFM', category='XP', content='a\nb' })), 'invalid', 'line break inside a field')
eq(select(2, m.compose({ kind='LFM', category='XP', content='Qufim', have=7, size=6 })), 'invalid', 'more members than size')
eq(select(2, m.compose({ kind='LFM', category='XP', content='Qufim', have=1, size=19 })), 'invalid', 'size above 18')
eq(select(2, m.compose({ kind='LFM', category='XP' })), 'invalid', 'content is required to post')
eq(m.parse(''), nil, 'empty')
eq(m.parse('[LFM]'), nil, 'tag alone')

eq(select(3, m.compose({ kind='LFM', category='XP', content=('x'):rep(130) })), 141, 'length is reported when too long')

eq(m.parse('[LFG] XP | Qufim | MNK/WAR | pst').jobs, { 'MNK/WAR' }, 'extra fields do not replace the jobs')

-- Every combination of optional fields survives a round trip.
for _, kind in ipairs({ 'LFM', 'LFG' }) do
    for _, category in ipairs({ 'XP', 'Missions', 'BCNM', 'Endgame', 'Other' }) do
        for bits = 0, 7 do
            local ad = { kind=kind, category=category, content='Zone 5-1 100%s' }
            if bits % 2 == 1 then ad.lvMin, ad.lvMax = 1, 75 end
            if bits % 4 >= 2 then ad.have, ad.size = 0, 18 end
            if bits >= 4 then ad.jobs = { 'BRD', 'RDM/WHM' } end
            eq(m.parse(m.compose(ad)), ad, 'round trip ' .. kind .. ' ' .. category .. ' ' .. bits)
        end
    end
end

local function invalid(change, label)
    local ad = { kind='LFM', category='XP', content='Qufim' }
    for k, v in pairs(change) do ad[k] = v end
    eq(select(2, m.compose(ad)), 'invalid', label)
end
invalid({ kind='WTS' }, 'unknown kind')
invalid({ category='Trade' }, 'unknown category')
invalid({ content='   ' }, 'blank content')
invalid({ content='4/6' }, 'content that reads as another field')
invalid({ content='{Nyzul}' }, 'braces are removed when reading')
invalid({ jobs={ 'WHM | x' } }, 'separator inside a job')
invalid({ jobs={ 'WHM, TANK' } }, 'comma inside a job')
invalid({ lvMin=30, lvMax=20 }, 'levels upside down')
invalid({ lvMin=76, lvMax=76 }, 'level above 75')
invalid({ size=1, have=1 }, 'size below 2')
invalid({ lvMin=20.5, lvMax=21 }, 'fractional level')

eq(m.parse('[LFM] XP | Qufim | 9/6').have, nil, 'impossible slots are left out')

eq(select(2, m.compose({ kind='LFM', category='XP', content='Caf\195\169' })), 'invalid', 'the game does not use UTF-8')
eq({ m.is_plain('Qufim 100%'), m.is_plain('Caf\195\169') }, { true, false }, 'plain text')
