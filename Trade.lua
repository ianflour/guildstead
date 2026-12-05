local _, ns = ...
local W = ns.W
local L = ns.L

-- Trade tab: crafting requests and the guild trade board.
--
-- Crafting request: a member asks a crafter (from the Professions tab: click a crafter
-- under a recipe) to craft something, with a quantity and a note. The crafter accepts
-- or declines it and marks it done; the requester can cancel it. Requests are ordinary
-- synced records (Comm "Q"), so a crafter who is offline gets it at their next login.
--
-- Trade board: offers ("I have ...") and wanted posts ("I need ..."), with an item
-- (shift-click or drag it into the box) or free text, a quantity and a note. Others
-- answer by whisper; the owner or an officer closes the post. Synced as Comm "X".
-- Finished requests and closed posts go after 7 days, anything after 30 days.
local Trade = { view = "requests", filter = "me", sort = { key = "age", asc = true } }
ns.Trade = Trade
ns.Pages = ns.Pages or {}
ns.Pages.Trade = Trade

local MAX_OPEN_REQUESTS = 20 -- open requests one member may have out at a time
local MAX_OPEN_POSTS = 20

---------------------------------------------------------------------------
-- Data
---------------------------------------------------------------------------
local counter = 0
local function NewID()
	counter = counter + 1
	return ("%s-%d-%d"):format(ns.Short(ns.Me()), ns.Now(), counter):sub(1, 48)
end

local function Count(store, test)
	local n = 0
	for _, r in pairs(store) do if test(r) then n = n + 1 end end
	return n
end

-- Name of a recipe (spell ID): the catalogue's, else the game's.
function Trade.RecipeName(spell)
	local r = ns.Recipes and ns.Recipes.byID[spell]
	if r then return ns.Recipes.Colored(r), r end
	local name = C_Spell and C_Spell.GetSpellName and C_Spell.GetSpellName(spell)
	return name or ("#" .. tostring(spell)), nil
end

function Trade.Request(to, spell, qty, note)
	if not ns.g then return nil, L["Not in the guild."] end
	local me, now = ns.Me(), ns.Now()
	if not to or to == me or not ns.roster[to] then return nil, L["Pick a crafter in the guild."] end
	qty = math.floor(tonumber(qty) or 0)
	if qty < 1 or qty > ns.MAX_QTY then return nil, (L["Quantity: 1 to %d."]):format(ns.MAX_QTY) end
	if Count(ns.g.requests, function(r) return r.from == me and not ns.REQUEST_FINISHED[r.state] end) >= MAX_OPEN_REQUESTS then
		return nil, (L["You already have %d open requests."]):format(MAX_OPEN_REQUESTS)
	end
	local id = NewID()
	local rec = { from = me, to = to, spell = spell, qty = qty, note = strtrim(note or ""), state = "open", reply = "",
		created = now, u = now, by = me }
	if not ns.ApplyRequest(id, rec) then return nil, L["That request isn't valid."] end
	ns.Comm.Publish("Q", id)
	ns.Fire("DATA")
	return id
end

-- Crafter: accepted / declined / done (with an optional reply). Requester or officer: cancelled.
function Trade.SetState(id, state, reply)
	local cur = ns.g and ns.g.requests[id]
	if not cur then return false end
	local rec = {}
	for k, v in pairs(cur) do rec[k] = v end
	rec.state = state
	if reply then rec.reply = strtrim(reply) end
	rec.u, rec.by = math.max(ns.Now(), cur.u + 1), ns.Me()
	if not ns.ApplyRequest(id, rec) then return false end
	ns.Comm.Publish("Q", id)
	ns.Fire("DATA")
	return true
end

-- An item link (or plain text) from the post box: item ID and a name.
function Trade.ParseItem(text)
	text = strtrim(text or "")
	local id = tonumber(text:match("|Hitem:(%d+)"))
	if id then return id, text:match("|h%[(.-)%]|h") or ns.ItemName(id) or "" end
	return 0, text:gsub("|", ""):sub(1, 60)
