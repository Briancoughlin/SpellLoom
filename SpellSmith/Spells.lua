-- Reads the learned, castable spells from the spellbook.
local _, ns = ...

local Spells = {}
ns.Spells = Spells

function Spells.List()
  local list, byName = {}, {}
  local book = C_SpellBook
  if not (book and book.GetNumSpellBookSkillLines) then return list end
  local bank = Enum.SpellBookSpellBank.Player
  for line = 1, book.GetNumSpellBookSkillLines() do
    local info = book.GetSpellBookSkillLineInfo(line)
    if info and not info.offSpecID and not info.shouldHide then
      for slot = info.itemIndexOffset + 1, info.itemIndexOffset + info.numSpellBookItems do
        local item = book.GetSpellBookItemInfo(slot, bank)
        if item and item.itemType == Enum.SpellBookItemType.Spell and not item.isPassive
            and item.spellID and item.name then
          -- Ranks appear lowest first, so a later entry replaces an earlier one.
          local index = byName[item.name] or (#list + 1)
          byName[item.name] = index
          list[index] = { id = item.spellID, name = item.name, icon = item.iconID }
        end
      end
    end
  end
  return list
end
