-- Minimal WoW 1.12 API stand-in for running GuildBankshui outside the game (Lua 5.0 or 5.1).
-- Frames remember their anchors, sizes, textures and text, and Rect() resolves anchors to screen
-- coordinates (origin bottom left, like the game). Used by tools\test.lua and tools\snapshot.lua.

_G = _G or getfenv(0)
function setglobal(k, v) _G[k] = v end
function getglobal(k) return _G[k] end
MockWoW = { regions = {}, sent = {}, errors = {} }
local M = MockWoW

local SCREEN_W, SCREEN_H = 1600, 900
if MockWoW_Screen then SCREEN_W, SCREEN_H = MockWoW_Screen[1], MockWoW_Screen[2] end

local Region = {}
local RegionMeta = {
	__index = function(t, k)
		local v = Region[k]
		if v ~= nil then return v end
		-- unknown API methods (capitalized) do nothing; plain fields stay nil
		if type(k) == "string" and string.find(k, "^%u") then
			return function() end
		end
		return nil
	end,
}

local function NewRegion(kind, name, parent, extra)
	local r = setmetatable({
		_kind = kind, _name = name, _parent = parent, _points = {}, _shown = true, _alpha = 1, _scale = 1,
		_level = parent and parent._level and (parent._level + 1) or 0, _scripts = {}, _children = {},
		_id = 0, _layer = extra and extra.layer or "ARTWORK", _index = table.getn(M.regions) + 1,
	}, RegionMeta)
	if parent and parent._children then table.insert(parent._children, r) end
	if name then setglobal(name, r) end
	table.insert(M.regions, r)
	return r
end
M.NewRegion = NewRegion

-- size and visibility
function Region:SetWidth(w) self._w = w end
function Region:SetHeight(h) self._h = h end
function Region:GetWidth() local l, b, r, t = self:Rect() return r - l end
function Region:GetHeight() local l, b, r, t = self:Rect() return t - b end
function Region:Show()
	if self._shown then return end
	self._shown = true
	if self._scripts.OnShow then local old = this this = self self._scripts.OnShow() this = old end
end
function Region:Hide()
	if not self._shown then return end
	self._shown = false
	if self._scripts.OnHide then local old = this this = self self._scripts.OnHide() this = old end
end
function Region:IsShown() return self._shown end
function Region:IsVisible()
	local r = self
	while r do
		if not r._shown then return false end
		r = r._parent
	end
	return true
end
function Region:SetAlpha(a) self._alpha = a end
function Region:GetAlpha() return self._alpha end
function Region:SetScale(s) self._scale = s end
function Region:GetScale() return self._scale end
function Region:GetParent() return self._parent end
function Region:SetParent(p) self._parent = p end
function Region:GetName() return self._name end
function Region:SetID(id) self._id = id end
function Region:GetID() return self._id end
function Region:SetFrameLevel(l) self._level = l end
function Region:GetFrameLevel() return self._level end
function Region:GetObjectType() return self._kind end

-- anchors
local function rel(r) if type(r) == "string" then return getglobal(r) end return r end
function Region:SetPoint(point, relativeTo, relativePoint, x, y)
	if type(relativeTo) == "number" then relativeTo, relativePoint, x, y = nil, point, relativeTo, relativePoint end
	relativeTo = rel(relativeTo) or self._parent or UIParent
	for i, p in ipairs(self._points) do
		if p[1] == point then table.remove(self._points, i) break end
	end
	table.insert(self._points, { point, relativeTo, relativePoint or point, x or 0, y or 0 })
end
function Region:ClearAllPoints() self._points = {} end
function Region:SetAllPoints(r)
	r = rel(r) or self._parent
	self._points = { { "TOPLEFT", r, "TOPLEFT", 0, 0 }, { "BOTTOMRIGHT", r, "BOTTOMRIGHT", 0, 0 } }
end
function Region:GetNumPoints() return table.getn(self._points) end
function Region:GetPoint(i) local p = self._points[i or 1] return p[1], p[2], p[3], p[4], p[5] end

local function anchorPos(l, b, r, t, point)
	local x = (l + r) / 2
	local y = (b + t) / 2
	if string.find(point, "LEFT") then x = l elseif string.find(point, "RIGHT") then x = r end
	if string.find(point, "TOP") then y = t elseif string.find(point, "BOTTOM") then y = b end
	return x, y
end

-- text width estimate, for regions sized by their text
local function textWidth(self)
	local text = string.gsub(self._text or "", "|c%x%x%x%x%x%x%x%x", "")
	text = string.gsub(text, "|r", "")
	return string.len(text) * (self._fontSize or 12) * 0.5
end