end

function Trade.Post(kind, what, qty, note)
	if not ns.g then return nil, L["Not in the guild."] end
	if not ns.TRADE_KINDS[kind] then return nil, L["That post isn't valid."] end
	local item, text = 0, ""
	if type(what) == "number" then item, text = what, ns.ItemName(what) or "" else item, text = Trade.ParseItem(what) end
	if item == 0 and text == "" then return nil, L["Shift-click an item into the box, or type what it is."] end
	qty = math.floor(tonumber(qty) or 0)
	if qty < 1 or qty > ns.MAX_QTY then return nil, (L["Quantity: 1 to %d."]):format(ns.MAX_QTY) end
	local me, now = ns.Me(), ns.Now()
	if Count(ns.g.trades, function(t) return t.owner == me and not t.closed end) >= MAX_OPEN_POSTS then
		return nil, (L["You already have %d open posts."]):format(MAX_OPEN_POSTS)
	end
	local id = NewID()
	local rec = { owner = me, kind = kind, item = item, text = text, qty = qty, note = strtrim(note or ""), closed = false,
		created = now, u = now, by = me }
	if not ns.ApplyTrade(id, rec) then return nil, L["That post isn't valid."] end
	ns.Comm.Publish("X", id)
	ns.Fire("DATA")
	return id
end

function Trade.CanClose(t) return t and (t.owner == ns.Me() or ns.IAmOfficer()) end

function Trade.ClosePost(id)
	local cur = ns.g and ns.g.trades[id]
	if not (Trade.CanClose(cur) and not cur.closed) then return false end
	local rec = {}
	for k, v in pairs(cur) do rec[k] = v end
	rec.closed, rec.u, rec.by = true, math.max(ns.Now(), cur.u + 1), ns.Me()
	if not ns.ApplyTrade(id, rec) then return false end
	ns.Comm.Publish("X", id)
	ns.Fire("DATA")
	return true
end

-- Requests waiting for me to act on (open or accepted, as the crafter).
function Trade.ForMe()
	local me, n = ns.Me(), 0
	for _, r in pairs(ns.g and ns.g.requests or {}) do
		if r.to == me and (r.state == "open" or r.state == "accepted") then n = n + 1 end
	end
	return n
end

local STATE_LABEL = {
	open = L["Waiting"], accepted = L["Accepted"], declined = L["Declined"], done = L["Done"], cancelled = L["Cancelled"],
}
local STATE_COLOR = { open = "ffffd200", accepted = "ff40c0ff", declined = "ffff6060", done = "ff40ff40", cancelled = "ff808080" }
function Trade.StateText(state)
	return ("|c%s%s|r"):format(STATE_COLOR[state] or "ffffffff", STATE_LABEL[state] or STATE_LABEL.open)
end

-- Item text for a post: its link when the game knows the item, else the stored name.
function Trade.PostText(t)
	if t.item > 0 and C_Item and C_Item.GetItemInfo then
		local _, link = C_Item.GetItemInfo(t.item)
		if link then return link end
	end
	return t.text ~= "" and t.text or ("#" .. t.item)
end

local function Whisper(name, msg)
	if not name then return end
	local text = "/w " .. ns.Short(name) .. " " .. (msg or "")
	if ChatFrame_OpenChat then ChatFrame_OpenChat(text) end
end
Trade.Whisper = Whisper

function Trade.Init()
	ns.On("REQUEST", function(id, what)
		local r = ns.g and ns.g.requests[id]
		if not r then return end
		local name = Trade.RecipeName(r.spell)
		if what == "new" then
			ns.Print((L["%s asks you to craft %s x%d. See the Trade tab (/starhall)."]):format(ns.Short(r.from), name, r.qty))
			if SOUNDKIT and SOUNDKIT.TELL_MESSAGE then PlaySound(SOUNDKIT.TELL_MESSAGE) end
		else
			ns.Print((L["%s: your request for %s x%d is now %s."]):format(ns.Short(r.to), name, r.qty, Trade.StateText(r.state))
				.. (r.reply ~= "" and (" \"" .. r.reply .. "\"") or ""))
		end
	end)
	-- At login: crafting requests that are still waiting for me.
	C_Timer.After(25, function()
		local n = ns.g and Trade.ForMe() or 0
		if n > 0 then ns.Print((L["%d crafting requests are waiting for you. See the Trade tab (/starhall)."]):format(n)) end
	end)
