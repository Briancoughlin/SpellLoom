local function item(id, name, extra)
  local info = { itemType = 1, spellID = id, name = name, iconID = id * 10, isPassive = false }
  for k, v in pairs(extra or {}) do info[k] = v end
  return info
end

local function names()
  local out = {}
  for i, spell in ipairs(NS.Spells.List()) do out[i] = spell.name .. ":" .. spell.id end
  return table.concat(out, " ")
end

test("lists learned active spells in book order", function()
  SetSpellBook(
    { { itemIndexOffset = 0, numSpellBookItems = 4 }, { itemIndexOffset = 4, numSpellBookItems = 1 } },
    { item(1, "Alpha"), item(2, "Hidden", { isPassive = true }), item(3, "Later", { itemType = 2 }),
      item(4, "Beta"), item(5, "Gamma") })
  eq(names(), "Alpha:1 Beta:4 Gamma:5")
  eq(NS.Spells.List()[1].icon, 10)
end)

test("skips off-spec lines", function()
  SetSpellBook(
    { { itemIndexOffset = 0, numSpellBookItems = 1 }, { itemIndexOffset = 1, numSpellBookItems = 1, offSpecID = 7 } },
    { item(1, "Alpha"), item(2, "Other") })
  eq(names(), "Alpha:1")
end)

test("lists each spell once, at its highest rank", function()
  SetSpellBook({ { itemIndexOffset = 0, numSpellBookItems = 3 } },
    { item(1, "Alpha"), item(2, "Beta"), item(9, "Alpha") })
  eq(names(), "Alpha:9 Beta:2")
end)

test("no spellbook API gives an empty list", function()
  eq(#NS.Spells.List(), 0)
end)