function Region:Rect()
	if self == UIParent or self == WorldFrame then return 0, 0, SCREEN_W, SCREEN_H end
	local w, h = self._w, self._h
	if self._kind == "FontString" and not w then w = textWidth(self) end
	if self._kind == "FontString" and not h then h = self._fontSize or 12 end
	local L, R, T, B, CX, CY
	for _, p in ipairs(self._points) do
		local l, b, r, t = p[2]:Rect()
		local s = p[2]._scale or 1
		local ax, ay = anchorPos(l, b, r, t, p[3])
		ax, ay = ax + p[4] * s, ay + p[5] * s
		local pt = p[1]
		if string.find(pt, "LEFT") then L = ax elseif string.find(pt, "RIGHT") then R = ax else CX = ax end
		if string.find(pt, "TOP") then T = ay elseif string.find(pt, "BOTTOM") then B = ay else CY = ay end
	end
	local s = self._scale or 1
	w, h = (w or 0) * s, (h or 0) * s
	if not L then L = R and (R - w) or CX and (CX - w / 2) or 0 end
	if not R then R = L + w end
	if not T then T = B and (B + h) or CY and (CY + h / 2) or 0 end
	if not B then B = T - h end
	return L, B, R, T
end
function Region:GetLeft() local l = self:Rect() return l end
function Region:GetTop() local _, _, _, t = self:Rect() return t end

-- scripts
function Region:SetScript(event, fn) self._scripts[event] = fn end
function Region:GetScript(event) return self._scripts[event] end
function Region:RegisterEvent(e) self._events = self._events or {} self._events[e] = true end
function Region:Fire(event, a1)
	local fn = self._scripts[event]
	if not fn then return end
	local oldThis, oldArg = this, arg1
	this, arg1 = self, a1
	fn()
	this, arg1 = oldThis, oldArg
end

-- frames
function Region:SetBackdrop(b) self._backdrop = b end
function Region:SetBackdropColor(r, g, b, a) self._bg = { r, g, b, a or 1 } end
function Region:SetBackdropBorderColor(r, g, b, a) self._border = { r, g, b, a or 1 } end
function Region:CreateTexture(name, layer) return NewRegion("Texture", name, self, { layer = layer or "ARTWORK" }) end
function Region:CreateFontString(name, layer, template)
	local fs = NewRegion("FontString", name, self, { layer = layer or "OVERLAY" })
	fs._template = template
	fs._fontSize = (template and (string.find(template, "Small") or string.find(template, "Number"))) and 10 or 12
	if template and string.find(template, "Number") then fs._fontSize = 12 end
	return fs
end
local function buttonTexture(self, key, path, layer)
	local t = self[key]
	if not t then
		t = NewRegion("Texture", nil, self, { layer = layer })
		t:SetAllPoints(self)
		self[key] = t
	end
	if type(path) == "string" then t._texture = path end
	return t
end
function Region:SetNormalTexture(p) buttonTexture(self, "_normal", p, "ARTWORK") end
function Region:GetNormalTexture() return self._normal end
function Region:SetPushedTexture(p) local t = buttonTexture(self, "_pushed", p, "ARTWORK") t._hidden = true end
function Region:GetPushedTexture() return self._pushed end
function Region:SetHighlightTexture(p) local t = buttonTexture(self, "_highlight", p, "HIGHLIGHT") t._hidden = true end
function Region:GetHighlightTexture() return self._highlight end
function Region:SetCheckedTexture(p) local t = buttonTexture(self, "_checkedTex", p, "OVERLAY") t._hidden = true end
function Region:GetCheckedTexture() return self._checkedTex end
function Region:SetChecked(c) self._checked = c and true or false if self._checkedTex then self._checkedTex._hidden = not self._checked end end
function Region:GetChecked() return self._checked end
function Region:Click(button)
	if self._kind == "CheckButton" then self:SetChecked(not self._checked) end
	self:Fire("OnClick", button or "LeftButton")
end

-- textures and text
function Region:SetTexture(path, g, b, a)
	if type(path) == "number" then self._color = { path, g, b, a or 1 } self._texture = nil return end
	self._texture = path
end
function Region:GetTexture() return self._texture end
function Region:SetTexCoord(a, b, c, d) self._texCoord = { a, b, c, d } end
function Region:SetVertexColor(r, g, b, a) self._vertex = { r, g, b, a or 1 } end
function Region:SetBlendMode(m) self._blend = m end
function Region:SetDesaturated(d) self._desaturated = d and true or false end
function Region:SetText(t)
	if t ~= nil then t = tostring(t) end
	self._text = t
	if self._kind == "EditBox" and self._scripts.OnTextChanged then self:Fire("OnTextChanged") end
end
function Region:GetText() return self._text end
function Region:SetTextColor(r, g, b, a) self._textColor = { r, g, b, a or 1 } end
function Region:GetTextColor() local c = self._textColor or { 1, 1, 1, 1 } return c[1], c[2], c[3], c[4] end
function Region:SetJustifyH(j) self._justifyH = j end
function Region:GetTextWidth() return textWidth(self) end
function Region:SetFontObject(o) self._fontSize = 10 end
function Region:ClearFocus() if self._focus then self._focus = false self:Fire("OnEditFocusLost") end end
function Region:SetFocus() self._focus = true self:Fire("OnEditFocusGained") end

