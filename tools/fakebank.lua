-- A stand-in for Turtle WoW's guild bank (Turtle_GuildBankUI): the GuildBank table, its frames and a raid
-- guild's worth of items over three tabs. Loaded after mockwow.lua.

local M = MockWoW

-- name, quality, type, subType, icon, tooltip lines (plain or { text, r, g, b })
local ITEMS = {
	[12360] = { name = "Arcanite Bar", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Ingot_08" },
	[12359] = { name = "Thorium Bar", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Ingot_07" },
	[14047] = { name = "Runecloth", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Fabric_Linen_03" },
	[4338] = { name = "Mageweave Cloth", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Fabric_Mageweave_01" },
	[13468] = { name = "Black Lotus", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Herb_BlackLotus" },
	[13463] = { name = "Dreamfoil", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Herb_Dreamfoil" },
	[13465] = { name = "Mountain Silversage", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Herb_MountainSilversage" },
	[13466] = { name = "Plaguebloom", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Herb_Plaguebloom" },
	[14344] = { name = "Large Brilliant Shard", quality = 3, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Enchant_ShardBrilliantLarge" },
	[16203] = { name = "Greater Eternal Essence", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Enchant_EssenceEternalLarge" },
	[16204] = { name = "Illusion Dust", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Enchant_DustIllusion" },
	[20725] = { name = "Nexus Crystal", quality = 4, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Enchant_ShardNexusLarge" },
	[12363] = { name = "Arcane Crystal", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Crystal_01" },
	[12800] = { name = "Azerothian Diamond", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Diamond_02" },
	[12364] = { name = "Huge Emerald", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Emerald_01" },
	[18562] = { name = "Elementium Ore", quality = 3, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Amethyst_01" },
	[18641] = { name = "Dense Dynamite", quality = 1, type = "Trade Goods", subType = "Explosives", icon = "INV_Misc_Bomb_06" },
	[13446] = { name = "Major Healing Potion", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_54",
		tip = { "Use: Restores 1050 to 1750 health." } },
	[13444] = { name = "Major Mana Potion", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_76",
		tip = { "Use: Restores 1350 to 2250 mana." } },
	[14530] = { name = "Heavy Runecloth Bandage", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Misc_Bandage_12",
		tip = { "Use: Heals 2000 damage over 8 sec." } },
	[13457] = { name = "Greater Fire Protection Potion", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_24" },
	[13510] = { name = "Flask of the Titans", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_62" },
	[13452] = { name = "Elixir of the Mongoose", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_32" },
	[13454] = { name = "Greater Arcane Elixir", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_25" },
	[20004] = { name = "Major Troll's Blood Potion", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_79" },
	[20452] = { name = "Smoked Desert Dumplings", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Misc_Food_64",
		tip = { "Use: Restores 2148 health over 30 sec. Must remain seated while eating. If you spend at least 10 seconds eating you will become well fed and gain 20 Strength for 15 min." } },
	[13931] = { name = "Nightfin Soup", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Drink_17",
		tip = { "Use: Restores 874 health over 27 sec. Must remain seated while eating. Also restores 8 mana every 5 seconds for 10 minutes. If you spend at least 10 seconds eating you will become well fed." } },
	[8766] = { name = "Morning Glory Dew", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Drink_Waterskin_02",
		tip = { "Use: Restores 2934 mana over 30 sec. Must remain seated while drinking." } },
	[10307] = { name = "Scroll of Stamina IV", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Scroll_07" },
	[12404] = { name = "Dense Sharpening Stone", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Stone_SharpeningStone_05" },
	[20749] = { name = "Brilliant Wizard Oil", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Potion_105" },
	[12451] = { name = "Juju Power", quality = 1, type = "Quest", subType = "Quest", icon = "INV_Misc_MonsterScales_11",
		tip = { "Quest Item" } },
	[14155] = { name = "Mooncloth Bag", quality = 2, type = "Container", subType = "Bag", icon = "INV_Misc_Bag_10" },
	[21843] = { name = "Imbued Netherweave Bag", quality = 3, type = "Container", subType = "Bag", icon = "INV_Misc_Bag_09_Blue" },
	[20768] = { name = "Oozing Bag", quality = 1, type = "Container", subType = "Bag", icon = "INV_Misc_Bag_07_Green",
		tip = { "<Right Click to Open>" } },
	[18240] = { name = "Ogre Tannin Basket", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Box_02",
		tip = { "<Right Click to Open>" } },
	[12803] = { name = "Living Essence", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Orb_02" },
	[7078] = { name = "Essence of Fire", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Orb_05" },
	[12808] = { name = "Essence of Undeath", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Orb_01" },
	[12753] = { name = "Pattern: Mooncloth Robe", quality = 3, type = "Recipe", subType = "Tailoring", icon = "INV_Scroll_03" },
	[18252] = { name = "Plans: Dark Iron Plate", quality = 3, type = "Recipe", subType = "Blacksmithing", icon = "INV_Scroll_06" },
	[19934] = { name = "Formula: Enchant Weapon - Crusader", quality = 2, type = "Recipe", subType = "Enchanting", icon = "INV_Misc_Note_01" },
	[14152] = { name = "Robe of the Archmage", quality = 4, type = "Armor", subType = "Cloth", icon = "INV_Chest_Cloth_25",
		equipLoc = "INVTYPE_ROBE", tip = { "Binds when equipped", "Chest", "Cloth" } },
	[12640] = { name = "Lionheart Helm", quality = 4, type = "Armor", subType = "Plate", icon = "INV_Helmet_36",
		equipLoc = "INVTYPE_HEAD", tip = { "Binds when equipped", { "Plate", 1, 0.13, 0.13 } } },
	[13072] = { name = "Stonegrip Gauntlets", quality = 3, type = "Armor", subType = "Plate", icon = "INV_Gauntlets_26",
		equipLoc = "INVTYPE_HAND", tip = { "Binds when equipped", { "Plate", 1, 0.13, 0.13 } } },
	[15283] = { name = "Lunar Wristguards", quality = 2, type = "Armor", subType = "Leather", icon = "INV_Bracer_09",
		equipLoc = "INVTYPE_WRIST", tip = { "Binds when equipped" } },
	[11815] = { name = "Hand of Justice", quality = 3, type = "Armor", subType = "Miscellaneous", icon = "INV_Jewelry_Talisman_01",
		equipLoc = "INVTYPE_TRINKET", tip = { "Binds when picked up" } },
	[12004] = { name = "Gold Dust", quality = 0, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Dust_02" },
	[4306] = { name = "Silk Cloth", quality = 1, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Fabric_Silk_01" },
	[11382] = { name = "Blood of the Mountain", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Bloodstone_01" },
	[17010] = { name = "Fiery Core", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Ruby_02" },
	[17011] = { name = "Lava Core", quality = 2, type = "Trade Goods", subType = "Trade Goods", icon = "INV_Misc_Gem_Opal_01" },
	[12662] = { name = "Demonic Rune", quality = 2, type = "Consumable", subType = "Consumable", icon = "INV_Misc_Rune_04" },
	[20520] = { name = "Dark Rune", quality = 2, type = "Consumable", subType = "Consumable", icon = "INV_Misc_Rune_02" },
	[19183] = { name = "Hourglass Sand", quality = 1, type = "Reagent", subType = "Reagent", icon = "INV_Misc_Dust_01" },
	[18665] = { name = "The Eye of Shadow", quality = 3, type = "Quest", subType = "Quest", icon = "INV_Misc_Orb_04",
		tip = { "Quest Item" } },
	[17966] = { name = "Onyxia Hide Backpack", quality = 3, type = "Container", subType = "Bag", icon = "INV_Misc_Bag_18" },
	[5634] = { name = "Free Action Potion", quality = 1, type = "Consumable", subType = "Consumable", icon = "INV_Potion_45" },
}
M.items = ITEMS

-- tab -> list of { itemID, count, [nameIfSuffix] }
local CONTENTS = {
	{ -- Raid Mats
		{ 12360, 10 }, { 12360, 10 }, { 12360, 6 }, { 12359, 20 }, { 12359, 20 }, { 12359, 14 },
		{ 14047, 20 }, { 14047, 20 }, { 14047, 20 }, { 14047, 9 }, { 4338, 20 }, { 4306, 20 },
		{ 13468, 3 }, { 13463, 20 }, { 13463, 12 }, { 13465, 20 }, { 13466, 17 },
		{ 14344, 20 }, { 14344, 8 }, { 16203, 10 }, { 16204, 20 }, { 16204, 20 }, { 20725, 4 },
		{ 12363, 6 }, { 12800, 3 }, { 12364, 2 }, { 18562, 2 }, { 11382, 4 }, { 17010, 3 }, { 17011, 7 },
		{ 12803, 10 }, { 7078, 10 }, { 7078, 10 }, { 12808, 6 }, { 19183, 12 }, { 12004, 5 },
	},
	{ -- Consumables
		{ 13446, 5 }, { 13446, 5 }, { 13446, 5 }, { 13444, 5 }, { 13444, 5 }, { 14530, 20 }, { 14530, 11 },
		{ 13457, 5 }, { 5634, 5 }, { 20004, 5 }, { 13510, 1 }, { 13510, 1 }, { 13452, 5 }, { 13454, 5 },
		{ 20452, 20 }, { 13931, 20 }, { 8766, 20 }, { 10307, 4 }, { 12404, 20 }, { 20749, 5 },
		{ 12451, 10 }, { 12662, 10 }, { 20520, 8 }, { 18641, 20 }, { 18641, 13 }, { 18240, 3 }, { 20768, 2 },
	},
	{ -- Gear & Recipes
		{ 14152, 1 }, { 12640, 1 }, { 13072, 1 }, { 15283, 1, "Lunar Wristguards of the Owl" }, { 11815, 1 },
		{ 14155, 1 }, { 14155, 1 }, { 21843, 1 }, { 17966, 1 },
		{ 12753, 1 }, { 18252, 1 }, { 19934, 1 }, { 18665, 1 },
	},
}
M.contents = CONTENTS

local TAB_INFO = {
	{ name = "Raid Mats", icon = "INV_Ingot_08" },
	{ name = "Consumables", icon = "INV_Potion_54" },
	{ name = "Gear & Recipes", icon = "INV_Chest_Cloth_25" },
}

GuildBank = {
	currentTab = 1, BottomTab = 1, money = 3756969, ready = true, gossipOpen = true,
	cursorItem = {}, withdrawalsLeft = {}, items = {},
	tabs = { numTabs = 3, info = {} },
	guildInfo = { name = "OwO", rankIndex = 1 },
}
for tab = 1, 5 do GuildBank.items[tab] = {} end
for tab, list in ipairs(CONTENTS) do
	GuildBank.tabs.info[tab] = { name = TAB_INFO[tab].name, icon = TAB_INFO[tab].icon, withdrawals = 0, minrank = 9 }
	for slot, spec in ipairs(list) do
		GuildBank.items[tab][slot] = {
			tab = tab, slot = slot, guid = tab * 1000 + slot, itemID = spec[1], count = spec[2],
			nameIfSuffix = spec[3] or "0", randomProperty = 0, enchant = 0,
		}
	end
end

function GuildBank:Send(data) table.insert(M.sent, data) end
function GuildBank:TabIsLocked(tab) return M.lockedTab == tab end
function GuildBank:ResetCursorItem() self.cursorItem = {} end
function GuildBank:ResetAction() self.cursorFrame:Hide() self:ResetCursorItem() end
function GuildBank:CursorHasBankItem() return self.cursorItem.from == "bank" end
function GuildBank:CursorHasSplitItem() return self.cursorItem.from == "split" end
function GuildBank:CursorHasItem() return self.cursorItem.from ~= nil end
function GuildBank:UpdateSlot(tab, slot, item) end
function GuildBank:UpdateTabs() end
function GuildBank:UpdateMoney() end
function GuildBank:UpdateWithdrawalsLeft() end
function GuildBank:Update() end
GuildBank.cursorFrame = CreateFrame("Frame")
GuildBank.cursorFrame._shown = false

GuildBankFrame = CreateFrame("Frame", "GuildBankFrame", UIParent)
GuildBankFrame:SetWidth(770)
GuildBankFrame:SetHeight(450)
GuildBankFrame:SetPoint("CENTER", UIParent, "CENTER", 0, 0)
GuildBankFrame._shown = false
GuildBankFrameSlots = CreateFrame("Frame", "GuildBankFrameSlots", GuildBankFrame)
GuildBankFrameWithdrawalsTitle = GuildBankFrame:CreateFontString("GuildBankFrameWithdrawalsTitle")
GuildBankFrameWithdrawalsTitle:SetText("Remaining Weekly Withdrawals: |cffffffffUnlimited")
GuildBankFrameCursorItemFrameTexture = GuildBankFrame:CreateTexture("GuildBankFrameCursorItemFrameTexture")
for i = 1, 5 do
	local tab = CreateFrame("CheckButton", "GuildBankFrameGuildTab" .. i, GuildBankFrame)
	tab._shown = i <= GuildBank.tabs.numTabs
	tab.unlocked = i <= GuildBank.tabs.numTabs
	if TAB_INFO[i] then tab:SetNormalTexture("Interface\\Icons\\" .. TAB_INFO[i].icon) end
	tab.tooltip = TAB_INFO[i] and TAB_INFO[i].name
end

function GuildBankFrame_OnShow() end
function GuildBankFrame_OnHide() end
GuildBankFrame:SetScript("OnShow", function() GuildBankFrame_OnShow() end)
GuildBankFrame:SetScript("OnHide", function() GuildBankFrame_OnHide() end)
function GuildBankFrameCloseButton_OnClick() GuildBankFrame:Hide() end
function GuildBankFrameTab_OnClick(id)
	if getglobal("GuildBankFrameGuildTab" .. id).unlocked then
		GuildBank.currentTab = id
	else
		table.insert(M.sent, "UnlockTabCost:" .. id)
	end
end
function GuildBankFrameBottomTab_OnClick(id) GuildBank.BottomTab = id end
