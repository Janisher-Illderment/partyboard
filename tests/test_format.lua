local m = require('message')
local full = { kind = 'LFM', category = 'XP', content = 'Qufim', lvMin = 22, lvMax = 24, have = 4, size = 6, jobs = { 'WHM', 'TANK' } }
eq(m.parse('[LFM] XP | Qufim | Lv22-24 | 4/6 | need WHM, TANK'), full, 'group')
eq(m.parse('[lfm]  xp|Qufim|LV22-24|4/6|NEED whm,tank'), full, 'case and spacing do not matter')
eq(m.parse('[LFG] XP | Qufim | Lv22 | MNK/WAR'),
    { kind = 'LFG', category = 'XP', content = 'Qufim', lvMin = 22, lvMax = 22, jobs = { 'MNK/WAR' } }, 'player')
eq(m.parse('[LFM] Other | Garrison'), { kind = 'LFM', category = 'Other', content = 'Garrison' }, 'level, slots and jobs are optional')
for _, category in ipairs(m.categories) do
    eq(m.parse('[LFM] ' .. category:upper() .. ' | Zone 5-1 100%s'), { kind = 'LFM', category = category, content = 'Zone 5-1 100%s' }, 'category ' .. category)
end
eq(m.parse('[LFG] XP | Qufim | MNK/WAR | pst').jobs, { 'MNK/WAR' }, 'extra fields do not replace the jobs')
eq(m.parse(''), nil, 'empty')
eq(m.parse('[LFM]'), nil, 'tag alone')

for field, label in pairs({ ['9/6'] = 'more members than size', ['1/19'] = 'size above 18', ['1/1'] = 'size below 2' }) do
    eq(m.parse('[LFM] XP | Qufim | ' .. field), { kind = 'LFM', category = 'XP', content = 'Qufim' }, label .. ' is left out')
end
for field, label in pairs({ ['Lv30-20'] = 'levels upside down', ['Lv76'] = 'level above 75', ['Lv0'] = 'level 0' }) do
    eq(m.parse('[LFM] XP | Qufim | ' .. field), { kind = 'LFM', category = 'XP', content = 'Qufim' }, label .. ' is left out')
end
