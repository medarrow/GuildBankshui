-- GuildBankshui categories and groups, modeled on Bagshui's built-in categories and its default profile.
--
-- Pure Lua (no WoW API). An item is described by a table:
--   { name, quality, type, subType, equipLoc, tooltip }
-- where `tooltip` is the item's tooltip text in lower case (lines joined with "\n"), or "" if unknown.
-- Each item lands in the first category, in list order, whose test matches. The strings are the enUS
-- client's item types and tooltip lines, the same ones Bagshui's enUS locale uses.

GuildBankshuiCategories = {}
local Categories = GuildBankshuiCategories

local function has(text, fragment)
	return text ~= nil and string.find(text, fragment, 1, true) ~= nil
end

local function nameHas(item, fragment)
	return has(string.lower(item.name or ""), string.lower(fragment))
end

local function tip(item, fragment)
	return has(item.tooltip, string.lower(fragment))
end

local function tipMatch(item, pattern)
	return item.tooltip ~= nil and string.find(item.tooltip, pattern) ~= nil
end

local function isType(item, a, b)
	return item.type == a or (b ~= nil and item.type == b)
end

local WEAPON_BUFF_NAMES = {
	"Sharpening Stone", "Weightstone", "Wizard Oil", "Mana Oil", "Shadow Oil", "Frost Oil", "Poison",
}

local function isWeaponBuff(item)
	for _, fragment in ipairs(WEAPON_BUFF_NAMES) do
		if nameHas(item, fragment) then return true end
	end
	return false
end

-- Order matters: the first match wins.
Categories.list = {
	{ id = "Junk", test = function(i) return i.quality == 0 end },
	{ id = "Juju", test = function(i) return nameHas(i, "Juju") end },
	{ id = "Recipes", test = function(i) return isType(i, "Recipe") or tip(i, "Use: Teaches you how to") end },
	{ id = "Mounts", test = function(i)
		return tip(i, "Use: Summons and dismisses a rideable") or tip(i, "Use: Adds a mount to the player's mount collection")
	end },
	{ id = "Companions", test = function(i)
		return tip(i, "Use: Right Click to summon and dismiss your") or tip(i, "Use: Adds a companion to the player's companion collection")
	end },
	{ id = "Quest", test = function(i) return isType(i, "Quest") or tip(i, "Quest Item") end },
	{ id = "Keys", test = function(i) return isType(i, "Key") end },
	{ id = "Bags", test = function(i) return isType(i, "Container", "Quiver") end },
	{ id = "Openable", test = function(i) return tip(i, "<Right Click to Open>") end },
	{ id = "FoodBuffs", test = function(i)
		return tip(i, "Must remain seated while eating") and tip(i, "well fed")
	end },
	{ id = "Food", test = function(i) return tip(i, "Must remain seated while eating") end },
	{ id = "Drink", test = function(i) return tip(i, "Must remain seated while drinking") end },
	{ id = "Bandages", test = function(i) return nameHas(i, "Bandage") or nameHas(i, "Anti-Venom") end },
	{ id = "PotionsHealth", test = function(i) return tipMatch(i, "restores %d+ to %d+ health%.") end },
	{ id = "PotionsMana", test = function(i) return tipMatch(i, "restores %d+ to %d+ mana%.") end },
	{ id = "Elixirs", test = function(i) return nameHas(i, "Elixir") or nameHas(i, "Flask") end },
	{ id = "Potions", test = function(i) return nameHas(i, "Potion") end },
	{ id = "Runes", test = function(i) return nameHas(i, "Rune") and isType(i, "Consumable") end },
	{ id = "Scrolls", test = function(i) return string.find(string.lower(i.name or ""), "^scroll of") ~= nil end },
	{ id = "WeaponBuffs", test = isWeaponBuff },
	{ id = "Explosives", test = function(i) return i.subType == "Explosives" end },
	{ id = "Consumables", test = function(i) return isType(i, "Consumable") end },
	{ id = "Ammo", test = function(i) return isType(i, "Projectile") end },
	{ id = "TradeGoods", test = function(i) return isType(i, "Trade Goods", "Reagent") end },
	{ id = "BOE", test = function(i)
		return isType(i, "Armor", "Weapon") and tip(i, "Binds when equipped")
	end },
	{ id = "Gear", test = function(i) return isType(i, "Armor", "Weapon") end },
	{ id = "Uncategorized", test = function(i) return true end },
}

