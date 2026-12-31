-- Fakes for the few game APIs the addon uses. Reset() runs before every test.
Enum = {
  SpellBookSpellBank = { Player = 0 },
  SpellBookItemType = { Spell = 1, FutureSpell = 2, Flyout = 4 },
}

local function spellbook(book)
  return {
    GetNumSpellBookSkillLines = function() return #book.lines end,
    GetSpellBookSkillLineInfo = function(i) return book.lines[i] end,
    GetSpellBookItemInfo = function(slot) return book.items[slot] end,
  }
end

function SetSpellBook(lines, items)
  C_SpellBook = spellbook({ lines = lines, items = items })
end

function Reset()
  C_SpellBook = nil
end
