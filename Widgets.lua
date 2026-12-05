local _, ns = ...

-- Thin wrappers around stock Blizzard templates. No custom art, no animation.
local W = {}
ns.W = W

function W.Label(parent, text, font, justify)
	local fs = parent:CreateFontString(nil, "ARTWORK", font or "GameFontNormalSmall")
	fs:SetJustifyH(justify or "LEFT")
	if text then fs:SetText(text) end
	return fs
end

function W.Inset(parent)
	return CreateFrame("Frame", nil, parent, "InsetFrameTemplate")
end

function W.Button(parent, text, width)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(width or 110, 22)
	b:SetText(text)
	return b
end

function W.EditBox(parent, width, maxLetters)
	local eb = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	eb:SetSize(width, 20)
	eb:SetAutoFocus(false)
	if maxLetters then eb:SetMaxLetters(maxLetters) end
	eb:SetScript("OnEscapePressed", eb.ClearFocus)
	eb:SetScript("OnEnterPressed", eb.ClearFocus)
	function eb:SetEditable(on)
		self:SetEnabled(on)
		if on then self:SetTextColor(1, 1, 1) else self:SetTextColor(0.6, 0.6, 0.6) end
	end
	return eb
end

function W.Dropdown(parent, width)
	local dd = CreateFrame("DropdownButton", nil, parent, "WowStyle1DropdownTemplate")
	dd:SetWidth(width)
	return dd
end

function W.Checkbox(parent, text, onClick)
	local cb = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	cb:SetSize(24, 24)
	local label = cb.Text or cb.text
	if label then
		label:SetFontObject(GameFontHighlightSmall)
		label:SetText(text)
	end
	cb:SetScript("OnClick", onClick)
	return cb
end

-- Scroll list using the stock ScrollBox + MinimalScrollBar.
function W.ScrollList(parent, extent, initializer)
	local box = CreateFrame("Frame", nil, parent, "WowScrollBoxList")
	local bar = CreateFrame("EventFrame", nil, parent, "MinimalScrollBar")
	bar:SetPoint("TOPLEFT", box, "TOPRIGHT", 6, 0)
	bar:SetPoint("BOTTOMLEFT", box, "BOTTOMRIGHT", 6, 0)
	local view = CreateScrollBoxListLinearView()
	view:SetElementExtent(extent)
	view:SetElementInitializer("GuildsteadListRowTemplate", initializer)
	ScrollUtil.InitScrollBoxListWithScrollBar(box, bar, view)
	if ScrollUtil.AddManagedScrollBarVisibilityBehavior then
		ScrollUtil.AddManagedScrollBarVisibilityBehavior(box, bar)
	end
	function box:SetList(list)
		self:SetDataProvider(CreateDataProvider(list), ScrollBoxConstants.RetainScrollPosition)
	end
	return box
end

-- Column headers laid out like the guild roster's ColumnDisplay: stock Who/Guild column
-- tabs sitting on top of the list inset, each overlapping the previous one by 2 px.
-- (Own template with the same art, because ColumnDisplayTemplate isn't guaranteed on Forever.)
-- `cols` = { {key,label,width,justify}, ... }
W.HEADER_OVERLAP = 2
W.LIST_TOP = 82 -- list inset top; the headers above it start where the detail panels do (60)

function W.Headers(list, cols, onSort)
	local headers, x = {}, 3
	for _, col in ipairs(cols) do
		local h = CreateFrame("Button", nil, list, "GuildsteadColumnHeaderTemplate")
		h:SetSize(col.width, 24)
		h:SetPoint("BOTTOMLEFT", list, "TOPLEFT", x, -2)
		h:SetText(col.label)
		-- Header label aligned like the column's values (see W.RowColumns).
		local text = h.Text or h:GetFontString()
		if text and col.justify and col.justify ~= "LEFT" then
			text:ClearAllPoints()
			if col.justify == "CENTER" then text:SetPoint("CENTER", 0, 0) else text:SetPoint("RIGHT", -6, 0) end
		end
		if onSort then
			h:SetScript("OnClick", function()
				PlaySound(SOUNDKIT.IG_MAINMENU_OPTION_CHECKBOX_ON)
				onSort(col.key)
			end)
		else
			h:EnableMouse(false) -- not sortable: no highlight, no click
		end
		headers[#headers + 1] = h
		x = x + col.width - W.HEADER_OVERLAP
	end
	return headers
end

-- A list inset with column headers on top and a scroll list inside (the guild roster layout).
function W.ColumnList(page, cols, onSort, extent, init)
	local list = W.Inset(page)
	list:SetPoint("TOPLEFT", 4, -W.LIST_TOP)
	list:SetPoint("BOTTOMLEFT", 4, 26)
	list:SetWidth(470)
	list.headers = W.Headers(list, cols, onSort)
	list.box = W.ScrollList(list, extent, init)
	list.box:SetPoint("TOPLEFT", 4, -4)
	list.box:SetPoint("BOTTOMRIGHT", -22, 4)
	return list
end

-- The detail inset right of a list; its top lines up with the list's column headers.
function W.DetailInset(page, list)
	local d = W.Inset(page)
	d:SetPoint("TOPLEFT", list, "TOPRIGHT", 2, list.headers and 22 or 0)
	d:SetPoint("BOTTOMRIGHT", -6, 26)
	return d
end

-- Lays out a row's columns once. Returns a table of FontStrings keyed by column key.
-- Each column spans exactly its header (see W.Headers; rows sit 4 px inside the inset,
-- the first header 3 px): left-aligned text is inset like the header label, centred
-- text is centred under the header, right-aligned text ends where the header label does.
function W.RowColumns(row, cols)
	local fields, x = {}, -1
	for _, col in ipairs(cols) do
		local fs = row:CreateFontString(nil, "ARTWORK", "GameFontHighlightSmall")
		local justify = col.justify or "LEFT"
		if justify == "LEFT" then
			fs:SetPoint("LEFT", x + 8, 0)
			fs:SetWidth(col.width - 10)
		elseif justify == "CENTER" then
			fs:SetPoint("LEFT", x + 2, 0)
			fs:SetWidth(col.width - 4)
		else
			fs:SetPoint("LEFT", x, 0)
			fs:SetWidth(col.width - 6)
		end
		fs:SetJustifyH(justify)
		fs:SetWordWrap(false)
		fields[col.key] = fs
		x = x + col.width - W.HEADER_OVERLAP
	end
	return fields
end

-- Width the columns cover in a row.
function W.ColumnsWidth(cols)
	local w = W.HEADER_OVERLAP
	for _, col in ipairs(cols) do w = w + col.width - W.HEADER_OVERLAP end
	return w
end

-- Shared sort helper.
function W.Sorter(state, getters)
	return function(a, b)
		local ga = getters[state.key](a)
		local gb = getters[state.key](b)
		if ga ~= gb then
			if state.asc then return ga < gb else return ga > gb end
		end
		return a.short < b.short
	end
end

function W.ToggleSort(state, key)
	if state.key == key then state.asc = not state.asc else state.key, state.asc = key, true end
end
