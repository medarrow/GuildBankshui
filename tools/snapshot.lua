-- Runs GuildBankshui against the fake bank and writes every visible piece of its window, with resolved
-- screen positions, to a JSON file for tools\render.py.
--   lua tools/snapshot.lua <out.json> <screenWidth> <screenHeight> [view] [search]

local out, w, h, view, search = arg[1], tonumber(arg[2]) or 1365, tonumber(arg[3]) or 768, arg[4] or "all", arg[5]
MockWoW_Screen = { w, h }
dofile("tools/setup.lua")
local M = MockWoW

M.Open()
GuildBankshui.SetView(view)
if search and search ~= "" then GuildBankshui.SetQuery(search) end
M.Tick()

local LAYER = { BACKGROUND = 0, BORDER = 1, ARTWORK = 2, OVERLAY = 3, HIGHLIGHT = 4 }

local function inside(r, root)
	while r do
		if r == root then return true end
		r = r._parent
	end
	return false
end

local function alpha(r)
	local a = 1
	while r do a = a * (r._alpha or 1) r = r._parent end
	return a
end

local function json(v)
	local t = type(v)
	if t == "nil" then return "null" end
	if t == "boolean" or t == "number" then return tostring(v) end
	if t == "string" then
		v = string.gsub(v, "\\", "\\\\")
		v = string.gsub(v, "\"", "\\\"")
		v = string.gsub(v, "\n", "\\n")
		return "\"" .. v .. "\""
	end
	local parts = {}
	if v[1] ~= nil or next(v) == nil then
		for _, x in ipairs(v) do table.insert(parts, json(x)) end
		return "[" .. table.concat(parts, ",") .. "]"
	end
	for k, x in pairs(v) do table.insert(parts, json(tostring(k)) .. ":" .. json(x)) end
	return "{" .. table.concat(parts, ",") .. "}"
end

local items = {}
local root = GuildBankshuiFrame
for _, r in ipairs(M.regions) do
	if inside(r, root) and r:IsVisible() and not r._hidden then
		local l, b, rr, t = r:Rect()
		local isRegion = r._kind == "Texture" or r._kind == "FontString"
		local level = isRegion and r._parent._level or r._level
		local e = {
			kind = r._kind, rect = { l, b, rr, t }, alpha = alpha(r), index = r._index,
			level = level, layer = isRegion and (LAYER[r._layer] or 2) or -1,
		}
		if r._kind == "Texture" then
			if not r._texture and not r._color then e = nil else
				e.texture = r._texture
				e.color = r._color
				e.texCoord = r._texCoord
				e.vertex = r._vertex
				e.desaturated = r._desaturated
				e.blend = r._blend
			end
		elseif r._kind == "FontString" then
			if not r._text or r._text == "" then e = nil else
				e.text = r._text
				e.textColor = r._textColor
				e.template = r._template or "GameFontHighlightSmall"
				e.justifyH = r._justifyH
				e.fixedWidth = r._w ~= nil
			end
		else
			if r._backdrop then
				e.backdrop = { edgeFile = r._backdrop.edgeFile, edgeSize = r._backdrop.edgeSize,
					inset = r._backdrop.insets and r._backdrop.insets.left or 0, bgFile = r._backdrop.bgFile }
				e.bg = r._bg
				e.border = r._border or { 1, 1, 1, 1 }
			end
			if r._isMoney then e.money = r._money end
			if r._isPanelButton then e.panelButton = true e.text = r._text end
			if not (e.backdrop or e.money or e.panelButton) then e = nil end
		end
		if e then table.insert(items, e) end
		-- an edit box draws its own text, past the search icon
		if r._kind == "EditBox" and r._text and r._text ~= "" then
			table.insert(items, {
				kind = "FontString", rect = { l + 18, b, rr - 18, t }, alpha = alpha(r), index = r._index,
				level = r._level, layer = 3, text = r._text, template = "GameFontHighlightSmall", fixedWidth = true,
			})
		end
	end
end

local f = io.open(out, "w")
f:write(json({ screen = { w, h }, items = items }))
f:close()
print("wrote " .. table.getn(items) .. " pieces to " .. out)
