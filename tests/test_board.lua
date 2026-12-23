local board = require('board')
local TTL = 1200
local function ad(t) t.kind = t.kind or 'LFM'; t.category = t.category or 'XP'; return t end
local b = board.new()
b:put('Ann', 'Port Jeuno', 'raw1', ad{ content='Qufim', have=3, size=6 }, 0)
b:put('Ann', 'Port Jeuno', 'raw2', ad{ content='Qufim', have=5, size=6 }, 300)
eq(#b:list('LFM', {}, 300, TTL), 1, 'one entry per sender')
eq(b:list('LFM', {}, 300, TTL)[1].have, 5, 'newest replaces')
b:put('Ann', 'Port Jeuno', 'raw3', ad{ content='Qufim', have=6, size=6 }, 400)
eq(#b:list('LFM', {}, 400, TTL), 0, 'full group leaves the board')

b:put('Bob', 'Mhaura', 'r', ad{ kind='LFG', lvMin=22, lvMax=22 }, 500)
eq(#b:list('LFG', {}, 500 + TTL - 1, TTL), 1, 'alive before ttl')
eq(#b:list('LFG', {}, 500 + TTL, TTL), 0, 'gone at ttl')

b:put('Cid', 'Norg', 'Need WHM', ad{ category='BCNM', content='Under Observation', lvMin=40, lvMax=40 }, 600)
b:put('Dee', 'Norg', 'Dunes', ad{ content='Valkurm Dunes', lvMin=12, lvMax=16 }, 601)
b:put('Eve', 'Norg', 'no level', ad{ content='Kuftal' }, 602)
eq(b:list('LFM', { category='BCNM' }, 610, TTL)[1].sender, 'Cid', 'by category')
eq(#b:list('LFM', { level=14 }, 610, TTL), 2, 'unknown level is kept')
eq(b:list('LFM', { text='whm' }, 610, TTL)[1].sender, 'Cid', 'text searches the raw message')
eq(#b:list('LFM', { text='%' }, 610, TTL), 0, 'text is literal, not a pattern')
do
    local c = board.new()
    c:put('Ann', 'Norg', 'dunes pt need white mage', ad{ content='Valkurm Dunes', jobs={ 'WHM', 'TANK' } }, 0)
    for _, text in ipairs({ 'whm', 'tank', 'valkurm', 'ann', 'white mage' }) do
        eq(#c:list('LFM', { text=text }, 0, TTL), 1, 'text also searches what the row shows: ' .. text)
    end
    eq(#c:list('LFM', { text='brd' }, 0, TTL), 0, 'and nothing else')
end
eq(b:list('LFM', {}, 610, TTL)[1].sender, 'Eve', 'newest first')

eq(board.shade(0, TTL), 0, 'white'); eq(board.shade(299, TTL), 0, 'still white')
ok(board.shade(300, TTL) > 0, 'first grey at 5 minutes')
ok(board.shade(600, TTL) > board.shade(300, TTL), 'greyer at 10')
eq(board.shade(1199, TTL), 1, 'last grey'); eq(board.shade(-50, TTL), 0, 'clock went back')
eq(board.shade(100, 300), 0, 'single step ttl')

local big = board.new()
for i = 1, 205 do big:put('P' .. i, 'Norg', 'r', ad{}, i) end
eq(#big:list('LFM', {}, 210, TTL), 200, 'at most 200')
eq(big:list('LFM', {}, 210, TTL)[200].sender, 'P6', 'oldest dropped first')

b:put('Fay', 'Norg', 'r', ad{ lvMin=64 }, 603)
eq(b:list('LFM', { level=70 }, 610, TTL)[1].sender, 'Fay', 'minimum level alone is open upwards')
eq(b:list('LFM', { level=60 }, 610, TTL)[1].sender, 'Eve', 'below the minimum level')

local back = board.new()
back:put('Gus', 'Norg', 'r', ad{}, 9000)
eq(back:list('LFM', {}, 100, TTL)[1].at, 100, 'clock went back: age starts again')
eq(#back:list('LFM', {}, 100 + TTL, TTL), 0, 'and it still expires')

local mine = ad{ content='Qufim' }
back:put('Hal', 'Norg', 'r', mine, 200)
eq(mine.sender, nil, 'the given ad is not changed')