-- tooltips: SetHyperlink fills lines from MockWoW.tooltips[itemID]
function Region:SetHyperlink(link)
	self._lines = {}
	local _, _, id = string.find(link, "item:(%d+)")
	local data = M.items[tonumber(id)]
	if data then
		table.insert(self._lines, { data.name, 1, 1, 1 })
		for _, line in ipairs(data.tip or {}) do
			if type(line) == "table" then table.insert(self._lines, line) else table.insert(self._lines, { line, 1, 1, 1 }) end
		end
	end
	if self._name then
		for i, line in ipairs(self._lines) do
			local fs = getglobal(self._name .. "TextLeft" .. i) or NewRegion("FontString", self._name .. "TextLeft" .. i, self)
			fs._text = line[1]
			fs._textColor = { line[2], line[3], line[4], 1 }
			fs._shown = true
		end
	end
end
function Region:NumLines() return self._lines and table.getn(self._lines) or 0 end
function Region:ClearLines()
	if self._name and self._lines then
		for i = 1, table.getn(self._lines) do
			local fs = getglobal(self._name .. "TextLeft" .. i)
			if fs then fs._shown = false end
		end
	end
	self._lines = {}
end
function Region:AddLine(text) self._lines = self._lines or {} table.insert(self._lines, { text, 1, 1, 1 }) end

local templates = {
	SmallMoneyFrameTemplate = function(f)
		f._w, f._h = 140, 13
		f._isMoney = true
	end,
	UIPanelButtonTemplate = function(f) f._isPanelButton = true end,
	GameTooltipTemplate = function(f) f._shown = false end,
}

function CreateFrame(kind, name, parent, template)
	local f = NewRegion(kind, name, parent or UIParent)
	if templates[template or ""] then templates[template](f) end
	if kind == "GameTooltip" then f._shown = false end
	return f
end

UIParent = NewRegion("Frame", "UIParent", nil)
UIParent._level = 0
WorldFrame = NewRegion("Frame", "WorldFrame", nil)
GameTooltip = NewRegion("GameTooltip", "GameTooltip", UIParent)
GameTooltip._shown = false
UIErrorsFrame = NewRegion("Frame", "UIErrorsFrame", UIParent)
function UIErrorsFrame:AddMessage(msg) table.insert(M.errors, msg) end
ChatFrameEditBox = NewRegion("EditBox", "ChatFrameEditBox", UIParent)
ChatFrameEditBox._shown = false
DEFAULT_CHAT_FRAME = { AddMessage = function(self, msg) table.insert(M.errors, "chat: " .. msg) end }
UISpecialFrames = {}
SlashCmdList = {}
ITEM_QUALITY_COLORS = {
	[0] = { r = 0.62, g = 0.62, b = 0.62, hex = "|cff9d9d9d" },
	[1] = { r = 1, g = 1, b = 1, hex = "|cffffffff" },
	[2] = { r = 0.12, g = 1, b = 0, hex = "|cff1eff00" },
	[3] = { r = 0, g = 0.44, b = 0.87, hex = "|cff0070dd" },
	[4] = { r = 0.64, g = 0.21, b = 0.93, hex = "|cffa335ee" },
	[5] = { r = 1, g = 0.5, b = 0, hex = "|cffff8000" },
}
GameFontHighlightSmall = {}
SEARCH, DEPOSIT, WITHDRAW = "Search", "Deposit", "Withdraw"
UIERRORS_HOLD_TIME = 5

M.cursor = nil
function CursorHasItem() return M.cursor ~= nil end
function ClearCursor() M.cursor = nil end
function PickupContainerItem(bag, slot) M.cursor = { bag = bag, slot = slot } end
function GetContainerItemInfo(bag, slot) return "tex", 5 end
function IsShiftKeyDown() return M.shift end
function IsControlKeyDown() return M.ctrl end
function GetGuildInfo() return "OwO" end
function SetDesaturation(t, d) t:SetDesaturated(d == 1) end
function MoneyFrame_Update(name, money) getglobal(name)._money = money end
function StaticPopup_Show(which) table.insert(M.sent, "popup:" .. which) end
function OpenStackSplitFrame(max, owner) M.splitOwner = owner end
function DressUpItemLink() end
function PanelTemplates_SetTab() end
function PlaySoundFile() end

M.items = {}
function GetItemInfo(id)
	local d = M.items[id]
	if not d then return nil end
	return d.name, "item:" .. id .. ":0:0:0", d.quality, d.minLevel or 1, d.type, d.subType, d.stack or 20, d.equipLoc or "",
		"Interface\\Icons\\" .. d.icon
end

function M.Screen() return SCREEN_W, SCREEN_H end