--- Category id of an item.
function Categories.Classify(item)
	for _, category in ipairs(Categories.list) do
		if category.test(item) then
			return category.id
		end
	end
	return "Uncategorized"
end

-- Groups as Bagshui's default profile arranges them: one table per layout row, the groups of a row side by
-- side. "EmptySlot" is the stack of free slots.
Categories.rows = {
	{
		{ name = "Explosives", categories = { "Explosives" } },
		{ name = "Bags", categories = { "Bags" } },
		{ name = "Mounts/Companions", categories = { "Mounts", "Companions" } },
		{ name = "Openable", categories = { "Openable" } },
		{ name = "Junk", categories = { "Junk" } },
		{ name = "Uncategorized", categories = { "Uncategorized" } },
		{ name = "Empty", categories = { "EmptySlot" } },
	},
	{
		{ name = "Food", categories = { "Food" } },
		{ name = "Drink", categories = { "Drink" } },
		{ name = "Consumables", categories = { "Consumables" } },
		{ name = "Health", categories = { "PotionsHealth", "Bandages" } },
		{ name = "Mana", categories = { "PotionsMana" } },
		{ name = "Potions/Runes", categories = { "Potions", "Runes" } },
		{ name = "Buffs", categories = { "Elixirs", "FoodBuffs", "Juju", "Scrolls", "WeaponBuffs" } },
	},
	{
		{ name = "Recipes", categories = { "Recipes" } },
		{ name = "Trade Goods", categories = { "TradeGoods" } },
	},
	{
		{ name = "Bind on Equip", categories = { "BOE" } },
		{ name = "Gear", categories = { "Gear" } },
		{ name = "Ammo", categories = { "Ammo" } },
	},
	{
		{ name = "Quest Items", categories = { "Quest" } },
		{ name = "Keys", categories = { "Keys" } },
	},
}

--- Sort order inside a group, Bagshui's default: quality (best first), then name, then bigger stacks first,
--- then bank position so the order never jumps around.
function Categories.Compare(a, b)
	if (a.quality or -1) ~= (b.quality or -1) then return (a.quality or -1) > (b.quality or -1) end
	if (a.name or "") ~= (b.name or "") then return (a.name or "") < (b.name or "") end
	if (a.count or 0) ~= (b.count or 0) then return (a.count or 0) > (b.count or 0) end
	if (a.tab or 0) ~= (b.tab or 0) then return (a.tab or 0) < (b.tab or 0) end
	return (a.slot or 0) < (b.slot or 0)
end

--- Sort entries into the group rows. Returns rows of `{ name, entries = {...}, count }`, in layout order.
---@param entries table[] Items with at least the fields used by Classify() and Compare().
---@param emptySlots number Free slots in view; shown as one stacked slot in the "Empty" group.
function Categories.Build(entries, emptySlots)
	local byCategory = {}
	for _, entry in ipairs(entries) do
		local id = entry.category or Categories.Classify(entry)
		entry.category = id
		byCategory[id] = byCategory[id] or {}
		table.insert(byCategory[id], entry)
	end

	local rows = {}
	for _, layoutRow in ipairs(Categories.rows) do
		local row = {}
		for _, def in ipairs(layoutRow) do
			local group = { name = def.name, entries = {} }
			for _, id in ipairs(def.categories) do
				if id == "EmptySlot" then
					if emptySlots and emptySlots > 0 then
						table.insert(group.entries, { empty = true, count = emptySlots })
					end
				elseif byCategory[id] then
					for _, entry in ipairs(byCategory[id]) do
						table.insert(group.entries, entry)
					end
				end
			end
			if not group.entries[1] or not group.entries[1].empty then
				table.sort(group.entries, Categories.Compare)
			end
			group.count = table.getn(group.entries)
			table.insert(row, group)
		end
		table.insert(rows, row)
	end
	return rows
end
