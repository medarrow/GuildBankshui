-- Loads the WoW stand-in, the fake guild bank and the addon, then opens the bank.
-- Run from the addon folder: lua tools/test.lua  (or tools/snapshot.lua)

dofile("tools/mockwow.lua")
dofile("tools/fakebank.lua")
dofile("Layout.lua")
dofile("Categories.lua")
dofile("GuildBankshui.lua")

local M = MockWoW

-- VARIABLES_LOADED creates the window
for _, r in ipairs(M.regions) do
	if r._events and r._events.VARIABLES_LOADED then
		event = "VARIABLES_LOADED"
		r:Fire("OnEvent")
	end
end

function M.Tick()
	GuildBankshuiFrame:Fire("OnUpdate", 0.05)
end

function M.Open()
	GuildBankFrame:Show()
	M.Tick()
end

-- visible item buttons, in layout order
function M.Buttons()
	local list = {}
	local i = 1
	while getglobal("GuildBankshuiItem" .. i) do
		local b = getglobal("GuildBankshuiItem" .. i)
		if b:IsShown() and b.entry then table.insert(list, b) end
		i = i + 1
	end
	return list
end

function M.ButtonFor(name)
	for _, b in ipairs(M.Buttons()) do
		if b.entry.name == name then return b end
	end
end

-- group label of the group a button sits in
function M.GroupOf(button)
	local _, _, _, _, _ = button:GetPoint(1)
	local group = button._points[1][2]
	return group.label and group.label._text
end
