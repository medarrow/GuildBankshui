-- Offline checks for GuildBankshui. From the addon folder:
--   C:\Tools\Lua\lua50.exe tools\test.lua   (and lua51.exe)

dofile("tools/setup.lua")
local M = MockWoW

local passed, failed = 0, 0
local function check(ok, what)
	if ok then passed = passed + 1 else failed = failed + 1 print("FAIL " .. what) end
end
local function lastSent() return M.sent[table.getn(M.sent)] end

M.Open()

check(GuildBankshuiFrame:IsShown(), "window opens with the bank")
local _, rel, _, x = GuildBankFrame:GetPoint(1)
check(x == -2000, "Turtle's window is moved off screen")

-- tab view: tab 1 items plus one stacked empty slot
local buttons = M.Buttons()
check(table.getn(buttons) == table.getn(M.contents[1]) + 1, "tab 1 shows its items and one empty stack (got " .. table.getn(buttons) .. ")")
local empty = buttons[table.getn(buttons)]
for _, b in ipairs(buttons) do if b.entry.empty then empty = b end end
check(empty.entry.empty and empty.entry.count == 98 - table.getn(M.contents[1]), "empty stack counts the free slots")

check(M.GroupOf(M.ButtonFor("Arcanite Bar")) == "Trade Goods", "Arcanite Bar is in Trade Goods")
check(M.GroupOf(M.ButtonFor("Gold Dust")) == "Junk", "gray item is in Junk")
check(M.GroupOf(empty) == "Empty", "empty stack is in Empty")

-- sort: quality first (Nexus Crystal is epic), then name
local tradeGoods = {}
for _, b in ipairs(buttons) do if M.GroupOf(b) == "Trade Goods" then table.insert(tradeGoods, b.entry.name) end end
check(tradeGoods[1] == "Nexus Crystal", "best quality sorts first (got " .. tostring(tradeGoods[1]) .. ")")

-- all tabs
GuildBankshui.SetView("all")
M.Tick()
local expected = 0
for _, list in ipairs(M.contents) do expected = expected + table.getn(list) end
check(table.getn(M.Buttons()) == expected + 1, "all-tabs view shows every item")

local groups = {
	["Major Healing Potion"] = "Health", ["Heavy Runecloth Bandage"] = "Health", ["Major Mana Potion"] = "Mana",
	["Smoked Desert Dumplings"] = "Buffs", ["Nightfin Soup"] = "Buffs", ["Morning Glory Dew"] = "Drink",
	["Juju Power"] = "Buffs", ["Brilliant Wizard Oil"] = "Buffs", ["Dense Sharpening Stone"] = "Buffs",
	["Flask of the Titans"] = "Buffs", ["Scroll of Stamina IV"] = "Buffs",
	["Demonic Rune"] = "Potions/Runes", ["Free Action Potion"] = "Potions/Runes",
	["Dense Dynamite"] = "Explosives", ["Ogre Tannin Basket"] = "Openable", ["Mooncloth Bag"] = "Bags",
	["Robe of the Archmage"] = "Bind on Equip", ["Hand of Justice"] = "Gear",
	["Lunar Wristguards of the Owl"] = "Bind on Equip",
	["Pattern: Mooncloth Robe"] = "Recipes", ["The Eye of Shadow"] = "Quest Items",
}
for name, group in pairs(groups) do
	local b = M.ButtonFor(name)
	check(b and M.GroupOf(b) == group, name .. " is in " .. group .. " (got " .. tostring(b and M.GroupOf(b)) .. ")")
end

check(M.ButtonFor("Lionheart Helm").icon._vertex[2] < 0.5, "unusable item is tinted red")
check(M.ButtonFor("Robe of the Archmage").border:IsShown(), "epic item has a quality border")
check(not M.ButtonFor("Runecloth").border:IsShown(), "common item has no border")

