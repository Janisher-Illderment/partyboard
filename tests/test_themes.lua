local themes = require('themes')

local function luminance(c)
    local sum = 0
    for i, weight in ipairs({ 0.2126, 0.7152, 0.0722 }) do
        local v = c[i] <= 0.03928 and c[i] / 12.92 or ((c[i] + 0.055) / 1.055) ^ 2.4
        sum = sum + v * weight
    end
    return sum
end

local function contrast(a, b)
    local x, y = luminance(a) + 0.05, luminance(b) + 0.05
    return math.max(x, y) / math.min(x, y)
end

eq(themes.names[1], 'Classic blue', 'the first style is the default')
ok(#themes.names >= 4, 'several styles')
for _, name in ipairs(themes.names) do
    local t = themes.palettes[name]
    for _, pair in ipairs({ { 'text', 'panel' }, { 'faded', 'panel' }, { 'text', 'field' }, { 'text', 'button' },
        { 'text', 'selected' }, { 'accent', 'button' },
        { 'text', 'active' }, { 'text', 'bar' }, { 'faded', 'field' } }) do
        local ratio = contrast(t[pair[1]], t[pair[2]])
        ok(ratio >= 4.5, string.format('%s: %s on %s is readable (%.1f)', name, pair[1], pair[2], ratio))
    end
end
