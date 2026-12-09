-- =====================================================================
-- utils.lua - generic helpers (no game state)
-- =====================================================================

function math.Clamp(val, lower, upper)
    if lower > upper then lower, upper = upper, lower end
    return math.max(lower, math.min(upper, val))
end

function math.lerp(current, target, speed)
    local diff = target - current
    if math.abs(diff) < 0.5 then return target end
    return current + diff * speed
end

function number_to_payout(num)
    num = tonumber(num) or 0
    if num > 12 then return "$" .. tostring(num) end
    return string.rep("$", num)
end

function array_to_dictionary(array)
    local dic = {}
    for i, v in ipairs(array) do dic[v] = i end
    return dic
end

function shallow_copy(t)
    local r = {}
    for k, v in pairs(t) do r[k] = v end
    return r
end

function deep_copy(t)
    if type(t) ~= "table" then return t end
    local r = {}
    for k, v in pairs(t) do r[k] = deep_copy(v) end
    return r
end

function index_of(t, v)
    for i, x in ipairs(t) do if x == v then return i end end
    return nil
end

function remove_value(t, v)
    local i = index_of(t, v)
    if i then table.remove(t, i) end
    return i
end

function shuffle(t)
    for i = #t, 2, -1 do
        local j = math.random(i)
        t[i], t[j] = t[j], t[i]
    end
    return t
end

function pick(t)
    if #t == 0 then return nil end
    return t[math.random(#t)]
end

-- weighted pick: list of {item, weight}
function weighted_pick(list)
    local total = 0
    for _, e in ipairs(list) do total = total + e[2] end
    if total <= 0 then return nil end
    local r = math.random() * total
    for _, e in ipairs(list) do
        r = r - e[2]
        if r <= 0 then return e[1] end
    end
    return list[#list][1]
end

-- Word-wrap a string to lines of at most `width` characters.
-- "\n" forces a line break.
function wrap_text(str, width)
    local lines = {}
    for para in (str .. "\n"):gmatch("(.-)\n") do
        local line = ""
        for word in para:gmatch("%S+") do
            if line == "" then
                line = word
            elseif #line + 1 + #word <= width then
                line = line .. " " .. word
            else
                table.insert(lines, line)
                line = word
            end
            while #line > width do
                table.insert(lines, line:sub(1, width))
                line = line:sub(width + 1)
            end
        end
        table.insert(lines, line)
    end
    return lines
end

-- Compact number formatting for big Balatro scores.
function fmt_num(n)
    n = math.floor(n + 0.0000001)
    if n < 0 then return "-" .. fmt_num(-n) end
    if n < 100000000 then return tostring(n) end
    local e = math.floor(math.log10(n))
    local m = n / (10 ^ e)
    return string.format("%.2fe%d", m, e)
end

-- Round a big number to 2-3 significant digits (Balatro style blind sizes)
function round_sig(n)
    if n < 100 then return math.floor(n) end
    local e = math.floor(math.log10(n)) - 1
    local p = 10 ^ e
    return math.floor(n / p) * p
end

function table_to_string(tbl)
    local result = "{"
    for k, v in pairs(tbl) do
        if type(k) == "string" then result = result .. k .. "=" end
        if type(v) == "table" then
            result = result .. table_to_string(v)
        else
            result = result .. tostring(v)
        end
        result = result .. ","
    end
    return result .. "}"
end
