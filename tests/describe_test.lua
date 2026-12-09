Color = {new256 = function(r,g,b) return {r,g,b} end, new = function(r,g,b) return {r,g,b} end}
dofile("src/data_gen.lua"); dofile("src/challenges_gen.lua"); dofile("src/utils.lua"); dofile("src/core.lua"); dofile("src/poker.lua")
dofile("src/jokers.lua"); dofile("src/consumables.lua"); dofile("src/blind.lua"); dofile("src/flow.lua")
dofile("src/describe.lua")
start_run("b_red", 1)
local bad, n, maxlen = 0, 0, 0
for _, set in ipairs({"Joker", "Tarot", "Planet", "Spectral", "Voucher", "Booster"}) do
  for _, center in ipairs(POOLS[set]) do
    local c = Card.new(center)
    local name, text = describe_card(c)
    n = n + 1
    -- "Does nothing?" is the real text of the Blank voucher
    if (text:find("%?") and text ~= "Does nothing?") or text == "" then bad = bad + 1; print(set, name, "=>", text) end
    local lines = #wrap_text(text, 27)
    if lines > 9 then print("LONG", name, lines) end
  end
end
for k, t in pairs(P_TAGS) do local s = tag_text({key = k, ability = {}}); if s:find("%?") then print("TAG", k, s) end end
dofile("src/render.lua")
for _, d in ipairs(POOLS.Back) do
  -- describe_deck lives in ui.lua; emulate
end
print("described", n, "items,", bad, "with problems")
if bad > 0 then os.exit(1) end