end

---------------------------------------------------------------------------
-- Page
---------------------------------------------------------------------------
local REQUEST_COLS = {
	{ key = "what", label = L["Recipe"], width = 156 },
	{ key = "from", label = L["From"], width = 84 },
	{ key = "to", label = L["Crafter"], width = 84 },
	{ key = "qty", label = L["Qty"], width = 34, justify = "CENTER" },
	{ key = "state", label = L["Status"], width = 82 },
}
local POST_COLS = {
	{ key = "what", label = L["Item"], width = 176 },
	{ key = "kind", label = L["Type"], width = 66 },
	{ key = "qty", label = L["Qty"], width = 34, justify = "CENTER" },
	{ key = "owner", label = L["By"], width = 88 },
	{ key = "age", label = L["Posted"], width = 70 },
}
local STATE_ORDER = { open = 1, accepted = 2, done = 3, declined = 4, cancelled = 5 }
local GETTERS = {
	what = function(d) return d.sortText end,
	from = function(d) return ns.Short(d.r.from or d.r.owner) end,
	owner = function(d) return ns.Short(d.r.owner) end,
	to = function(d) return ns.Short(d.r.to) end,
	qty = function(d) return d.r.qty end,
	state = function(d) return STATE_ORDER[d.r.state] or 9 end,
	kind = function(d) return d.r.kind end,
	age = function(d) return -d.r.created end,
}

local function Ago(t)
	local s = ns.Now() - t
	if s < 3600 then return (L["%d min ago"]):format(math.max(1, math.floor(s / 60))) end
	if s < 86400 then return (L["%d h ago"]):format(math.floor(s / 3600)) end
	return (L["%d days ago"]):format(math.floor(s / 86400))
end
Trade.Ago = Ago

function Trade:Build(page)
	self.page = page

	local view = W.Dropdown(page, 150)
	view:SetPoint("TOPLEFT", 8, -30)
	view:SetupMenu(function(_, root)
		local function Is(v) return self.view == v end
		local function Set(v)
			self.view, self.selected, self.form = v, nil, nil
			self.filter = v == "requests" and "me" or "all"
			self:Refresh()
		end
		root:CreateRadio(L["Crafting requests"], Is, Set, "requests")
		root:CreateRadio(L["Trade board"], Is, Set, "board")
	end)

	local filter = W.Dropdown(page, 140)
	filter:SetPoint("LEFT", view, "RIGHT", 8, 0)
	filter:SetupMenu(function(_, root)
		local function Is(v) return self.filter == v end
		local function Set(v) self.filter = v; self:Refresh() end
		if self.view == "requests" then
			root:CreateRadio(L["For me to craft"], Is, Set, "me")
			root:CreateRadio(L["Asked by me"], Is, Set, "mine")
			root:CreateRadio(L["All requests"], Is, Set, "all")
		else
			root:CreateRadio(L["All posts"], Is, Set, "all")
			root:CreateRadio(L["Offers"], Is, Set, "offer")
			root:CreateRadio(L["Wanted"], Is, Set, "want")
			root:CreateRadio(L["My posts"], Is, Set, "mine")
		end
	end)
	self.filterDropdown = filter

	local search = CreateFrame("EditBox", nil, page, "SearchBoxTemplate")
	search:SetSize(120, 20)
	search:SetPoint("LEFT", filter, "RIGHT", 10, 0)
	search:HookScript("OnTextChanged", function() self:Refresh() end)
	self.search = search

	self.done = W.Checkbox(page, L["Show finished"], function(cb) self.showDone = cb:GetChecked(); self:Refresh() end)
	self.done:SetPoint("LEFT", search, "RIGHT", 8, 0)

	self.newPost = W.Button(page, L["New post"], 100)
	self.newPost:SetPoint("TOPRIGHT", -10, -30)
	self.newPost:SetScript("OnClick", function() self:StartPost("offer") end)

	self.requestList = W.ColumnList(page, REQUEST_COLS, function(key) W.ToggleSort(self.sort, key); self:Refresh() end,
		20, function(row, data) self:InitRow(row, data, REQUEST_COLS) end)
	self.postList = W.ColumnList(page, POST_COLS, function(key) W.ToggleSort(self.sort, key); self:Refresh() end,
		20, function(row, data) self:InitRow(row, data, POST_COLS) end)

	self.hint = W.Label(page, "", "GameFontDisableSmall")
	self.hint:SetPoint("BOTTOMLEFT", 10, 8)
	self.hint:SetPoint("RIGHT", -10, 0)

	self:BuildDetail(page)
