-- GuildBankshui layout: places groups of item slots in rows, the way Bagshui lays out its inventory window.
--
-- Pure Lua (no WoW API), so the same code runs in game and in offline tools.
--
-- Input is a list of layout rows, each a list of groups `{ count = <slots> , ... }`. Empty groups are skipped.
-- Groups of one layout row share a line; when they need more columns than the window has, every group starts
-- with one column and the spare columns go to whichever group is tallest at that moment, so a line ends up as
-- flat as it can be. A row with more groups than columns wraps onto further lines.

GuildBankshuiLayout = {}
local Layout = GuildBankshuiLayout

local function ceilDiv(a, b)
	return math.floor((a + b - 1) / b)
end

-- Split one layout row into lines that each hold at most `columns` groups.
local function SplitRow(groups, columns)
	local lines, line = {}, {}
	for _, group in ipairs(groups) do
		if group.count and group.count > 0 then
			if table.getn(line) == columns then
				table.insert(lines, line)
				line = {}
			end
			table.insert(line, group)
		end
	end
	if table.getn(line) > 0 then
		table.insert(lines, line)
	end
	return lines
end

-- Give every group of a line its number of columns.
local function AllocateColumns(line, columns)
	local alloc = {}
	local spare = columns
	for i, group in ipairs(line) do
		alloc[i] = 1
		spare = spare - 1
	end
	while spare > 0 do
		local best, bestHeight = nil, 0
		for i, group in ipairs(line) do
			if alloc[i] < group.count then
				local height = ceilDiv(group.count, alloc[i])
				if height > bestHeight then
					best, bestHeight = i, height
				end
			end
		end
		if not best then break end
		alloc[best] = alloc[best] + 1
		spare = spare - 1
	end
	-- Drop columns that don't lower the group's height (7 items in 6 columns need 2 rows, and so do 4 columns).
	for i, group in ipairs(line) do
		local rows = ceilDiv(group.count, alloc[i])
		alloc[i] = ceilDiv(group.count, rows)
	end
	return alloc
end

--- Compute the layout.
---@param rows table[] Layout rows (lists of groups with a `count`).
---@param columns number Item slots per line.
---@param p table { slot, gap, groupGap, groupPadding, labelHeight }
---@return table { groups = { {group, x, y, width, height, columns, rows} }, width, height }
function Layout.Compute(rows, columns, p)
	local stride = p.slot + p.gap
	local result = { groups = {}, width = 0, height = 0 }
	local y = 0

	for _, row in ipairs(rows) do
		for _, line in ipairs(SplitRow(row, columns)) do
			local alloc = AllocateColumns(line, columns)
			local x = 0
			local lineHeight = 0
			for i, group in ipairs(line) do
				local groupRows = ceilDiv(group.count, alloc[i])
				local width = alloc[i] * stride - p.gap + 2 * p.groupPadding
				local height = groupRows * stride - p.gap + 2 * p.groupPadding
				table.insert(result.groups, {
					group = group,
					x = x,
					y = y + p.labelHeight,
					width = width,
					height = height,
					columns = alloc[i],
					rows = groupRows,
				})
				x = x + width + p.groupGap
				if height > lineHeight then lineHeight = height end
			end
			x = x - p.groupGap
			if x > result.width then result.width = x end
			y = y + p.labelHeight + lineHeight + p.groupGap
		end
	end

	if y > 0 then y = y - p.groupGap end
	result.height = y

	-- a label may use the room up to the next group, or to the window edge for the last group of a line
	for i, placed in ipairs(result.groups) do
		local nextGroup = result.groups[i + 1]
		if nextGroup and nextGroup.y == placed.y then
			placed.labelWidth = nextGroup.x - placed.x - 4
		else
			placed.labelWidth = result.width - placed.x - 4
		end
	end
	return result
end

--- Position of the n-th slot (1-based) inside a placed group, relative to the group's top left corner.
function Layout.SlotOffset(placed, index, p)
	local stride = p.slot + p.gap
	local i = index - 1
	local col = math.mod(i, placed.columns)
	local row = math.floor(i / placed.columns)
	return p.groupPadding + col * stride, p.groupPadding + row * stride
end

--- Find the narrowest column count from `columns` up to `maxColumns` whose layout is at most `maxHeight` tall.
--- Returns the widest layout when none fits.
function Layout.Fit(rows, columns, maxColumns, maxHeight, p)
	local layout, used
	for c = columns, math.max(columns, maxColumns) do
		layout, used = Layout.Compute(rows, c, p), c
		if layout.height <= maxHeight then break end
	end
	return layout, used
end