-- search
GuildBankshui.SetQuery("essence")
M.Tick()
check(M.ButtonFor("Greater Eternal Essence"):GetAlpha() == 1, "match stays bright")
check(M.ButtonFor("Living Essence"):GetAlpha() == 1, "every match stays bright")
check(M.ButtonFor("Runecloth"):GetAlpha() < 1, "non-match is dimmed")
GuildBankshui.SetQuery("")
M.Tick()
check(M.ButtonFor("Runecloth"):GetAlpha() == 1, "clearing the search undims")

-- withdraw
local potion = M.ButtonFor("Major Healing Potion")
potion:Fire("OnClick", "RightButton")
check(lastSent() == "WithdrawItem:2:1:0:0:5", "right-click withdraws (sent " .. tostring(lastSent()) .. ")")

M.lockedTab = 2
GuildBank:UpdateWithdrawalsLeft() -- Turtle calls this when rights change
M.Tick()
local before = table.getn(M.sent)
potion:Fire("OnClick", "RightButton")
check(table.getn(M.sent) == before and table.getn(M.errors) > 0, "locked tab refuses withdrawal")
check(potion.icon._desaturated, "locked tab items are grayed")
M.lockedTab = nil

-- pick up, then click a bag slot (bag addons call PickupContainerItem)
local lotus = M.ButtonFor("Black Lotus")
lotus:Fire("OnClick", "LeftButton")
check(GuildBank.cursorItem.from == "bank" and GuildBank.cursorFrame:IsShown(), "click picks up the item")
PickupContainerItem(0, 3)
check(lastSent() == "WithdrawItem:1:13:0:3:3", "bag slot click withdraws there (sent " .. tostring(lastSent()) .. ")")
check(not M.cursor, "the bag item under it is not picked up")

-- deposit a bag item by clicking the window
PickupContainerItem(2, 5)
check(M.cursor ~= nil, "bag item on cursor")
GuildBank.currentTab = 3
M.ButtonFor("Runecloth"):Fire("OnClick", "LeftButton")
check(lastSent() == "DepositItem:2:5:3:0:5", "clicking the bank deposits into the selected tab (sent " .. tostring(lastSent()) .. ")")
check(not M.cursor, "cursor is cleared after depositing")
GuildBank.currentTab = 1

-- split
M.shift = true
M.ButtonFor("Thorium Bar"):Fire("OnClick", "LeftButton")
M.shift = false
check(M.splitOwner and M.splitOwner.SplitStack, "shift-click opens the split frame")
M.splitOwner.SplitStack(M.splitOwner, 7)
check(GuildBank.cursorItem.from == "split" and GuildBank.cursorItem.count == 7, "split puts part of the stack on the cursor")
GuildBank:ResetAction()

-- tab buttons
GuildBankshui.SetView("all")
M.Tick()
local tabButton
for _, r in ipairs(M.regions) do
	if r._kind == "CheckButton" and r._parent == GuildBankshuiFrame.footer and r:GetID() == 2 then tabButton = r end
end
tabButton:Click()
M.Tick()
check(GuildBank.currentTab == 2 and GuildBankshuiDB.view == "tab", "tab button selects the tab")
check(table.getn(M.Buttons()) == table.getn(M.contents[2]) + 1, "tab 2 shows its own items")

-- Turtle's window and back
GuildBankshui.ShowClassic()
check(not GuildBankshuiFrame:IsShown() and GuildBankFrame:IsShown(), "classic view keeps the bank open")
local _, _, _, cx = GuildBankFrame:GetPoint(1)
check(cx == 0, "Turtle's window is back in place")
GuildBankshui.ShowOwn()
check(GuildBankshuiFrame:IsShown(), "back to GuildBankshui")

-- closing
GuildBankshuiFrame:Hide()
check(not GuildBankFrame:IsShown(), "closing the window closes the bank")
local _, _, _, rx = GuildBankFrame:GetPoint(1)
check(rx == 0, "Turtle's window position is restored on close")

-- reopening
M.Open()
check(GuildBankshuiFrame:IsShown(), "reopens on the next visit")

print(string.format("%d passed, %d failed (%s)", passed, failed, _VERSION))
if failed > 0 then os.exit(1) end