end

function Trade:InitRow(row, data, cols)
	if not row.fields then row.fields = W.RowColumns(row, cols) end
	local f, r = row.fields, data.r
	f.what:SetText(data.text)
	f.qty:SetText(r.qty)
	if cols == REQUEST_COLS then
		f.from:SetText(ns.ColoredName(r.from, true))
		f.to:SetText(ns.ColoredName(r.to, true))
		f.state:SetText(Trade.StateText(r.state))
	else
		f.kind:SetText(r.closed and GRAY_FONT_COLOR:WrapTextInColorCode(L["Closed"])
			or (r.kind == "offer" and GREEN_FONT_COLOR:WrapTextInColorCode(L["Offer"]) or NORMAL_FONT_COLOR:WrapTextInColorCode(L["Wanted"])))
		f.owner:SetText(ns.ColoredName(r.owner, true))
		f.age:SetText(Ago(r.created))
	end
	row.Stripe:SetShown(data.idx % 2 == 0)
	row.Selected:SetShown(self.selected == data.id and not self.form)
	row:SetScript("OnClick", function()
		local item = cols == POST_COLS and r.item > 0 and r.item or (data.recipe and data.recipe.item)
		if ns.LinkClick(item, cols ~= POST_COLS and r.spell or nil) then return end
		self.selected, self.form = data.id, nil; self:Refresh()
	end)
	row:SetScript("OnLeave", GameTooltip_Hide)
	row:SetScript("OnEnter", function(rw)
		local item = cols == POST_COLS and r.item > 0 and r.item or (data.recipe and data.recipe.item)
		if not item then return end
		GameTooltip:SetOwner(rw, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(item)
		GameTooltip:Show()
	end)
end

---------------------------------------------------------------------------
-- Detail: one request or post, or the form for a new one
---------------------------------------------------------------------------
function Trade:BuildDetail(page)
	local d = W.DetailInset(page, self.requestList)
	self.detail = d
	d.empty = W.Label(d, "", "GameFontDisable", "CENTER")
	d.empty:SetPoint("CENTER")
	d.empty:SetWidth(250)

	d.icon = d:CreateTexture(nil, "ARTWORK")
	d.icon:SetSize(36, 36)
	d.icon:SetPoint("TOPLEFT", 12, -12)
	d.title = W.Label(d, "", "GameFontNormalLarge")
	d.title:SetPoint("TOPLEFT", d.icon, "TOPRIGHT", 8, -1)
	d.title:SetPoint("RIGHT", -12, 0)
	d.title:SetWordWrap(false)
	-- The header (icon and title): hover for the item, shift-click to link it in chat.
	d.head = CreateFrame("Frame", nil, d)
	d.head:SetPoint("TOPLEFT", 12, -12)
	d.head:SetPoint("TOPRIGHT", -12, -12)
	d.head:SetHeight(36)
	d.head:EnableMouse(true)
	d.head:SetScript("OnLeave", GameTooltip_Hide)
	d.head:SetScript("OnEnter", function(h)
		if not (d.linkItem and d.linkItem > 0) then return end
		GameTooltip:SetOwner(h, "ANCHOR_RIGHT")
		GameTooltip:SetItemByID(d.linkItem)
		GameTooltip:Show()
	end)
	d.head:SetScript("OnMouseUp", function() ns.LinkClick(d.linkItem, d.linkSpell) end)
	d.sub = W.Label(d, "", "GameFontHighlightSmall")
	d.sub:SetPoint("TOPLEFT", d.title, "BOTTOMLEFT", 0, -4)
	d.sub:SetPoint("RIGHT", -12, 0)
	d.text = W.Label(d, "", "GameFontHighlightSmall")
	d.text:SetPoint("TOPLEFT", 14, -60)
	d.text:SetPoint("RIGHT", -14, 0)
	d.text:SetWordWrap(true)
	d.text:SetJustifyV("TOP")

	-- Form fields (new request / new post)
	local form = CreateFrame("Frame", nil, d)
	form:SetPoint("TOPLEFT", 0, -56)
	form:SetPoint("BOTTOMRIGHT")
	d.form = form
	local function Field(label, y)
		local l = W.Label(form, label, "GameFontNormalSmall")
		l:SetPoint("TOPLEFT", 14, y)
		return l
	end
	d.kindLabel = Field(L["Type"], -8)
	d.kind = W.Dropdown(form, 150)
	d.kind:SetPoint("TOPLEFT", 14, -22)
	d.kind:SetupMenu(function(_, root)
		local function Is(v) return self.draft and self.draft.kind == v end
		local function Set(v) if self.draft then self.draft.kind = v end end
		root:CreateRadio(L["Offer: I have it"], Is, Set, "offer")
		root:CreateRadio(L["Wanted: I need it"], Is, Set, "want")
	end)
	d.itemLabel = Field(L["Item (shift-click or drag it here, or type)"], -54)
	d.item = W.EditBox(form, 250, 255)
	d.item:SetPoint("TOPLEFT", 20, -68)
	-- Drag an item from the bags into the box.
	d.item:SetScript("OnReceiveDrag", function(box)
		local kind, _, link = GetCursorInfo()
		if kind == "item" and link then box:SetText(link); ClearCursor() end
	end)
	d.item:SetScript("OnMouseDown", function(box)
		local kind, _, link = GetCursorInfo()
		if kind == "item" and link then box:SetText(link); ClearCursor() end
	end)
	-- Shift-click an item while the box has focus.
	if hooksecurefunc and ChatEdit_InsertLink then
		hooksecurefunc("ChatEdit_InsertLink", function(link)
			if link and d.item:IsVisible() and d.item:HasFocus() and link:find("|Hitem:") then d.item:SetText(link) end
		end)
	end
	d.qtyLabel = Field(L["Quantity"], -98)
	d.qty = W.EditBox(form, 60, 4)
	d.qty:SetNumeric(true)
	d.qty:SetPoint("TOPLEFT", 20, -112)
	d.noteLabel = Field(L["Note"], -142)
	d.note = W.EditBox(form, 250, 80)
	d.note:SetPoint("TOPLEFT", 20, -156)
	d.status = W.Label(form, "", "GameFontHighlightSmall")
	d.status:SetPoint("TOPLEFT", 14, -186)
	d.status:SetPoint("RIGHT", -14, 0)
	d.status:SetWordWrap(true)

	-- Reply box for the crafter's answer.
	d.replyLabel = W.Label(d, L["Reply (optional)"], "GameFontNormalSmall")
	d.replyLabel:SetPoint("BOTTOMLEFT", 14, 68)
	d.reply = W.EditBox(d, 250, 80)
	d.reply:SetPoint("BOTTOMLEFT", 20, 46)

	-- Up to three action buttons along the bottom.
	d.buttons = {}
	for i = 1, 3 do
		local b = W.Button(d, "", 92)
		b:SetPoint("BOTTOMRIGHT", -10 - (i - 1) * 96, 10)
		d.buttons[i] = b
	end
end

local function SetButtons(d, list)
	for i, b in ipairs(d.buttons) do
		local spec = list[#list - i + 1] -- the first in the list sits leftmost
		b:SetShown(spec ~= nil)
		if spec then
			b:SetText(spec[1])
			b:SetScript("OnClick", spec[2])
			b:SetEnabled(spec[3] ~= false)
		end
	end
end

-- From the Professions tab: ask `to` to craft recipe `spell`.
function Trade:StartRequest(to, spell)
	self.view, self.filter, self.form = "requests", "mine", "request"
	self.draft = { to = to, spell = spell }
	self.formFresh = true
	if ns.UI and ns.UI.ShowPage then ns.UI:ShowPage("Trade") else self:Refresh() end
end

-- New trade post; from the Professions tab with an item and quantity filled in.
function Trade:StartPost(kind, item, qty)
	self.view, self.form = "board", "post"
	if self.filter ~= "all" and self.filter ~= "mine" then self.filter = "all" end
	self.draft = { kind = kind or "offer", item = item, qty = qty }
	self.formFresh = true
	if ns.UI and ns.UI.ShowPage then ns.UI:ShowPage("Trade") else self:Refresh() end
end

function Trade:ShowForm()
	local d, draft = self.detail, self.draft
	local request = self.form == "request"
	d.form:Show()
	d.kindLabel:SetShown(not request); d.kind:SetShown(not request)
	d.itemLabel:SetShown(not request); d.item:SetShown(not request)
	if self.formFresh then
		self.formFresh = false
		d.qty:SetText(tostring(draft.qty or 1))
		d.note:SetText("")
		d.status:SetText("")
		if not request then
			local link
			if draft.item and C_Item and C_Item.GetItemInfo then link = select(2, C_Item.GetItemInfo(draft.item)) end
			d.item:SetText(link or (draft.item and ns.ItemName(draft.item)) or "")
			d.kind:GenerateMenu()
		end
	end
	local function Fail(msg) d.status:SetText(RED_FONT_COLOR:WrapTextInColorCode(msg or "")) end
	if request then
		local name, r = Trade.RecipeName(draft.spell)
		local icon = r and r.item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(r.item)
		d.icon:SetTexture(icon or 134400)
		d.linkItem, d.linkSpell = r and r.item, draft.spell
		d.title:SetText(name)
		d.sub:SetText((L["Ask %s to craft it"]):format(ns.ColoredName(draft.to)))
		SetButtons(d, {
			{ CANCEL or "Cancel", function() self.form = nil; self:Refresh() end },
			{ L["Send request"], function()
				local id, err = Trade.Request(draft.to, draft.spell, d.qty:GetText(), d.note:GetText())
				if not id then return Fail(err) end
				self.form, self.selected = nil, id
				self:Refresh()
			end },
		})
	else
		d.icon:SetTexture("Interface\\Icons\\INV_Misc_Bag_08")
		d.linkItem, d.linkSpell = nil, nil
		d.title:SetText(L["New trade post"])
		d.sub:SetText(L["Guildmates answer by whisper."])
		SetButtons(d, {
			{ CANCEL or "Cancel", function() self.form = nil; self:Refresh() end },
			{ L["Post"], function()
				local id, err = Trade.Post(draft.kind, d.item:GetText(), d.qty:GetText(), d.note:GetText())
				if not id then return Fail(err) end
				self.form, self.selected = nil, id
				self:Refresh()
			end },
		})
	end
end

function Trade:ShowRequest(id, r)
	local d, me = self.detail, ns.Me()
	local name, recipe = Trade.RecipeName(r.spell)
	local icon = recipe and recipe.item and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(recipe.item)
	d.icon:SetTexture(icon or 134400)
	d.linkItem, d.linkSpell = recipe and recipe.item, r.spell
	d.title:SetText(name .. (r.qty > 1 and (" x" .. r.qty) or ""))
	d.sub:SetText(Trade.StateText(r.state) .. "  ·  " .. Ago(r.created))
	local lines = {
		NORMAL_FONT_COLOR:WrapTextInColorCode(L["From"] .. ": ") .. ns.ColoredName(r.from),
		NORMAL_FONT_COLOR:WrapTextInColorCode(L["Crafter"] .. ": ") .. ns.ColoredName(r.to),
	}
	if r.note ~= "" then lines[#lines + 1] = NORMAL_FONT_COLOR:WrapTextInColorCode(L["Note"] .. ": ") .. r.note end
	if r.reply ~= "" then lines[#lines + 1] = NORMAL_FONT_COLOR:WrapTextInColorCode(L["Reply"] .. ": ") .. r.reply end
	if recipe and ns.Recipes.Reagents then
		local mats = ns.Recipes.Reagents(recipe.id)
		if mats then
			local m = {}
			for _, e in ipairs(mats) do m[#m + 1] = ("%dx %s"):format(e[2] * r.qty, ns.ItemName(e[1]) or "...") end
			lines[#lines + 1] = NORMAL_FONT_COLOR:WrapTextInColorCode(L["Materials"] .. ": ") .. table.concat(m, ", ")
		end
	end
	d.text:SetText(table.concat(lines, "\n\n"))
	d.text:Show()

	local crafter, open = r.to == me, not ns.REQUEST_FINISHED[r.state]
	d.replyLabel:SetShown(crafter and open)
	d.reply:SetShown(crafter and open)
	if self.replyFor ~= id then self.replyFor = id; d.reply:SetText("") end
	local function Set(state) return function() Trade.SetState(id, state, d.reply:GetText()) end end
	local other = crafter and r.from or r.to
	local buttons = {}
	if other ~= me then buttons[#buttons + 1] = { WHISPER or "Whisper", function() Whisper(other) end } end
	if crafter and r.state == "open" then
		buttons[#buttons + 1] = { L["Decline"], Set("declined") }
		buttons[#buttons + 1] = { L["Accept"], Set("accepted") }
	elseif crafter and r.state == "accepted" then
		buttons[#buttons + 1] = { L["Decline"], Set("declined") }
		buttons[#buttons + 1] = { L["Done"], Set("done") }
	elseif open and (r.from == me or ns.IAmOfficer()) then
		buttons[#buttons + 1] = { L["Cancel request"], Set("cancelled") }
	end
	SetButtons(d, buttons)
end

function Trade:ShowPost(id, t)
	local d, me = self.detail, ns.Me()
	local icon = t.item > 0 and C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(t.item)
	d.icon:SetTexture(icon or "Interface\\Icons\\INV_Misc_Bag_08")
	d.linkItem, d.linkSpell = t.item, nil
	d.title:SetText(Trade.PostText(t) .. (t.qty > 1 and (" x" .. t.qty) or ""))
	d.sub:SetText((t.closed and L["Closed"] or (t.kind == "offer" and L["Offer"] or L["Wanted"])) .. "  ·  " .. Ago(t.created))
	local lines = { NORMAL_FONT_COLOR:WrapTextInColorCode(L["By"] .. ": ") .. ns.ColoredName(t.owner) }
	if t.note ~= "" then lines[#lines + 1] = NORMAL_FONT_COLOR:WrapTextInColorCode(L["Note"] .. ": ") .. t.note end
	if t.item > 0 then
		local have = C_Item and C_Item.GetItemCount and C_Item.GetItemCount(t.item, true) or 0
		if have > 0 then lines[#lines + 1] = (L["You have %d."]):format(have) end
	end
	d.text:SetText(table.concat(lines, "\n\n"))
	d.text:Show()
	d.replyLabel:Hide(); d.reply:Hide()
	local buttons = {}
	if t.owner ~= me and not t.closed then
		local msg = (t.kind == "offer" and L["About your offer on the guild trade board: %s"]
			or L["About your wanted post on the guild trade board: %s"]):format(Trade.PostText(t))
		buttons[#buttons + 1] = { WHISPER or "Whisper", function() Whisper(t.owner, msg) end }
	end
	if Trade.CanClose(t) and not t.closed then buttons[#buttons + 1] = { L["Close"], function() Trade.ClosePost(id) end } end
	SetButtons(d, buttons)
end

function Trade:RefreshDetail()
	local d = self.detail
	local store = self.view == "requests" and ns.g.requests or ns.g.trades
	local rec = not self.form and self.selected and store[self.selected]
	local showing = self.form ~= nil or rec ~= nil
	d.empty:SetShown(not showing)
	d.icon:SetShown(showing); d.title:SetShown(showing); d.sub:SetShown(showing)
	d.form:SetShown(self.form ~= nil)
	d.text:SetShown(false)
	d.replyLabel:Hide(); d.reply:Hide()
	if self.form then return self:ShowForm() end
	if not rec then
		d.empty:SetText(self.view == "requests"
			and L["Select a request. To ask for a craft, open Professions, pick a recipe and click a crafter."]
			or L["Select a post, or post what you have or need."])
		return SetButtons(d, {})
	end
	if self.view == "requests" then self:ShowRequest(self.selected, rec) else self:ShowPost(self.selected, rec) end
end

---------------------------------------------------------------------------
-- Refresh
---------------------------------------------------------------------------
local function Matches(text, search) return search == "" or (text or ""):lower():find(search, 1, true) ~= nil end
local function Plain(s) return ((s or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h", ""):gsub("|h", "")) end

function Trade:Rows(search)
	local me, rows = ns.Me(), {}
	if self.view == "requests" then
		for id, r in pairs(ns.g.requests) do
			local mine = (self.filter == "me" and r.to == me) or (self.filter == "mine" and r.from == me) or self.filter == "all"
			local text, recipe = Trade.RecipeName(r.spell)
			if mine and (self.showDone or not ns.REQUEST_FINISHED[r.state])
				and (Matches(Plain(text), search) or Matches(ns.Short(r.from), search) or Matches(ns.Short(r.to), search)) then
				rows[#rows + 1] = { id = id, r = r, text = text, sortText = Plain(text):lower(), recipe = recipe, short = id }
			end
		end
	else
		for id, t in pairs(ns.g.trades) do
			local ok = self.filter == "all" or (self.filter == "mine" and t.owner == me) or t.kind == self.filter
			local text = Trade.PostText(t)
			if ok and (self.showDone or not t.closed) and (Matches(Plain(text), search) or Matches(t.note, search) or Matches(ns.Short(t.owner), search)) then
				rows[#rows + 1] = { id = id, r = t, text = text, sortText = Plain(text):lower(), short = id }
			end
		end
	end
	table.sort(rows, W.Sorter(self.sort, GETTERS))
	for i, row in ipairs(rows) do row.idx = i end
	return rows
end

function Trade:Refresh()
	if not (self.page and ns.g) then return end
	local requests = self.view == "requests"
	self.requestList:SetShown(requests)
	self.postList:SetShown(not requests)
	self.newPost:SetShown(not requests)
	self.filterDropdown:GenerateMenu()
	self.done:SetChecked(self.showDone == true)
	local rows = self:Rows((self.search:GetText() or ""):lower())
	;(requests and self.requestList or self.postList).box:SetList(rows)
	local waiting = Trade.ForMe()
	self.hint:SetText(requests
		and (waiting > 0 and (L["%d requests are waiting for you."]):format(waiting) or L["Ask for a craft from the Professions tab: pick a recipe, then click a crafter."])
		or L["Posts close after 30 days. Shift-click or drag an item into the box when posting."])
	self:RefreshDetail()
end
