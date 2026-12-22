package.path = 'addon/partyboard/?.lua;tests/?.lua;' .. package.path

local passed, failed = 0, 0

local function same(a, b)
    if type(a) ~= 'table' or type(b) ~= 'table' then return a == b end
    for k, v in pairs(a) do if not same(v, b[k]) then return false end end
    for k in pairs(b) do if a[k] == nil then return false end end
    return true
end

local function show(v)
    if type(v) == 'string' then return string.format('%q', v) end
    if type(v) ~= 'table' then return tostring(v) end
    local keys, out = {}, {}
    for k in pairs(v) do keys[#keys + 1] = k end
    table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
    for _, k in ipairs(keys) do out[#out + 1] = tostring(k) .. '=' .. show(v[k]) end
    return '{' .. table.concat(out, ', ') .. '}'
end

function ok(value, label)
    if value then passed = passed + 1; return end
    failed = failed + 1
    print('FAIL ' .. label)
end

function eq(actual, expected, label)
    if same(actual, expected) then passed = passed + 1; return end
    failed = failed + 1
    print('FAIL ' .. label .. '\n  expected ' .. show(expected) .. '\n  actual   ' .. show(actual))
end

for _, name in ipairs({ 'test_format', 'test_freeform', 'test_board', 'test_addon', 'test_themes', 'test_ui' }) do
    local fine, err = xpcall(dofile, debug.traceback, 'tests/' .. name .. '.lua')
    if not fine then
        failed = failed + 1
        print('ERROR ' .. name .. ': ' .. err)
    end
end

print(string.format('%d passed, %d failed', passed, failed))
os.exit(failed == 0 and 0 or 1)
